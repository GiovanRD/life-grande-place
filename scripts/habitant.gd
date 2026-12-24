class_name Habitant
extends Node3D
## Un habitant en tenue de soirée (personnages Microsoft Rocketbox, voir habitants/LICENCE.md). Il bavarde, s'assoit,
## flâne ou danse ; ses mouvements viennent d'acteurs filmés. Il suit des yeux le joueur qui passe et lui répond.

enum Vie {DEBOUT, ASSIS, PROMENADE, DANSE}

const DAMES: Array[String] = ["dame_a", "dame_b", "dame_c", "dame_d"]
const HOMMES: Array[String] = ["homme_a", "homme_b", "homme_c", "homme_d"]
const COSTUMES: Array[Color] = [Color("14121c"), Color("1c1524"), Color("121a2c"), Color("26131f"), Color("17171d")]
const ROBES: Array[Color] = [Color("6a2a9c"), Color("8a2f86"), Color("c9a6c4"), Color("46307e"), Color("a83a6a"), Color("b48a48"), Color("2f5f7c")]
## Vitesse de chaque marche filmée, en m/s : [flâner, marcher].
const VITESSES := {true: [0.926, 1.295], false: [0.693, 1.402]}
const ASSISE := {true: -0.055, false: -0.035}      # de la chaise du tournage à nos bancs

var femme := false
var vie := Vie.DEBOUT
var rayon := 0.36
var nom := ""
var geste: Geste
var chemin: PackedVector3Array             # promenade en boucle
var partenaire: Habitant
var groupe: Array[Habitant] = []           # ceux avec qui il bavarde
var cote := 0.0                            # décalage quand on marche à deux
var allure := 1.0
var occupe := 0.0                          # secondes pendant lesquelles il s'occupe du joueur
var regarde := Vector3.ZERO
var attention: Node3D                      # le joueur, qu'il suit des yeux quand il passe près
var modele: Node3D
var lieu: Lieu
var debut := 0.0                           # où il en est de sa promenade au départ (0 à 1)

var _anime: AnimationPlayer
var _squelette: Skeleton3D
var _matiere: ShaderMaterial
var _alea := RandomNumberGenerator.new()
var _robe := Color(0, 0, 0, 0)
var _hasard := 0
var _rang := 0
var _retard := 0.0
var _avance := 0.0
var _longueur := 0.0
var _pause := 0.0
var _flane := 0.0
var _parole := 0.0
var _parle := 0
var _role := ""                            # ce qu'il fait dans la conversation
var _regard := Vector2.ZERO
var _os_cou := -1
var _os_tete := -1
var _paupieres := PackedInt32Array()
var _cligne := 2.0
var _lacet_avant := 0.0
var _place_avant := Vector3.ZERO
var _tourne := 0.0
var _elan := Vector2.ZERO
var _serre := 0.0
var _guide := 0.0                          # une danse à deux choisit son pas pour l'amener en place
var _corps: MeshInstance3D
var _voile := 0.0                          # 1 : effacé, parce qu'il bouche la vue
var _voile_but := 0.0
var _chez := Vector3.ZERO                  # sa place, où il revient après une danse
var _chez_lacet := 0.0
var _ailleurs := false
var _retour := PackedVector3Array()


## `graine` fixe l'allure de l'habitant : la même graine donne la même personne.
static func creer(est_femme: bool, graine: int, robe := Color(0, 0, 0, 0)) -> Habitant:
	var h := Habitant.new()
	h.femme = est_femme
	h._hasard = graine
	h._robe = robe
	return h


