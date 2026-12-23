extends Node3D
## Un plan du film : son lieu, ses acteurs, sa lumière et sa caméra. Chaque plan (plans.gd) remplit `installer`, puis
## `jouer` à chaque instant. Le nouvel arrivant, c'est la caméra.

const Acteurs := preload("res://outils/film/acteurs.gd")
const Objets := preload("res://outils/film/objets.gd")
const Objectif := preload("res://outils/film/objectif.gd")
const Scenario := preload("res://outils/film/scenario.gd")

var nom := ""
var ou := "chateau"
var prises := 16
var objectif: Objectif
var lieu: Lieu
var moi: Node3D                             # où se tiennent ses pieds : les gens le suivent des yeux
var _lampes: Array[Array] = []              # [lampe, orientation, flou]
var _bruit := FastNoiseLite.new()
var _tours := 0


func installer() -> void:
	pass


## `t` : secondes depuis le début du plan (négatif pendant la mise en route) ; `dt` : depuis l'appel précédent.
func jouer(_t: float, _dt: float) -> void:
	pass


func preparer() -> void:
	_bruit.frequency = 0.35
	lieu = Lieu.creer(ou)
	add_child(lieu)
	moi = Node3D.new()
	add_child(moi)


# --- Mouvement --------------------------------------------------------------------------------------------------------------------

## Passe en douceur par des valeurs : [[instant, valeur], …]. `lance` : il est déjà en mouvement au début et à la fin.
static func cle(t: float, points: Array, lance := false) -> Variant:
	var n := points.size()
	if t <= points[0][0] and not lance:
		return points[0][1]
	if t >= points[n - 1][0] and not lance:
		return points[n - 1][1]
	var i := 0
	while i < n - 2 and t > points[i + 1][0]:
		i += 1
	var a: Array = points[i]
	var b: Array = points[i + 1]
	var h: float = b[0] - a[0]
	var pente := func(k: int) -> Variant:
		if k == 0 or k == n - 1:
			var q := 0 if k == 0 else n - 2
			var d: Variant = (points[q + 1][1] - points[q][1]) / (points[q + 1][0] - points[q][0])
			return d if lance else d * 0.0
		return (points[k + 1][1] - points[k - 1][1]) / (points[k + 1][0] - points[k - 1][0])
	var u := (t - float(a[0])) / h
	if u < 0.0 or u > 1.0:                                     # au-delà des bouts, il continue sur sa lancée
		var bout: Array = a if u < 0.0 else b
		return bout[1] + pente.call(i if u < 0.0 else i + 1) * (t - float(bout[0]))
	var u2 := u * u
	var u3 := u2 * u
	return a[1] * (2.0 * u3 - 3.0 * u2 + 1.0) + pente.call(i) * (h * (u3 - 2.0 * u2 + u)) + b[1] * (3.0 * u2 - 2.0 * u3) + pente.call(i + 1) * (h * (u3 - u2))


func hasard(t: float, canal: float) -> float:
	return _bruit.get_noise_2d(t, canal * 37.0)


## Le regard : l'œil en `oeil` vise `cible`. `marche` (0 à 1) balance la tête au rythme des pas ; `cadence` : pas par seconde.
func regarder(t: float, oeil: Vector3, cible: Vector3, marche := 0.0, cadence := 1.75, vivant := 1.0) -> void:
	var b := Basis.looking_at(cible - oeil, Vector3.UP)
	var p := t * cadence * PI
	oeil += b.x * sin(p) * 0.017 * marche + Vector3.UP * (-0.024 * absf(cos(p)) + 0.015) * marche
	var souffle := 0.0025 * sin(t * 1.6) * vivant
	oeil += Vector3(hasard(t * 1.1, 1.0) * 0.012, hasard(t * 1.1, 2.0) * 0.010 + souffle, hasard(t, 3.0) * 0.008) * vivant
	var e := Vector3(hasard(t * 1.6, 4.0) * 0.016, hasard(t * 1.4, 5.0) * 0.020, hasard(t, 6.0) * 0.010) * vivant
	e += Vector3(0.0035 * cos(p * 2.0), 0.0045 * sin(p), -0.0040 * sin(p)) * marche
	objectif.place = Transform3D(b * Basis.from_euler(e), oeil)
	moi.position = Vector3(oeil.x, lieu.sol(Vector2(oeil.x, oeil.z)), oeil.z)


# --- Lumière -----------------------------------------------------------------------------------------------------------------------

