class_name ModelePoisson
## Le corps des poissons du lac et de ses trésors, modelés dans le jeu (voir Modeleur). Un poisson mesure 1 m de long, la tête
## vers +Z ; celui qui l'affiche lui donne sa vraie taille.
##
## `haut`, `large` : demi-hauteur et demi-largeur du corps ; `queue` : fourche, ronde, voile ou pointe ; `dorsale` : hauteur de la
## nageoire du dos ; `motif` : 1 rayures, 2 taches, 3 plaques, 4 un trait le long du corps.

const FORMES := {
	"vairon_lanterne": {"haut": 0.105, "large": 0.062, "dos": Color("b8860f"), "ventre": Color("ffe9a0"), "nageoire": Color("ffc24a"), "queue": "fourche", "dorsale": 0.09, "motif": 4, "trace": Color("fff6c0"), "lueur": 0.5},
	"gardon_lilas": {"haut": 0.155, "large": 0.066, "dos": Color("7a5aa8"), "ventre": Color("eadcf6"), "nageoire": Color("d986c8"), "queue": "fourche", "dorsale": 0.12, "motif": 0, "trace": Color.WHITE, "lueur": 0.0},
	"perche_rosee": {"haut": 0.165, "large": 0.074, "dos": Color("b85a78"), "ventre": Color("ffe2dc"), "nageoire": Color("ff8f6a"), "queue": "ronde", "dorsale": 0.17, "motif": 1, "trace": Color("7a2f56"), "lueur": 0.0},
	"tanche_ambre": {"haut": 0.150, "large": 0.090, "dos": Color("7a5a1c"), "ventre": Color("e8b85c"), "nageoire": Color("8a6428"), "queue": "ronde", "dorsale": 0.12, "motif": 0, "trace": Color.WHITE, "lueur": 0.0, "moustaches": 1},
	"carpe_nenuphar": {"haut": 0.175, "large": 0.100, "dos": Color("4f7a4a"), "ventre": Color("f0ecc0"), "nageoire": Color("e58ab0"), "queue": "fourche", "dorsale": 0.14, "motif": 3, "trace": Color("f7a8c8"), "lueur": 0.0, "moustaches": 1},
	"brochet_ponton": {"haut": 0.082, "large": 0.060, "dos": Color("4a6238"), "ventre": Color("e6e2b4"), "nageoire": Color("b0703a"), "queue": "fourche", "dorsale": 0.10, "motif": 2, "trace": Color("d6dc8a"), "lueur": 0.0, "arriere": true, "museau": 0.5},
	"ablette_or": {"haut": 0.096, "large": 0.048, "dos": Color("c08a1e"), "ventre": Color("fff2c4"), "nageoire": Color("ffd878"), "queue": "fourche", "dorsale": 0.08, "motif": 4, "trace": Color("ffffff"), "lueur": 0.25},
	"loche_marbre": {"haut": 0.078, "large": 0.062, "dos": Color("8d8792"), "ventre": Color("f6f0ee"), "nageoire": Color("c8bcc6"), "queue": "ronde", "dorsale": 0.08, "motif": 2, "trace": Color("4e4658"), "lueur": 0.0, "moustaches": 2},
	"epinoche_couronne": {"haut": 0.130, "large": 0.060, "dos": Color("2f6d86"), "ventre": Color("ff8a62"), "nageoire": Color("ffd15c"), "queue": "ronde", "dorsale": 0.10, "motif": 4, "trace": Color("9be8ff"), "lueur": 0.0, "epines": 5},
	"truite_arches": {"haut": 0.125, "large": 0.072, "dos": Color("6b7a52"), "ventre": Color("ffe6cf"), "nageoire": Color("e8825a"), "queue": "fourche", "dorsale": 0.11, "motif": 2, "trace": Color("e2483c"), "lueur": 0.0},
	"barbeau_cuivre": {"haut": 0.110, "large": 0.076, "dos": Color("9a4f26"), "ventre": Color("ffd2a4"), "nageoire": Color("d86a34"), "queue": "fourche", "dorsale": 0.13, "motif": 0, "trace": Color.WHITE, "lueur": 0.0, "moustaches": 2},
	"sandre_couchant": {"haut": 0.118, "large": 0.072, "dos": Color("6a3a62"), "ventre": Color("ffcfa0"), "nageoire": Color("ff7a4a"), "queue": "fourche", "dorsale": 0.18, "motif": 1, "trace": Color("3a1c44"), "lueur": 0.12},
	"goujon_jets": {"haut": 0.092, "large": 0.066, "dos": Color("5a7fa8"), "ventre": Color("eef8ff"), "nageoire": Color("a8d8f4"), "queue": "fourche", "dorsale": 0.10, "motif": 2, "trace": Color("2f4f7a"), "lueur": 0.0, "moustaches": 1},
	"rotengle_ecarlate": {"haut": 0.170, "large": 0.066, "dos": Color("8a5a2a"), "ventre": Color("ffe0b0"), "nageoire": Color("ff2f2a"), "queue": "fourche", "dorsale": 0.13, "motif": 0, "trace": Color.WHITE, "lueur": 0.0},
	"poisson_lampion": {"haut": 0.225, "large": 0.165, "dos": Color("e2571e"), "ventre": Color("ffd876"), "nageoire": Color("ffb04a"), "queue": "ronde", "dorsale": 0.09, "motif": 1, "trace": Color("ffe9a8"), "lueur": 0.75},
	"omble_verre": {"haut": 0.120, "large": 0.066, "dos": Color("5fb0c4"), "ventre": Color("eafffb"), "nageoire": Color("bff6ff"), "queue": "fourche", "dorsale": 0.13, "motif": 2, "trace": Color("f4ffff"), "lueur": 0.35},
	"carassin_royal": {"haut": 0.200, "large": 0.110, "dos": Color("a3164a"), "ventre": Color("ffcf6a"), "nageoire": Color("ffb43c"), "queue": "voile", "dorsale": 0.20, "motif": 3, "trace": Color("ffe08a"), "lueur": 0.10},
	"silure_vieux": {"haut": 0.108, "large": 0.100, "dos": Color("2f3440"), "ventre": Color("a9a090"), "nageoire": Color("454a58"), "queue": "ronde", "dorsale": 0.07, "motif": 2, "trace": Color("5d6676"), "lueur": 0.0, "moustaches": 3, "museau": 1.0},
	"luciole_eau": {"haut": 0.130, "large": 0.070, "dos": Color("2c4a5c"), "ventre": Color("c8ff7a"), "nageoire": Color("9dffb0"), "queue": "voile", "dorsale": 0.10, "motif": 4, "trace": Color("eaffa0"), "lueur": 1.1},
	"poisson_suie": {"haut": 0.160, "large": 0.090, "dos": Color("1b1622"), "ventre": Color("4a3f58"), "nageoire": Color("6a4a80"), "queue": "ronde", "dorsale": 0.16, "motif": 2, "trace": Color("ff8a3c"), "lueur": 0.35},
	"viperin": {"haut": 0.088, "large": 0.066, "dos": Color("2e7a4c"), "ventre": Color("c8ff9a"), "nageoire": Color("b05cff"), "queue": "pointe", "dorsale": 0.20, "motif": 1, "trace": Color("123a26"), "lueur": 0.25, "ondule": 0.05},
	"anguille_violette": {"haut": 0.044, "large": 0.036, "dos": Color("5a24a0"), "ventre": Color("e0a8ff"), "nageoire": Color("c070ff"), "queue": "pointe", "dorsale": 0.05, "motif": 4, "trace": Color("f0c8ff"), "lueur": 0.55, "ondule": 0.075, "ruban": true},
	"carpe_songes": {"haut": 0.180, "large": 0.100, "dos": Color("3f4fa8"), "ventre": Color("f2e6ff"), "nageoire": Color("a9b4ff"), "queue": "voile", "dorsale": 0.17, "motif": 3, "trace": Color("ff9ae0"), "lueur": 0.30, "moustaches": 1},
	"koi_papillon": {"haut": 0.150, "large": 0.092, "dos": Color("ff9f1c"), "ventre": Color("fff4d2"), "nageoire": Color("ffc94a"), "queue": "voile", "dorsale": 0.24, "motif": 3, "trace": Color("ff4a1c"), "lueur": 0.55, "moustaches": 1, "ailes": true},
}
const CORPS := 0.80                        # part de la longueur avant la queue
const PORTRAIT := Vector2i(256, 160)       # chaque case de textures/poissons.png (voir outils/poissons.gd)
const COLONNES := 6

