class_name Partie
extends RefCounted
## Une table du casino, chez celui qui fait foi (l'hôte du salon, ou le joueur seul) : qui est assis, ce qu'il a misé, où
## en est la manche. Chaque jeu en fait sa version (PartieTirage, PartieBlackjack, PartiePoker). Rien ici ne touche à
## l'écran ni au réseau : Croupier transmet les demandes et montre l'état à tous.
##
## Les pièces restent chez chaque joueur : la partie dit seulement combien prendre ou rendre (signal compte).

signal change                                         # l'état a changé : à montrer à tous
signal compte(id: int, pieces: int, motif: String)    # à donner (+) ou à prendre (-)

const MISE_MIN := 10
const MISE_MAX := 5000                                # par joueur et par tour
const DELAI := 20.0                                   # pour miser, à partir de la première mise
const MISES := 0                                      # la première phase de tous les jeux où l'on mise

var jeu := ""
## Une place vide est un dictionnaire vide.
var places: Array[Dictionary] = []
var phase := 0
var fin := 0.0                                        # heure où la phase se termine ; 0 : on attend quelqu'un
var manche := 0
var alea := RandomNumberGenerator.new()
var horloge := Callable()


func preparer(quel: String, nombre: int, heure_: Callable) -> void:
	jeu = quel
	horloge = heure_
	alea.randomize()
	for i in nombre:
		places.append({})


func heure() -> float:
	return horloge.call()


# --- Les places ----------------------------------------------------------------------------------------------------------------

func place_de(id: int) -> int:
	for i in places.size():
		if not places[i].is_empty() and places[i]["id"] == id:
			return i
	return -1


## Personne (d'humain) n'est assis.
func vide() -> bool:
	return places.all(func(p: Dictionary) -> bool: return p.is_empty() or p.get("robot", false))


## Rend "" si c'est fait, sinon pourquoi ce n'est pas possible.
func asseoir(id: int, nom: String, perso: String, voulue: int, cave: int) -> String:
	if place_de(id) >= 0:
		return "Vous êtes déjà à cette table."
	var i := voulue if voulue >= 0 and voulue < places.size() and places[voulue].is_empty() else -1
	for k in places.size():
		if i < 0 and places[k].is_empty():
			i = k
	if i < 0:
		return "Cette table est complète."
	var non := _verifier_cave(cave)
	if non != "":
		return non
	places[i] = {"id": id, "nom": nom, "perso": perso, "part": false, "pret": false, "gain": 0, "mises": {}}
	_installer(i, cave)
	change.emit()
	return ""


func lever(id: int) -> void:
	var i := place_de(id)
	if i >= 0 and not places[i]["part"]:
		_partir(i)
		change.emit()


func _verifier_cave(_cave: int) -> String:
	return ""


func _installer(_i: int, _cave: int) -> void:
	pass


## Quelqu'un se lève : ses mises lui sont rendues si rien n'est joué, sinon elles courent jusqu'au bout.
func _partir(i: int) -> void:
	if phase == MISES:
		_rendre(i)
		places[i] = {}
		_voir_si_prets()
	elif total(i) > 0 and _en_cours():
		places[i]["part"] = true
	else:
		places[i] = {}


func _en_cours() -> bool:
	return phase != MISES


# --- Miser ---------------------------------------------------------------------------------------------------------------------

func agir(id: int, quoi: String, v: Array) -> String:
	var i := place_de(id)
	if i < 0 or places[i]["part"]:
		return "Installez-vous d'abord à la table."
	match quoi:
		"miser":
			return _miser(i, v[0], v[1]) if v.size() == 2 else "Cette mise ne va pas."
		"effacer":
			if phase == MISES:
				_rendre(i)
				_voir_si_prets()
				change.emit()
			return ""
		"pret":
			if phase == MISES and total(i) > 0:
				places[i]["pret"] = true
				_voir_si_prets()
				change.emit()
			return ""
	return _jouer(i, quoi, v)


func _jouer(_i: int, _quoi: String, _v: Array) -> String:
	return "Ce n'est pas possible maintenant."


func total(i: int) -> int:
	var t := 0
	for m: int in (places[i].get("mises", {}) as Dictionary).values():
		t += m
	return t


func _cases() -> int:
	return 1


func _miser(i: int, case_: int, montant: int) -> String:
	if phase != MISES:
		return "Les jeux sont faits : attendez le prochain tour."
	if case_ < 0 or case_ >= _cases() or montant < MISE_MIN or montant % 10 != 0:
		return "Cette mise ne va pas."
	if total(i) + montant > MISE_MAX:
		return "Pas plus de 5 000 pièces par tour."
	var m: Dictionary = places[i]["mises"]
	m[case_] = int(m.get(case_, 0)) + montant
	places[i]["pret"] = false
	if fin <= 0.0:
		fin = heure() + DELAI
	compte.emit(places[i]["id"], -montant, "mise")
	change.emit()
	return ""


func _rendre(i: int) -> void:
	var t := total(i)
	(places[i]["mises"] as Dictionary).clear()
	places[i]["pret"] = false
	if t > 0:
		compte.emit(places[i]["id"], t, "rendu")


## Tous ceux qui ont misé sont prêts : on lance. S'il reste quelqu'un à table qui n'a rien misé, on lui laisse un instant.
func _voir_si_prets() -> void:
	var mises := 0
	var prets := 0
	var assis := 0
	for i in places.size():
		if not places[i].is_empty():
			assis += 1
			if total(i) > 0:
				mises += 1
				prets += 1 if places[i]["pret"] else 0
	if mises == 0:
		fin = 0.0
	elif prets == mises:
		if assis == mises:
			_lancer()
		else:
			fin = minf(fin, heure() + 6.0)


func _lancer() -> void:
	pass


## Appelé à chaque image chez celui qui fait foi.
func avancer() -> void:
	pass


## Enlève ceux qui sont partis et remet le tapis à zéro.
func _nouveau_tour() -> void:
	phase = MISES
	fin = 0.0
	for i in places.size():
		if places[i].is_empty():
			continue
		if places[i]["part"]:
			places[i] = {}
			continue
		(places[i]["mises"] as Dictionary).clear()
		places[i]["pret"] = false
		places[i]["gain"] = 0
	change.emit()


# --- Ce que les joueurs voient ----------------------------------------------------------------------------------------------------

## Ce que doit récupérer un joueur si la partie s'interrompt.
func du(i: int) -> int:
	return total(i)


## L'état de la table tel que `pour` a le droit de le voir.
func etat(pour: int) -> Dictionary:
	var l: Array[Dictionary] = []
	for i in places.size():
		var p := places[i]
		if p.is_empty():
			l.append({})
			continue
		var vue := {"id": p["id"], "nom": p["nom"], "perso": p["perso"], "part": p["part"], "pret": p["pret"], "gain": p["gain"], "du": du(i), "mises": (p["mises"] as Dictionary).duplicate()}
		_completer_place(vue, p, pour)
		l.append(vue)
	var e := {"jeu": jeu, "phase": phase, "fin": fin, "manche": manche, "places": l}
	_completer(e)
	return e


func _completer_place(_vue: Dictionary, _p: Dictionary, _pour: int) -> void:
	pass


func _completer(_e: Dictionary) -> void:
	pass
