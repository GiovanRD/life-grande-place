class_name AuChaudron
extends Node
## Le joueur dans la Forêt de Vipéria : lui propose de rejoindre le chaudron, l'y conduit, ouvre l'écran des ingrédients et
## fait vivre la potion (couleur, bouillon, éclaboussures). Jeu le crée en arrivant dans la forêt et le retire en partant.
## Les règles sont dans Marmite et Recettes ; les métamorphoses, dans Envoutement.

const PROCHE := 3.3                        # à quelle distance du chaudron on propose d'y aller
const SOIF := 20.0                         # secondes entre deux remarques des gardiens
## Les huit places autour : angle (degrés, 0 : du côté du gué) et rayon. Entre les bougies et les cristaux.
const PLACES: Array[Vector2] = [Vector2(0, 1.30), Vector2(-33, 1.30), Vector2(34, 1.44), Vector2(62, 1.36), Vector2(110, 1.32), Vector2(-112, 1.34), Vector2(-76, 1.55), Vector2(142, 1.48)]

var jeu: Jeu
var ecran: EcranChaudron
var place := -1                            # celle où l'on est, ou vers laquelle on va
var installe := false

var _gene := 0.0                           # depuis quand quelqu'un d'autre est aussi à cette place

var _temps := 0.0
var _glou := 1.0
var _bouillon := 0.25
var _teinte := Recettes.teinte([])
var _parole := 3.0


static func creer(j: Jeu) -> AuChaudron:
	var a := AuChaudron.new()
	a.jeu = j
	return a


func _ready() -> void:
	jeu.marmite.change.connect(_change)
	jeu.marmite.verse.connect(_verse)
	jeu.marmite.melange.connect(_melange)
	jeu.marmite.refus.connect(_refuse)
	jeu.reseau.non.connect(_non)


func partir() -> void:
	quitter()
	jeu.interface.proposer("")
	jeu.marmite.change.disconnect(_change)
	jeu.marmite.verse.disconnect(_verse)
	jeu.marmite.melange.disconnect(_melange)
	jeu.marmite.refus.disconnect(_refuse)
	jeu.reseau.non.disconnect(_non)


func occupe() -> bool:
	return place >= 0


# --- Y aller, s'en éloigner ---------------------------------------------------------------------------------------------------------

static func _ou(k: int) -> Vector3:
	var a := deg_to_rad(PLACES[k].x)
	var p := Vector2(sin(a), cos(a)) * PLACES[k].y
	return Vector3(p.x, PlanViperia.ESTRADE_H if p.length() < PlanViperia.ESTRADE_R else 0.0, p.y)


func _prise(k: int) -> bool:
	for a: JoueurDistant in jeu.amis.values():
		if a.visible and Vector2(a.position.x - _ou(k).x, a.position.z - _ou(k).z).length() < 0.55:
			return true
	return false


## `partout` : même de loin (depuis le menu des interactions).
func jouer(partout := false) -> void:
	var j := jeu.joueur
	if occupe() or not j.libre or j.danse or (not partout and _loin() > PROCHE):
		return
	var choix := _plus_proche()
	if choix < 0:
		jeu.interface.annoncer("Il n'y a plus de place autour du chaudron.")
		return
	jeu.interface.proposer("")
	place = choix
	var p := _ou(choix)
	j.s_installer(p, atan2(-p.x, -p.z), true, _vue(p))


## La place libre la plus proche ; -1 s'il n'y en a plus.
func _plus_proche() -> int:
	var mieux := INF
	var choix := -1
	for k in PLACES.size():
		var d := _ou(k).distance_to(jeu.joueur.position)
		if d < mieux and not _prise(k):
			mieux = d
			choix = k
	return choix


## Deux joueurs partis en même temps vers la même place : le premier arrivé la garde ; à égalité, le plus ancien du salon.
func _ceder(delta: float) -> void:
	var j := jeu.joueur
	var ici := _ou(place)
	var arrive := Vector2(j.position.x - ici.x, j.position.z - ici.z).length() < 0.55
	var bouscule := false
	for id: int in jeu.amis:
		var a: JoueurDistant = jeu.amis[id]
		if a.visible and Vector2(a.position.x - ici.x, a.position.z - ici.z).length() < 0.5 and (not arrive or id < jeu.reseau.moi()):
			bouscule = true
	_gene = _gene + delta if bouscule else 0.0
	if _gene < 0.4:
		return
	_gene = 0.0
	var k := _plus_proche()
	if k < 0:
		quitter()
		jeu.interface.annoncer("Il n'y a plus de place autour du chaudron.")
		return
	place = k
	var p := _ou(k)
	if j.assis:
		j.changer_de_place(p, atan2(-p.x, -p.z), _vue(p))
	else:
		j.s_installer(p, atan2(-p.x, -p.z), true, _vue(p))