static var _faits := {}


## Le poisson (ou le trésor) numéro `espece`, à l'échelle 1.
static func creer(espece: int, fretille := 0.0) -> MeshInstance3D:
	if not _faits.has(espece):
		var id: String = Poissons.TOUS[espece]["id"]
		_faits[espece] = _tresor(id) if espece >= Poissons.VRAIS else _poisson(FORMES[id])
	var m := MeshInstance3D.new()
	m.mesh = _faits[espece]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/poisson.gdshader")
	mat.set_shader_parameter("fretille", fretille if espece < Poissons.VRAIS else 0.0)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 0.5
	return m


## Son portrait, de profil.
static func portrait(espece: int) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = load("res://textures/poissons.png")
	a.region = Rect2(Vector2(espece % COLONNES, espece / COLONNES) * Vector2(PORTRAIT), PORTRAIT)
	return a


# --- Les poissons ---------------------------------------------------------------------------------------------------------------------

## Demi-hauteur du corps à la fraction `s` (0 : le museau, 1 : la naissance de la queue).
static func _profil(f: Dictionary, s: float) -> float:
	var museau: float = f.get("museau", 0.0)
	var plein := pow(maxf(sin(PI * pow(s, lerpf(0.62, 0.50, museau))), 0.0), lerpf(0.78, 0.55, museau))
	return maxf(float(f["haut"]) * plein, minf(0.030, float(f["haut"]) * 0.6) * smoothstep(0.35, 0.8, s))


