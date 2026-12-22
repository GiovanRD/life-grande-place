class_name ChantierNature
extends RefCounted
## Arbres mauves, massifs, lierre des cascades, falaises et collines boisées. Le feuillage est fait de cartes :
## des rectangles qui portent une image de textures/feuillage.png (0 grappe, 1 rameau, 2 bouquet, 3 buisson).

var f: Fabrique
var alea := RandomNumberGenerator.new()


func batir(atelier: Fabrique) -> void:
	f = atelier
	alea.seed = 2026
	f.section = "arbres"
	for a in Plan.ARBRES:
		_arbre(Vector3(a.x, 0, a.y), a.z)
	_voute()
	f.section = "massifs"
	for m in Plan.MASSIFS:
		_massif(m)
	_tour_de_fontaine()
	_premier_plan()
	f.section = "falaise"
	_falaises()
	f.section = "collines"
	_collines()


## Une carte de feuillage. `n` sert à l'éclairage (arrondi du houppier), l'orientation vient de `face`.
static func carte(f: Fabrique, p: Vector3, taille: float, n: Vector3, image: int, tourne := 0.0, face := Vector3.ZERO, vent := 1.0, clarte := 1.0) -> void:
	var s := f.surface("feuillage")
	var d := (face if face != Vector3.ZERO else n).normalized()
	var cote := Vector3.UP.cross(d).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
	var haut := d.cross(cote).normalized()
	var r := Basis(d, tourne)
	cote = r * cote * taille * 0.5
	haut = r * haut * taille * 0.5
	var coin := Vector2(image % 2, image / 2) * 0.5
	var debut := s.v.size()
	for q: Vector2 in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]:
		var pos := p + cote * (q.x * 2 - 1) + haut * (1 - q.y * 2)
		f.sommet(s, pos, n.normalized(), coin + Vector2(0.012, 0.012) + q * 0.476)
		s.uv2[s.uv2.size() - 1] = Vector2(vent * (1.0 - q.y * 0.7), fposmod(p.x * 0.37 + p.z * 0.73, 1.0))
		s.clarte[s.clarte.size() - 1] = clarte * (1.0 - 0.3 * q.y)
	s.idx.append_array([debut, debut + 1, debut + 2, debut, debut + 2, debut + 3])


func _au_hasard(r: float) -> Vector3:
	return Vector3(alea.randf_range(-1, 1), alea.randf_range(-1, 1), alea.randf_range(-1, 1)) * r


# --- Arbres ------------------------------------------------------------------------------------------------------------

func _arbre(p: Vector3, t: float) -> void:
	var bouts: Array[Vector3] = []
	var h := 3.0 * t
	var penche := Vector3(alea.randf_range(-0.4, 0.4), 0, alea.randf_range(-0.4, 0.4)) * t
	_branche(p, p + Vector3(0, h, 0) + penche, 0.3 * t, 0.2 * t, 0, t, bouts)
	var centre := p + Vector3(0, 5.0 * t, 0) + penche
	for b in bouts:
		for k in 7:
			var q := b + _au_hasard(0.8 * t)
			var n := (q - centre).normalized() + Vector3(0, 0.25, 0)
			var loin := q.distance_to(centre) / (3.4 * t)
			var clair := lerpf(0.30, 1.1, smoothstep(0.25, 1.0, loin)) * lerpf(0.55, 1.0, smoothstep(-0.8, 0.7, n.y))
			carte(f, q, alea.randf_range(0.85, 1.35) * t, n, 0, alea.randf() * TAU, n + _au_hasard(0.9), 1.0, clair * alea.randf_range(0.75, 1.1))


func _branche(a: Vector3, b: Vector3, r0: float, r1: float, rang: int, t: float, bouts: Array[Vector3]) -> void:
	var c := PackedVector3Array()
	var e := PackedFloat32Array()
	var plie := _au_hasard(a.distance_to(b) * 0.1)
	for i in 6:
		var u := i / 5.0
		c.append(a.lerp(b, u) + plie * sin(PI * u))
		e.append(lerpf(r0, r1, u))
	var axe := (b - a).normalized()
	f.moulure("ecorce", c, Fabrique.rond(1.0, 7 if rang < 2 else 4), Vector3.RIGHT if absf(axe.x) < 0.8 else Vector3.BACK, false, e)
	if rang >= 3:
		bouts.append(b)
		return
	var nb: int = [5, 3, 2][rang]
	for k in nb:
		var ang := TAU * (k + alea.randf() * 0.6) / nb
		var autour := axe.cross(Vector3.RIGHT if absf(axe.x) < 0.8 else Vector3.BACK).normalized().rotated(axe, ang)
		var ouvre: float = [0.95, 0.85, 0.8][rang]
		var dir := (axe * (1.0 - 0.45 * ouvre) + autour * ouvre + Vector3(0, 0.12, 0)).normalized()
		var l: float = [2.1, 1.35, 0.85][rang] * t * alea.randf_range(0.8, 1.2)
		_branche(b, b + dir * l, r1 * 0.8, r1 * 0.42, rang + 1, t, bouts)
	if rang == 2:
		bouts.append(b)


