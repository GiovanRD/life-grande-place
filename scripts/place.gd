class_name Place
extends Node3D
## La Grande Place : assemble le décor construit par outils/batir.gd, ses matières, les eaux, les papillons d'or,
## le ciel et le reflet du sol. Rien n'est calculé ici, tout est lu dans decor/ et textures/.

const COUCHE_DECOR := 1        # vu par la caméra et par le reflet
const COUCHE_SANS_REFLET := 2  # sol, eau, petites choses

var soleil: DirectionalLight3D
var environnement: Environment
var reflet: SubViewport

var _camera_reflet: Camera3D
var _matieres := {}
var _bruit: Texture2D


func _ready() -> void:
	_bruit = load("res://textures/bruit.png")
	_faire_reflet()
	_faire_ciel()
	for fichier in ResourceLoader.list_directory("res://decor/"):
		if not fichier.ends_with(".res") or fichier == "lumiere_sol.res":
			continue
		var nom := fichier.get_basename()
		var m := MeshInstance3D.new()
		m.name = nom.replace("-", "_")
		m.mesh = load("res://decor/" + fichier)
		m.material_override = _matiere("lueur" if nom == "lueurs" else nom.get_slice("-", 1), nom.get_slice("-", 0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nom in ["collines-feuillage", "collines-colline", "massifs-terre", "place-bois"]:
			m.layers = COUCHE_SANS_REFLET
		if nom == "lueurs":
			m.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 60, 120))
		add_child(m)
	_faire_sol()
	_faire_eaux()
	_faire_papillons()


# --- Matières -------------------------------------------------------------------------------------------------------

func _shader(nom: String, reglages: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % nom)
	for r: String in reglages:
		m.set_shader_parameter(r, reglages[r])
	return m


func _pierre(image: String, echelle: float, teinte: Color, relief := 0.6, lustre := 0.1, gain := 1.0, doux := 0.0, blanc := 0.0) -> ShaderMaterial:
	return _shader("pierre", {"image": load("res://textures/%s.png" % image), "relief": load("res://textures/%s_relief.png" % image),
		"echelle": echelle, "teinte": teinte, "force_relief": relief, "lustre": lustre, "gain": gain, "doux": doux, "blanc": blanc})


func _matiere(nom: String, section := "") -> ShaderMaterial:
	var cle := nom + ("_loin" if section == "collines" else "")
	if not _matieres.has(cle):
		_matieres[cle] = _creer(cle)
	return _matieres[cle]


func _creer(nom: String) -> ShaderMaterial:
	match nom:
		"marbre": return _pierre("marbre", 0.25, Color(1.0, 0.98, 0.96), 0.5, 0.1, 1.06, 0.6, 0.55)
		"toit": return _pierre("marbre", 0.25, Color(1.0, 0.98, 0.98), 0.3, 0.15, 1.12, 0.8, 0.6)
		"doree": return _pierre("marbre", 0.5, Color(0.84, 0.70, 0.58), 0.6, 0.2, 0.92, 0.3, 0.3)
		"vasque": return _pierre("marbre", 0.5, Color(0.36, 0.23, 0.22), 0.6, 0.4, 0.75, 0.3)
		"roche": return _pierre("roche", 0.17, Color(1.0, 0.90, 0.98), 1.2, 0.05, 2.0)
		"colline_loin": return _pierre("roche", 0.4, Color(0.30, 0.34, 0.26), 0.4, 0.0)
		"terre": return _pierre("roche", 0.8, Color(0.26, 0.18, 0.2), 0.6, 0.0)
		"ardoise": return _pierre("roche", 0.5, Color(0.40, 0.31, 0.33), 0.5, 0.2)
		"bois": return _pierre("roche", 1.4, Color(1.0, 0.72, 0.46), 0.5, 0.15, 1.7, 0.2)
		"ecorce": return _pierre("roche", 1.1, Color(0.46, 0.34, 0.40), 1.0, 0.05)
		"lettre": return _pierre("marbre", 0.5, Color(1.0, 0.84, 0.58), 0.2, 0.2, 1.35)
		"or": return _shader("metal", {})
		"coupole": return _shader("metal", {"teinte": Color(0.92, 0.80, 0.42), "creux": Color(0.34, 0.22, 0.10), "eclat": 1.0})
		"bronze": return _shader("metal", {"teinte": Color(0.50, 0.33, 0.24), "creux": Color(0.09, 0.05, 0.08), "eclat": 0.48})
		"aile": return _shader("verre", {"image": load("res://textures/aile.png"), "bruit": _bruit, "teinte": Color(1.0, 0.72, 0.68), "force": 1.0, "coeur": Vector2(0.55, 0.62), "halo": 0.25})
		"vitrail": return _shader("verre", {"image": load("res://textures/vitrail.png"), "bruit": _bruit, "teinte": Color(1.0, 0.70, 0.54), "force": 0.56, "coeur": Vector2(0.5, 0.42), "halo": 0.45})
		"fleche": return _shader("verre", {"image": load("res://textures/fleche.png"), "bruit": _bruit, "teinte": Color(1.0, 0.62, 0.50), "force": 0.62, "coeur": Vector2(0.5, 0.75), "halo": 0.2})
		"vitre": return _shader("verre", {"image": load("res://textures/fleche.png"), "bruit": _bruit, "force": 1.0, "coeur": Vector2(0.5, 0.9), "halo": 0.7})
		"vitre_lampe": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.54, 0.28), "force": 1.05, "halo": 0.9})
		"cristal": return _shader("cristal", {"bruit": _bruit})
		"banniere": return _shader("etoffe", {"image": load("res://textures/banniere.png")})
		"feuillage": return _shader("feuillage", {"image": load("res://textures/feuillage.png")})
		"feuillage_loin": return _shader("feuillage", {"image": load("res://textures/feuillage.png"), "gain": 1.5, "vent": 0.5, "teinte": Color(0.74, 0.92, 0.62)})
		"lueur": return _shader("lueur", {})
	push_error("Matière inconnue : " + nom)
	return null


