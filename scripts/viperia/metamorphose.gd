class_name Metamorphose
extends Node3D
## Ce que l'on devient en buvant certaines potions : un champignon de lune, une grenouille couronnée, une vipère, une
## citrouille ou un papillon d'or. Elle bouge selon la vitesse de celui qu'elle remplace.

const FORMES: Array[String] = ["champignon", "grenouille", "vipere", "citrouille", "papillon"]

var forme := ""
var vitesse := 0.0

var _corps: Node3D
var _t := 0.0
var _roule := 0.0
var _allure := 0.0

static var _faits := {}


static func creer(quoi: String) -> Metamorphose:
	var m := Metamorphose.new()
	m.forme = quoi
	m.name = "Metamorphose"
	return m


func _ready() -> void:
	_corps = Node3D.new()
	add_child(_corps)
	if forme == "papillon":
		var e := MeshInstance3D.new()
		e.mesh = Lieu.maillage_papillon()
		e.material_override = Lieu._shader("papillon", {"image": load("res://textures/papillon.png"), "amplitude": 0.75, "repos": 0.35, "cadence": 9.0, "force": 1.25})
		e.scale = Vector3.ONE * 1.25
		e.rotation = Vector3(deg_to_rad(-52.0), PI, 0)
		e.extra_cull_margin = 1.0
		_corps.add_child(e)
		return
	if not _faits.has(forme):
		_faits[forme] = call("_" + forme) as Modeleur
	_corps.add_child((_faits[forme] as Modeleur).objet({"vipere": 0.05, "champignon": 0.03}.get(forme, 0.0)))


func _process(delta: float) -> void:
	_t += delta
	_allure = lerpf(_allure, vitesse, 1.0 - exp(-delta * 8.0))
	var va := clampf(_allure / 1.9, 0.0, 2.4)
	match forme:
		"grenouille":                       # elle avance par bonds, et gonfle la gorge au repos
			var s := absf(sin(_t * 5.2)) if va > 0.15 else 0.0
			_corps.position.y = 0.42 * s * minf(va, 1.3)
			_corps.rotation.x = -0.35 * cos(_t * 5.2) * minf(va, 1.0) * (1.0 if va > 0.15 else 0.0)
			var souffle := 1.0 + 0.035 * sin(_t * 3.4)
			_corps.scale = Vector3(souffle, (0.86 + 0.22 * s) if va > 0.15 else 1.0 + 0.02 * sin(_t * 3.4 + 1.0), souffle)
		"vipere":
			_corps.rotation.y = 0.32 * sin(_t * 4.6) * minf(va, 1.0) + 0.07 * sin(_t * 0.9)
			_corps.position.x = 0.12 * sin(_t * 4.6 + 1.2) * minf(va, 1.0)
		"citrouille":                      # elle roule
			_roule = _roule + _allure * delta / 0.52 if va > 0.1 else lerp_angle(_roule, 0.0, 1.0 - exp(-delta * 4.0))
			var b := Basis(Vector3.RIGHT, _roule)
			_corps.transform = Transform3D(b, Vector3(0, 0.50, 0) - b * Vector3(0, 0.50, 0))
			if va <= 0.1:
				_corps.rotate_z(0.05 * sin(_t * 2.6))
		"champignon":                      # il se dandine sur son pied
			var s := absf(sin(_t * 6.0)) * minf(va, 1.0)
			_corps.position.y = 0.16 * s
			_corps.rotation.z = 0.14 * sin(_t * 6.0) * minf(va, 1.0) + 0.03 * sin(_t * 1.3)
			_corps.scale = Vector3(1.0 - 0.05 * s, 1.0 + 0.08 * s, 1.0 - 0.05 * s)
		"papillon":
			_corps.position.y = 1.15 + 0.14 * sin(_t * 2.1) + 0.05 * sin(_t * 9.0)
			_corps.rotation = Vector3(0.22 * minf(va, 1.6), 0.10 * sin(_t * 1.3), 0.12 * sin(_t * 1.7))


# --- Les formes (devant : +Z) ------------------------------------------------------------------------------------------------------

static func _yeux(m: Modeleur, y: float, z: float, ecart: float, r: float, iris: Color) -> void:
	for c: float in [-1.0, 1.0]:
		var p := Vector3(c * ecart, y, z)
		m.peindre(iris, 0.25)
		m.boule(p, Vector3.ONE * r, Basis.IDENTITY, 14, 9)
		m.peindre(Color(0.05, 0.03, 0.06))
		m.boule(p + Vector3(c * r * 0.10, r * 0.02, r * 0.62), Vector3(r * 0.52, r * 0.60, r * 0.45), Basis.IDENTITY, 12, 8)
		m.peindre(Color.WHITE, 1.0)
		m.boule(p + Vector3(c * r * 0.10 - r * 0.18, r * 0.28, r * 0.98), Vector3.ONE * r * 0.13, Basis.IDENTITY, 8, 6)


