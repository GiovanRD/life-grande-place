class_name Croupier
extends Node
## Fait tourner les tables du casino. Seul, ou chez l'hôte d'un salon, il tient les parties, tire et paie ; chez un invité,
## il transmet ses demandes et range ce que l'hôte annonce. Partout, `etats` donne l'état de chaque table, tel que le
## joueur a le droit de le voir.

signal change(jeu: String)                                 # l'état d'une table a changé
signal compte(pieces: int, motif: String, jeu: String)     # le joueur reçoit (+) ou donne (-) des pièces
signal refus(pourquoi: String)

const JEUX: Array[String] = ["blackjack", "roulette", "baccara", "des", "poker", "roue"]
const DEMANDES: Array[String] = ["asseoir", "lever", "miser", "effacer", "pret", "tirer", "rester", "doubler", "partager", "coucher", "suivre", "relancer", "tapis", "cave", "robots"]

var reseau: Reseau
var etats := {}                        # jeu -> dernier état connu
var en_vol := 0                        # pièces promises à l'hôte, dont on attend la réponse

var _parties := {}                     # chez celui qui fait foi : jeu -> Partie
var _a_montrer := {}
var _fait_foi := true
var _moi := 1


func _ready() -> void:
	reseau.demande.connect(_traiter)
	reseau.table.connect(_ranger)
	reseau.compte.connect(func(jeu: String, pieces: int, motif: String) -> void: _recevoir(pieces, motif, jeu))
	reseau.non.connect(_refuse)
	reseau.parti.connect(func(id: int, _nom: String) -> void: _lever_partout(id))
	reseau.presente.connect(_bouge)
	reseau.arrive.connect(_bouge)


func fait_foi() -> bool:
	return not reseau.en_salon() or reseau.est_hote()


# --- Ce que Jeu et l'écran demandent -----------------------------------------------------------------------------------------------

func demander(jeu: String, quoi: String, valeurs: Array = []) -> void:
	en_vol += _montant(quoi, valeurs)
	if fait_foi():
		_traiter(reseau.moi(), jeu, quoi, valeurs)
	else:
		reseau.jouer(jeu, quoi, valeurs)


## La table où nous sommes assis, ou "".
func ma_table() -> String:
	for jeu: String in etats:
		if ma_place(jeu) >= 0:
			return jeu
	return ""


func ma_place(jeu: String) -> int:
	var e: Dictionary = etats.get(jeu, {})
	var l: Array = e.get("places", [])
	for i in l.size():
		if not (l[i] as Dictionary).is_empty() and l[i]["id"] == reseau.moi() and not l[i]["part"]:
			return i
	return -1


## Ce que nous récupérerions si tout s'arrêtait maintenant (compté dans le profil gardé).
func du() -> int:
	var t := 0
	for e: Dictionary in etats.values():
		for p: Dictionary in e["places"]:
			if not p.is_empty() and p["id"] == _moi:
				t += int(p["du"])
	return t


static func _montant(quoi: String, v: Array) -> int:
	if quoi in ["miser", "asseoir"] and v.size() == 2:
		return v[1]
	return v[0] if quoi == "cave" and v.size() == 1 else 0


# --- Chez celui qui fait foi ----------------------------------------------------------------------------------------------------------

func _partie(jeu: String) -> Partie:
	if not _parties.has(jeu):
		var p: Partie
		match jeu:
			"blackjack": p = PartieBlackjack.new()
			"poker": p = PartiePoker.new()
			_: p = PartieTirage.new()
		p.preparer(jeu, (PlanCasino.table(jeu)["places"] as Array).size(), reseau.heure)
		p.change.connect(func() -> void: _a_montrer[jeu] = true)
		p.compte.connect(func(id: int, pieces: int, motif: String) -> void: _donner(id, pieces, motif, jeu))
		_parties[jeu] = p
	return _parties[jeu]


func _fiche(id: int) -> Dictionary:
	return reseau.joueurs.get(id, {}) if reseau.en_salon() else reseau.fiche