func _ready() -> void:
	_alea.seed = _hasard * 7919 + 13
	var liste := DAMES if femme else HOMMES
	var qui: String = liste[_hasard % liste.size()]
	if _robe.a == 0.0:
		_robe = ROBES[_alea.randi() % ROBES.size()] if femme else COSTUMES[_alea.randi() % COSTUMES.size()]
	modele = Node3D.new()
	add_child(modele)
	_squelette = (load("res://habitants/%s%s.scn" % [qui, "_assise" if femme and vie == Vie.ASSIS else ""]) as PackedScene).instantiate()
	modele.add_child(_squelette)
	modele.scale = Vector3.ONE * _alea.randf_range(0.975, 1.02) * (0.98 if femme else 1.0)
	_vetir(qui)
	_anime = AnimationPlayer.new()
	modele.add_child(_anime)
	_anime.root_node = NodePath("..")
	_anime.add_animation_library(Geste.BIBLIOTHEQUE, load("res://habitants/mouvements_%s.res" % ("f" if femme else "m")))
	_anime.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_squelette.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	geste = Geste.installer(_squelette, _anime, femme)
	_os_cou = _squelette.find_bone("Bip01 Neck")
	_os_tete = _squelette.find_bone("Bip01 Head")
	for o: String in ["Bip01 LEyeBlinkTop", "Bip01 REyeBlinkTop"]:
		_paupieres.append(_squelette.find_bone(o))
	_rang = get_index()
	var o := Personnage.ombre(0.62 if femme else 0.48)
	o.visible = vie != Vie.ASSIS
	add_child(o)
	for i in chemin.size():
		_longueur += chemin[i].distance_to(chemin[(i + 1) % chemin.size()])
	_avance = debut * _longueur
	if vie == Vie.ASSIS:
		modele.position = Vector3(0, ASSISE[femme], 0)
	_flane = _alea.randf_range(8.0, 26.0)
	_vivre(_repos(), 0.0)
	_anime.advance(_alea.randf() * 9.0)
	_squelette.advance(0.01)
	_place_avant = position
	_chez = position
	_chez_lacet = rotation.y
	_lacet_avant = rotation.y


func _vetir(qui: String) -> void:
	var corps: MeshInstance3D = _squelette.get_child(0)
	corps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	corps.custom_aabb = AABB(Vector3(-0.9, -0.1, -0.9), Vector3(1.8, 2.1, 1.8))
	var teint := Color(1, 1, 1).lerp(Color(0.92, 0.84, 0.78), _alea.randf())
	_matiere = ShaderMaterial.new()
	_matiere.shader = load("res://shaders/habitant.gdshader")
	for image: String in ["corps.jpg", "tete.jpg", "cheveux.png"]:
		var fichier := "res://habitants/%s_%s" % [qui, image]
		if ResourceLoader.exists(fichier):                              # l'un des hommes a les cheveux peints sur la tête
			_matiere.set_shader_parameter(image.get_basename(), load(fichier))
	_matiere.set_shader_parameter("robe", _robe)
	_matiere.set_shader_parameter("ruban", _robe.lerp(Color("d9a14e"), 0.75))
	_matiere.set_shader_parameter("phase", float(_hasard % 17))
	_matiere.set_shader_parameter("dame", femme)
	_matiere.set_shader_parameter("peau", Vector3(teint.r, teint.g, teint.b))
	corps.set_surface_override_material(0, _matiere)
	_corps = corps


# --- Vie --------------------------------------------------------------------------------------------------------------------

func _repos() -> String:
	if vie == Vie.ASSIS:
		return "assis"
	return "repos" if _hasard % 2 == 0 else "repos_2"


func _vivre(clip: String, fondu := 0.45, vitesse := 1.0) -> void:
	var entier := Geste.BIBLIOTHEQUE + "/" + clip
	if _anime.current_animation != entier:
		_anime.play(entier, fondu)
	_anime.speed_scale = vitesse