## Les branches du premier plan, en haut à gauche de la vue d'arrivée : tronc sombre, grappes, feuilles dorées.
func _voute() -> void:
	# Les chemins sont donnés en pixels du visuel et en mètres devant la caméra.
	var tronc: Array[Vector3] = [Vector3(-190, 700, 6.4), Vector3(-120, 420, 6.4), Vector3(-30, 200, 6.3), Vector3(60, 80, 6.2), Vector3(170, 0, 6.0), Vector3(290, -60, 5.8)]
	_bois(tronc, 0.30, 0.09)
	_bois([Vector3(-30, 200, 6.3), Vector3(-40, 60, 6.5), Vector3(10, -80, 6.8)] as Array[Vector3], 0.16, 0.07)
	_bois([Vector3(60, 80, 6.2), Vector3(150, 90, 6.4), Vector3(250, 130, 6.6)] as Array[Vector3], 0.06, 0.015)
	_bois([Vector3(170, 0, 6.0), Vector3(320, 10, 5.9), Vector3(430, 0, 5.8), Vector3(545, 8, 5.7)] as Array[Vector3], 0.05, 0.01)
	_bois([Vector3(320, 10, 5.9), Vector3(400, -20, 5.9), Vector3(500, -30, 5.8)] as Array[Vector3], 0.04, 0.01)
	for q: Vector2 in [Vector2(-20, 40), Vector2(20, 10), Vector2(70, 20), Vector2(120, 40), Vector2(170, 60), Vector2(200, 110), Vector2(240, 140), Vector2(280, 150),
			Vector2(150, 110), Vector2(210, 40), Vector2(260, 30), Vector2(310, 20), Vector2(340, 70), Vector2(300, 100), Vector2(370, 10), Vector2(100, 90)]:
		for k in 3:
			var b := Plan.devant(q.x, q.y, alea.randf_range(6.1, 7.2)) + _au_hasard(0.16)
			carte(f, b, alea.randf_range(0.42, 0.68), Vector3(0.3, 0.6, 0.6) + _au_hasard(0.3), 0, alea.randf() * TAU, Vector3(0.1, -0.1, 1) + _au_hasard(0.35), 1.0, alea.randf_range(0.4, 1.0))
	for q: Vector2 in [Vector2(395, 18), Vector2(425, 36), Vector2(450, 12), Vector2(480, 28), Vector2(505, 8), Vector2(535, 14), Vector2(215, 175), Vector2(238, 200), Vector2(190, 160), Vector2(345, 30), Vector2(290, 60)]:
		var b := Plan.devant(q.x, q.y, alea.randf_range(5.6, 6.0))
		carte(f, b, alea.randf_range(0.34, 0.5), Vector3(0.1, 0.5, 0.9), 1, PI + alea.randf_range(-0.9, 0.9), Vector3(0.1, 0, 1) + _au_hasard(0.3))


## Une branche dont les points sont (pixel x, pixel y, mètres devant la caméra).
func _bois(points: Array[Vector3], r0: float, r1: float) -> void:
	var c := PackedVector3Array()
	var e := PackedFloat32Array()
	var n := (points.size() - 1) * 4
	for i in n + 1:
		var x := float(i) / 4.0
		var k := mini(int(x), points.size() - 2)
		var q := points[k].cubic_interpolate(points[k + 1], points[maxi(k - 1, 0)], points[mini(k + 2, points.size() - 1)], x - k)
		c.append(Plan.devant(q.x, q.y, q.z))
		e.append(lerpf(r0, r1, float(i) / n))
	f.moulure("ecorce", c, Fabrique.rond(1.0, 8), Vector3.BACK, false, e)


# --- Fleurs --------------------------------------------------------------------------------------------------------------

