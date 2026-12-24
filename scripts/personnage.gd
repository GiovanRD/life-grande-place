class_name Personnage
extends Node3D
## Un membre de LIFE jouable : son modèle, ses animations, son tissu et ses gestes. Le modèle regarde vers +Z.

const FICHES := {
	"yuston": {"nom": "Yuston", "titre": "L'Officier", "couleur": Color("5f9c7c"), "ecusson": [1.12, 0.40]},
	"niham": {"nom": "Niham", "titre": "La Souveraine d'émeraude", "couleur": Color("4fb38c"), "dame": true},
	"seigneur": {"nom": "Snaky", "titre": "Le Souverain doré", "couleur": Color("e0a83c"), "ecusson": [1.18, 0.36]},
	"miss_tea": {"nom": "Miss Tea", "titre": "La Dame aux chandelles", "couleur": Color("d9822e"), "dame": true},
}
const REPOS := "Short_Breathe_and_Look_Around"
const MARCHE := "Walking"
const COURSE := "Running"
const SAUT := "Regular_Jump"
const VITESSE_MARCHE := 1.55      # mètres par seconde parcourus par l'animation de marche
const VITESSE_COURSE := 4.2

var id := ""
var geste: Geste
var anime: AnimationPlayer
var squelette: Skeleton3D
var taille := 1.0:                 # d'une potion de Vipéria (voir Envoutement)
	set(v):
		taille = v
		scale = Vector3.ONE * v
var _ombre: MeshInstance3D
var _peluche: BoneAttachment3D


static func creer(qui: String) -> Personnage:
	var p := Personnage.new()
	p.id = qui if FICHES.has(qui) else "yuston"
	p.name = "Personnage_" + p.id
	return p


func _ready() -> void:
	var modele: Node3D = (load("res://personnages/%s.glb" % id) as PackedScene).instantiate()
	add_child(modele)
	squelette = modele.find_children("*", "Skeleton3D", true, false)[0]
	anime = modele.find_children("*", "AnimationPlayer", true, false)[0]
	anime.playback_default_blend_time = 0.25
	for a: String in [REPOS, MARCHE, COURSE]:
		anime.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	anime.add_animation_library(Geste.BIBLIOTHEQUE, load("res://habitants/mouvements_%s.res" % id))
	geste = Geste.installer(squelette, anime, FICHES[id].has("dame"))
	Tissu.habiller(squelette)
	for m: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-1.4, -0.1, -1.4), Vector3(2.8, 2.6, 2.8))
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, _matiere(m.mesh.surface_get_material(i) as BaseMaterial3D))
	var dos: Array = FICHES[id].get("ecusson", [])
	if not dos.is_empty():
		Ecusson.broder(modele.find_children("*", "MeshInstance3D", true, false)[0], dos[0], dos[1])
	_ombre = ombre(0.62)
	add_child(_ombre)
	anime.play(REPOS)


## Le haut de la tête, et comment elle est tournée : c'est là que se pose la couronne du château.
func haut_de_la_tete() -> Transform3D:
	var i := squelette.find_bone("mixamorig_Head")
	var os := squelette.get_bone_global_pose(i)
	var b := (squelette.global_basis * os.basis * squelette.get_bone_global_rest(i).basis.inverse()).orthonormalized()
	return Transform3D(b, squelette.global_transform * os.origin + b * Vector3(0, 0.125, -0.005) * taille)


## Une peluche de l'arcade assise sur son épaule gauche, tournée vers qui le suit ; -1 : aucune (voir Lots).
func porter(lot: int) -> void:
	if is_instance_valid(_peluche):
		if _peluche.get_meta("lot") == lot:
			return
		_peluche.queue_free()
	_peluche = null
	if lot < 0 or squelette == null:
		return
	var os := squelette.find_bone("mixamorig_Spine2")
	var bras := squelette.find_bone("mixamorig_LeftArm")
	if os < 0 or bras < 0:
		return
	_peluche = BoneAttachment3D.new()
	_peluche.bone_name = "mixamorig_Spine2"
	_peluche.set_meta("lot", lot)
	squelette.add_child(_peluche)
	var m := Lots.poser(lot, true)
	_peluche.add_child(m)
	# Sa place, au repos, dans le repère du personnage ; elle suit ensuite le dos.
	var s := Transform3D.IDENTITY
	var n: Node3D = squelette
	while n != self:
		s = n.transform * s
		n = n.get_parent()
	var epaule := s * squelette.get_bone_global_rest(bras).origin
	m.transform = (s * squelette.get_bone_global_rest(os)).affine_inverse() * Transform3D(Basis(Vector3.UP, 3.35).scaled(Vector3.ONE * 0.96), epaule + Vector3(0.015, 0.065, -0.065))


## Le matériau du modèle, avec un liseré doré de contre-jour comme sur le visuel.
static func _matiere(m: BaseMaterial3D) -> BaseMaterial3D:
	var n := m.duplicate() as BaseMaterial3D
	n.metallic = 0.0
	n.metallic_specular = 0.35
	n.roughness = 0.62
	n.rim_enabled = true
	n.rim = 0.55
	n.rim_tint = 0.35
	return n


## Ombre douce posée au sol, sous les pieds.
static func ombre(rayon: float) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * rayon * 2.0
	o.mesh = q
	o.position.y = 0.012
	o.layers = Lieu.COUCHE_SANS_REFLET
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _matiere_ombre == null:
		_matiere_ombre = ShaderMaterial.new()
		_matiere_ombre.shader = load("res://shaders/ombre.gdshader")
	o.material_override = _matiere_ombre
	return o

static var _matiere_ombre: ShaderMaterial


## Choisit l'animation selon la vitesse (m/s) ; négative : il recule.
func avancer_a(vitesse: float) -> void:
	if (anime.current_animation == SAUT and anime.is_playing()) or geste.enregistre():
		return
	var v := absf(vitesse) / taille                         # un géant fait de grands pas, une fourmi trottine
	if v < 0.15:
		if anime.current_animation != REPOS:
			anime.play(REPOS, 0.3)
		anime.speed_scale = 1.0
	elif v < 3.0:
		if anime.current_animation != MARCHE:
			anime.play(MARCHE, 0.2)
		anime.speed_scale = clampf(v / VITESSE_MARCHE, 0.6, 1.7) * signf(vitesse)
	else:
		if anime.current_animation != COURSE:
			anime.play(COURSE, 0.2)
		anime.speed_scale = clampf(v / VITESSE_COURSE, 0.7, 1.5)


func sauter() -> void:
	anime.speed_scale = 1.5
	anime.play(SAUT, 0.1)


## Garde l'ombre au sol quand le personnage est `y` mètres plus haut.
func ombre_au_sol(y: float) -> void:
	_ombre.position.y = 0.012 - y / taille


## À appeler quand le personnage est déplacé d'un coup : les tissus se remettent en place.
func replacer() -> void:
	for t in squelette.get_children():
		if t is Tissu:
			(t as Tissu).reposer()
