class_name Marmite
extends Node
## Le chaudron de Vipéria, partagé par tout le salon : ce qu'il contient, quand il déborde, et qui est ensorcelé.
## Seul, ou chez l'hôte d'un salon, il décide ; chez un invité, il transmet ses demandes et range ce que l'hôte annonce
## (comme Concert au théâtre). Il vit dans Jeu : un sort continue quand on change de lieu.

signal change                                              # le contenu du chaudron
signal verse(ingredient: int, par: int)
signal melange(m: Dictionary)                              # il déborde : dans, recette, effet, qui
signal sort(id: int, effet: int, duree: float)             # quelqu'un est ensorcelé ; durée 0 : il ne l'est plus
signal refus(pourquoi: String)

const BOUT := 2.8                          # secondes entre le dernier ingrédient et le « pouf »
const PORTEE := 4.0                        # jusqu'où la fumée atteint les gens
const DEMANDES := {"verser": "viperia", "vider": "viperia", "guerir": "psykoria"}      # quoi -> où il faut être
const LIEU := "viperia"

var reseau: Reseau
var ma_place := func() -> Vector3: return Vector3.INF
var etat := _vide()
var sorts := {}                            # numéro -> [effet, heure de fin]

var _fait_foi := true
var _moi := 1


static func _vide() -> Dictionary:
	return {"jeu": "marmite", "dans": [], "par": [], "bout": 0.0}


func _ready() -> void:
	reseau.demande.connect(_traiter)
	reseau.table.connect(_ranger)
	reseau.parti.connect(func(id: int, _nom: String) -> void: sorts.erase(id))
	reseau.presente.connect(_bouge)
	reseau.arrive.connect(_bouge)


func fait_foi() -> bool:
	return not reseau.en_salon() or reseau.est_hote()


func demander(quoi: String, valeurs: Array = []) -> void:
	if fait_foi():
		_traiter(reseau.moi(), "marmite", quoi, valeurs)
	else:
		reseau.jouer("marmite", quoi, valeurs)


func bout() -> bool:
	return float(etat["bout"]) > 0.0


## Le sort que porte quelqu'un : [effet, secondes qui restent], ou [].
func sort_de(id: int) -> Array:
	if not sorts.has(id):
		return []
	var reste: float = sorts[id][1] - reseau.heure()
	return [sorts[id][0], reste] if reste > 0.5 else []


# --- Chez celui qui décide ---------------------------------------------------------------------------------------------------------

func _fiche(id: int) -> Dictionary:
	return reseau.joueurs.get(id, {}) if reseau.en_salon() else reseau.fiche


func _traiter(de: int, jeu: String, quoi: String, valeurs: Array) -> void:
	if jeu != "marmite" or not fait_foi() or quoi not in DEMANDES or _fiche(de).get("lieu", "") != DEMANDES[quoi]:
		return
	var dans: Array = etat["dans"]
	match quoi:
		"verser":
			if valeurs.size() != 1 or not valeurs[0] is int or valeurs[0] < 0 or valeurs[0] >= Recettes.INGREDIENTS.size():
				return
			if bout() or dans.size() >= Recettes.COMBIEN:
				_dire_non(de, "Attendez, ça bout !")
				return
			dans.append(valeurs[0])
			(etat["par"] as Array).append(de)
			if dans.size() == Recettes.COMBIEN:
				etat["bout"] = reseau.heure() + BOUT
			verse.emit(valeurs[0], de)
			_montrer()
		"vider":
			if not bout() and not dans.is_empty():
				etat = _vide()
				_montrer()
		"guerir":                                              # le bouillon d'Ajjumma
			if not sort_de(de).is_empty():
				var fini := [de, sorts[de][0], reseau.heure()]
				_ensorceler(de, fini[1], fini[2])
				_partager({"jeu": "sorts", "liste": [fini]}, "")


## « Pouf ! » : ceux qui sont autour reçoivent l'effet.
func _deborder() -> void:
	var dans: Array = etat["dans"]
	var r := Recettes.melanger(dans)
	var qui: Array = []
	for id: int in (reseau.joueurs.keys() if reseau.en_salon() else [reseau.moi()]):
		if _fiche(id).get("lieu", "") != LIEU:
			continue
		var p: Vector3 = ma_place.call() if id == reseau.moi() else reseau.place_de(id)
		if p.is_finite() and Vector2(p.x, p.z).length() < PORTEE:
			qui.append(id)
	var m := {"jeu": "melange", "dans": dans, "recette": r["recette"], "effet": r["effet"], "qui": qui}
	etat = _vide()
	_montrer()
	_partager(m, LIEU)
	melange.emit(m)
	for id: int in qui:
		_ensorceler(id, r["effet"], reseau.heure() + float(r["duree"]))
	_partager(_tous_les_sorts(), "")


