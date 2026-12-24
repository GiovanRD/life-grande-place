class_name Concert
extends Node
## Qui joue de quoi sur la scène du Théâtre des Ailes, et quel morceau. Seul, ou chez l'hôte d'un salon, il décide ; chez
## un invité, il transmet ses demandes et range ce que l'hôte annonce (comme SalleDeJeux à l'arcade).
##
## La musique ne voyage pas : l'hôte dit quel morceau commence, et à quelle heure ; chaque jeu le joue alors au même
## moment. Seules les notes improvisées sont envoyées, avec leur heure : les autres les entendent un temps plus tard, donc
## toujours en mesure.

signal change                              # les places ou le morceau ont changé
signal refus(pourquoi: String)
signal notes(de: int, instrument: int, liste: Array)        # un ami improvise : [heure, note, force (0 : lâchée)]…
signal bilan(de: int, b: Dictionary)

enum {PROGRAMME, IMPROVISATION, MORCEAU}

const DEMANDES: Array[String] = ["prendre", "poser", "lancer", "arreter", "accomp", "notes", "bilan"]
const PAUSE := 20                          # temps de silence entre deux morceaux du programme
const PROGRAMME_DU_SOIR: Array[int] = [5, 2, 0, 3, 4, 1]
const DECOMPTE := 8                        # temps avant qu'un morceau commence : on se prépare
const ENVOI := 0.12                        # secondes entre deux envois de notes

var reseau: Reseau
var etat := _au_repos(0.0)
var bilans := {}                           # numéro -> {points, serie, juste (%), tient}

var _fait_foi := true
var _moi := 1
var _a_envoyer: Array = []
var _attente := 0.0


static func _au_repos(depart: float) -> Dictionary:
	return {"jeu": "concert", "places": [0, 0, 0, 0, 0, 0, 0, 0], "mode": PROGRAMME, "morceau": -1, "depart": depart, "accomp": true}


func _ready() -> void:
	reseau.demande.connect(_traiter)
	reseau.table.connect(_ranger)
	reseau.parti.connect(func(id: int, _nom: String) -> void: _poser(id))
	reseau.presente.connect(_bouge)
	reseau.arrive.connect(_bouge)


func fait_foi() -> bool:
	return not reseau.en_salon() or reseau.est_hote()


# --- Ce que Jeu et l'écran demandent ------------------------------------------------------------------------------------------------

func demander(quoi: String, valeurs: Array = []) -> void:
	if fait_foi():
		_traiter(reseau.moi(), "concert", quoi, valeurs)
	else:
		reseau.jouer("concert", quoi, valeurs)


## L'instrument que nous tenons, ou -1.
func mon_instrument() -> int:
	return (etat["places"] as Array).find(reseau.moi())


func musiciens() -> int:
	return (etat["places"] as Array).filter(func(id: int) -> bool: return id != 0).size()


## Une note que nous improvisons : les autres l'entendront.
func envoyer_note(note: int, force: float) -> void:
	if reseau.en_salon() and _a_envoyer.size() < 90:
		_a_envoyer.append_array([reseau.heure(), note, force])


func envoyer_bilan(points: int, serie: int, juste: int, tient: bool) -> void:
	var v := [points, serie, juste, 1 if tient else 0]
	if not fait_foi():                                          # l'hôte ne nous renvoie pas les nôtres
		_retenir(reseau.moi(), v)
	demander("bilan", v)


## Le morceau qui se joue à l'heure `h` : [numéro, heure de son premier temps], ou [] s'il n'y en a pas.
func en_cours(h: float) -> Array:
	match int(etat["mode"]):
		MORCEAU:
			return [etat["morceau"], etat["depart"]]
		PROGRAMME:
			var total := 0
			for m in PROGRAMME_DU_SOIR:
				total += _case(m)
			var de: float = etat["depart"]
			if h < de:
				return []
			var tour := floorf((h - de) / Ambiance.TEMPS / total) * total
			var b := (h - de) / Ambiance.TEMPS - tour
			for m in PROGRAMME_DU_SOIR:
				if b < _case(m):
					return [m, de + tour * Ambiance.TEMPS] if b < Morceaux.longueur(m) + 4.0 else []
				b -= _case(m)
				tour += _case(m)
	return []