func _traiter(de: int, jeu: String, quoi: String, valeurs: Array) -> void:
	if not fait_foi() or jeu not in JEUX or quoi not in DEMANDES or valeurs.size() > 2:
		return
	for v: Variant in valeurs:
		if not v is int or v < -1 or v > 1000000:
			return
	var f := _fiche(de)
	if f.get("lieu", "") != "casino":
		_repondre_non(de, "Venez d'abord au casino.", _montant(quoi, valeurs))
		return
	var non := ""
	match quoi:
		"asseoir":
			for autre: String in _parties:
				if autre != jeu:
					(_parties[autre] as Partie).lever(de)
			non = _partie(jeu).asseoir(de, f["pseudo"], f["perso"], valeurs[0], valeurs[1]) if valeurs.size() == 2 else "Cette place n'existe pas."
		"lever":
			_partie(jeu).lever(de)
		_:
			non = _partie(jeu).agir(de, quoi, valeurs)
	if non != "":
		_repondre_non(de, non, _montant(quoi, valeurs))


func _donner(id: int, pieces: int, motif: String, jeu: String) -> void:
	if id == reseau.moi():
		_recevoir(pieces, motif, jeu)
	elif id > 0 and reseau.est_hote():
		reseau.donner_compte(id, jeu, pieces, motif)


func _repondre_non(id: int, pourquoi: String, montant: int) -> void:
	if id == reseau.moi():
		_refuse(pourquoi, montant)
	elif reseau.est_hote():
		reseau.dire_non(id, pourquoi, montant)


func _lever_partout(id: int) -> void:
	for p: Partie in _parties.values():
		p.lever(id)


## Un ami arrive au casino (on lui montre les tables) ou s'en va (on libère sa place).
func _bouge(id: int) -> void:
	if not reseau.est_hote() or not reseau.joueurs.has(id):
		return
	if reseau.joueurs[id]["lieu"] != "casino":
		_lever_partout(id)
	elif id != reseau.moi():
		for p: Partie in _parties.values():
			reseau.montrer_table(id, p.etat(id))


func _montrer(jeu: String) -> void:
	var p: Partie = _parties[jeu]
	if reseau.est_hote():
		for id: int in reseau.joueurs:
			if id != reseau.moi() and reseau.joueurs[id]["lieu"] == "casino":
				reseau.montrer_table(id, p.etat(id))
	etats[jeu] = p.etat(reseau.moi())
	change.emit(jeu)


func _process(_delta: float) -> void:
	if fait_foi() != _fait_foi or (_fait_foi and reseau.moi() != _moi):
		_changer_de_maitre()
	if not _fait_foi:
		return
	for p: Partie in _parties.values():
		if not p.vide():
			p.avancer()
	for jeu: String in _a_montrer.keys():
		_a_montrer.erase(jeu)
		_montrer(jeu)


## On rejoint un salon, on le quitte, ou l'hôte s'en va : les parties s'arrêtent et chacun reprend ce qui lui revient.
func _changer_de_maitre() -> void:
	var rendu := du()
	var jeux := etats.keys()
	_parties.clear()
	_a_montrer.clear()
	etats.clear()
	en_vol = 0
	_fait_foi = fait_foi()
	_moi = reseau.moi()
	if rendu > 0:
		compte.emit(rendu, "rendu", "")
	for jeu: String in jeux:
		change.emit(jeu)


# --- Chez chacun -------------------------------------------------------------------------------------------------------------------------

func _recevoir(pieces: int, motif: String, jeu: String) -> void:
	if pieces < 0:
		en_vol = maxi(en_vol + pieces, 0)
	compte.emit(pieces, motif, jeu)


func _refuse(pourquoi: String, montant: int) -> void:
	en_vol = maxi(en_vol - montant, 0)
	refus.emit(pourquoi)


func _ranger(e: Dictionary) -> void:
	if not fait_foi() and verifier(e):
		_moi = reseau.moi()
		_fait_foi = false
		etats[e["jeu"]] = e
		change.emit(e["jeu"])