func _tous_les_sorts() -> Dictionary:
	var l: Array = []
	for id: int in sorts:
		if float(sorts[id][1]) > reseau.heure():
			l.append([id, sorts[id][0], sorts[id][1]])
	return {"jeu": "sorts", "liste": l}


## `fin` déjà passée : le sort est levé.
func _ensorceler(id: int, effet: int, fin: float) -> void:
	var avant := sort_de(id)
	sorts[id] = [effet, fin]
	var reste := fin - reseau.heure()
	if reste > 0.5:
		sort.emit(id, effet, reste)
	elif not avant.is_empty():
		sort.emit(id, effet, 0.0)


## Quelqu'un arrive dans la forêt : on lui montre le chaudron, et qui est ensorcelé.
func _bouge(id: int) -> void:
	if not reseau.est_hote() or id == reseau.moi() or not reseau.joueurs.has(id):
		return
	if reseau.joueurs[id]["lieu"] == LIEU:
		reseau.montrer_table(id, etat)
	reseau.montrer_table(id, _tous_les_sorts())


func _montrer() -> void:
	_partager(etat, LIEU)
	change.emit()


## À tous ceux du salon, ou seulement à ceux de la forêt.
func _partager(e: Dictionary, lieu: String) -> void:
	if not reseau.est_hote():
		return
	for id: int in reseau.joueurs:
		if id != reseau.moi() and (lieu == "" or reseau.joueurs[id]["lieu"] == lieu):
			reseau.montrer_table(id, e)


func _dire_non(id: int, pourquoi: String) -> void:
	if id == reseau.moi():
		refus.emit(pourquoi)
	elif reseau.est_hote():
		reseau.dire_non(id, pourquoi, 0)


func _process(_delta: float) -> void:
	if fait_foi() != _fait_foi or (_fait_foi and reseau.moi() != _moi):     # on rejoint un salon, ou on le quitte
		_fait_foi = fait_foi()
		_moi = reseau.moi()
		etat = _vide()
		sorts.clear()
		change.emit()
	if _fait_foi and bout() and reseau.heure() >= float(etat["bout"]):
		_deborder()


# --- Ce qui arrive de l'hôte, vérifié ------------------------------------------------------------------------------------------------

func _ranger(e: Dictionary) -> void:
	if fait_foi():
		return
	match e.get("jeu"):
		"marmite":
			if _bon_contenu(e):
				_fait_foi = false
				var avant: Array = etat["dans"]
				etat = e
				if (e["dans"] as Array).size() == avant.size() + 1:
					verse.emit(e["dans"][-1], e["par"][-1])
				change.emit()
		"melange":
			if _bons_ingredients(e.get("dans")) and _entier(e.get("recette"), -1, Recettes.RECETTES.size() - 1) and _entier(e.get("effet"), 0, Recettes.RECETTES.size()) and _des_gens(e.get("qui")):
				melange.emit(e)
		"sorts":
			if e.get("liste") is Array and e["liste"].size() <= Reseau.PLACES:
				for l: Variant in e["liste"]:
					if l is Array and l.size() == 3 and l[0] is int and _entier(l[1], 0, Recettes.RECETTES.size()) and l[2] is float and is_finite(l[2]) and l[2] < reseau.heure() + 90.0:
						if sorts.get(l[0], []) != [l[1], l[2]]:
							_ensorceler(l[0], l[1], l[2])


static func _entier(v: Variant, de: int, a: int) -> bool:
	return v is int and v >= de and v <= a


static func _bons_ingredients(v: Variant) -> bool:
	return v is Array and v.size() <= Recettes.COMBIEN and v.all(func(i: Variant) -> bool: return _entier(i, 0, Recettes.INGREDIENTS.size() - 1))


static func _des_gens(v: Variant) -> bool:
	return v is Array and v.size() <= Reseau.PLACES and v.all(func(i: Variant) -> bool: return i is int)


static func _bon_contenu(e: Dictionary) -> bool:
	return _bons_ingredients(e.get("dans")) and _des_gens(e.get("par")) and e["par"].size() == e["dans"].size() and e.get("bout") is float and is_finite(e["bout"])