## Le milieu du corps : les anguilles ondulent.
static func _axe(f: Dictionary, s: float) -> Vector3:
	return Vector3(float(f.get("ondule", 0.0)) * sin(s * TAU * 1.15 + 0.4) * smoothstep(0.0, 0.35, s), 0, 0.5 - s * CORPS)


static func _poisson(f: Dictionary) -> ArrayMesh:
	var m := Modeleur.new()
	var dos: Color = f["dos"]
	var ventre: Color = f["ventre"]
	var trace: Color = f["trace"]
	var motif: int = f["motif"]
	m.peindre(Color.WHITE, float(f["lueur"]))
	m.teinter = func(p: Vector3) -> Color:
		var s := clampf((0.5 - p.z) / CORPS, 0.0, 1.0)
		var t := p.y / maxf(_profil(f, s), 0.012)
		var c := ventre.lerp(dos, smoothstep(-0.45, 0.45, t)).lerp(dos.darkened(0.25), smoothstep(0.55, 1.0, t))
		var mis := 0.0
		match motif:
			1: mis = smoothstep(0.15, 0.55, sin(s * 34.0 + 0.8 * sin(p.y * 30.0))) * smoothstep(-0.55, 0.1, t)
			2: mis = smoothstep(0.28, 0.50, sin(s * 47.0 + 2.0 * sin(p.y * 61.0)) * sin(p.y * 73.0 + s * 19.0)) * smoothstep(-0.35, 0.1, t)
			3: mis = smoothstep(0.35, 0.60, sin(s * 11.0 + 1.1) + 0.55 * sin(s * 25.0 + p.y * 22.0 + p.x * 14.0)) * smoothstep(-0.45, 0.0, t)
			4: mis = smoothstep(0.30, 0.12, absf(t - 0.05)) * smoothstep(0.10, 0.22, s)
		return c.lerp(trace, mis)
	var rangs: Array[PackedVector3Array] = []
	var nez := _axe(f, 0.0)
	for j in 19:
		var s := pow(j / 18.0, 1.35)
		var r := _profil(f, s) if j > 0 else 0.004
		var w := float(f["large"]) * r / float(f["haut"]) * lerpf(1.0, 0.55, smoothstep(0.55, 1.0, s))
		var c := _axe(f, s) if j > 0 else nez + Vector3(0, 0, 0.002)
		var l := PackedVector3Array()
		for i in 14:
			var a := TAU * i / 14.0
			l.append(c + Vector3(sin(a) * w * (1.0 - 0.18 * maxf(cos(a), 0.0)), cos(a) * r, 0))
		rangs.append(l)
	m.grille(rangs)
	_nageoires(m, f)
	# Les yeux.
	var so := 0.105 if float(f.get("museau", 0.0)) < 0.9 else 0.09
	var ro := _profil(f, so)
	var taille := clampf(float(f["haut"]) * 0.17, 0.010, 0.026)
	for x: float in [-1.0, 1.0]:
		var o := _axe(f, so) + Vector3(x * float(f["large"]) * ro / float(f["haut"]) * 0.86, ro * 0.26, 0)
		m.peindre(Color("ffe9a8"), 0.25)
		m.boule(o, Vector3(taille * 0.55, taille, taille), Basis.IDENTITY, 10, 6)
		m.peindre(Color("0c0712"))
		m.boule(o + Vector3(x * taille * 0.34, 0, 0), Vector3(taille * 0.42, taille * 0.60, taille * 0.60), Basis.IDENTITY, 8, 5)
	for k in int(f.get("moustaches", 0)):
		m.peindre((f["dos"] as Color).lightened(0.15))
		for x: float in [-1.0, 1.0]:
			var de := _axe(f, 0.02) + Vector3(x * 0.016, -0.012, 0)
			var long := 0.055 + (0.12 if float(f.get("museau", 0.0)) > 0.9 and k == 0 else 0.018 * k)
			m.tube(Modeleur.lisse(PackedVector3Array([de, de + Vector3(x * long * 0.7, -0.012 - 0.012 * k, -0.01), de + Vector3(x * long * 0.95, -0.045 - 0.02 * k, -long * (0.5 + 0.3 * k))]), 4), PackedFloat32Array([0.005, 0.005, 0.004, 0.004, 0.003, 0.003, 0.002, 0.002, 0.001]), 5)
	return m.maillage()