func _loin() -> float:
	return Vector2(jeu.joueur.position.x, jeu.joueur.position.z).length()


## Derrière lui, le chaudron dans la partie gauche de l'écran : l'autre est au panneau. La taille compte : un géant voit de haut.
func _vue(p: Vector3) -> Dictionary:
	var g := jeu.joueur.grandeur
	var vers := Vector3(-p.x, 0, -p.z).normalized()
	var droite := vers.cross(Vector3.UP)
	var oeil := p - vers * (0.75 + 1.35 * g) + droite * 0.50 * maxf(g, 0.6) + Vector3(0, 0.55 + 1.35 * g, 0)
	var dir := (Vector3(0, 1.05, 0) - oeil).normalized()
	return {"oeil": oeil, "cible": oeil + dir.rotated(Vector3.UP, deg_to_rad(-23.0))}


func _arriver() -> void:
	installe = true
	jeu.interface.a_table(true)
	jeu.interface.place_annonces = Vector2(0.29, 172)      # à gauche du panneau
	ecran = EcranChaudron.creer(self)
	jeu.interface.accueillir(ecran)


func quitter() -> void:
	if not occupe():
		return
	place = -1
	if is_instance_valid(ecran):
		ecran.queue_free()
	ecran = null
	if installe:
		installe = false
		jeu.interface.a_table(false)
		jeu.interface.place_annonces = Vector2(0.5, 84)
	var j := jeu.joueur
	if j.en_route():
		j.arreter_promenade()
	if j.assis:
		j.se_lever()


## L'écran : on jette un ingrédient.
func verser(i: int) -> void:
	jeu.marmite.demander("verser", [i])


func _refuse(pourquoi: String) -> void:
	jeu.interface.annoncer(pourquoi)


func _non(pourquoi: String, _montant: int) -> void:
	_refuse(pourquoi)


# --- La potion --------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_vivre(delta)
	var j := jeu.joueur
	if occupe():
		_ceder(delta)
	if occupe():
		if installe:
			if not j.a_table():
				quitter()
		elif j.a_table():
			_arriver()
		elif not j.en_route():
			quitter()
		return
	_temps -= delta
	if _temps > 0.0:
		return
	_temps = 0.15
	var pres := j.libre and j.danse == null and not j.assis and jeu.accueil == null and _loin() < PROCHE
	jeu.interface.proposer("Rejoindre le chaudron  (G)" if pres else "")
	_parole -= 0.15
	if _parole <= 0.0 and jeu.accueil == null and _loin() < 5.0:
		_parole = SOIF
		_conseiller()


## Un des gardiens glisse un conseil à qui s'approche.
func _conseiller() -> void:
	var g := jeu.foule.gardiens
	if g.is_empty():
		return
	var h: Habitant = g[randi() % g.size()]
	if jeu.foule.danse(h):
		return
	jeu.interface.bulle(h, Foule.indice(), 1.98, 7.0)
	h.repondre(jeu.joueur.position, "parler", 4.0)


func _vivre(delta: float) -> void:
	var foret := jeu.lieu as Viperia
	var m := jeu.marmite
	var bout := m.bout()
	var k := 1.0 - exp(-delta * 3.0)
	var dans: Array = m.etat["dans"]
	_bouillon = lerpf(_bouillon, 1.0 if bout else 0.25 + 0.14 * dans.size(), k)
	_teinte = _teinte.lerp(Recettes.teinte(dans), k)
	var clair := _teinte.lerp(Color(1.0, 0.92, 1.0), 0.55)
	foret.potion.set_shader_parameter("teinte", _teinte)
	foret.potion.set_shader_parameter("clair", clair)
	foret.potion.set_shader_parameter("bouillon", _bouillon)
	foret.vapeur.set_shader_parameter("teinte", _teinte.lerp(Color(0.78, 0.26, 1.0), 0.25))
	foret.vapeur.set_shader_parameter("clair", clair)
	foret.vapeur.set_shader_parameter("force", 0.55 + 1.6 * _bouillon)
	_glou -= delta
	if _glou <= 0.0 and _loin() < 9.0:
		_glou = randf_range(0.07, 0.16) if bout else randf_range(0.7, 2.2)
		jeu.ambiance.bruit("glou", (-5.0 if bout else -13.0) - _loin() * 0.8)