static func _case(m: int) -> int:
	return ceili(Morceaux.longueur(m)) + PAUSE


## Le premier temps de la mesure commune après l'heure `h` : tout commence là, musique et danses.
static func en_mesure(h: float) -> float:
	return ceilf(h / Ambiance.TEMPS) * Ambiance.TEMPS


# --- Chez celui qui décide --------------------------------------------------------------------------------------------------------------

func _fiche(id: int) -> Dictionary:
	return reseau.joueurs.get(id, {}) if reseau.en_salon() else reseau.fiche


func _traiter(de: int, jeu: String, quoi: String, valeurs: Array) -> void:
	if jeu != "concert" or not fait_foi() or quoi not in DEMANDES or valeurs.size() > 96:
		return
	if _fiche(de).get("lieu", "") != "theatre":
		return
	var places: Array = etat["places"]
	var i := places.find(de)
	match quoi:
		"prendre":
			if valeurs.size() != 1 or not valeurs[0] is int or valeurs[0] < 0 or valeurs[0] >= places.size():
				return
			var k: int = valeurs[0]
			if places[k] != 0 and places[k] != de:
				_dire_non(de, "Quelqu'un joue déjà %s." % Instruments.TOUS[k]["du"])
				return
			if i >= 0:
				places[i] = 0
			places[k] = de
			bilans.erase(de)
			if etat["mode"] == PROGRAMME:
				etat["mode"] = IMPROVISATION
				etat["accomp"] = true
			_montrer()
		"poser":
			_poser(de)
		"lancer":
			if i >= 0 and valeurs.size() == 1 and valeurs[0] is int and valeurs[0] >= 0 and valeurs[0] < Morceaux.LISTE.size() and etat["mode"] != MORCEAU:
				etat["mode"] = MORCEAU
				etat["morceau"] = valeurs[0]
				etat["depart"] = en_mesure(reseau.heure() + DECOMPTE * Ambiance.TEMPS)
				bilans.clear()
				_montrer()
		"arreter":
			if i >= 0 and etat["mode"] == MORCEAU:
				_improviser()
		"accomp":
			if i >= 0 and valeurs.size() == 1 and valeurs[0] is int:
				etat["accomp"] = valeurs[0] != 0
				_montrer()
		"notes":
			if i >= 0 and etat["mode"] == IMPROVISATION and _bonnes_notes(valeurs):
				_partager({"jeu": "notes", "de": de, "i": i, "v": valeurs}, de)
				if de != reseau.moi():
					notes.emit(de, i, valeurs)
		"bilan":
			if i >= 0 and _bon_bilan(valeurs):
				_partager({"jeu": "bilan", "de": de, "v": valeurs}, de)
				_retenir(de, valeurs)


func _improviser() -> void:
	etat["mode"] = IMPROVISATION
	etat["morceau"] = -1
	_montrer()


func _poser(id: int) -> void:
	if not fait_foi():
		return
	var places: Array = etat["places"]
	var i := places.find(id)
	if i < 0:
		return
	places[i] = 0
	bilans.erase(id)
	if musiciens() == 0:                                     # la scène est rendue à l'orchestre
		etat = _au_repos(en_mesure(reseau.heure() + 6.0))
	_montrer()


## Un ami arrive au théâtre (on lui dit où l'on en est) ou s'en va (son instrument se libère).
func _bouge(id: int) -> void:
	if not reseau.est_hote() or not reseau.joueurs.has(id):
		return
	if reseau.joueurs[id]["lieu"] != "theatre":
		_poser(id)
	elif id != reseau.moi():
		reseau.montrer_table(id, etat)