static func _grenouille() -> Modeleur:
	var m := Modeleur.new()
	m.peindre(Color.WHITE)
	m.teinter = func(p: Vector3) -> Color:
		var ventre := smoothstep(0.30, 0.10, p.y) * smoothstep(-0.05, 0.22, p.z)
		var tache := 0.5 + 0.5 * sin(p.x * 23.0 + 1.0) * sin(p.z * 21.0 + p.y * 9.0)
		var dos := Color(0.36, 0.70, 0.24).lerp(Color(0.18, 0.46, 0.18), smoothstep(0.62, 0.80, tache))
		return dos.lerp(Color(0.92, 0.92, 0.62), ventre)
	m.boule(Vector3(0, 0.30, -0.06), Vector3(0.30, 0.25, 0.36), Basis(Vector3.RIGHT, -0.38), 22, 14)
	m.boule(Vector3(0, 0.45, 0.20), Vector3(0.265, 0.165, 0.22), Basis(Vector3.RIGHT, 0.05), 22, 12)
	for c: float in [-1.0, 1.0]:
		m.boule(Vector3(c * 0.155, 0.575, 0.21), Vector3(0.092, 0.092, 0.092), Basis.IDENTITY, 12, 8)
		m.boule(Vector3(c * 0.30, 0.20, -0.16), Vector3(0.125, 0.145, 0.24), Basis(Vector3.UP, -c * 0.35), 14, 9)       # cuisses
		m.tube(Modeleur.lisse(PackedVector3Array([Vector3(c * 0.33, 0.12, -0.30), Vector3(c * 0.40, 0.055, -0.08), Vector3(c * 0.40, 0.035, 0.12)])), PackedFloat32Array([0.055]), 8)
		m.tube(Modeleur.lisse(PackedVector3Array([Vector3(c * 0.20, 0.28, 0.20), Vector3(c * 0.26, 0.15, 0.27), Vector3(c * 0.24, 0.04, 0.33)])), PackedFloat32Array([0.050]), 8)
		for k in 3:                         # doigts
			for pied: Vector3 in [Vector3(c * 0.40, 0.028, 0.14), Vector3(c * 0.24, 0.028, 0.35)]:
				var a := c * 0.15 + (k - 1) * 0.55
				var bout := pied + Vector3(sin(a), 0, cos(a)) * 0.12
				m.tube(PackedVector3Array([pied, bout]), PackedFloat32Array([0.022, 0.016]), 6)
				m.boule(bout, Vector3.ONE * 0.026, Basis.IDENTITY, 8, 5)
	_yeux(m, 0.60, 0.262, 0.160, 0.070, Color(1.0, 0.80, 0.22))
	m.peindre(Color(0.14, 0.24, 0.10))      # la bouche
	var bouche := PackedVector3Array()
	for i in 15:
		var a := lerpf(-1.15, 1.15, i / 14.0)
		bouche.append(Vector3(sin(a) * 0.262, 0.425 + 0.030 * (1.0 - cos(a)) * 2.0, 0.20 + cos(a) * 0.216))
	m.tube(bouche, PackedFloat32Array([0.0085]), 5)
	# La couronne : une vraie grenouille de conte.
	m.peindre(Color(1.0, 0.78, 0.30), 0.18)
	var rangs: Array[PackedVector3Array] = []
	for j in 3:
		var l := PackedVector3Array()
		for i in 20:
			var a := TAU * i / 20.0
			var r := 0.085 + 0.012 * j
			var y := [0.0, 0.055, 0.075 + (0.065 if i % 4 == 0 else (0.0 if i % 4 == 2 else 0.022))][j] as float
			l.append(Vector3(sin(a) * r, 0.605 + y, 0.13 + cos(a) * r))
		rangs.append(l)
	m.grille(rangs, true, false)
	return m