## Un verre lisse, sans dessin (lanternes).
static func _uni() -> Texture2D:
	var i := Image.create(4, 4, false, Image.FORMAT_RGB8)
	i.fill(Color(1.0, 0.93, 0.82))
	return ImageTexture.create_from_image(i)


# --- Ciel et lumière des personnages -----------------------------------------------------------------------------------

func _faire_ciel() -> void:
	environnement = Environment.new()
	var ciel := Sky.new()
	ciel.sky_material = _shader("ciel", {"image": load("res://textures/ciel.png"), "decalage": 0.0})
	ciel.radiance_size = Sky.RADIANCE_SIZE_32
	ciel.process_mode = Sky.PROCESS_MODE_QUALITY
	environnement.background_mode = Environment.BG_SKY
	environnement.sky = ciel
	environnement.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environnement.ambient_light_color = Color(0.66, 0.50, 0.86)
	environnement.ambient_light_energy = 0.75
	environnement.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environnement.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = environnement
	add_child(we)
	# Le décor a sa lumière cuite : ces deux lampes n'éclairent que les personnages.
	soleil = DirectionalLight3D.new()
	soleil.look_at_from_position(Vector3(5.2, 4.2, 7.4), Vector3.ZERO)
	soleil.light_color = Color(1.0, 0.72, 0.52)
	soleil.light_energy = 0.9
	add_child(soleil)
	var fontaine := DirectionalLight3D.new()        # contre-jour doré venu du palais
	fontaine.look_at_from_position(Vector3(3.0, 3.4, -8.0), Vector3.ZERO)
	fontaine.light_color = Color(1.0, 0.58, 0.26)
	fontaine.light_energy = 1.3
	add_child(fontaine)


# --- Sol et reflet --------------------------------------------------------------------------------------------------------

func _faire_reflet() -> void:
	reflet = SubViewport.new()
	reflet.name = "Reflet"
	reflet.size = Vector2i(512, 256)
	reflet.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	reflet.positional_shadow_atlas_size = 0
	add_child(reflet)
	_camera_reflet = Camera3D.new()
	_camera_reflet.cull_mask = COUCHE_DECOR
	reflet.add_child(_camera_reflet)


