class_name SalleDeJeux
extends Node
## Qui joue à quoi à l'Arcade LIFE, les scores du salon, ce que contiennent les pinces et la partie de hockey. Seul, ou chez l'hôte
## d'un salon, elle décide ; chez un invité, elle transmet et range ce que l'hôte annonce (comme Rivage au lac).
##
## Chacun mène sa propre partie : les autres n'en voient que les gestes. Seul le hockey se joue à deux en même temps : le palet
## appartient à celui dans le camp de qui il glisse (voir TableDeHockey), et l'hôte compte les buts.

signal bouge(id: int)                      # quelqu'un s'installe, marque ou s'en va
signal lance(id: int, visee: float, force: float, graine: int)
signal descend(id: int, x: float, z: float, lequel: int, prise: bool)      # une pince plonge
signal pinces_changent(borne: int)
signal tableau_change
signal hockey_change
signal palet(v: PackedFloat32Array)        # maillets et palet, vingt fois par seconde
signal recommence                          # on vient de rejoindre un salon, ou de le quitter : chacun redit où il en est

const LIEU := "arcade"
const INSCRITS := 5
const SCORE_MAX := 10000000
const LOTS_PINCE := 14                     # dans chaque pince
const BUTS := 5
const TAILLE_PALET := 11                   # camp, son maillet, l'autre (un habitant), à lui le palet ?, palet, vitesse, engagement

var reseau: Reseau
var gens := {}                             # numéro -> {borne, place, score}
var tableau := {}                          # jeu -> [[nom, score]…] : les meilleurs du salon
var pinces := {}                           # borne -> {graine, pris}
## `joueurs` : les deux camps (0 : personne) ; `habitant` : le camp libre est tenu par un habitant ; `engage` : qui reçoit le palet ;
## `n` : augmente à chaque engagement.
var hockey := {"joueurs": [0, 0], "habitant": false, "buts": [0, 0], "engage": 0, "n": 0}

var _fait_foi := true
var _moi := 1
var _alea := RandomNumberGenerator.new()


func _ready() -> void:
	_alea.randomize()
	_remplir_les_pinces()
	reseau.demande.connect(_traiter)
	reseau.table.connect(_ranger)
	reseau.volee.connect(_volee)
	reseau.parti.connect(func(id: int, _nom: String) -> void: _oublier(id))
	reseau.presente.connect(_deplace)
	reseau.arrive.connect(_deplace)


func fait_foi() -> bool:
	return not reseau.en_salon() or reseau.est_hote()


func moi() -> int:
	return reseau.moi()


## Celui qui tient cette place, ou 0.
func occupant(borne: int, place: int) -> int:
	for id: int in gens:
		if gens[id]["borne"] == borne and gens[id]["place"] == place:
			return id
	return 0


# --- Ce que fait le joueur ---------------------------------------------------------------------------------------------------------

func dire(borne: int, place: int, score: int) -> void:
	_demander("etape", [borne, place, clampi(score, 0, SCORE_MAX)])


func partir() -> void:
	_demander("partir", [])


func dire_lancer(visee: float, force: float, graine: int) -> void:
	_demander("lancer", [visee, force, graine])


func dire_fin(jeu: String, score: int) -> void:
	_demander("fin", [jeu, clampi(score, 0, SCORE_MAX)])


func dire_pince(x: float, z: float, lequel: int, prise: bool) -> void:
	_demander("pince", [x, z, lequel, prise])


## Le lot est sorti de la pince.
func dire_sorti(lequel: int) -> void:
	_demander("sorti", [lequel])


func jouer_avec_un_habitant() -> void:
	_demander("habitant", [])


func dire_but(camp: int) -> void:
	_demander("but", [camp, hockey["n"]])


func rejouer_au_hockey() -> void:
	_demander("encore", [])


## Où sont notre maillet et le palet.
func envoyer_palet(v: PackedFloat32Array) -> void:
	if not reseau.en_salon():
		return
	if reseau.est_hote():
		_distribuer(v, moi())
	else:
		reseau.envoyer_volee(1, v)


func _demander(quoi: String, valeurs: Array) -> void:
	if fait_foi():
		_traiter(moi(), "arcade", quoi, valeurs)
	else:
		reseau.jouer("arcade", quoi, valeurs)