func _montrer() -> void:
	_partager(etat, reseau.moi())
	change.emit()


func _partager(e: Dictionary, sauf: int) -> void:
	if not reseau.est_hote():
		return
	for id: int in reseau.joueurs:
		if id != sauf and id != reseau.moi() and reseau.joueurs[id]["lieu"] == "theatre":
			reseau.montrer_table(id, e)


func _dire_non(id: int, pourquoi: String) -> void:
	if id == reseau.moi():
		refus.emit(pourquoi)
	elif reseau.est_hote():
		reseau.dire_non(id, pourquoi, 0)


func _process(delta: float) -> void:
	if fait_foi() != _fait_foi or (_fait_foi and reseau.moi() != _moi):
		_changer_de_maitre()
	reseau.en_musique = etat["mode"] != PROGRAMME
	_attente -= delta
	if _attente <= 0.0 and not _a_envoyer.is_empty():
		_attente = ENVOI
		demander("notes", _a_envoyer)
		_a_envoyer = []
	if _fait_foi and etat["mode"] == MORCEAU and reseau.heure() > float(etat["depart"]) + (Morceaux.longueur(etat["morceau"]) + 5.0) * Ambiance.TEMPS:
		_improviser()


## On rejoint un salon, on le quitte, ou l'hôte s'en va : la scène se vide, chacun reprendra son instrument.
func _changer_de_maitre() -> void:
	_fait_foi = fait_foi()
	_moi = reseau.moi()
	etat = _au_repos(en_mesure(reseau.heure() + 6.0) if reseau.en_salon() else 0.0)
	bilans.clear()
	_a_envoyer = []
	change.emit()


# --- Ce qui arrive de l'hôte, vérifié ----------------------------------------------------------------------------------------------------

func _ranger(e: Dictionary) -> void:
	if fait_foi():
		return
	match e.get("jeu"):
		"concert":
			if verifier(e):
				_fait_foi = false
				if e["mode"] == MORCEAU and (etat["mode"] != MORCEAU or e["depart"] != etat["depart"]):
					bilans.clear()
				etat = e
				change.emit()
		"notes":
			if e.get("de") is int and e["de"] != reseau.moi() and e.get("i") is int and e["i"] >= 0 and e["i"] < 8 and e.get("v") is Array and _bonnes_notes(e["v"]):
				notes.emit(e["de"], e["i"], e["v"])
		"bilan":
			if e.get("de") is int and e.get("v") is Array and _bon_bilan(e["v"]):
				_retenir(e["de"], e["v"])


func _retenir(de: int, v: Array) -> void:
	bilans[de] = {"points": v[0], "serie": v[1], "juste": v[2], "tient": v[3] == 1}
	bilan.emit(de, bilans[de])


static func verifier(e: Dictionary) -> bool:
	if not e.get("places") is Array or e["places"].size() != Instruments.TOUS.size() or not e.get("mode") is int or not e.get("morceau") is int:
		return false
	if not (e["places"] as Array).all(func(id: Variant) -> bool: return id is int and id >= 0):
		return false
	if not e.get("depart") is float or not is_finite(e["depart"]) or not e.get("accomp") is bool or e["mode"] < PROGRAMME or e["mode"] > MORCEAU:
		return false
	return e["mode"] != MORCEAU or (e["morceau"] >= 0 and e["morceau"] < Morceaux.LISTE.size())


static func _bonnes_notes(v: Array) -> bool:
	if v.is_empty() or v.size() % 3 != 0 or v.size() > 96:
		return false
	for k in range(0, v.size(), 3):
		if not v[k] is float or not is_finite(v[k]) or not v[k + 1] is int or v[k + 1] < 0 or v[k + 1] > 108 or not v[k + 2] is float or not is_finite(v[k + 2]):
			return false
	return true


static func _bon_bilan(v: Array) -> bool:
	return v.size() == 4 and v.all(func(n: Variant) -> bool: return n is int and n >= 0 and n < 10000000) and v[2] <= 100
