class_name Rivage
extends Node
## Qui pêche au bord du lac, où, et où il en est ; et le concours du salon, la plus belle prise de chacun. Seul, ou chez l'hôte
## d'un salon, il décide ; chez un invité, il transmet et range ce que l'hôte annonce (comme Marmite à Vipéria).
## Chacun mène sa propre partie (Lutte) : les autres n'en voient que les étapes.

signal bouge(id: int)                      # quelqu'un arrive, change d'étape ou s'en va
signal coup(id: int, resultat: int)        # quelqu'un tire sur sa ligne
signal prise(id: int, espece: int, taille: float)
signal concours_change
signal recommence                          # on vient de rejoindre un salon, ou de le quitter : chacun redit où il en est

const LIEU := "lac"
const INSCRITS := 8
const CLES: Array[String] = ["coin", "place", "etape", "espece", "taille", "canne"]

var reseau: Reseau
var gens := {}                             # numéro -> {coin, place, etape, espece, taille, canne, quand}
var concours: Array = []                   # [nom, espèce, taille], du meilleur score au moins bon

var _fait_foi := true
var _moi := 1


func _ready() -> void:
	reseau.demande.connect(_traiter)
	reseau.table.connect(_ranger)
	reseau.parti.connect(func(id: int, _nom: String) -> void: _oublier(id))
	reseau.presente.connect(_deplace)
	reseau.arrive.connect(_deplace)


func fait_foi() -> bool:
	return not reseau.en_salon() or reseau.est_hote()


# --- Ce que fait le joueur ---------------------------------------------------------------------------------------------------------

func dire(coin: int, place: int, etape: int, espece: int, taille: float, canne: int) -> void:
	_demander("etape", [coin, place, etape, espece, taille, canne])


func dire_coup(resultat: int) -> void:
	_demander("coup", [resultat])


func partir() -> void:
	_demander("partir", [])


func _demander(quoi: String, valeurs: Array) -> void:
	if fait_foi():
		_traiter(reseau.moi(), "peche", quoi, valeurs)
	else:
		reseau.jouer("peche", quoi, valeurs)


# --- Chez celui qui décide ---------------------------------------------------------------------------------------------------------

func _fiche(id: int) -> Dictionary:
	return reseau.joueurs.get(id, {}) if reseau.en_salon() else reseau.fiche


func _traiter(de: int, jeu: String, quoi: String, valeurs: Array) -> void:
	if jeu != "peche" or not fait_foi():
		return
	if quoi == "partir":
		if gens.has(de):
			_oublier(de)
			_partager({"jeu": "peche", "qui": de, "v": [], "quand": 0.0}, de)
		return
	if _fiche(de).get("lieu", "") != LIEU:
		return
	match quoi:
		"etape":
			if not _bonnes_valeurs(valeurs):
				return
			var avant: Dictionary = gens.get(de, {})
			var pris: bool = valeurs[2] == Lutte.Etape.PRISE
			if pris and (avant.get("etape", -1) != Lutte.Etape.COMBAT or avant.get("espece", -1) != valeurs[3]):
				return                                          # on ne sort que le poisson qu'on avait au bout de sa ligne
			var quand := reseau.heure()
			_noter(de, valeurs, quand)
			_partager({"jeu": "peche", "qui": de, "v": valeurs, "quand": quand}, de)
			if pris and reseau.en_salon():
				_concourir(String(_fiche(de).get("pseudo", "")), valeurs[3], valeurs[4])
		"coup":
			if gens.has(de) and valeurs.size() == 1 and _entier(valeurs[0], 0, 3):
				coup.emit(de, valeurs[0])
				_partager({"jeu": "coup", "qui": de, "r": valeurs[0]}, de)


func _noter(id: int, v: Array, quand: float) -> void:
	var g := {"quand": quand}
	for i in CLES.size():
		g[CLES[i]] = v[i]
	gens[id] = g
	bouge.emit(id)
	if v[2] == Lutte.Etape.PRISE:
		prise.emit(id, v[3], v[4])


func _oublier(id: int) -> void:
	if gens.erase(id):
		bouge.emit(id)