# --- Vérifier ce qui arrive du réseau -------------------------------------------------------------------------------------------------------

static func _entier(v: Variant, mini_: int, maxi_: int) -> bool:
	return v is int and v >= mini_ and v <= maxi_


static func _cartes(v: Variant, combien: int) -> bool:
	return v is Array and v.size() <= combien and v.all(func(c: Variant) -> bool: return _entier(c, -1, 51))


static func verifier(e: Dictionary) -> bool:
	var jeu: Variant = e.get("jeu")
	if not jeu is String or jeu not in JEUX or not _entier(e.get("phase"), 0, 5) or not _entier(e.get("manche"), 0, 1 << 40):
		return false
	if not e.get("fin") is float or not is_finite(e["fin"]) or not e.get("places") is Array:
		return false
	var l: Array = e["places"]
	if l.size() != (PlanCasino.table(jeu)["places"] as Array).size():
		return false
	for p: Variant in l:
		if not p is Dictionary or not (p.is_empty() or _bonne_place(p, jeu)):
			return false
	match jeu:
		"blackjack":
			return _cartes(e.get("croupier"), 12) and _entier(e.get("tour"), -1, l.size() - 1) and _entier(e.get("main"), 0, 3)
		"poker":
			for c: String in ["tour", "donneur"]:
				if not _entier(e.get(c), -1, l.size() - 1):
					return false
			for c: String in ["pot", "suivre", "relance"]:
				if not _entier(e.get(c), 0, 10000000):
					return false
			return _cartes(e.get("tableau"), 5) and e.get("robots") is bool and e.get("montre") is bool
	return _bon_tirage(jeu, e.get("tirage")) and e.get("passe") is Array and e["passe"].size() <= 12 and e["passe"].all(func(n: Variant) -> bool: return _entier(n, 0, 36))


static func _bon_tirage(jeu: String, t: Variant) -> bool:
	if not t is Array:
		return false
	if t.is_empty():
		return true
	match jeu:
		"roulette": return t.size() == 1 and _entier(t[0], 0, 36)
		"roue": return t.size() == 1 and _entier(t[0], 0, Regles.SECTEURS.size() - 1)
		"des": return t.size() == 3 and t.all(func(n: Variant) -> bool: return _entier(n, 1, 6))
	return t.size() >= 5 and t.size() <= 7 and _entier(t[0], 2, 3) and t.size() - 1 - int(t[0]) in [2, 3] and t.slice(1).all(func(c: Variant) -> bool: return _entier(c, 0, 51))


static func _bonne_place(p: Dictionary, jeu: String) -> bool:
	if not p.get("id") is int or not p.get("nom") is String or not p.get("perso") is String or not p.get("part") is bool or not p.get("pret") is bool:
		return false
	if (p["nom"] as String).length() > Reseau.LONGUEUR_NOM or not _entier(p.get("gain"), 0, 10000000) or not _entier(p.get("du"), 0, 10000000) or not p.get("mises") is Dictionary:
		return false
	var cases := maxi(Regles.cases(jeu), 1)
	for c: Variant in p["mises"]:
		if not _entier(c, 0, cases - 1) or not _entier(p["mises"][c], 0, 1000000):
			return false
	if jeu == "blackjack":
		var mains: Variant = p.get("mains")
		if not mains is Array or mains.size() > 3:
			return false
		for m: Variant in mains:
			if not m is Dictionary or not _cartes(m.get("c"), 12) or not _entier(m.get("m"), 0, 1000000) or not _entier(m.get("e"), 0, 3) or not m.get("p") is bool:
				return false
			if m.has("r") and not (m["r"] is float and is_finite(m["r"])):
				return false
	elif jeu == "poker":
		for c: String in ["pile", "mise", "total"]:
			if not _entier(p.get(c), 0, 10000000):
				return false
		for c: String in ["geste", "main"]:
			if not p.get(c) is String or (p[c] as String).length() > 20:
				return false
		return _entier(p.get("etat"), 0, 3) and p.get("robot") is bool and _cartes(p.get("c"), 2)
	return true