func _process(delta: float) -> void:
	# De loin, le corps bouge une image sur deux ou quatre ; derrière la caméra, une sur douze.
	_retard += delta
	var tous_les := 1
	var pres := false
	var cam := get_viewport().get_camera_3d()
	if cam:
		var d := global_position + Vector3.UP - cam.global_position
		var l := d.length()
		pres = l < 9.0
		var loin := l * (1.0 + 0.6 * Lieu.allege) * (lieu.economie if lieu else 1.0)
		if l > 3.0 and d.dot(-cam.global_basis.z) < 0.45 * l:
			tous_les = 12
		elif loin > 30.0:
			tous_les = 6
		elif loin > 17.0:
			tous_les = 3
		elif loin > 8.5:
			tous_les = 2
		_corps.layers = Lieu.COUCHE_DECOR if l < (lieu.reflet_des_gens if lieu else 12.0) else Lieu.COUCHE_SANS_REFLET        # de loin, son reflet ne se voit pas
		visible = l < [1000.0, 50.0, 28.0][Lieu.allege] and (lieu == null or lieu.voit(position))
		if not visible:
			tous_les = 12
	_se_voiler(delta)
	if occupe > 0.0:
		occupe -= delta
	_guide -= delta
	if _guide > 0.0 or geste.mene():
		_pause = 1.0                                                     # après la révérence, un instant avant de repartir
	elif vie == Vie.PROMENADE:
		_promener(delta)
	elif vie == Vie.DEBOUT and occupe <= 0.0 and not geste.enregistre() and _rentrer(delta):
		pass
	else:
		if not groupe.is_empty() and groupe[0] == self:
			_bavarder(delta)
		if occupe > 0.0 and vie == Vie.DEBOUT and not geste.mene():
			_tourner_vers(regarde - position, delta * 3.5)
		if not geste.enregistre():
			_vivre(_repos() if vie != Vie.DEBOUT else ("ecouter" if occupe > 0.0 else (_role if _role != "" else _repos())), 0.6)
	if (Engine.get_process_frames() + _rang) % tous_les == 0:
		_anime.advance(_retard)
		_regarder(_retard)
		if pres:
			_cligner(_retard)
		_squelette.advance(_retard)
		if femme and vie != Vie.ASSIS:
			_faire_voler(_retard)
		_retard = 0.0


## Il bouche la vue (caméra d'une danse, ou collée à lui) : il s'efface le temps qu'il faut. À redire à chaque image.
func cacher() -> void:
	_voile_but = 1.0


func _se_voiler(delta: float) -> void:
	if _voile != _voile_but:
		_voile = move_toward(_voile, _voile_but, delta * 4.5)
		modele.visible = _voile < 0.98
		_matiere.set_shader_parameter("efface", _voile)
	_voile_but = 0.0


## Sa place n'est plus là : il va s'installer ailleurs, sans se presser.
func demenager(p: Vector3, lacet: float) -> void:
	_chez = p
	_chez_lacet = lacet
	_ailleurs = true
	_pause = 0.0
	occupe = 0.0
	_retour.clear()


## Quelqu'un monte sur le trône, en `p` : il se tourne vers lui, s'incline, puis applaudit.
func honorer(p: Vector3) -> void:
	occupe = 10.0
	regarde = p
	await get_tree().create_timer(0.7 + _alea.randf() * 0.9).timeout
	if not geste.mene():
		geste.jouer("reverence", 3.0)
	await get_tree().create_timer(3.2 + _alea.randf() * 0.5).timeout
	if not geste.mene():
		geste.jouer("applaudir", 3.0 + _alea.randf() * 1.5)
	await get_tree().create_timer(6.0).timeout
	if not geste.mene():
		demenager(_chez, _chez_lacet)                                    # il se retourne vers ses amis


## Il est à sa place, et n'a plus à marcher.
func chez_lui() -> bool:
	return not _ailleurs and Vector2(_chez.x - position.x, _chez.z - position.z).length() < 0.42


## Après une danse, il retourne là où il se tenait. Renvoie faux quand il y est.
func _rentrer(delta: float) -> bool:
	if not _ailleurs:
		_ailleurs = Vector2(_chez.x - position.x, _chez.z - position.z).length() > 0.4
		return false
	if _pause > 0.0:
		_pause -= delta
		return false
	if _retour.is_empty():
		_retour = lieu.itineraire(position, _chez) if lieu else PackedVector3Array([_chez])
	var but := _contourner(_retour[0])
	var pas := Vector3(but.x - position.x, 0, but.z - position.z)
	if pas.length() < (0.12 if _retour.size() == 1 else 0.4):
		if _retour.size() > 1:
			_retour.remove_at(0)
			return true
		_vivre(_repos())
		rotation.y = lerp_angle(rotation.y, _chez_lacet, 1.0 - exp(-delta * 4.0))
		if absf(wrapf(rotation.y - _chez_lacet, -PI, PI)) < 0.05:
			_retour.clear()
			_ailleurs = false
		return true
	_tourner_vers(pas, delta * 5.0)
	position += pas.limit_length(1.05 * delta)
	if lieu:
		position.y = lieu.sol(Vector2(position.x, position.z))
	_vivre("marche", 0.35, 1.05 / (float(VITESSES[femme][1]) * modele.scale.x))
	return true