func _massif(m: Array) -> void:
	var c := Vector3(m[0], 0, m[1])
	var b := Basis(Vector3.UP, deg_to_rad(m[4]))
	var l: float = m[2]
	var w: float = m[3]
	var h: float = m[5]
	# Bac de pierre ovale.
	var base := f.pose
	f.pose = Transform3D(b.scaled_local(Vector3(l, 1, w)), c)
	f.tour("marbre", Vector3.ZERO, PackedVector2Array([Vector2(1.0, 0), Vector2(1.0, 0.3), Vector2(1.06, 0.33), Vector2(1.06, 0.42), Vector2(0.9, 0.42)]), 24)
	f.tour("terre", Vector3.ZERO, PackedVector2Array([Vector2(0.92, 0.36), Vector2(0.0, 0.5)]), 16)
	f.pose = base
	var nb := int(34.0 * l * w)
	for k in nb:
		var a := alea.randf() * TAU
		var r := sqrt(alea.randf()) * 0.95
		var q := Vector3(cos(a) * r * l, 0, sin(a) * r * w)
		var t := alea.randf_range(0.7, 1.15) * h
		var n := (b * Vector3(q.x / l, 0.8, q.z / w)).normalized()
		carte(f, c + b * q + Vector3(0, 0.36 + t * 0.42, 0), t * 1.15, n, 2 if alea.randf() < 0.94 else 1, alea.randf_range(-0.25, 0.25), Vector3(alea.randf_range(-1, 1), 0.25, alea.randf_range(-1, 1)), 1.0, alea.randf_range(0.5, 1.05))
	# Une couche couchée cache la terre vue d'en haut, et déborde un peu du bac.
	for k in int(nb * 0.8):
		var a := alea.randf() * TAU
		var r := pow(alea.randf(), 0.35) * 1.02
		var t := alea.randf_range(0.55, 0.8) * h
		carte(f, c + b * Vector3(cos(a) * r * l, 0, sin(a) * r * w) + Vector3(0, 0.44 + t * 0.12 * (1.2 - r), 0), t, Vector3(0, 1, 0.3), 2, alea.randf() * TAU,
			Vector3(cos(a) * r * 0.7, 1.0, sin(a) * r * 0.7), 0.6, alea.randf_range(0.45, 0.95))
	f.lampe(c + Vector3(0, 0.7, 0), Color(1.0, 0.5, 0.3) * 1.1, 2.6)
	for k in 5:
		f.ampoule(c + b * Vector3(alea.randf_range(-l, l) * 0.8, 0.75, alea.randf_range(-w, w) * 0.7), 0.13)


func _tour_de_fontaine() -> void:
	for k in 210:
		var a := alea.randf() * TAU
		var devant := absf(wrapf(a - deg_to_rad(Plan.FONTAINE_ANGLE), -PI, PI))
		if devant < 0.42:
			continue
		var r := alea.randf_range(Plan.FONTAINE_BASSIN + 0.2, Plan.FONTAINE_MARCHE - 0.05)
		var d := Vector3(sin(a), 0, cos(a))
		var t := alea.randf_range(0.42, 0.7)
		carte(f, d * r + Vector3(0, 0.32 + t * 0.4, 0), t * 1.1, d + Vector3(0, 0.7, 0), 2, alea.randf_range(-0.3, 0.3), d + _au_hasard(0.7) * Vector3(1, 0.2, 1), 1.0, alea.randf_range(0.35, 0.8))
	for k in 60:      # jardinières dans le bassin, derrière la margelle
		var a := deg_to_rad(Plan.FONTAINE_ANGLE) + alea.randf_range(-0.55, 0.55)
		var d := Vector3(sin(a), 0, cos(a))
		carte(f, d * alea.randf_range(4.95, 5.35) + Vector3(0, 1.58 + alea.randf() * 0.12, 0), alea.randf_range(0.34, 0.52), d + Vector3(0, 0.7, 0), 2, alea.randf_range(-0.3, 0.3), d + _au_hasard(0.5), 1.0, alea.randf_range(0.3, 0.7))


## Les grosses fleurs floues en bas à gauche du visuel, et le bouquet du bord droit.
func _premier_plan() -> void:
	for q: Vector3 in [Vector3(10, 600, 4.4), Vector3(50, 640, 4.2), Vector3(-30, 640, 4.0), Vector3(100, 690, 3.8), Vector3(30, 700, 3.6), Vector3(-20, 720, 3.4),
			Vector3(170, 740, 3.7), Vector3(230, 730, 3.6), Vector3(280, 760, 3.5), Vector3(130, 770, 3.4), Vector3(60, 770, 3.3), Vector3(210, 790, 3.3),
			Vector3(45, 715, 3.3), Vector3(20, 745, 3.2), Vector3(90, 735, 3.2)]:
		for k in 3:
			var p := Plan.devant(q.x, q.y, q.z) + _au_hasard(0.1)
			carte(f, p, alea.randf_range(0.6, 0.85), Vector3(0.3, 0.7, 0.6), 2, alea.randf_range(-0.4, 0.4), Vector3(0, 0.3, 1) + _au_hasard(0.35))


# --- Falaises, cascades ------------------------------------------------------------------------------------------------------

