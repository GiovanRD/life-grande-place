class_name PartiePoker
extends Partie
## Le poker Texas Hold'em sans limite, entre joueurs. On s'assoit avec une cave prise sur ses pièces ; on la retrouve, avec
## ses gains, en se levant. Des habitants complètent la table jusqu'à quatre joueurs : ils jouent leurs vraies chances,
## sans voir les cartes des autres.

const ATTENTE := 0
const PREFLOP := 1
const FLOP := 2
const TOURNANT := 3
const RIVIERE := 4
const ABATTAGE := 5
const PETITE := 10
const GROSSE := 20
const CAVES: Array[int] = [500, 1000, 2500]
const REFLEXION := 25.0
const TABLEE := 4                    # avec les robots, on est au moins quatre
## Dans la main.
const ABSENT := 0
const EN_JEU := 1
const COUCHE := 2
const TAPIS := 3
## Les habitants qui jouent : prénom, tempérament (0 prudent, 1 téméraire).
const ROBOTS: Array[Array] = [["Léandre", 0.35], ["Rosalie", 0.70], ["Octave", 0.20], ["Violette", 0.50], ["Gaspard", 0.85]]

var paquet: Array[int] = []
var tableau: Array[int] = []
var donneur := -1
var tour := -1
var suivre := 0                      # ce qu'il faut avoir mis dans ce tour d'enchères
var relance := GROSSE                # la plus petite relance permise
var robots := true
var montre := false                  # les mains se montrent à l'abattage

var _robot_a := 0.0


func _verifier_cave(cave: int) -> String:
	return "" if cave in CAVES else "Choisissez votre cave : 500, 1 000 ou 2 500 pièces."


func _installer(i: int, cave: int) -> void:
	places[i].merge({"robot": false, "pile": cave, "mise": 0, "total": 0, "etat": ABSENT, "c": [], "geste": "", "main": "", "parle": false})
	compte.emit(places[i]["id"], -cave, "cave")
	if phase == ATTENTE:
		fin = heure() + 3.0


func _partir(i: int) -> void:
	var p := places[i]
	if p["etat"] == TAPIS and phase != ABATTAGE and phase != ATTENTE:
		p["part"] = true                               # son tapis court jusqu'au bout
		return
	var parlait := tour == i
	var jouait: bool = p["etat"] == EN_JEU and phase != ABATTAGE and phase != ATTENTE
	if int(p["pile"]) > 0:
		compte.emit(p["id"], p["pile"], "cave")
	p["pile"] = 0
	if jouait or (int(p["total"]) > 0 and phase != ABATTAGE and phase != ATTENTE):
		p["part"] = true                               # ce qu'il a mis reste dans le pot
		p["etat"] = COUCHE
		p["geste"] = "Parti"
	else:
		places[i] = {}
	if vide_ou_partis():
		_tout_arreter()
	elif jouait and (parlait or _vivants().size() == 1):
		_apres()


func vide_ou_partis() -> bool:
	return places.all(func(p: Dictionary) -> bool: return p.is_empty() or p["robot"] or p["part"])


func _tout_arreter() -> void:
	for i in places.size():
		if not places[i].is_empty() and places[i]["part"] and int(places[i]["pile"]) > 0:
			compte.emit(places[i]["id"], places[i]["pile"], "cave")
		places[i] = {}
	phase = ATTENTE
	fin = 0.0
	tour = -1
	tableau = []


# --- Une main --------------------------------------------------------------------------------------------------------------------