static func _vipere() -> Modeleur:
	var m := Modeleur.new()
	var c := PackedVector3Array()
	var r := PackedFloat32Array()
	for i in 82:                           # deux tours et demi de lovage, de la queue vers le cou
		var t := i / 81.0
		var a := -t * TAU * 2.55
		var large := lerpf(0.46, 0.22, t)
		c.append(Vector3(sin(a) * large, 0.055 + 0.30 * t * t + 0.02 * t, cos(a) * large * 0.95 - 0.06))
		r.append(lerpf(0.016, 0.088, smoothstep(0.0, 0.32, t)))
	var de := c[81]
	var cou := Modeleur.lisse(PackedVector3Array([c[78], de, Vector3(de.x * 0.5 - 0.02, 0.52, -0.16), Vector3(0.02, 0.76, -0.20), Vector3(0.0, 0.98, -0.10), Vector3(0.0, 1.08, 0.05), Vector3(0.0, 1.075, 0.16)]), 7)
	for i in range(8, cou.size()):
		c.append(cou[i])
		r.append(lerpf(0.086, 0.050, float(i) / cou.size()))
	var long := PackedFloat32Array([0.0])
	for i in range(1, c.size()):
		long.append(long[i - 1] + c[i].distance_to(c[i - 1]))
	m.peindre(Color.WHITE, 0.03, 1.0)
	m.teinter = func(p: Vector3) -> Color:
		var k := 0
		var d := INF
		for i in range(0, c.size(), 1):
			var e := c[i].distance_squared_to(p)
			if e < d:
				d = e
				k = i
		var zig := absf(fposmod(long[k] * 5.6, 1.0) - 0.5) * 2.0
		var haut := (p.y - c[k].y) / maxf(r[k], 0.01)
		var dos := Color(0.10, 0.52, 0.34).lerp(Color(0.04, 0.17, 0.14), smoothstep(0.42, 0.62, zig) * smoothstep(-0.2, 0.4, haut))
		dos = dos.lerp(Color(0.95, 0.76, 0.32), smoothstep(0.34, 0.42, zig) * smoothstep(0.52, 0.44, zig) * smoothstep(-0.2, 0.4, haut))
		return dos.lerp(Color(0.80, 0.82, 0.56), smoothstep(-0.35, -0.8, haut))
	m.souple = 0.0
	m.tube(c.slice(0, 84), r.slice(0, 84), 12)
	m.souple = 1.0
	m.tube(c.slice(83), r.slice(83), 12)
	m.teinter = func(p: Vector3) -> Color: return Color(0.09, 0.46, 0.31).lerp(Color(0.80, 0.82, 0.56), smoothstep(1.075, 1.03, p.y))
	m.boule(Vector3(0, 1.085, 0.235), Vector3(0.098, 0.062, 0.150), Basis(Vector3.RIGHT, 0.10), 18, 12, func(u: float, _v: float) -> float: return 1.0 - 0.16 * maxf(cos(u), 0.0) * absf(sin(u)))
	for s: float in [-1.0, 1.0]:
		m.peindre(Color(1.0, 0.74, 0.16), 0.9, 1.0)
		m.boule(Vector3(s * 0.066, 1.116, 0.275), Vector3(0.020, 0.022, 0.024), Basis.IDENTITY, 10, 7)
		m.peindre(Color(0.02, 0.02, 0.02), 0.0, 1.0)
		m.boule(Vector3(s * 0.079, 1.117, 0.283), Vector3(0.010, 0.019, 0.010), Basis.IDENTITY, 8, 6)
		m.peindre(Color(0.88, 0.10, 0.22), 0.25, 1.0)
		m.tube(PackedVector3Array([Vector3(0, 1.062, 0.46), Vector3(s * 0.032, 1.052, 0.53)]), PackedFloat32Array([0.0055, 0.002]), 5)
	m.tube(PackedVector3Array([Vector3(0, 1.066, 0.36), Vector3(0, 1.062, 0.46)]), PackedFloat32Array([0.006]), 5)
	return m