static func _nageoires(m: Modeleur, f: Dictionary) -> void:
	var teinte: Color = f["nageoire"]
	var clair := teinte.lerp(Color.WHITE, 0.45)
	var lueur: float = f["lueur"] * 0.8
	var haute: float = f["dorsale"]
	var ruban: bool = f.get("ruban", false)
	m.peindre(teinte, lueur)
	var rayons := func(u: float, v: float) -> Color: return teinte.darkened(0.18 * (0.5 + 0.5 * sin(u * 58.0))).lerp(clair, v * 0.55)
	# Une nageoire est une étoffe : la couleur suit ses rayons. (Modeleur teinte selon le point : on lui donne la place.)
	var coudre := func(forme: Callable, nu: int, nv: int) -> void:
		var de := m._v.size()
		m.etoffe(forme, nu, nv)
		for k in range(de, m._v.size()):
			var i := k - de
			m._c[k] = rayons.call(float(i % (nu + 1)) / nu, float(i / (nu + 1)) / nv)
			m._uv2[k] = Vector2(lueur, float(i / (nu + 1)) / nv)
	var de_s := 0.10 if ruban else (0.58 if f.get("arriere", false) else 0.30)
	var a_s := 0.98 if ruban else (0.80 if f.get("arriere", false) else 0.72)
	coudre.call(func(u: float, v: float) -> Vector3:
		var s := lerpf(de_s, a_s, u)
		var h := haute * (0.85 if ruban else pow(sin(PI * pow(clampf(u * 0.94 + 0.04, 0.0, 1.0), 0.55)), 0.8))
		return _axe(f, s) + Vector3(0.012 * sin(u * 14.0) * v, _profil(f, s) * 0.92 + h * v, -h * v * 0.55), 12, 3)
	coudre.call(func(u: float, v: float) -> Vector3:
		var s := lerpf(0.30 if ruban else 0.68, 0.98 if ruban else 0.90, u)
		var h := haute * 0.62 * (0.85 if ruban else pow(sin(PI * pow(clampf(u * 0.94 + 0.04, 0.0, 1.0), 0.6)), 0.8))
		return _axe(f, s) - Vector3(0.0, _profil(f, s) * 0.92 + h * v, h * v * 0.7), 8, 3)
	var ailes: bool = f.get("ailes", false)
	for x: float in [-1.0, 1.0]:
		var envergure := 0.30 if ailes else 0.115 + 0.25 * float(f["haut"])
		coudre.call(func(u: float, v: float) -> Vector3:      # les pectorales ; celles du koï sont de vraies ailes
			var w := u * 2.0 - 1.0
			var base := _axe(f, 0.27) + Vector3(x * float(f["large"]) * 0.86, -float(f["haut"]) * 0.30, 0)
			var l := envergure * v * (1.0 - 0.32 * w * w + (0.14 * sin(w * 5.0) if ailes else 0.0))
			return base + Vector3(x * l * (0.80 if ailes else 0.62), l * ((0.62 if ailes else -0.42) + 0.30 * w * (1.0 if ailes else -0.6)), -l * 0.55 - w * 0.045 * (0.4 + v) - (0.10 * w * v if ailes else 0.0)), 8, 4)
		coudre.call(func(u: float, v: float) -> Vector3:      # les pelviennes
			var w := u * 2.0 - 1.0
			var base := _axe(f, 0.52) + Vector3(x * float(f["large"]) * 0.42, -_profil(f, 0.52) * 0.86, 0)
			var l := envergure * 0.62 * v * (1.0 - 0.35 * w * w)
			return base + Vector3(x * l * 0.35, -l * 0.72, -l * 0.62 - w * 0.028), 5, 3)
	var forme: String = f["queue"]
	var fin := _axe(f, 1.0)
	var large_q := 0.135 if forme == "fourche" else 0.105 if forme == "ronde" else 0.19 if forme == "voile" else 0.03
	large_q *= clampf(float(f["haut"]) / 0.13, 0.75, 1.25)
	var pied := _profil(f, 1.0)
	coudre.call(func(u: float, v: float) -> Vector3:
		var w := u * 2.0 - 1.0
		var l := 0.20
		match forme:
			"fourche": l = 0.095 + 0.115 * pow(absf(w), 1.3)
			"ronde": l = 0.17 * (1.0 - 0.28 * w * w)
			"voile": l = 0.23 + 0.09 * pow(absf(w), 1.6) - 0.05 * exp(-w * w * 22.0)
			"pointe": l = 0.20 * (1.0 - absf(w) * 0.85)
		var ouvre := lerpf(pied, large_q, pow(v, 0.72))
		return fin + Vector3((0.035 * sin(w * 4.0 + v * 3.0) * v if forme == "voile" else 0.0), w * ouvre, 0.012 - l * v), 14, 5)
	for k in int(f.get("epines", 0)):                         # la couronne de l'épinoche
		var s := lerpf(0.22, 0.62, k / 4.0)
		m.peindre(Color("ffe08a"), 0.4)
		var p := _axe(f, s) + Vector3(0, _profil(f, s) * 0.9, 0)
		m.tube(PackedVector3Array([p, p + Vector3(0, 0.075, -0.012), p + Vector3(0, 0.13, -0.03)]), PackedFloat32Array([0.010, 0.007, 0.001]), 5)


