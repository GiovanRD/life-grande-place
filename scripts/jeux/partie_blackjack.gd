class_name PartieBlackjack
extends Partie
## Le blackjack : chacun joue à son tour contre le croupier, qui tire jusqu'à 17. On peut tirer, rester, doubler (une seule
## carte, mise doublée) et partager deux cartes de même valeur. Le blackjack paie trois pour deux.

const TOURS := 1
const CROUPIER := 2
const RESULTAT := 3
const REFLEXION := 20.0
const RYTHME := 0.95                 # entre deux cartes du croupier
const DONNE := 0.24                  # par carte distribuée au début
const PAUSE := 6.0
## État d'une main.
const EN_JEU := 0
const RESTE := 1
const SAUTE := 2
const BLACKJACK := 3

var sabot: Array[int] = []
var croupier: Array[int] = []
var cachee := true
var tour := -1                       # la place qui joue
var main_ := 0                       # et laquelle de ses mains


func _carte() -> int:
	if sabot.is_empty():
		sabot = Regles.sabot(alea, 4)
	return sabot.pop_back()


func _lancer() -> void:
	if sabot.size() < 70:
		sabot = Regles.sabot(alea, 4)
	manche += 1
	croupier = []
	cachee = true
	var n := 0
	for i in places.size():
		if not places[i].is_empty():
			places[i]["mains"] = []
			if total(i) > 0:
				places[i]["mains"] = [{"c": [], "m": total(i), "e": EN_JEU, "p": false}]
				n += 1
	for k in 2:
		for i in places.size():
			if not places[i].is_empty() and not (places[i]["mains"] as Array).is_empty():
				(places[i]["mains"][0]["c"] as Array).append(_carte())
		croupier.append(_carte())
	for i in places.size():
		if not places[i].is_empty():
			for m: Dictionary in places[i]["mains"]:
				if Regles.est_blackjack(m["c"]):
					m["e"] = BLACKJACK
	var donne := DONNE * 2.0 * (n + 1) + 0.4
	tour = -1
	phase = TOURS
	if Regles.est_blackjack(croupier):                 # il a vingt-et-un d'entrée : personne ne joue
		phase = CROUPIER
		fin = heure() + donne
	else:
		_suivant(donne)
	change.emit()


## Passe la parole à la main suivante ; quand tout le monde a joué, au croupier.
func _suivant(attente := 0.0) -> void:
	for i in places.size():
		if places[i].is_empty():
			continue
		var mains: Array = places[i].get("mains", [])
		for k in mains.size():
			var m: Dictionary = mains[k]
			if m["e"] != EN_JEU:
				continue
			while (m["c"] as Array).size() < 2:       # une main partagée reçoit sa deuxième carte à son tour
				(m["c"] as Array).append(_carte())
			if places[i]["part"] or Regles.points_21(m["c"]).x >= 21:
				m["e"] = RESTE
				continue
			tour = i
			main_ = k
			fin = heure() + attente + REFLEXION
			return
	tour = -1
	phase = CROUPIER
	fin = heure() + attente + 0.7


func _jouer(i: int, quoi: String, _v: Array) -> String:
	if phase != TOURS or tour != i:
		return "Ce n'est pas votre tour."
	var mains: Array = places[i]["mains"]
	var m: Dictionary = mains[main_]
	var c: Array = m["c"]
	match quoi:
		"tirer":
			c.append(_carte())
			_juger(m)
		"rester":
			m["e"] = RESTE
		"doubler":
			if c.size() != 2:
				return "On ne double qu'avec deux cartes."
			compte.emit(places[i]["id"], -int(m["m"]), "mise")
			m["m"] = int(m["m"]) * 2
			c.append(_carte())
			_juger(m)
			if m["e"] == EN_JEU:
				m["e"] = RESTE
		"partager":
			if not peut_partager(c, mains.size()):
				return "On ne partage que deux cartes de même valeur."
			compte.emit(places[i]["id"], -int(m["m"]), "mise")
			var as_ := Regles.rang(c[0]) == 0
			m["p"] = true
			mains.insert(main_ + 1, {"c": [c.pop_back()], "m": m["m"], "e": EN_JEU, "p": true})
			c.append(_carte())
			if as_:                                      # deux as : une seule carte chacun
				(mains[main_ + 1]["c"] as Array).append(_carte())
				m["e"] = RESTE
				mains[main_ + 1]["e"] = RESTE
		_:
			return "Ce n'est pas possible maintenant."
	_suivant()
	change.emit()
	return ""


func _juger(m: Dictionary) -> void:
	var p := Regles.points_21(m["c"]).x
	if p > 21:
		m["e"] = SAUTE
	elif p == 21:
		m["e"] = RESTE


static func peut_partager(c: Array, mains: int) -> bool:
	return c.size() == 2 and mains < 3 and mini(Regles.rang(c[0]), 9) == mini(Regles.rang(c[1]), 9)


func _partir(i: int) -> void:
	super(i)
	if not places[i].is_empty() and phase == TOURS:
		for m: Dictionary in places[i]["mains"]:
			if m["e"] == EN_JEU:
				m["e"] = RESTE
		if tour == i:
			_suivant()


func avancer() -> void:
	if fin <= 0.0 or heure() < fin:
		return
	match phase:
		MISES:
			_lancer()
		TOURS:
			places[tour]["mains"][main_]["e"] = RESTE      # trop long : il reste
			_suivant()
			change.emit()
		CROUPIER:
			if cachee:
				cachee = false
				fin = heure() + RYTHME
			elif Regles.points_21(croupier).x < 17 and _il_faut_tirer():
				croupier.append(_carte())
				fin = heure() + RYTHME
			else:
				_payer()
			change.emit()
		RESULTAT:
			croupier = []
			cachee = true
			for p in places:
				p.erase("mains")
			_nouveau_tour()


func _il_faut_tirer() -> bool:
	for p in places:
		for m: Dictionary in p.get("mains", []):
			if m["e"] == RESTE:
				return true
	return false


func _payer() -> void:
	phase = RESULTAT
	fin = heure() + PAUSE
	for p in places:
		if p.is_empty():
			continue
		var gain := 0
		for m: Dictionary in p.get("mains", []):
			m["r"] = Regles.rapport_21(m["c"], croupier, m["p"])
			gain += int(float(m["m"]) * float(m["r"]) + 0.001)
		p["gain"] = gain
		if gain > 0:
			compte.emit(p["id"], gain, "gain")


func du(i: int) -> int:
	if phase == MISES:
		return total(i)
	var t := 0
	if phase != RESULTAT:
		for m: Dictionary in places[i].get("mains", []):
			t += int(m["m"])
	return t


func _en_cours() -> bool:
	return phase in [TOURS, CROUPIER]


func _completer_place(vue: Dictionary, p: Dictionary, _pour: int) -> void:
	vue["mains"] = (p.get("mains", []) as Array).duplicate(true)


func _completer(e: Dictionary) -> void:
	var c := croupier.duplicate()
	if cachee and c.size() > 1:
		c[1] = Regles.CACHEE
	e["croupier"] = c
	e["tour"] = tour
	e["main"] = main_