## La robe répond aux mouvements : elle s'ouvre dans les tours et traîne derrière les pas.
func _faire_voler(delta: float) -> void:
	var t := wrapf(rotation.y - _lacet_avant, -PI, PI) / maxf(delta, 0.001)
	var v := (position - _place_avant) / maxf(delta, 0.001)
	_lacet_avant = rotation.y
	_place_avant = position
	if v.length() > 6.0:                                             # il vient d'être déplacé d'un coup
		return
	v = global_basis.inverse() * v
	var f := 1.0 - exp(-delta * 5.0)
	_tourne = lerpf(_tourne, t, f)
	_elan = _elan.lerp(Vector2(v.x, v.z), f)
	_serre = lerpf(_serre, 1.0 if geste.mene() else 0.0, f * 0.6)
	_matiere.set_shader_parameter("serre", _serre)
	_matiere.set_shader_parameter("tourne", _tourne)
	_matiere.set_shader_parameter("elan", _elan)


## Il suit des yeux celui qui parle, ou le joueur quand il s'approche.
func _regarder(delta: float) -> void:
	var but := Vector2.ZERO
	var cible := Vector3.INF
	if not geste.mene():
		if occupe > 0.0:
			cible = regarde + Vector3(0, 1.55, 0)
		elif attention and attention.position.distance_to(position) < 3.4:
			cible = attention.position + Vector3(0, 1.55, 0)
		elif not groupe.is_empty():
			var i := groupe[0]._parle % groupe.size()
			if groupe[i] == self:                                       # celui qui parle s'adresse à chacun son tour
				i = (i + 1 + int(Time.get_ticks_msec() / 3700.0) % maxi(groupe.size() - 1, 1)) % groupe.size()
			cible = groupe[i].position + Vector3(0, 1.55, 0)
	if cible != Vector3.INF:
		var d := cible - (position + Vector3(0, 1.0 if vie == Vie.ASSIS else 1.55, 0))
		var a := wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI)
		if absf(a) < 1.9:
			but = Vector2(clampf(a, -1.05, 1.05), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.35, 0.35))
	_regard = _regard.lerp(but, 1.0 - exp(-delta * 3.2))
	if _regard.length_squared() < 0.0004:
		return
	for o: Array in [[_os_cou, 0.38], [_os_tete, 0.62]]:
		var p := _squelette.get_bone_global_pose(o[0])
		var q := Basis(Vector3.UP, _regard.x * o[1]) * Basis(Vector3.RIGHT, _regard.y * o[1]) * p.basis
		var parent := _squelette.get_bone_global_pose(_squelette.get_bone_parent(o[0])).basis
		_squelette.set_bone_pose_rotation(o[0], (parent.transposed() * q).orthonormalized().get_rotation_quaternion())


func _cligner(delta: float) -> void:
	_cligne -= delta
	var f := clampf(1.0 - absf(_cligne) / 0.075, 0.0, 1.0)
	var tete := _squelette.get_bone_global_rest(_os_tete).basis.orthonormalized().transposed()
	for i in _paupieres:
		_squelette.set_bone_pose_position(i, _squelette.get_bone_rest(i).origin + tete * Vector3(0, -0.0105 * f, 0.002 * f))
	if _cligne < -0.08:
		_cligne = _alea.randf_range(1.6, 5.2)


## Le premier du groupe donne la parole : l'un raconte avec les mains, les autres écoutent.
func _bavarder(delta: float) -> void:
	_parole -= delta
	if _parole > 0.0:
		return
	_parole = _alea.randf_range(6.0, 13.0)
	_parle = _alea.randi() % groupe.size()
	for i in groupe.size():
		groupe[i]._role = "parler" if i == _parle else ("ecouter" if (i + _parle) % 2 == 0 else groupe[i]._repos())


# --- Promenade ------------------------------------------------------------------------------------------------------------------