func _nouvelle_main() -> void:
	var humains := 0
	for i in places.size():
		var p := places[i]
		if p.is_empty():
			continue
		if p["part"]:
			places[i] = {}
		elif not p["robot"] and int(p["pile"]) >= GROSSE:
			humains += 1
	_placer_robots(0 if humains == 0 else (maxi(TABLEE - humains, 0) if robots or humains == 1 else 0))
	tableau = []
	tour = -1
	montre = false
	suivre = 0
	var joueurs: Array[int] = []
	for i in places.size():
		var p := places[i]
		if p.is_empty():
			continue
		p.merge({"mise": 0, "total": 0, "c": [], "geste": "", "main": "", "gain": 0, "parle": false}, true)
		p["etat"] = EN_JEU if int(p["pile"]) >= GROSSE else ABSENT
		if p["etat"] == EN_JEU:
			joueurs.append(i)
	if humains == 0 or joueurs.size() < 2:
		phase = ATTENTE
		fin = 0.0
		return
	manche += 1
	phase = PREFLOP
	paquet = Regles.sabot(alea)
	donneur = _apres_place(donneur)
	for k in 2:
		for i in joueurs:
			(places[i]["c"] as Array).append(paquet.pop_back())
	var petite := donneur if joueurs.size() == 2 else _apres_place(donneur)
	var grosse := _apres_place(petite)
	_mettre(petite, PETITE)
	_mettre(grosse, GROSSE)
	places[petite]["geste"] = "Petite mise"
	places[grosse]["geste"] = "Grosse mise"
	suivre = GROSSE
	relance = GROSSE
	tour = grosse
	_apres()


func _placer_robots(voulus: int) -> void:
	var la: Array[int] = []
	for i in places.size():
		if not places[i].is_empty() and places[i]["robot"]:
			la.append(i)
	while la.size() > voulus:
		places[la.pop_back()] = {}
	for i in la:
		if int(places[i]["pile"]) < 200:
			places[i]["pile"] = 1000
	for k in ROBOTS.size():
		if la.size() >= voulus:
			break
		if places.any(func(p: Dictionary) -> bool: return not p.is_empty() and p["id"] == -1 - k):
			continue
		for i in places.size():
			if places[i].is_empty():
				places[i] = {"id": -1 - k, "nom": ROBOTS[k][0], "perso": "robot", "part": false, "pret": true, "gain": 0, "mises": {}, "robot": true, "pile": 1000}
				la.append(i)
				break


## La place suivante qui est dans la main (assise et servie).
func _apres_place(i: int) -> int:
	for k in range(1, places.size() + 1):
		var j := posmod(i + k, places.size())
		if not places[j].is_empty() and places[j]["etat"] == EN_JEU:
			return j
	return -1


func _vivants() -> Array[int]:
	var r: Array[int] = []
	for i in places.size():
		if not places[i].is_empty() and places[i].get("etat", ABSENT) in [EN_JEU, TAPIS]:
			r.append(i)
	return r


func _mettre(i: int, montant: int) -> void:
	var p := places[i]
	montant = mini(montant, p["pile"])
	p["pile"] = int(p["pile"]) - montant
	p["mise"] = int(p["mise"]) + montant
	p["total"] = int(p["total"]) + montant
	if int(p["pile"]) == 0:
		p["etat"] = TAPIS


## Qui parle après la place `tour` ? Sinon, la carte suivante.
func _apres() -> void:
	if _vivants().size() < 2:
		_finir(false)
		return
	for k in range(1, places.size() + 1):
		var j := posmod(tour + k, places.size())
		var p := places[j]
		if not p.is_empty() and p["etat"] == EN_JEU and (not p["parle"] or int(p["mise"]) < suivre):
			if not p["parle"] and int(p["mise"]) >= suivre and _seul_a_parler(j):
				continue                                # tous les autres sont à tapis : il n'a rien à dire
			_parole(j)
			return
	_carte_suivante()


func _seul_a_parler(i: int) -> bool:
	return _vivants().all(func(j: int) -> bool: return j == i or places[j]["etat"] == TAPIS)


func _parole(i: int) -> void:
	tour = i
	fin = heure() + REFLEXION
	_robot_a = heure() + alea.randf_range(1.1, 2.7)


func _carte_suivante() -> void:
	for p in places:
		if not p.is_empty():
			p["mise"] = 0
			p["parle"] = false
			if p.get("etat", ABSENT) == EN_JEU:
				p["geste"] = ""
	suivre = 0
	relance = GROSSE
	if phase == RIVIERE:
		_finir(true)
		return
	phase += 1
	for k in (3 if phase == FLOP else 1):
		tableau.append(paquet.pop_back())
	var a_parler := _vivants().filter(func(i: int) -> bool: return places[i]["etat"] == EN_JEU)
	if a_parler.size() < 2:
		tour = -1
		fin = heure() + 1.8
	else:
		_parole(_apres_place(donneur))