## La plus belle prise de chacun, classée par score.
func _concourir(nom: String, espece: int, taille: float) -> void:
	if nom == "" or espece >= Poissons.VRAIS:
		return
	var s := Poissons.score(espece, taille)
	for l: Array in concours:
		if l[0] == nom:
			if Poissons.score(l[1], l[2]) >= s:
				return
			concours.erase(l)
			break
	concours.append([nom, espece, taille])
	concours.sort_custom(func(a: Array, b: Array) -> bool: return Poissons.score(a[1], a[2]) > Poissons.score(b[1], b[2]))
	concours.resize(mini(concours.size(), INSCRITS))
	_partager({"jeu": "concours", "liste": concours}, 0)
	concours_change.emit()


## Quelqu'un arrive au lac, ou le quitte.
func _deplace(id: int) -> void:
	if not fait_foi() or not reseau.joueurs.has(id):
		return
	if reseau.joueurs[id]["lieu"] != LIEU:
		if gens.has(id):
			_oublier(id)
			_partager({"jeu": "peche", "qui": id, "v": [], "quand": 0.0}, id)
	elif id != reseau.moi() and reseau.est_hote():
		for autre: int in gens:
			if autre != id:
				var g: Dictionary = gens[autre]
				reseau.montrer_table(id, {"jeu": "peche", "qui": autre, "v": CLES.map(func(c: String) -> Variant: return g[c]), "quand": g["quand"]})
		if not concours.is_empty():
			reseau.montrer_table(id, {"jeu": "concours", "liste": concours})


## À ceux qui sont au bord du lac, sauf celui dont on parle.
func _partager(e: Dictionary, sauf: int) -> void:
	if not reseau.est_hote():
		return
	for id: int in reseau.joueurs:
		if id != reseau.moi() and id != sauf and reseau.joueurs[id]["lieu"] == LIEU:
			reseau.montrer_table(id, e)


func _process(_delta: float) -> void:
	_changer_de_maitre()


## On rejoint un salon, ou on le quitte : tout s'efface. À faire avant d'écouter ce que le nouvel hôte raconte.
func _changer_de_maitre() -> void:
	if fait_foi() != _fait_foi or reseau.moi() != _moi:
		_fait_foi = fait_foi()
		_moi = reseau.moi()
		var tous := gens.keys()
		gens.clear()
		concours.clear()
		for id: int in tous:
			bouge.emit(id)
		concours_change.emit()
		recommence.emit()


# --- Ce qui arrive de l'hôte, vérifié ------------------------------------------------------------------------------------------------

func _ranger(e: Dictionary) -> void:
	_changer_de_maitre()
	if fait_foi():
		return
	match e.get("jeu"):
		"peche":
			if not e.get("qui") is int or not reseau.joueurs.has(e["qui"]) or e["qui"] == reseau.moi() or not e.get("v") is Array or not e.get("quand") is float or not is_finite(e["quand"]):
				return
			if (e["v"] as Array).is_empty():
				_oublier(e["qui"])
			elif _bonnes_valeurs(e["v"]):
				_noter(e["qui"], e["v"], e["quand"])
		"coup":
			if e.get("qui") is int and gens.has(e["qui"]) and _entier(e.get("r"), 0, 3):
				coup.emit(e["qui"], e["r"])
		"concours":
			if not e.get("liste") is Array or e["liste"].size() > INSCRITS:
				return
			var bons: Array = []
			for l: Variant in e["liste"]:
				if l is Array and l.size() == 3 and l[0] is String and _entier(l[1], 0, Poissons.VRAIS - 1) and l[2] is float and Poissons.bonne_taille(l[1], l[2]):
					bons.append([Reseau.propre(l[0], Reseau.LONGUEUR_NOM, "?"), l[1], l[2]])
			concours = bons
			concours_change.emit()


static func _entier(v: Variant, de: int, a: int) -> bool:
	return v is int and v >= de and v <= a


## coin, place, étape, espèce (-1 : on ne sait pas encore), taille (0 : non plus), canne
static func _bonnes_valeurs(v: Array) -> bool:
	if v.size() != CLES.size() or not _entier(v[0], 0, PlanLac.PECHE.size() - 1) or not _entier(v[1], 0, PlanLac.PECHE_PLACES.size() - 1) or not _entier(v[2], 0, Lutte.Etape.size() - 1):
		return false
	if not _entier(v[3], -1, Poissons.TOUS.size() - 1) or not v[4] is float or not is_finite(v[4]) or not _entier(v[5], 0, Cannes.CANNES.size() - 1):
		return false
	return Poissons.bonne_taille(v[3], v[4]) if v[3] >= 0 else v[2] in [Lutte.Etape.REPOS, Lutte.Etape.LANCER, Lutte.Etape.ATTENTE]