## Remplace l'éclairage des personnages. Chaque lampe : [d'où elle vient, couleur, force, ombre, flou de l'ombre en degrés].
func eclairer(ambiance: Color, force: float, lampes: Array[Array], portee := 14.0) -> void:
	for d: Node in lieu.get_children():
		if d is DirectionalLight3D:
			(d as DirectionalLight3D).visible = false
	for e: GeometryInstance3D in lieu.find_children("*", "GeometryInstance3D", true, false):
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # la lumière du décor est déjà peinte
	lieu.environnement.ambient_light_color = ambiance
	lieu.environnement.ambient_light_energy = force
	for l: Array in lampes:
		var d := DirectionalLight3D.new()
		add_child(d)
		d.look_at_from_position(l[0], Vector3.ZERO)
		d.light_color = l[1]
		d.light_energy = l[2]
		d.shadow_enabled = l[3]
		d.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		d.directional_shadow_max_distance = portee
		d.directional_shadow_fade_start = 1.0
		d.shadow_bias = 0.10
		d.shadow_normal_bias = 2.0
		d.shadow_blur = 1.0
		_lampes.append([d, d.basis, deg_to_rad(l[4])])


## À chaque prise, les lampes bougent un peu : la moyenne donne des ombres douces.
func balancer_les_lampes(s: int, n: int) -> void:
	_tours += 1
	for i in _lampes.size():
		var l := _lampes[i]
		var p := Objectif.disque((s * 5 + i * 3) % n, n, _tours * 0.0) * float(l[2])
		(l[0] as DirectionalLight3D).basis = (l[1] as Basis) * Basis.from_euler(Vector3(p.x, p.y, 0.0))


# --- Poussière d'or -------------------------------------------------------------------------------------------------------------------

static func point_doux() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1))
	g.set_color(1, Color(0, 0, 0))
	g.add_point(0.35, Color(0.42, 0.42, 0.42))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