func _change() -> void:
	if is_instance_valid(ecran):
		ecran.rafraichir()


## Quelqu'un jette un ingrédient : il vole jusqu'à la potion.
func _verse(ingredient: int, par: int) -> void:
	var qui: Node3D = jeu.joueur if par == jeu.reseau.moi() else jeu.amis.get(par)
	var couleur: Color = Recettes.INGREDIENTS[ingredient]["couleur"]
	if qui == null:
		return
	var perso: Personnage = qui.get("perso")
	var geste := perso.geste if perso else null
	if qui == jeu.joueur and geste and not jeu.joueur.danse:
		geste.jouer("inviter", 0.9)
		jeu.reseau.faire("inviter", 0.9)
	var bille := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.045
	s.height = 0.09
	s.radial_segments = 12
	s.rings = 6
	bille.mesh = s
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = couleur.lerp(Color.WHITE, 0.25)
	bille.material_override = mat
	jeu.lieu.add_child(bille)
	var de := qui.position + Vector3(0, 1.15 * (perso.taille if perso else 1.0), 0) + Vector3(-qui.position.x, 0, -qui.position.z).normalized() * 0.35
	var a := Vector3(0, PlanViperia.POTION_H, 0)
	bille.position = de
	var t := bille.create_tween()
	t.tween_interval(0.22)
	t.tween_method(func(u: float) -> void: bille.position = de.lerp(a, u) + Vector3(0, 0.62 * 4.0 * u * (1.0 - u), 0), 0.0, 1.0, 0.48)
	t.tween_callback(func() -> void:
		jeu.ambiance.bruit("plouf", -2.0 - _loin() * 0.8)
		jeu.lieu.add_child(Pouf.creer(a, couleur, 0.34, 0.8))
		bille.queue_free())


## « Pouf ! » Marmite a déjà désigné ceux qui changent de forme ; ici, on le montre et on le raconte.
func _melange(m: Dictionary) -> void:
	var f := Recettes.fiche(m["effet"])
	var rate: bool = f["effet"] == "suie"
	var c := Color(0.20, 0.17, 0.21) if rate else Recettes.teinte(m["dans"])
	jeu.lieu.add_child(Pouf.creer(Vector3(0, PlanViperia.POTION_H, 0), c, 2.3, 1.7))
	jeu.ambiance.bruit("rate" if rate else "pouf", -_loin() * 0.6)
	_bouillon = 1.3
	var moi: bool = jeu.reseau.moi() in m["qui"]
	for id: int in m["qui"]:
		var nom: String = jeu.pseudo if id == jeu.reseau.moi() else (jeu.amis[id].pseudo if jeu.amis.has(id) else "")
		if nom != "":
			jeu.interface.noter("Le chaudron", nom + " " + f["dit"], Color("d79bff"))
	if moi:
		quitter()
	if m["recette"] >= 0:
		_apprendre(m["recette"], moi)
	elif moi:
		jeu.interface.annoncer("Raté ! De la suie partout." if rate else "%s… presque ! Il manque un ingrédient." % f["nom"])
	jeu.foule.reagir(rate)


func _apprendre(i: int, moi: bool) -> void:
	var f := Recettes.RECETTES[i]
	if Recettes.connue(i):
		if moi:
			jeu.interface.annoncer("%s ! %d secondes." % [f["nom"], f["duree"]])
		return
	Recettes.grimoire |= 1 << i
	var tout := Recettes.combien() == Recettes.RECETTES.size()
	jeu.gagner(1100 if tout else 100)
	jeu.interface.annoncer("Grimoire complet ! + 1 100 pièces" if tout else "%s : nouvelle recette ! + 100 pièces" % f["nom"])