# --- Chez celui qui décide ---------------------------------------------------------------------------------------------------------

func _fiche(id: int) -> Dictionary:
	return reseau.joueurs.get(id, {}) if reseau.en_salon() else reseau.fiche


func _traiter(de: int, jeu: String, quoi: String, valeurs: Array) -> void:
	if jeu != "arcade" or not fait_foi():
		return
	if quoi == "partir":
		_oublier(de)
		return
	if _fiche(de).get("lieu", "") != LIEU:
		return
	if quoi == "etape":
		if _bonne_etape(valeurs):
			_installer(de, valeurs)
		return
	if not gens.has(de):
		return
	var borne: int = gens[de]["borne"]
	match quoi:
		"lancer":
			if _bon_lancer(valeurs):
				if de != moi():
					lance.emit(de, valeurs[0], valeurs[1], valeurs[2])
				_partager({"jeu": "lancer", "qui": de, "v": valeurs}, de)
		"fin":
			if valeurs.size() == 2 and valeurs[0] is String and JeuxArcade.JEUX.has(valeurs[0]) and _entier(valeurs[1], 1, SCORE_MAX) and valeurs[0] == PlanArcade.BORNES[borne][0] and reseau.en_salon():
				_inscrire(String(_fiche(de).get("pseudo", "")), valeurs[0], valeurs[1])
		"pince":
			if pinces.has(borne) and _bonne_pince(valeurs):
				if de != moi():
					descend.emit(de, valeurs[0], valeurs[1], valeurs[2], valeurs[3])
				_partager({"jeu": "pince", "qui": de, "v": valeurs}, de)
		"sorti":
			if pinces.has(borne) and valeurs.size() == 1 and _entier(valeurs[0], 0, LOTS_PINCE - 1) and not valeurs[0] in pinces[borne]["pris"]:
				(pinces[borne]["pris"] as Array).append(valeurs[0])
				if (pinces[borne]["pris"] as Array).size() > LOTS_PINCE - 5:         # presque vide : on la remplit
					pinces[borne] = {"graine": _alea.randi_range(1, 1000000), "pris": []}
				_partager(_contenu(borne), 0)
				pinces_changent.emit(borne)
		"habitant":
			if _camp(de) >= 0 and hockey["joueurs"][1 - _camp(de)] == 0 and not hockey["habitant"]:
				hockey["habitant"] = true
				_engager_le_match()
		"but":
			var c := _camp(de)
			if c >= 0 and valeurs.size() == 2 and _entier(valeurs[0], 0, 1) and valeurs[1] is int and valeurs[1] == hockey["n"] and match_en_cours() and (hockey["habitant"] or valeurs[0] == 1 - c):
				hockey["buts"][valeurs[0]] += 1
				hockey["engage"] = 1 - valeurs[0]
				hockey["n"] += 1
				_dire_hockey()
		"encore":
			if _camp(de) >= 0 and hockey_complet() and not match_en_cours():
				_engager_le_match()


func _installer(de: int, v: Array) -> void:
	var avant: Dictionary = gens.get(de, {})
	var deja := occupant(v[0], v[1])
	if deja != 0 and deja != de:
		if de != moi():
			reseau.dire_non(de, "Quelqu'un vient de prendre cette place.", 0)
		return
	gens[de] = {"borne": v[0], "place": v[1], "score": v[2]}
	_partager({"jeu": "arcade", "qui": de, "v": v}, de)
	bouge.emit(de)
	if avant.is_empty() or avant["borne"] != v[0] or avant["place"] != v[1]:
		_revoir_le_hockey()


func _oublier(id: int) -> void:
	if gens.erase(id):
		if fait_foi():
			_partager({"jeu": "arcade", "qui": id, "v": []}, id)
			_revoir_le_hockey()
		bouge.emit(id)


## Le meilleur score de chacun, à chaque jeu.
func _inscrire(nom: String, jeu: String, score: int) -> void:
	if nom == "":
		return
	var l: Array = tableau.get(jeu, [])
	for x: Array in l:
		if x[0] == nom:
			if x[1] >= score:
				return
			l.erase(x)
			break
	l.append([nom, score])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	l.resize(mini(l.size(), INSCRITS))
	tableau[jeu] = l
	_partager({"jeu": "tableau", "de": jeu, "liste": l}, 0)
	tableau_change.emit()


