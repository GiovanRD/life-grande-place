class_name Habitant
extends Node3D
## Un habitant de la place, en tenue de soirée : costume à queue-de-pie ou longue robe (voir Vestiaire). Il se tient
## debout, assis, valse à deux ou se promène, et répond au joueur.

enum Vie {DEBOUT, ASSIS, PROMENADE, VALSE}

const HOMMES: Array[String] = ["voyageur_sac", "voyageur_sac", "fermier"]
const FEMMES: Array[String] = ["villageois", "herboriste", "voyageur_capuche"]
const COSTUMES: Array[Color] = [Color("1b1826"), Color("241c2e"), Color("182032"), Color("2c1a24"), Color("211f28")]
const ROBES: Array[Color] = [Color("6a2a9c"), Color("8a2f86"), Color("e9d6e6"), Color("46307e"), Color("a83a6a"), Color("caa35a")]
const PEAUX: Array[Color] = [Color("dca684"), Color("c08860"), Color("7c4e36"), Color("e8bc9a"), Color("9c6a48")]
const CHEVEUX: Array[Color] = [Color("2a1a14"), Color("5a3018"), Color("7a3e1a"), Color("17131a"), Color("9a6c34")]

var femme := false
var vie := Vie.DEBOUT
var rayon := 0.42
var nom := ""
var geste: Geste
var chemin: PackedVector3Array             # promenade en boucle
var partenaire: Habitant
var cote := 0.0                            # décalage quand on marche à deux
var allure := 1.0
var occupe := 0.0                          # secondes pendant lesquelles il regarde le joueur
var regarde := Vector3.ZERO

var _anime: AnimationPlayer
var _squelette: Skeleton3D
var _rang := 0
var _robe := Color(0, 0, 0, 0)
var _retard := 0.0
var _avance := 0.0
var _longueur := 0.0
var _pas := 0.0
var _angle := 0.0
var _centre := Vector3.ZERO
var _en_marche := false
var _hasard := 0


## `graine` fixe l'allure de l'habitant : la même graine donne la même personne.
static func creer(est_femme: bool, graine: int, robe := Color(0, 0, 0, 0)) -> Habitant:
	var h := Habitant.new()
	h.femme = est_femme
	h._hasard = graine
	h._robe = robe
	return h


func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = _hasard * 7919 + 13
	var liste := FEMMES if femme else HOMMES
	var qui: String = liste[_hasard % liste.size()]
	var modele: Node3D = (load("res://personnages/%s.glb" % qui) as PackedScene).instantiate()
	add_child(modele)
	if _robe.a == 0.0:
		_robe = ROBES[r.randi() % ROBES.size()] if femme else COSTUMES[r.randi() % COSTUMES.size()]
	var s: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
	_anime = modele.find_children("*", "AnimationPlayer", true, false)[0]
	var t := Vestiaire.tenue(qui, femme, vie == Vie.ASSIS, modele)
	_poser_doigts(s)
	for m in modele.find_children("*", "MeshInstance3D", true, false):
		m.free()
	var corps := MeshInstance3D.new()
	corps.mesh = t["maillage"]
	corps.skin = t["habit"]
	corps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	corps.material_override = _matiere(r)
	corps.custom_aabb = Vestiaire.vers_modele(s, modele).affine_inverse() * AABB(Vector3(-0.9, -0.1, -0.9), Vector3(1.8, 2.2, 1.8))
	s.add_child(corps)
	corps.skeleton = NodePath("..")
	for b in _anime.get_animation_library_list():
		_anime.remove_animation_library(b)
	_anime.add_animation_library("", t["animations"])
	_anime.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	geste = Geste.installer(s)
	_squelette = s
	_rang = get_index()
	s.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	modele.scale = Vector3.ONE * r.randf_range(0.95, 1.0) * (0.95 if femme else 1.01)
	var o := Personnage.ombre(0.62 if femme else 0.5)
	o.visible = vie != Vie.ASSIS
	add_child(o)
	_anime.play("Idle_Neutral")
	_anime.advance(r.randf() * 2.0)
	_centre = position
	for i in chemin.size():
		_longueur += chemin[i].distance_to(chemin[(i + 1) % chemin.size()])
	if vie == Vie.ASSIS:
		geste.jouer("assis")
	elif vie == Vie.VALSE:
		geste.jouer("couple")


