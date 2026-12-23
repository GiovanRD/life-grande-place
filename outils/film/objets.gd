extends RefCounted
## Les objets du film : la tenue papillon sur son mannequin, le guéridon, le coussin, les pièces et la lettre.

const D := "res://outils/film/modeles/"
const Acteurs := preload("res://outils/film/acteurs.gd")
const LETTRE := Vector2(0.150, 0.210)
const PRUNE := Color(0.30, 0.05, 0.36)
const OR := Color(1.0, 0.70, 0.30)


static func matiere(teinte: Color, reglages := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://outils/film/objet.gdshader")
	var blanc := Image.create(4, 4, false, Image.FORMAT_RGB8)
	blanc.fill(Color.WHITE)
	m.set_shader_parameter("image", ImageTexture.create_from_image(blanc))
	m.set_shader_parameter("teinte", teinte)
	for r: String in reglages:
		m.set_shader_parameter(r, reglages[r])
	return m


static func or_() -> ShaderMaterial:
	return matiere(OR, {"metal": 1.0, "rugueux": 0.28})


## Une grille : f(u, v) donne la place de chaque point ; les normales suivent la surface.
static func nappe(f: Callable, nu: int, nv: int, envers := false) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var e := 0.0008
	for j in nv + 1:
		for i in nu + 1:
			var a := float(i) / nu
			var b := float(j) / nv
			var du: Vector3 = (f.call(a + e, b) as Vector3) - (f.call(a - e, b) as Vector3)
			var dv: Vector3 = (f.call(a, b + e) as Vector3) - (f.call(a, b - e) as Vector3)
			v.append(f.call(a, b))
			var k := du.cross(dv) if envers else dv.cross(du)
			n.append(k.normalized() if k.length_squared() > 1e-16 else Vector3.UP)
			uv.append(Vector2(a, b))
	for j in nv:
		for i in nu:
			var o := j * (nu + 1) + i
			idx.append_array([o, o + nu + 1, o + 1, o + 1, o + nu + 1, o + nu + 2] if envers else [o, o + 1, o + nu + 1, o + 1, o + nu + 2, o + nu + 1])
	return Lieu._en_maillage(v, uv, idx, PackedVector2Array(), PackedColorArray(), n)


## Pièce tournée : profil (rayon, hauteur), de bas en haut.
static func tour(profil: Array[Vector2], cotes := 64) -> ArrayMesh:
	var p := profil
	return nappe(func(a: float, b: float) -> Vector3:
		var x := clampf(b, 0.0, 1.0) * (p.size() - 1)
		var i := mini(int(x), p.size() - 2)
		var q := p[i].lerp(p[i + 1], x - i)
		return Vector3(sin(a * TAU) * q.x, q.y, cos(a * TAU) * q.x), cotes, (p.size() - 1) * 3, true)


static func poser(parent: Node3D, m: Mesh, matiere_: Material, p := Vector3.ZERO, b := Basis.IDENTITY, ombre := true) -> MeshInstance3D:
	var e := MeshInstance3D.new()
	e.mesh = m
	e.material_override = matiere_
	e.transform = Transform3D(b, p)
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(e)
	return e


# --- Le guéridon ------------------------------------------------------------------------------------------------------------

## Un guéridon de marbre et d'or, son coussin de velours. Le dessus du coussin est à `HAUT`.
const HAUT := 0.955

static func gueridon() -> Node3D:
	var n := Node3D.new()
	var marbre := matiere(Color(0.93, 0.84, 0.80), {"image": load("res://textures/marbre_veine.png"), "rugueux": 0.25, "a_plat": 1.1})
	var dore := or_()
	poser(n, tour([Vector2(0.0, 0.855), Vector2(0.40, 0.855), Vector2(0.425, 0.868), Vector2(0.425, 0.888), Vector2(0.41, 0.90), Vector2(0.0, 0.90)] as Array[Vector2], 72), marbre)
	poser(n, tour([Vector2(0.427, 0.872), Vector2(0.434, 0.878), Vector2(0.427, 0.884)] as Array[Vector2], 72), dore)
	poser(n, tour([Vector2(0.24, 0.0), Vector2(0.25, 0.03), Vector2(0.19, 0.055), Vector2(0.07, 0.085), Vector2(0.045, 0.16), Vector2(0.075, 0.26), Vector2(0.085, 0.36), Vector2(0.05, 0.46), Vector2(0.035, 0.60), Vector2(0.045, 0.72), Vector2(0.11, 0.82), Vector2(0.20, 0.858)] as Array[Vector2], 48), dore)
	var velours := matiere(PRUNE, {"velours": 1.1, "rugueux": 0.9})
	var coussin := func(bas: bool) -> Callable:
		return func(a: float, b: float) -> Vector3:
			var x := clampf(a, 0.0, 1.0) * 2.0 - 1.0
			var z := clampf(b, 0.0, 1.0) * 2.0 - 1.0
			var h := pow(maxf((1.0 - pow(absf(x), 4.0)) * (1.0 - pow(absf(z), 4.0)), 0.0), 0.5)
			var creux := 0.010 * exp(-(x * x + z * z) * 1.5)
			var pince := 1.0 - 0.07 * (1.0 - absf(x * z)) * maxf(absf(x), absf(z))
			return Vector3(x * 0.275 * pince, 0.928 + (-0.022 * h if bas else 0.040 * h - creux), z * 0.205 * pince)
	poser(n, nappe(coussin.call(false), 40, 32), velours)
	poser(n, nappe(coussin.call(true), 24, 20, true), velours)
	for x: float in [-1.0, 1.0]:                              # un gland d'or à chaque coin
		for z: float in [-1.0, 1.0]:
			var c := Vector3(x * 0.268, 0.928, z * 0.200)
			poser(n, tour([Vector2(0.0, 0.012), Vector2(0.009, 0.008), Vector2(0.010, 0.0), Vector2(0.006, -0.007), Vector2(0.011, -0.013), Vector2(0.013, -0.028), Vector2(0.0, -0.028)] as Array[Vector2], 20), dore, c)
	return n


# --- Les pièces ----------------------------------------------------------------------------------------------------------------

## Une pièce LIFE, 58 mm de large : le papillon en relief des deux côtés. Elle est couchée, sa face vers +Y.
static func piece() -> Node3D:
	var n := Node3D.new()
	var im := Image.load_from_file(D + "piece_relief.png")
	im.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	im.resize(300, 300, Image.INTERPOLATE_BILINEAR)
	im.convert(Image.FORMAT_L8)
	var o := im.get_data()
	var r := 0.029
	var hauteur := func(p: Vector2) -> float:
		var q := ((p / r) * 0.5 + Vector2(0.5, 0.5)) * 299.0
		var x := clampi(int(q.x), 0, 298)
		var y := clampi(int(q.y), 0, 298)
		var f := (q - Vector2(x, y)).clamp(Vector2.ZERO, Vector2.ONE)
		return lerpf(lerpf(o[y * 300 + x], o[y * 300 + x + 1], f.x), lerpf(o[(y + 1) * 300 + x], o[(y + 1) * 300 + x + 1], f.x), f.y) / 255.0
	var face := func(a: float, b: float) -> Vector3:
		var ray := clampf(b, 0.0, 1.0) * r * 0.985
		var p := Vector2(sin(a * TAU), cos(a * TAU)) * ray
		return Vector3(p.x, 0.0012 + 0.0011 * (float(hauteur.call(p)) - 0.3), p.y)
	var m := nappe(face, 220, 120)
	# Les creux sont plus sombres : la couleur se lit dans l'image du relief.
	var c := Image.create(512, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var h := float(o[(y * 300 / 512) * 300 + x * 300 / 512]) / 255.0
			c.set_pixel(x, y, Color(0.80, 0.70, 0.56).lerp(Color.WHITE, smoothstep(0.25, 0.70, h)))
	c.generate_mipmaps()
	var a := (m as ArrayMesh).surface_get_arrays(0)
	var uv := PackedVector2Array()
	for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
		uv.append(Vector2(p.x, p.z) / r * 0.5 + Vector2(0.5, 0.5))
	a[Mesh.ARRAY_TEX_UV] = uv
	m = ArrayMesh.new()
	(m as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var dore := matiere(Color(1.0, 0.72, 0.30), {"metal": 1.0, "rugueux": 0.24, "lueur": 0.40, "image": ImageTexture.create_from_image(c)})
	poser(n, m, dore)
	poser(n, m, dore, Vector3.ZERO, Basis(Vector3.BACK, PI))
	poser(n, tour([Vector2(r * 0.985, -0.0018), Vector2(r, -0.0012), Vector2(r, 0.0012), Vector2(r * 0.985, 0.0018)] as Array[Vector2], 96), or_())
	return n


# --- La lettre --------------------------------------------------------------------------------------------------------------------

## Une feuille de parchemin à peine bombée ; son nœud est au milieu, elle regarde vers +Z. Cachet de cire et ruban en bas.
static func lettre() -> Node3D:
	var n := Node3D.new()
	var image := Acteurs.image("lettre")
	var feuille := func(a: float, b: float) -> Vector3:
		var x := a - 0.5
		var y := 0.5 - b
		return Vector3(x * LETTRE.x, y * LETTRE.y, 0.007 * (1.0 - 4.0 * x * x) * 0.5 - 0.004 * y * y * 4.0 + 0.0012 * sin(a * 7.0 + b * 5.0))
	poser(n, nappe(feuille, 32, 40), matiere(Color(0.80, 0.78, 0.76), {"image": image, "rugueux": 0.9}))
	var cire := matiere(Color(0.46, 0.05, 0.30), {"rugueux": 0.22, "velours": 0.25})
	var c := Vector3(0.0, -0.0975, 0.0035)
	poser(n, nappe(func(a: float, b: float) -> Vector3:
		var r := clampf(b, 0.0, 1.0)
		var bord := 0.0125 * (1.0 + 0.055 * sin(a * TAU * 5.0 + 0.7) + 0.035 * sin(a * TAU * 9.0))
		var h := 0.0026 * sqrt(maxf(1.0 - pow(r, 6.0), 0.0)) - 0.0010 * smoothstep(0.74, 0.62, r)
		return Vector3(sin(a * TAU) * bord * r, cos(a * TAU) * bord * r, h), 64, 20, true), cire, c)
	var pap := StandardMaterial3D.new()
	pap.albedo_texture = load("res://textures/papillon.png")
	pap.albedo_color = Color(1.0, 0.80, 0.46)
	pap.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	pap.metallic_specular = 0.8
	pap.roughness = 0.3
	pap.emission_enabled = true
	pap.emission = Color(0.55, 0.30, 0.10)
	pap.emission_energy_multiplier = 0.35
	var q := QuadMesh.new()
	q.size = Vector2(0.0135, 0.0113)
	poser(n, q, pap, c + Vector3(0, 0, 0.0020), Basis.IDENTITY, false)
	var ruban := matiere(Color(0.62, 0.36, 0.12), {"velours": 0.6, "rugueux": 0.4})
	for s: float in [-1.0, 1.0]:
		poser(n, nappe(func(a: float, b: float) -> Vector3:
			return Vector3(s * (0.003 + 0.010 * b) + (a - 0.5) * 0.0065, -0.030 * b, -0.0012 + 0.0025 * sin(b * 5.0 + s)), 2, 12), ruban, c + Vector3(0, -0.006, 0))
	return n


# --- La tenue ------------------------------------------------------------------------------------------------------------------------

## La tenue papillon : le mannequin regarde vers +Z. `ailes` renvoie les quatre ailes, pour les faire battre.
static func tenue(ailes: Array[Node3D]) -> Node3D:
	var n := Node3D.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://outils/film/tenue.gdshader")
	m.set_shader_parameter("image", Acteurs.image("heritier"))
	m.set_shader_parameter("relief", Acteurs.image("heritier_relief"))
	poser(n, load(D + "tenue.res"), m, Vector3(0, 0.14, 0))
	var dore := or_()
	var prune := matiere(PRUNE, {"velours": 0.9, "rugueux": 0.8})
	# Le socle, le cou du mannequin et son pommeau, une boule au bout de chaque manche.
	poser(n, tour([Vector2(0.0, 0.0), Vector2(0.44, 0.0), Vector2(0.44, 0.05), Vector2(0.41, 0.07), Vector2(0.39, 0.12), Vector2(0.41, 0.135), Vector2(0.0, 0.14)] as Array[Vector2], 72), matiere(Color(0.93, 0.84, 0.80), {"image": load("res://textures/marbre_veine.png"), "rugueux": 0.25, "a_plat": 1.1}))
	poser(n, tour([Vector2(0.442, 0.012), Vector2(0.450, 0.025), Vector2(0.442, 0.038)] as Array[Vector2], 72), dore)
	poser(n, tour([Vector2(0.10, 1.36), Vector2(0.085, 1.44), Vector2(0.056, 1.50), Vector2(0.050, 1.56), Vector2(0.050, 1.60), Vector2(0.0, 1.615)] as Array[Vector2], 40), prune, Vector3(0, 0.14, -0.012))
	poser(n, tour([Vector2(0.052, 1.592), Vector2(0.058, 1.604), Vector2(0.040, 1.618), Vector2(0.014, 1.630), Vector2(0.012, 1.645), Vector2(0.026, 1.662), Vector2(0.028, 1.680), Vector2(0.018, 1.698), Vector2(0.0, 1.704)] as Array[Vector2], 40), dore, Vector3(0, 0.14, -0.012))
	for s: float in [-1.0, 1.0]:
		poser(n, tour([Vector2(0.0, -0.034), Vector2(0.020, -0.028), Vector2(0.032, -0.012), Vector2(0.034, 0.004), Vector2(0.026, 0.022), Vector2(0.0, 0.034)] as Array[Vector2], 32), dore, Vector3(s * 0.474, 0.14 + 1.018, 0.134))
	# Les ailes de vitrail, attachées entre les omoplates.
	var verre := ShaderMaterial.new()
	verre.shader = Shader.new()
	verre.shader.code = AILE
	verre.set_shader_parameter("image", Acteurs.image("aile"))
	verre.set_shader_parameter("bruit", load("res://textures/bruit.png"))
	for s: float in [1.0, -1.0]:
		for bas in 2:
			var pivot := Node3D.new()
			pivot.position = Vector3(s * 0.045, 0.14 + (1.40 if bas == 0 else 1.30), -0.17 - 0.02 * bas)
			n.add_child(pivot)
			var large := 1.22 if bas == 0 else 0.86
			var haut := large * 1100.0 / 1536.0
			var tourne := Basis(Vector3.BACK, 0.16 if bas == 0 else -1.02)
			var e := poser(pivot, nappe(func(a: float, b: float) -> Vector3:
				var q := tourne * Vector3(a * large, (1.0 - b) * haut, 0.0)
				return Vector3(q.x * s, q.y, -0.10 * a * a + 0.03 * sin(b * 3.0)), 24, 18), verre, Vector3.ZERO, Basis.IDENTITY, false)
			e.layers = Lieu.COUCHE_DECOR
			pivot.set_meta("cote", s)
			pivot.set_meta("bas", bas == 1)
			ailes.append(pivot)
	return n


const AILE := """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float force = 1.0;
void fragment() {
	vec4 t = texture(image, UV);
	if (t.a < 0.5) discard;
	float onde = 0.86 + 0.34 * texture(bruit, UV * 0.7 + vec2(TIME * 0.02, TIME * 0.013)).r;
	vec3 c = t.rgb * onde * 1.22;
	c += c * c * 0.55;
	ALBEDO = c * force;
}"""