const GRAINS := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D point : filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(1.0, 0.66, 0.30);
uniform float force = 1.0;
uniform float derive = 0.0;
varying float vie;
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float a = INSTANCE_CUSTOM.x * 6.283;
	c += derive * vec3(sin(TIME * 0.31 + a) + 0.4 * sin(TIME * 0.83 + a * 3.0), 0.6 * sin(TIME * 0.23 + a * 5.0) + TIME * 0.05 * (INSTANCE_CUSTOM.y - 0.35), cos(TIME * 0.27 + a * 2.0));
	vec4 v = VIEW_MATRIX * vec4(c, 1.0);
	float taille = INSTANCE_CUSTOM.z * 0.01;
	vie = INSTANCE_CUSTOM.w * mix(1.0, 0.55 + 0.45 * sin(TIME * (1.0 + 2.0 * INSTANCE_CUSTOM.y) + a * 7.0), step(0.0001, derive)) * smoothstep(0.12, 0.45, -v.z);
	POSITION = PROJECTION_MATRIX * (v + vec4(VERTEX.xy * taille, 0.0, 0.0));
}
void fragment() {
	float p = texture(point, UV).r;
	ALBEDO = teinte * p * force * vie;
}"""


func _grains(nombre: int, force: float, derive: float) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = nombre
	var e := MultiMeshInstance3D.new()
	e.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = GRAINS
	m.set_shader_parameter("point", point_doux())
	m.set_shader_parameter("force", force)
	m.set_shader_parameter("derive", derive)
	e.material_override = m
	e.layers = Lieu.COUCHE_SANS_REFLET
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 40, 120))
	add_child(e)
	return mm


## Des grains d'or en suspension dans une boîte ; `gros` : leur taille en centimètres.
func poussiere(boite: AABB, nombre: int, gros := 0.7, force := 1.3) -> void:
	var mm := _grains(nombre, force, 0.12)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in nombre:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, boite.position + Vector3(r.randf(), r.randf(), r.randf()) * boite.size))
		mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), gros * r.randf_range(0.4, 1.5), r.randf_range(0.25, 1.0)))


# --- Papillons ---------------------------------------------------------------------------------------------------------------------------

## Un papillon d'or qui vole, et la poudre de lumière qu'il laisse derrière lui.
class Papillon extends Node3D:
	var ailes: Array[Node3D] = []
	var matiere: ShaderMaterial
	var trainee: MultiMesh
	var lueur: MultiMesh
	var halo := 0.0
	var _grains: Array[Array] = []
	var _reste := 0.0
	var _tour := 0
	var _alea := RandomNumberGenerator.new()

	func _init(envergure: float) -> void:
		matiere = ShaderMaterial.new()
		matiere.shader = Shader.new()
		matiere.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic;
uniform float force = 1.35;
void fragment() {
	vec4 t = texture(image, UV);
	if (t.a < 0.45) discard;
	vec3 c = t.rgb * mix(vec3(0.80, 0.34, 0.12), vec3(1.15, 0.86, 0.52), smoothstep(0.12, 0.75, t.g));
	float biais = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = c * force * (1.0 + 0.55 * biais) + vec3(1.0, 0.55, 0.18) * biais * biais * 0.25;
}"""
		matiere.set_shader_parameter("image", load("res://textures/papillon.png"))
		for s: float in [1.0, -1.0]:                          # chaque aile, et sa courbure
			var a := Node3D.new()
			var e := MeshInstance3D.new()
			e.mesh = Objets.nappe(func(u: float, v: float) -> Vector3:
				return Vector3(u * 0.5 * s, (0.475 - 0.95 * v), 0.10 * u * u - 0.03 * u) * envergure, 10, 8)
			var t := (e.mesh as ArrayMesh).surface_get_arrays(0)
			var uv: PackedVector2Array = t[Mesh.ARRAY_TEX_UV]
			for i in uv.size():
				uv[i].x = 0.5 + 0.5 * uv[i].x * s
			t[Mesh.ARRAY_TEX_UV] = uv
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
			e.mesh = m
			e.material_override = matiere
			e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.add_child(e)
			add_child(a)
			ailes.append(a)
		var corps := MeshInstance3D.new()
		var k := CapsuleMesh.new()
		k.radius = envergure * 0.022
		k.height = envergure * 0.42
		k.radial_segments = 12
		corps.mesh = k
		corps.position.z = envergure * 0.012
		var mc := StandardMaterial3D.new()
		mc.albedo_color = Color(0.30, 0.13, 0.05)
		mc.emission_enabled = true
		mc.emission = Color(0.36, 0.16, 0.05)
		corps.material_override = mc
		corps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(corps)

	## `angle` des ailes : 0 à plat, 1,4 fermées au-dessus du dos.
	func battre(angle: float) -> void:
		ailes[0].rotation.y = -angle
		ailes[1].rotation.y = angle

	## Il va en `p`, la tête vers `cap`, le dos vers `dos`.
	func voler(p: Vector3, cap: Vector3, dos: Vector3) -> void:
		var y := cap.normalized()
		var x := y.cross(dos).normalized()
		global_transform = Transform3D(Basis(x, y, x.cross(y)), p)

	func semer(dt: float, debit: float, oeil: Vector3, etale := 0.02) -> void:
		if lueur:
			lueur.set_instance_transform(0, Transform3D(Basis.IDENTITY, global_position))
			lueur.set_instance_custom_data(0, Color(0, 0, 100.0 * halo * maxf(1.0, global_position.distance_to(oeil) * 0.30), 1.0))
		if trainee == null:
			return
		_reste += dt * debit
		while _reste >= 1.0:
			_reste -= 1.0
			var h := Vector3(_alea.randfn(), _alea.randfn(), _alea.randfn())
			var g := [global_position + h * etale, h * 0.05 + Vector3(0, -0.05, 0), 0.0, _alea.randf_range(0.8, 2.2), _alea.randf()]
			if _grains.size() < trainee.instance_count:
				_grains.append(g)
			else:
				_grains[_tour % trainee.instance_count] = g
				_tour += 1
		for i in _grains.size():
			var g := _grains[i]
			g[2] += dt
			g[0] += (g[1] as Vector3) * dt
			var v := clampf(1.0 - float(g[2]) / float(g[3]), 0.0, 1.0)
			trainee.set_instance_transform(i, Transform3D(Basis.IDENTITY, g[0]))
			var loin := maxf(1.0, (g[0] as Vector3).distance_to(oeil) * 0.45)
			trainee.set_instance_custom_data(i, Color(g[4], g[4], (0.25 + 0.75 * v) * (0.7 + 0.8 * float(g[4])) * loin, v * (0.6 + 0.4 * sin(float(g[2]) * 13.0 + float(g[4]) * 20.0))))