# --- Les trésors -----------------------------------------------------------------------------------------------------------------------

static func _tresor(id: String) -> ArrayMesh:
	var m := Modeleur.new()
	match id:
		"bourse":
			m.peindre(Color("8a2f4e"))
			m.tour(Vector3.ZERO, PackedVector2Array([Vector2(0.02, -0.40), Vector2(0.24, -0.38), Vector2(0.36, -0.22), Vector2(0.34, -0.02), Vector2(0.20, 0.16), Vector2(0.11, 0.24), Vector2(0.17, 0.34), Vector2(0.22, 0.40), Vector2(0.10, 0.36), Vector2(0.01, 0.30)]), 18)
			m.peindre(Color("ffcf5c"), 0.35)
			m.tour(Vector3(0, 0.235, 0), PackedVector2Array([Vector2(0.10, -0.03), Vector2(0.135, 0.0), Vector2(0.10, 0.03)]), 16)
			for k in 5:
				var a := k * 1.35
				m.tour(Vector3(sin(a) * 0.36, -0.36 + 0.03 * k, cos(a) * 0.36), PackedVector2Array([Vector2(0.001, -0.015), Vector2(0.085, -0.015), Vector2(0.085, 0.015), Vector2(0.001, 0.015)]), 14, Basis(Vector3(cos(a), 0, 0.3).normalized(), 0.5 + 0.4 * k))
		"coffret":
			var carre := Basis(Vector3.UP, PI * 0.25)
			m.peindre(Color("a864d8"), 0.15)
			m.tour(Vector3.ZERO, PackedVector2Array([Vector2(0.001, -0.30), Vector2(0.50, -0.30), Vector2(0.54, -0.28), Vector2(0.54, 0.04), Vector2(0.50, 0.06), Vector2(0.001, 0.06)]), 4, carre)
			m.tour(Vector3.ZERO, PackedVector2Array([Vector2(0.001, 0.07), Vector2(0.54, 0.07), Vector2(0.54, 0.14), Vector2(0.44, 0.24), Vector2(0.24, 0.30), Vector2(0.001, 0.31)]), 4, carre)
			m.peindre(Color("ffd36a"), 0.45)
			for y: float in [-0.27, 0.05]:
				m.tour(Vector3(0, y, 0), PackedVector2Array([Vector2(0.545, 0.0), Vector2(0.575, 0.02), Vector2(0.545, 0.04)]), 4, carre)
			for z: float in [-1.0, 1.0]:
				m.boule(Vector3(0, 0.03, 0.40 * z), Vector3(0.075, 0.095, 0.03), Basis.IDENTITY, 12, 8)
		_:
			var ambre := Color("ff9a24")
			m.peindre(Color("c2620e"), 0.4)
			m.boule(Vector3(0, 0, 0), Vector3(0.035, 0.24, 0.035), Basis.IDENTITY, 10, 10)
			m.boule(Vector3(0, 0.27, 0), Vector3(0.045, 0.045, 0.045), Basis.IDENTITY, 10, 8)
			m.peindre(ambre, 0.85)
			m.teinter = func(p: Vector3) -> Color:
				var d := Vector2(p.x, p.y).length()
				return Color("fff0b4").lerp(ambre, smoothstep(0.05, 0.32, d)).lerp(Color("b0440c"), smoothstep(0.38, 0.55, d))
			for x: float in [-1.0, 1.0]:
				for bas in 2:
					m.etoffe(func(u: float, v: float) -> Vector3:
						var a := lerpf(0.18, 1.35, u) if bas == 0 else lerpf(1.50, 2.55, u)
						var r := (0.56 - 0.10 * sin(u * PI * 2.0)) * pow(sin(PI * lerpf(0.16, 0.90, u)), 0.4) if bas == 0 else 0.40 * pow(sin(PI * lerpf(0.12, 0.88, u)), 0.4)
						return Vector3(x * (0.02 + sin(a) * r * v), cos(a) * r * v + (0.05 if bas == 0 else -0.02), 0.10 * v * v), 12, 6)
	return m.maillage()