## Les doigts ne sont plus animés : on leur donne une fois pour toutes la pose de repos naturelle.
func _poser_doigts(s: Skeleton3D) -> void:
	var a := _anime.get_animation("CharacterArmature|Idle_Neutral")
	for p in a.get_track_count():
		if a.track_get_type(p) != Animation.TYPE_ROTATION_3D:
			continue
		var os := s.find_bone(String(a.track_get_path(p).get_concatenated_subnames()))
		if os >= 0:
			s.set_bone_pose_rotation(os, a.rotation_track_interpolate(p, 0.0))


func _matiere(r: RandomNumberGenerator) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/jupe.gdshader")
	m.set_shader_parameter("palette", PackedColorArray([_robe, PEAUX[r.randi() % PEAUX.size()], CHEVEUX[r.randi() % CHEVEUX.size()],
		Color("1c1418"), Color("c99a4a"), Color("120e14"), Color("e8dce6"), _robe.darkened(0.3)]))
	m.set_shader_parameter("plastron", not femme)
	m.set_shader_parameter("phase", float(_hasard % 17))
	m.set_shader_parameter("ampleur", 0.0 if vie == Vie.ASSIS else (0.05 if femme else 0.015))
	return m


# --- Vie --------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	# De loin, le corps bouge une image sur trois ; derrière la caméra, une sur douze.
	_retard += delta
	var tous_les := 1
	var cam := get_viewport().get_camera_3d()
	if cam:
		var d := global_position + Vector3.UP - cam.global_position
		if d.length() > 3.0 and d.normalized().dot(-cam.global_basis.z) < 0.45:
			tous_les = 12
		elif d.length() > 11.0:
			tous_les = 3
	if (Engine.get_process_frames() + _rang) % tous_les == 0:
		_anime.advance(_retard)
		_squelette.advance(_retard)
		_retard = 0.0
	if occupe > 0.0:
		occupe -= delta
		if vie != Vie.ASSIS:
			_tourner_vers(regarde - position, delta * 5.0)
			_marcher(false)
			return
	match vie:
		Vie.PROMENADE:
			_promener(delta)
		Vie.VALSE:
			_valser(delta)


func _promener(delta: float) -> void:
	if _longueur <= 0.0:
		return
	if cote > 0.0 and partenaire and partenaire.occupe > 0.0:       # on attend l'autre
		_marcher(false)
		return
	_avance = partenaire._avance if cote > 0.0 and partenaire else _avance + allure * delta
	var d := fposmod(_avance, _longueur)
	var n := chemin.size()
	for i in n:
		var a := chemin[i]
		var b := chemin[(i + 1) % n]
		var l := a.distance_to(b)
		if d <= l:
			var dir := (b - a) / maxf(l, 0.001)
			var pas := a + dir * d + Vector3(dir.z, 0, -dir.x) * cote - position
			position += pas.limit_length(allure * 2.2 * delta) if pas.length() < 3.0 else pas
			_tourner_vers(dir, delta * 3.5)
			break
		d -= l
	_marcher(true)


func _valser(delta: float) -> void:
	_pas += delta
	_angle += delta * 1.35
	var orbite := _pas * 0.32
	var c := _centre + Vector3(sin(orbite), 0, cos(orbite)) * 0.9
	var demi := PI if cote > 0.0 else 0.0
	var vers := Vector3(sin(_angle + demi), 0, cos(_angle + demi))
	position = c - vers * 0.27
	rotation.y = atan2(vers.x, vers.z)
	_marcher(true, 0.7)


func _tourner_vers(d: Vector3, f: float) -> void:
	if Vector2(d.x, d.z).length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(f, 1.0))


func _marcher(oui: bool, vitesse := 0.0) -> void:
	if oui != _en_marche:
		_en_marche = oui
		_anime.play("Walk" if oui else "Idle_Neutral", 0.3)
	_anime.speed_scale = (vitesse if vitesse > 0.0 else allure * 0.95) if oui else 1.0


## Le joueur s'adresse à lui : il se tourne et répond d'un geste.
func repondre(d_ou: Vector3, avec := "saluer", duree := 3.0) -> void:
	regarde = d_ou
	occupe = duree + 1.0
	if vie == Vie.DEBOUT or vie == Vie.PROMENADE:
		geste.jouer(avec, duree)
	if partenaire and partenaire.occupe <= 0.0 and vie != Vie.VALSE:
		partenaire.regarde = d_ou
		partenaire.occupe = duree + 1.0