## Quelqu'un arrive à l'arcade, ou la quitte.
func _deplace(id: int) -> void:
	if not fait_foi() or not reseau.joueurs.has(id):
		return
	if reseau.joueurs[id]["lieu"] != LIEU:
		_oublier(id)
	elif id != moi() and reseau.est_hote():
		for autre: int in gens:
			if autre != id:
				var g: Dictionary = gens[autre]
				reseau.montrer_table(id, {"jeu": "arcade", "qui": autre, "v": [g["borne"], g["place"], g["score"]]})
		for b: int in pinces:
			reseau.montrer_table(id, _contenu(b))
		for j: String in tableau:
			reseau.montrer_table(id, {"jeu": "tableau", "de": j, "liste": tableau[j]})
		reseau.montrer_table(id, _feuille())


## À ceux qui sont à l'arcade, sauf celui dont on parle.
func _partager(e: Dictionary, sauf: int) -> void:
	if not reseau.est_hote():
		return
	for id: int in reseau.joueurs:
		if id != moi() and id != sauf and reseau.joueurs[id]["lieu"] == LIEU:
			reseau.montrer_table(id, e)


# --- Les pinces ----------------------------------------------------------------------------------------------------------------------

func _remplir_les_pinces() -> void:
	for i in PlanArcade.BORNES.size():
		if PlanArcade.BORNES[i][0] == "pince":
			pinces[i] = {"graine": _alea.randi_range(1, 1000000), "pris": []}


func _contenu(b: int) -> Dictionary:
	return {"jeu": "contenu", "borne": b, "graine": pinces[b]["graine"], "pris": pinces[b]["pris"]}


# --- Le hockey -----------------------------------------------------------------------------------------------------------------------

## Le camp de ce joueur (0 ou 1), ou -1.
func _camp(id: int) -> int:
	return (hockey["joueurs"] as Array).find(id) if id != 0 else -1


func mon_camp() -> int:
	return _camp(moi())


func hockey_complet() -> bool:
	return hockey["habitant"] or (hockey["joueurs"][0] != 0 and hockey["joueurs"][1] != 0)


func match_en_cours() -> bool:
	return hockey_complet() and maxi(hockey["buts"][0], hockey["buts"][1]) < BUTS


## Les deux places sont-elles tenues ? Un second joueur prend la place de l'habitant, et le match repart de zéro.
func _revoir_le_hockey() -> void:
	var b := PlanArcade.ou_est("hockey")
	var j := [occupant(b, 0), occupant(b, 1)]
	if j == hockey["joueurs"]:
		return
	hockey["joueurs"] = j
	hockey["habitant"] = false
	if j[0] != 0 and j[1] != 0:
		_engager_le_match()
	else:
		hockey["buts"] = [0, 0]
		hockey["n"] += 1
		_dire_hockey()


func _engager_le_match() -> void:
	hockey["buts"] = [0, 0]
	hockey["engage"] = _alea.randi_range(0, 1)
	hockey["n"] += 1
	_dire_hockey()


func _feuille() -> Dictionary:
	return {"jeu": "hockey", "joueurs": hockey["joueurs"], "habitant": hockey["habitant"], "buts": hockey["buts"], "engage": hockey["engage"], "n": hockey["n"]}


func _dire_hockey() -> void:
	_partager(_feuille(), 0)
	hockey_change.emit()


func _distribuer(v: PackedFloat32Array, de: int) -> void:
	for id: int in reseau.joueurs:
		if id != moi() and id != de and reseau.joueurs[id]["lieu"] == LIEU:
			reseau.envoyer_volee(id, v)


## Maillets et palet, tels qu'un joueur les voit.
func _volee(de: int, v: PackedFloat32Array) -> void:
	if v.size() != TAILLE_PALET:
		return
	for x in v:
		if not is_finite(x) or absf(x) > 1000000.0:
			return
	if fait_foi():
		if _camp(de) < 0 or int(v[0]) != _camp(de):
			return
		_distribuer(v, de)
	palet.emit(v)


# --- Ce qui arrive de l'hôte, vérifié ------------------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	_changer_de_maitre()