func _finir(abattage: bool) -> void:
	var mises: Array[int] = []
	var forces: Array[int] = []
	var vivants := _vivants()
	for i in places.size():
		mises.append(int(places[i].get("total", 0)))
		forces.append(-1)
		if i in vivants:
			forces[i] = Regles.force_poker((places[i]["c"] as Array) + tableau) if abattage else 1
			places[i]["main"] = Regles.nom_poker(forces[i]) if abattage else ""
	var gains := Regles.partager(mises, forces)
	for i in places.size():
		var p := places[i]
		if p.is_empty():
			continue
		p["gain"] = gains[i]
		p["mise"] = 0
		p["pile"] = int(p.get("pile", 0)) + gains[i]
		if p["part"] and int(p["pile"]) > 0:
			compte.emit(p["id"], p["pile"], "cave")
			p["pile"] = 0
	montre = abattage
	phase = ABATTAGE
	tour = -1
	fin = heure() + (8.0 if abattage else 4.0)


func pot() -> int:
	var t := 0
	for p in places:
		t += int(p.get("total", 0))
	return t


# --- Parler -------------------------------------------------------------------------------------------------------------------------

func agir(id: int, quoi: String, v: Array) -> String:
	var i := place_de(id)
	if i < 0 or places[i]["part"]:
		return "Installez-vous d'abord à la table."
	var p := places[i]
	match quoi:
		"cave":
			if v.size() != 1 or v[0] not in CAVES:
				return "Choisissez votre cave : 500, 1 000 ou 2 500 pièces."
			if p["etat"] in [EN_JEU, TAPIS] and phase != ABATTAGE and phase != ATTENTE:
				return "Attendez la fin de la main."
			if int(p["pile"]) + int(v[0]) > 100000:
				return "Votre cave est déjà bien assez grande !"
			p["pile"] = int(p["pile"]) + int(v[0])
			compte.emit(id, -int(v[0]), "cave")
			if phase == ATTENTE:
				fin = heure() + 2.0
			change.emit()
			return ""
		"robots":
			robots = v.size() == 1 and v[0] == 1
			change.emit()
			return ""
	if tour != i or phase in [ATTENTE, ABATTAGE]:
		return "Ce n'est pas votre tour."
	var non := _parler(i, quoi, int(v[0]) if v.size() == 1 else 0)
	if non == "":
		change.emit()
	return non


## `jusqua` : pour une relance, ce que vaudra sa mise de ce tour.
func _parler(i: int, quoi: String, jusqua := 0) -> String:
	var p := places[i]
	var plafond := int(p["pile"]) + int(p["mise"])
	if quoi == "tapis" or (quoi == "relancer" and jusqua >= plafond):
		quoi = "relancer" if plafond > suivre else "suivre"
		jusqua = plafond
	elif quoi == "relancer" and jusqua < suivre + relance:
		return "La plus petite relance est de %d." % (suivre + relance)
	match quoi:
		"coucher":
			p["etat"] = COUCHE
			p["geste"] = "Se couche"
		"suivre":
			var manque := suivre - int(p["mise"])
			_mettre(i, manque)
			p["geste"] = "Tapis !" if p["etat"] == TAPIS else ("Suit" if manque > 0 else "Parole")
		"relancer":
			p["geste"] = "Relance" if suivre > 0 else "Mise"
			relance = maxi(relance, jusqua - suivre)
			suivre = jusqua
			_mettre(i, jusqua - int(p["mise"]))
			if p["etat"] == TAPIS:
				p["geste"] = "Tapis !"
			for q in places:
				if not q.is_empty() and q != p:
					q["parle"] = false
		_:
			return "Ce n'est pas possible maintenant."
	p["parle"] = true
	_apres()
	return ""


func avancer() -> void:
	if fin <= 0.0:
		return
	var t := heure()
	match phase:
		ATTENTE, ABATTAGE:
			if t >= fin:
				_nouvelle_main()
				change.emit()
		_:
			if tour < 0:
				if t >= fin:
					_carte_suivante()
					change.emit()
			elif places[tour]["robot"]:
				if t >= _robot_a:
					_faire_jouer(tour)
					change.emit()
			elif t >= fin:
				_parler(tour, "suivre" if int(places[tour]["mise"]) >= suivre else "coucher")
				change.emit()