static func _citrouille() -> Modeleur:
	var m := Modeleur.new()
	m.peindre(Color.WHITE)
	m.teinter = func(p: Vector3) -> Color:
		var a := atan2(p.x, p.z)
		return Color(0.94, 0.44, 0.10).lerp(Color(0.62, 0.20, 0.06), 0.75 * pow(0.5 + 0.5 * cos(a * 10.0 + PI), 3.0)).lerp(Color(0.50, 0.42, 0.12), smoothstep(0.86, 0.98, p.y))
	var cote := func(u: float, v: float) -> float: return 1.0 - 0.10 * pow(absf(sin(u * 5.0)), 6.0) * cos(v) - 0.16 * smoothstep(1.05, 1.57, absf(v))
	m.boule(Vector3(0, 0.50, 0), Vector3(0.60, 0.50, 0.60), Basis.IDENTITY, 60, 20, func(u: float, v: float) -> float: return cote.call(u + PI / 10.0, v))
	m.peindre(Color(0.36, 0.42, 0.16))
	m.tube(Modeleur.lisse(PackedVector3Array([Vector3(0, 0.88, 0), Vector3(0.01, 1.0, -0.01), Vector3(0.07, 1.10, -0.04), Vector3(0.16, 1.13, -0.05)])), PackedFloat32Array([0.095, 0.075, 0.065, 0.058, 0.055, 0.052, 0.050, 0.048, 0.046, 0.045, 0.045, 0.045, 0.045, 0.045, 0.046, 0.048, 0.050, 0.054, 0.056]), 9)
	# Le visage, découpé et éclairé de l'intérieur.
	m.peindre(Color(1.0, 0.80, 0.30), 1.5)
	var visage := func(contour: PackedVector2Array) -> void:
		var centre := Vector2.ZERO
		for q in contour:
			centre += q / contour.size()
		var rangs: Array[PackedVector3Array] = []
		for k: float in [0.0, 0.5, 1.0]:
			var l := PackedVector3Array()
			for q in contour:
				var w := centre.lerp(q, k)
				var v := asin(clampf((w.y - 0.50) / 0.50, -0.95, 0.95))
				var u := w.x / (0.60 * cos(v))
				var e: float = cote.call(u + PI / 10.0, v)
				l.append(Vector3(0, 0.50, 0) + Vector3(cos(v) * sin(u) * 0.60, sin(v) * 0.50, cos(v) * cos(u) * 0.60) * (e + 0.012))
			rangs.append(l)
		m.grille(rangs, true, false)
	for s: float in [-1.0, 1.0]:
		visage.call(PackedVector2Array([Vector2(s * 0.10, 0.56), Vector2(s * 0.30, 0.56), Vector2(s * 0.24, 0.71)]))
	visage.call(PackedVector2Array([Vector2(-0.045, 0.45), Vector2(0.045, 0.45), Vector2(0, 0.53)]))
	visage.call(PackedVector2Array([Vector2(-0.34, 0.40), Vector2(-0.22, 0.33), Vector2(-0.17, 0.38), Vector2(-0.10, 0.31), Vector2(0.0, 0.30), Vector2(0.05, 0.355), Vector2(0.11, 0.31), Vector2(0.22, 0.33), Vector2(0.34, 0.40), Vector2(0.24, 0.24), Vector2(0.12, 0.20), Vector2(0.06, 0.25), Vector2(-0.01, 0.185), Vector2(-0.13, 0.20), Vector2(-0.25, 0.25)]))
	return m


static func _champignon() -> Modeleur:
	var m := Modeleur.new()
	m.peindre(Color.WHITE, 0.55, 0.3)
	m.teinter = func(p: Vector3) -> Color: return Color(0.62, 0.96, 1.0).lerp(Color(0.30, 0.72, 0.84), smoothstep(0.75, 0.0, p.y))
	m.tour(Vector3.ZERO, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.21, 0.01), Vector2(0.235, 0.10), Vector2(0.20, 0.30), Vector2(0.165, 0.55), Vector2(0.15, 0.80), Vector2(0.17, 0.95)]), 24)
	m.peindre(Color.WHITE, 0.95, 1.0)
	m.teinter = func(p: Vector3) -> Color:
		var tache := 0.0
		for k in 9:
			var a := k * 2.399963
			var d := 0.14 + 0.05 * k
			tache = maxf(tache, smoothstep(0.075, 0.05, Vector2(p.x - sin(a) * d, p.z - cos(a) * d).length()))
		return Color(0.10, 0.70, 0.82).lerp(Color(0.45, 0.98, 1.0), smoothstep(1.20, 0.95, p.y)).lerp(Color(0.92, 1.0, 1.0), tache * smoothstep(0.98, 1.05, p.y))
	m.tour(Vector3.ZERO, PackedVector2Array([Vector2(0.14, 0.98), Vector2(0.40, 0.92), Vector2(0.60, 0.88), Vector2(0.635, 0.92), Vector2(0.615, 1.02), Vector2(0.53, 1.17), Vector2(0.39, 1.30), Vector2(0.20, 1.385), Vector2(0.0, 1.41)]), 36)
	for s: float in [-1.0, 1.0]:
		m.peindre(Color(0.05, 0.10, 0.16), 0.0, 0.3)
		m.boule(Vector3(s * 0.070, 0.58, 0.152), Vector3(0.024, 0.036, 0.016), Basis.IDENTITY, 10, 7)
		m.peindre(Color.WHITE, 1.0, 0.3)
		m.boule(Vector3(s * 0.070 - 0.007, 0.594, 0.166), Vector3.ONE * 0.008, Basis.IDENTITY, 6, 5)
		m.peindre(Color(1.0, 0.55, 0.70), 0.4, 0.3)
		m.boule(Vector3(s * 0.112, 0.535, 0.128), Vector3(0.020, 0.012, 0.012), Basis.IDENTITY, 8, 5)
	m.peindre(Color(0.05, 0.10, 0.16), 0.0, 0.3)
	var sourire := PackedVector3Array()
	for i in 9:
		var a := lerpf(-0.9, 0.9, i / 8.0)
		sourire.append(Vector3(sin(a) * 0.035, 0.548 - cos(a) * 0.022, 0.168))
	m.tube(sourire, PackedFloat32Array([0.005]), 5)
	return m