func papillon(envergure := 0.09, grains := 0, halo := 0.0) -> Papillon:
	var p := Papillon.new(envergure)
	add_child(p)
	if halo > 0.0:                                             # une lueur douce, pour qu'on le suive de loin
		p.lueur = _grains(1, 0.55, 0.0)
		p.halo = halo
	if grains > 0:
		p.trainee = _grains(grains, 1.5, 0.0)
		for i in grains:
			p.trainee.set_instance_custom_data(i, Color(0, 0, 0, 0))
	return p


## Un papillon qui flâne autour d'un point, dans sa boucle à lui.
func flaner(p: Papillon, t: float, centre: Vector3, ampleur: Vector3, graine: float, vitesse := 1.0) -> void:
	var ou_est := func(u: float) -> Vector3:
		return centre + Vector3(sin(u * 0.71 + graine) + 0.35 * sin(u * 1.9 + graine * 2.0), 0.8 * sin(u * 0.93 + graine * 3.0) + 0.25 * sin(u * 3.1), cos(u * 0.63 + graine * 1.7) + 0.3 * cos(u * 2.1)) * ampleur
	var u := t * vitesse
	var a: Vector3 = ou_est.call(u)
	var cap: Vector3 = (ou_est.call(u + 0.05) as Vector3) - a
	cap.y += cap.length() * 0.35
	p.voler(a, cap, Vector3.UP)
	p.battre(0.55 + 0.75 * sin(t * (17.0 + 3.0 * sin(graine)) + graine))


# --- Acteurs -----------------------------------------------------------------------------------------------------------------------------

var niham: Personnage
var _visage: MeshInstance3D
var _pose := Pose.new()


func faire_venir_niham(p: Vector3, lacet: float) -> void:
	niham = Personnage.creer("niham")
	niham.position = p
	niham.rotation.y = lacet
	add_child(niham)
	_visage = Acteurs.habiller_niham(niham)


## Ses yeux et sa bouche ; `clins` : les instants où elle cligne.
func animer_visage(t: float, sourire: float, clins: Array) -> void:
	var c := 0.0
	for k: float in clins:
		var d := t - k
		if d > -0.07 and d < 0.17:
			c = maxf(c, smoothstep(-0.07, 0.0, d) if d < 0.0 else smoothstep(0.17, 0.03, d))
	Acteurs.visage(_visage, c, sourire, Scenario.levres(nom, t) * 0.75)


## Le milieu de son visage. (Quand elle joue une attitude, les os lus ici sont ceux d'avant l'attitude : on part de sa place.)
func son_visage() -> Vector3:
	if niham.geste.mene():
		return niham.global_transform * Vector3(0.0, niham.squelette.get_bone_global_rest(niham.squelette.find_bone("mixamorig_Head")).origin.y * niham.squelette.scale.y + 0.045, 0.10)
	return niham.haut_de_la_tete() * Vector3(0.0, -0.08, 0.10)


## Tournée vers la caméra : lacet et inclinaison de sa tête, dans son repère, pour nous regarder.
func vers_moi() -> Vector2:
	var tete := son_visage()
	var d := niham.global_basis.inverse() * (objectif.place.origin - tete)
	return Vector2(atan2(d.x, d.z), -atan2(d.y, Vector2(d.x, d.z).length()))


## Un membre des LIFE ou un habitant, debout.
func membre(qui: String, p: Vector3, lacet: float) -> Personnage:
	var m := Personnage.creer(qui)
	m.position = p
	m.rotation.y = lacet
	add_child(m)
	return m


func habitant(p: Vector3, femme: bool, graine: int, lacet: float, robe := Color(0, 0, 0, 0)) -> Habitant:
	var h := Habitant.creer(femme, graine, robe)
	h.position = p
	h.rotation.y = lacet
	h.lieu = lieu
	h.attention = moi
	add_child(h)
	return h


## Une nappe de lumière chaude, tournée vers la caméra : la clarté du jardin dans l'embrasure d'une porte.
func clarte(p: Vector3, taille: float, force: float, teinte := Color(1.0, 0.62, 0.36)) -> void:
	var mm := _grains(1, force, 0.0)
	mm.set_instance_transform(0, Transform3D(Basis.IDENTITY, p))
	mm.set_instance_custom_data(0, Color(0, 0, taille * 100.0, 1.0))
	var e: MultiMeshInstance3D = get_child(get_child_count() - 1)
	(e.material_override as ShaderMaterial).set_shader_parameter("teinte", teinte)