# --- Les robots ------------------------------------------------------------------------------------------------------------------------

func _faire_jouer(i: int) -> void:
	var p := places[i]
	var audace: float = ROBOTS[-1 - int(p["id"])][1]
	var a_payer := mini(suivre - int(p["mise"]), p["pile"])
	var chances := _chances(i, 36)
	var juste := 1.0 / _vivants().size()               # ce que vaut une main moyenne
	var envie := chances + alea.randf_range(-0.06, 0.06) + (audace - 0.5) * 0.08
	var le_pot := pot()
	if a_payer <= 0:
		if envie > juste * 1.35 or alea.randf() < audace * 0.10:
			_relancer(i, le_pot, envie, audace)
		else:
			_parler(i, "suivre")
		return
	var cote := float(a_payer) / (le_pot + a_payer)
	if envie > maxf(juste * 1.7, 0.55) and alea.randf() < 0.35 + audace * 0.5:
		_relancer(i, le_pot, envie, audace)
	elif envie > cote * (1.12 - audace * 0.25) and (envie > juste * 0.8 or a_payer <= GROSSE * 2):
		_parler(i, "suivre")
	else:
		_parler(i, "coucher")


func _relancer(i: int, le_pot: int, envie: float, audace: float) -> void:
	var p := places[i]
	var plus := int(le_pot * alea.randf_range(0.4, 0.75 + audace * 0.35))
	var jusqua := maxi(suivre + relance, suivre + plus) / 10 * 10
	jusqua = maxi(jusqua, suivre + relance)
	if jusqua >= int(p["mise"]) + int(p["pile"]) and envie < 0.72:
		_parler(i, "suivre")                           # pas de quoi risquer tout son tapis
	else:
		_parler(i, "relancer", jusqua)


## Part des fins de partie possibles que cette main gagne, estimée sur `essais` tirages au hasard.
func _chances(i: int, essais: int) -> float:
	var moi: Array = places[i]["c"]
	var adversaires := _vivants().size() - 1
	var reste: Array[int] = []
	for c in 52:
		if c not in moi and c not in tableau:
			reste.append(c)
	var manque := 5 - tableau.size()
	var gagne := 0.0
	for k in essais:
		for n in manque + adversaires * 2:              # on mélange juste ce qu'il faut
			var j := alea.randi_range(n, reste.size() - 1)
			var x := reste[n]
			reste[n] = reste[j]
			reste[j] = x
		var commun := tableau + reste.slice(0, manque)
		var ma_force := Regles.force_poker(moi + commun)
		var egaux := 1
		var perdu := false
		for a in adversaires:
			var f := Regles.force_poker(reste.slice(manque + a * 2, manque + a * 2 + 2) + commun)
			if f > ma_force:
				perdu = true
				break
			egaux += 1 if f == ma_force else 0
		if not perdu:
			gagne += 1.0 / egaux
	return gagne / essais


# --- Ce que l'on voit -------------------------------------------------------------------------------------------------------------------

func du(i: int) -> int:
	var p := places[i]
	var engage := int(p.get("total", 0)) if phase not in [ATTENTE, ABATTAGE] and p.get("etat", ABSENT) in [EN_JEU, TAPIS] else 0
	return int(p.get("pile", 0)) + engage


func _completer_place(vue: Dictionary, p: Dictionary, pour: int) -> void:
	for c: String in ["robot", "pile", "mise", "total", "etat", "geste", "main"]:
		vue[c] = p.get(c, "" if c in ["geste", "main"] else 0)
	var voit: bool = p["id"] == pour or (phase == ABATTAGE and montre and p.get("etat", ABSENT) in [EN_JEU, TAPIS])
	vue["c"] = (p.get("c", []) as Array).duplicate() if voit else (p.get("c", []) as Array).map(func(_x: int) -> int: return Regles.CACHEE)


func _completer(e: Dictionary) -> void:
	e["tableau"] = tableau.duplicate()
	e["pot"] = pot() if phase != ATTENTE else 0
	e["donneur"] = donneur
	e["tour"] = tour
	e["suivre"] = suivre
	e["relance"] = relance
	e["robots"] = robots
	e["montre"] = montre