func _promener(delta: float) -> void:
	if _longueur <= 0.0 or geste.mene():
		return
	var arret := occupe > 0.0 or _pause > 0.0
	if cote > 0.0 and partenaire:                                     # on marche au pas de l'autre
		arret = arret or partenaire.occupe > 0.0 or partenaire._pause > 0.0
		_avance = partenaire._avance
	elif partenaire and partenaire.occupe > 0.0:
		arret = true
	var danse_sans_moi := partenaire != null and partenaire.geste.mene()
	arret = arret or danse_sans_moi
	if arret:
		_pause = maxf(_pause - delta, 0.0)
		if occupe > 0.0:
			_tourner_vers(regarde - position, delta * 3.5)
		elif danse_sans_moi:
			_tourner_vers(partenaire.position - position, delta * 2.0)      # on regarde danser l'autre
		elif _pause > 0.0 or (partenaire and partenaire._pause > 0.0):
			_tourner_vers(-position, delta * 1.6)                         # une halte pour admirer le milieu du lieu
		if not geste.enregistre():
			_vivre("ecouter" if occupe > 0.0 else _repos())
		return
	if cote <= 0.0:
		_avance += allure * delta
		_flane -= delta
		if _flane < 0.0:
			_flane = _alea.randf_range(16.0, 40.0)
			_pause = _alea.randf_range(4.0, 8.0)
	var but := _sur_chemin(_avance)
	var dir := (_sur_chemin(_avance + 0.45) - but).normalized()
	but += Vector3(dir.z, 0, -dir.x) * cote
	but = _contourner(but)
	var pas := but - position
	var loin := pas.length() > 0.7                                     # il rejoint son chemin après une danse
	position += pas.limit_length(allure * 1.8 * delta) if pas.length() < 12.0 else pas
	_tourner_vers(pas if loin else dir, delta * 3.0)
	var v: Array = VITESSES[femme]
	var flaner := allure < 0.95
	if not geste.enregistre():
		_vivre("flaner" if flaner else "marche", 0.45, allure / (float(v[0 if flaner else 1]) * modele.scale.x))


## Il fait un détour pour ne pas traverser les danseurs, ni le joueur.
func _contourner(but: Vector3) -> Vector3:
	if lieu:
		for d in lieu.danses:
			but = _ecarter(but, d.position, 1.75 + cote * 0.6)
	if attention:
		but = _ecarter(but, attention.position, 0.85)
	return but


static func _ecarter(but: Vector3, de: Vector3, r: float) -> Vector3:
	var e := Vector2(but.x - de.x, but.z - de.z)
	var l := e.length()
	if l >= r or l < 0.01 or absf(but.y - de.y) > 1.0:
		return but
	e *= r / l
	return Vector3(de.x + e.x, but.y, de.z + e.y)


func _sur_chemin(avance: float) -> Vector3:
	var d := fposmod(avance, _longueur)
	var n := chemin.size()
	for i in n:
		var a := chemin[i]
		var b := chemin[(i + 1) % n]
		var l := a.distance_to(b)
		if d <= l:
			return a.lerp(b, d / maxf(l, 0.001))
		d -= l
	return chemin[0]


func _tourner_vers(d: Vector3, f: float) -> void:
	if Vector2(d.x, d.z).length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(f, 1.0))


# --- Danse à deux (voir Duo) ---------------------------------------------------------------------------------------------------------

func corps_danse() -> Node3D:
	return self


func geste_danse() -> Geste:
	return geste


func marcher_danse(vitesse: float) -> void:
	_guide = 0.15
	if vitesse > 0.1:
		_vivre("marche", 0.3, vitesse / float(VITESSES[femme][1]))
	else:
		_vivre(_repos(), 0.3)


# --- Rencontre --------------------------------------------------------------------------------------------------------------------

## Le joueur s'adresse à lui : il se tourne et répond d'un geste.
func repondre(d_ou: Vector3, avec := "saluer", duree := 3.0) -> void:
	regarde = d_ou
	occupe = duree + 1.2
	if vie in [Vie.DEBOUT, Vie.PROMENADE] and not geste.mene():
		geste.jouer(avec, duree)
	if partenaire and partenaire.occupe <= 0.0 and vie != Vie.DANSE:
		partenaire.regarde = d_ou
		partenaire.occupe = duree + 1.2