## On rejoint un salon, ou on le quitte : tout s'efface. À faire avant d'écouter ce que le nouvel hôte raconte.
func _changer_de_maitre() -> void:
	if fait_foi() == _fait_foi and moi() == _moi:
		return
	_fait_foi = fait_foi()
	_moi = moi()
	var tous := gens.keys()
	gens.clear()
	tableau.clear()
	hockey = {"joueurs": [0, 0], "habitant": false, "buts": [0, 0], "engage": 0, "n": 0}
	for id: int in tous:
		bouge.emit(id)
	hockey_change.emit()
	tableau_change.emit()
	recommence.emit()


func _ranger(e: Dictionary) -> void:
	_changer_de_maitre()
	if fait_foi():
		return
	var qui: Variant = e.get("qui")
	var v: Variant = e.get("v")
	var connu: bool = qui is int and reseau.joueurs.has(qui) and qui != moi() and v is Array
	match e.get("jeu"):
		"arcade":
			if not connu:
				return
			if (v as Array).is_empty():
				_oublier(qui)
			elif _bonne_etape(v):
				gens[qui] = {"borne": v[0], "place": v[1], "score": v[2]}
				bouge.emit(qui)
		"lancer":
			if connu and gens.has(qui) and _bon_lancer(v):
				lance.emit(qui, v[0], v[1], v[2])
		"pince":
			if connu and gens.has(qui) and _bonne_pince(v):
				descend.emit(qui, v[0], v[1], v[2], v[3])
		"contenu":
			var b: Variant = e.get("borne")
			var pris: Variant = e.get("pris")
			if b is int and pinces.has(b) and _entier(e.get("graine"), 1, 1000000) and pris is Array and (pris as Array).size() <= LOTS_PINCE and (pris as Array).all(func(x: Variant) -> bool: return _entier(x, 0, LOTS_PINCE - 1)):
				pinces[b] = {"graine": e["graine"], "pris": pris}
				pinces_changent.emit(b)
		"tableau":
			var j: Variant = e.get("de")
			var l: Variant = e.get("liste")
			if not j is String or not JeuxArcade.JEUX.has(j) or not l is Array or (l as Array).size() > INSCRITS:
				return
			var bons: Array = []
			for x: Variant in l:
				if x is Array and x.size() == 2 and x[0] is String and _entier(x[1], 1, SCORE_MAX):
					bons.append([Reseau.propre(x[0], Reseau.LONGUEUR_NOM, "?"), x[1]])
			tableau[j] = bons
			tableau_change.emit()
		"hockey":
			var j: Variant = e.get("joueurs")
			var b: Variant = e.get("buts")
			if _paire(j, 0, 0x7fffffff) and _paire(b, 0, BUTS) and e.get("habitant") is bool and _entier(e.get("engage"), 0, 1) and _entier(e.get("n"), 0, 0x7fffffff):
				hockey = {"joueurs": j, "habitant": e["habitant"], "buts": b, "engage": e["engage"], "n": e["n"]}
				hockey_change.emit()


static func _entier(v: Variant, de: int, a: int) -> bool:
	return v is int and v >= de and v <= a


static func _paire(v: Variant, de: int, a: int) -> bool:
	return v is Array and (v as Array).size() == 2 and _entier(v[0], de, a) and _entier(v[1], de, a)


static func _reel(v: Variant, borne_: float) -> bool:
	return v is float and is_finite(v) and absf(v) <= borne_


static func _bonne_etape(v: Array) -> bool:
	return v.size() == 3 and _entier(v[0], 0, PlanArcade.BORNES.size() - 1) and _entier(v[1], 0, (JeuxArcade.JEUX[PlanArcade.BORNES[v[0]][0]]["places"] as Array).size() - 1) and _entier(v[2], 0, SCORE_MAX)


static func _bon_lancer(v: Array) -> bool:
	return v.size() == 3 and _reel(v[0], 2.0) and _reel(v[1], 2.0) and _entier(v[2], 0, 0x7fffffff)


static func _bonne_pince(v: Array) -> bool:
	return v.size() == 4 and _reel(v[0], 1.0) and _reel(v[1], 1.0) and _entier(v[2], -1, LOTS_PINCE - 1) and v[3] is bool