func _falaises() -> void:
	for points: Array[Vector2] in [Plan.VIADUC_GAUCHE, Plan.VIADUC_DROIT]:
		var bruit := FastNoiseLite.new()
		bruit.seed = 3 if points[0].x < 0 else 8
		bruit.frequency = 0.11
		var sens := signf(points[0].x)
		var au := func(a: float, b: float) -> Vector3:
			var v := Plan.viaduc(points, lerpf(-0.25, 1.12, a))
			var y := lerpf(-1.0, 8.2, b)
			var recul := 11.0 + bruit.get_noise_2d(a * 55.0, y * 2.4) * 3.6 + b * 2.0
			if b > 0.92:
				recul += 16.0 * (b - 0.92) / 0.08
			var p: Vector2 = v[0] + v[1] * recul
			return Vector3(p.x, y + bruit.get_noise_2d(a * 40.0, 90.0) * 1.4 * b, p.y)
		f.nappe("roche", au, 64, 13, Vector2(58, 9.5), Vector3(-sens, 0.4, 0.2), true)
		for k in 190:
			var a := alea.randf()
			var b := pow(alea.randf(), 0.6) * 0.9
			var p: Vector3 = au.call(a, b)
			var vers := -(Plan.viaduc(points, lerpf(-0.25, 1.12, a))[1] as Vector2)
			var n := Vector3(vers.x, 0.7, vers.y)
			carte(f, p + Vector3(vers.x, 0.2, vers.y) * 0.5, alea.randf_range(1.2, 2.6), n, [3, 3, 1, 2][alea.randi() % 4], alea.randf() * TAU, n + _au_hasard(0.7))
		for k in 7:
			f.lampe(_plat(au.call((k + 0.5) / 7.0, 0.0), 1.2) , Color(1.0, 0.5, 0.24) * 5.0, 9.0)
	# Rochers des deux cascades de la terrasse.
	for c: float in [-1.0, 1.0]:
		var x := 16.9 if c > 0 else -16.6
		for k in 26:
			var p := Vector3(x + alea.randf_range(-2.9, 2.9), alea.randf_range(4.6, 5.7), Plan.Z_TERRASSE + alea.randf_range(0.2, 0.9))
			carte(f, p, alea.randf_range(0.9, 1.7), Vector3(0, 0.5, 1), [1, 3, 1][k % 3], alea.randf() * TAU, Vector3(0, 0.3, 1) + _au_hasard(0.5))
		f.lampe(Vector3(x, 1.0, Plan.Z_TERRASSE + 1.6), Color(0.7, 0.62, 1.0) * 2.4, 5.0)


func _plat(p: Vector3, y: float) -> Vector3:
	return Vector3(p.x * 0.94, y, p.z)


# --- Collines -----------------------------------------------------------------------------------------------------------------

func _collines() -> void:
	var bruit := FastNoiseLite.new()
	bruit.seed = 21
	bruit.frequency = 0.012
	var au := func(a: float, b: float) -> Vector3:
		var ang := a * TAU
		var r := lerpf(40.0, 150.0, b)
		var x := sin(ang)
		var z := cos(ang)
		var forme := 6.0 + 15.0 * smoothstep(0.0, 0.75, b) + bruit.get_noise_2d(x * r, z * r) * 10.0 * smoothstep(0.05, 0.5, b)
		# Plus bas derrière le palais (on n'y voit que le ciel) et côté jardin (la vue s'ouvre).
		var palais := smoothstep(0.80, 0.97, -z)
		var jardin := smoothstep(0.45, 0.95, z)
		forme = lerpf(forme, 4.0 + 8.0 * b, maxf(palais * 0.85, jardin * 0.75))
		if z > 0.3 and b < 0.12:
			forme = minf(forme, lerpf(forme, -1.0, smoothstep(0.3, 0.6, z)))
		return Vector3(x * r, forme, z * r)
	f.nappe("colline", au, 72, 10, Vector2(120, 30), Vector3.UP, true)
	for k in 1050:
		var a := alea.randf()
		var b := pow(alea.randf(), 0.8)
		var p: Vector3 = au.call(a, b)
		if p.y < 3.0:
			continue
		var t := alea.randf_range(3.2, 6.2) * (0.75 + 0.6 * b)
		var vers := Vector3(-p.x, 0, -p.z).normalized()
		for i in 2:
			carte(f, p + Vector3(alea.randf_range(-1.4, 1.4), t * (0.3 + 0.24 * i), alea.randf_range(-1.4, 1.4)), t * (1.0 - 0.18 * i), Vector3(vers.x * 0.5 + 0.35, 0.75, vers.z * 0.5 + 0.4), 3, alea.randf() * TAU, vers + _au_hasard(0.35) * Vector3(1, 0.3, 1), 0.3)