## La caméra du reflet : la même, retournée sous le sol. (Le sol lit son image tête en bas.)
func _process(_d: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var t := c.global_transform
	var avant := -t.basis.z
	var dessous := Vector3(t.origin.x, -maxf(t.origin.y, 0.05), t.origin.z)
	_camera_reflet.look_at_from_position(dessous, dessous + Vector3(avant.x, -avant.y, avant.z), Vector3.UP)
	_camera_reflet.fov = c.fov
	_camera_reflet.near = c.near
	_camera_reflet.far = 120.0


func taille_reflet(hauteur: int) -> void:
	var v := get_viewport().get_visible_rect().size
	reflet.size = Vector2i(maxi(int(hauteur * v.x / maxf(v.y, 1.0)), 2), hauteur)


func _faire_sol() -> void:
	var m := MeshInstance3D.new()
	m.name = "Sol"
	m.mesh = _disque(96)
	m.layers = COUCHE_SANS_REFLET
	m.material_override = _shader("sol", {"image": load("res://textures/dalles.png"), "relief": load("res://textures/dalles_relief.png"),
		"lumiere": load("res://decor/lumiere_sol.res"), "rosace": load("res://textures/rosace.png"), "reflet": reflet.get_texture()})
	add_child(m)


func _disque(n: int) -> ArrayMesh:
	var v := PackedVector3Array([Vector3.ZERO])
	var idx := PackedInt32Array()
	for i in n:
		var a := TAU * i / n
		var rz := Plan.BORD_Z_PALAIS if cos(a) < 0.0 else Plan.BORD_Z_JARDIN
		v.append(Vector3(sin(a) * Plan.BORD_X, 0, cos(a) * rz))
		idx.append_array([0, 1 + (i + 1) % n, 1 + i])
	return _en_maillage(v, PackedVector2Array(), idx)


func _en_maillage(v: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = v
	if not uv.is_empty():
		t[Mesh.ARRAY_TEX_UV] = uv
	t[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return m


# --- Eaux -----------------------------------------------------------------------------------------------------------------

func _faire_eaux() -> void:
	var canal := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(90, 90)
	canal.mesh = plan
	canal.position = Vector3(0, -0.45, 0)
	canal.layers = COUCHE_SANS_REFLET
	canal.material_override = _shader("eau", {"bruit": _bruit, "reflet": reflet.get_texture()})
	add_child(canal)
	var bassin := MeshInstance3D.new()
	var disque := CylinderMesh.new()
	disque.top_radius = Plan.FONTAINE_BASSIN - 0.35
	disque.bottom_radius = disque.top_radius
	disque.height = 0.02
	disque.cap_bottom = false
	bassin.mesh = disque
	bassin.position.y = 1.4
	bassin.material_override = _shader("eau", {"bruit": _bruit, "reflet": _bruit, "a_reflet": 0.0, "fond": Color(0.46, 0.36, 0.78), "ecume": 0.35})
	add_child(bassin)
	# Rideaux des vasques : ils s'écartent en tombant.
	_rideau(2.97, 3.05, 1.42, 1.15, _shader("chute", {"bruit": _bruit, "debit": 0.40, "force": 1.0, "jets": 4.2, "haut": Color(0.80, 0.78, 1.0), "bas": Color(0.96, 0.88, 1.0)}))
	_rideau(1.79, 4.06, 3.08, 0.75, _shader("chute", {"bruit": _bruit, "debit": 0.40, "force": 1.0, "jets": 4.8, "haut": Color(0.80, 0.78, 1.0), "bas": Color(0.96, 0.88, 1.0)}))
	# Cascades : terrasse, puis derrière les viaducs.
	var cascade := _shader("chute", {"bruit": _bruit, "debit": 0.66, "force": 0.85, "vitesse": 0.4, "haut": Color(0.42, 0.48, 0.95), "bas": Color(0.92, 0.80, 1.0)})
	for x: float in [17.0, -16.7]:
		_cascade(Vector3(x, 5.2, Plan.Z_TERRASSE + 0.7), 3.6, 5.7, 0.0, cascade)
	# Ces deux-là se voient dans les arches de gauche depuis l'arrivée ; les autres bordent la promenade.
	_cascade(Vector3(-28.9, 5.0, -15.4), 2.2, 5.6, 0.62, cascade)
	_cascade(Vector3(-25.0, 5.0, -25.4), 2.2, 5.6, 0.45, cascade)
	for points: Array[Vector2] in [Plan.VIADUC_GAUCHE, Plan.VIADUC_DROIT]:
		for t: float in [0.30, 0.56]:
			var v := Plan.viaduc(points, t)
			var p: Vector2 = v[0] + v[1] * 8.2
			_cascade(Vector3(p.x, 6.0, p.y), 2.4, 6.6, atan2(-v[1].x, -v[1].y), cascade)
	_embruns()


func _rideau(r: float, haut: float, bas: float, ecart: float, m: ShaderMaterial) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var nc := 56
	var nh := 8
	for j in nh + 1:
		var t := float(j) / nh
		for i in nc + 1:
			var a := TAU * i / nc
			var rr := r + ecart * sqrt(t) * 0.75
			v.append(Vector3(sin(a) * rr, haut + 0.05 * sin(PI * minf(t * 3.0, 1.0)) - (haut - bas) * t, cos(a) * rr))
			uv.append(Vector2(a * r, t))
	for j in nh:
		for i in nc:
			var k := j * (nc + 1) + i
			idx.append_array([k, k + 1, k + nc + 2, k, k + nc + 2, k + nc + 1])
	var e := MeshInstance3D.new()
	e.mesh = _en_maillage(v, uv, idx)
	e.material_override = m
	add_child(e)


func _cascade(p: Vector3, largeur: float, hauteur: float, lacet: float, m: ShaderMaterial) -> void:
	for couche in 2:
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		var nc := 8
		var nh := 8
		for j in nh + 1:
			var t := float(j) / nh
			for i in nc + 1:
				var x := (float(i) / nc - 0.5) * largeur * (1.0 - 0.12 * couche)
				v.append(Vector3(x, -hauteur * t, 0.35 * couche + 0.9 * sqrt(t) + 0.12 * sin(i * 1.9 + couche * 2.0)))
				uv.append(Vector2(x + couche * 3.7 + p.x, t))
		for j in nh:
			for i in nc:
				var k := j * (nc + 1) + i
				idx.append_array([k, k + 1, k + nc + 2, k, k + nc + 2, k + nc + 1])
		var e := MeshInstance3D.new()
		e.mesh = _en_maillage(v, uv, idx)
		e.material_override = m
		e.position = p
		e.rotation.y = lacet
		add_child(e)


## Brume lumineuse au pied des chutes : quelques grands halos dans la même matière que les ampoules.
func _embruns() -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var halos: Array[Array] = []
	for k in 12:
		var a := TAU * k / 12.0
		halos.append([Vector3(sin(a) * 4.2, 1.75, cos(a) * 4.2), 1.05, Color(0.95, 0.55, 1.0) * 0.26])
	for k in 8:
		var a := TAU * k / 8.0
		halos.append([Vector3(sin(a) * 2.5, 3.65, cos(a) * 2.5), 0.8, Color(1.0, 0.55, 0.95) * 0.24])
	halos.append([Vector3(0, 2.8, -1.5), 4.4, Color(0.62, 0.30, 0.95) * 0.34])
	halos.append([Vector3(0, 4.4, 0), 2.2, Color(0.95, 0.45, 0.8) * 0.26])
	for p: Array in Plan.PAPILLONS:       # chaque papillon d'or rayonne un peu
		halos.append([(p[0] as Vector3) + Vector3(0, 0, 0.12), p[1] * 0.62, Color(1.0, 0.48, 0.14) * 0.34])
	for x: float in [17.0, -16.7]:
		halos.append([Vector3(x, 0.3, Plan.Z_TERRASSE + 1.9), 1.9, Color(0.8, 0.72, 1.0) * 0.28])
	for h in halos:
		var o := v.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(h[0])
			uv.append(q)
			uv2.append(Vector2(h[1], fmod(o * 0.0618, 1.0)))
			c.append(h[2])
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = v
	t[Mesh.ARRAY_TEX_UV] = uv
	t[Mesh.ARRAY_TEX_UV2] = uv2
	t[Mesh.ARRAY_COLOR] = c
	t[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	var e := MeshInstance3D.new()
	e.mesh = m
	e.material_override = _shader("brume", {})
	e.custom_aabb = AABB(Vector3(-25, -2, -30), Vector3(50, 15, 45))
	add_child(e)


# --- Papillons d'or ----------------------------------------------------------------------------------------------------------

## Une grille plate de deux moitiés, pour que les ailes se plient au milieu.
static func maillage_papillon() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for x in 3:
		for y in 2:
			v.append(Vector3(x - 1, 0.95 - y * 2.0, 0) * 0.5)
			uv.append(Vector2(x * 0.5, y))
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = v
	t[Mesh.ARRAY_TEX_UV] = uv
	t[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 1, 2, 3, 2, 4, 3, 3, 4, 5])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return m


func _faire_papillons() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = maillage_papillon()
	mm.instance_count = Plan.PAPILLONS.size()
	for i in Plan.PAPILLONS.size():
		var p: Array = Plan.PAPILLONS[i]
		var b := Basis.from_euler(Vector3(deg_to_rad(p[3]), deg_to_rad(p[2]), 0)).scaled(Vector3.ONE * p[1])
		mm.set_instance_transform(i, Transform3D(b, p[0]))
		mm.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), 0, 0))
	var e := MultiMeshInstance3D.new()
	e.name = "PapillonsOr"
	e.multimesh = mm
	e.material_override = _shader("papillon", {"image": load("res://textures/papillon.png"), "amplitude": 0.10, "repos": 0.30, "force": 1.0})
	add_child(e)
