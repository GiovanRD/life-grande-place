class_name ChantierInstruments
extends RefCounted
## Fabrique les huit instruments du Théâtre des Ailes, éclairés à leur place sur la scène (voir Instruments). Chaque pièce
## a sa section : « i_piano » pour ce qui reste posé, « i_objet_violon » pour ce que le musicien prend en main ; le
## maillage est enregistré dans son propre repère (instruments/*.res).
## La matière est notée dans UV2.x (voir shaders/instrument.gdshader).

enum {LAQUE, IVOIRE, EBENE, OR, ACIER, ROUX, EPICEA, PALISSANDRE, PEAU, VELOURS, PRUNE, BRONZE, FEUTRE, CUIR, ROUGE, BLEU}

const M := "instrument"

var f: Fabrique
var poses := {}                            # section -> repère, pour y ramener le maillage


func batir(atelier: Fabrique) -> void:
	f = atelier
	_ouvrir("i_piano", Instruments.pose(Instruments.PIANO))
	_piano()
	_ouvrir("i_batterie", Instruments.pose(Instruments.BATTERIE))
	_batterie()
	_ouvrir("i_contrebasse", Instruments.pose(Instruments.CONTREBASSE))
	_contrebasse()
	_ouvrir("i_harpe", Instruments.pose(Instruments.HARPE))
	_harpe()
	_ouvrir("i_guitare", Instruments.pose(Instruments.GUITARE))
	_pied_de_guitare()
	_ouvrir("i_violon", Instruments.pose(Instruments.VIOLON))
	_gueridon(Vector3(0.66, 0, 0.0), 0.79, 0.25)
	_ouvrir("i_flute", Instruments.pose(Instruments.FLUTE))
	_gueridon(Vector3(0.56, 0, 0.04), 0.80, 0.22)
	_ouvrir("i_marimba", Instruments.pose(Instruments.MARIMBA))
	_marimba()
	for o: String in Instruments.OBJETS:
		_ouvrir("i_objet_" + o, Instruments.pose(Instruments.OBJETS[o]) * Instruments.repos(o))
		match o:
			"guitare": _guitare()
			"violon": _violon()
			"archet": _archet()
			"flute": _flute()
			"baguette_g", "baguette_d": _baguette()
			_: _mailloche()
	f.lueur_propre = 1.0


func _ouvrir(section: String, pose: Transform3D) -> void:
	f.section = section
	f.pose = pose
	poses[section] = pose


# --- Outils -----------------------------------------------------------------------------------------------------------------------------

func _en(matiere: int) -> void:
	f.lueur_propre = float(matiere)


## Construit dans un repère posé à l'intérieur du repère courant.
func _dans(t: Transform3D, quoi: Callable) -> void:
	var avant := f.pose
	f.pose = f.pose * t
	quoi.call()
	f.pose = avant


## Tige de `a` à `b`, bouchée aux deux bouts.
func _tige(m: int, a: Vector3, b: Vector3, ra: float, rb := -1.0, cotes := 8) -> void:
	_en(m)
	rb = ra if rb < 0.0 else rb
	var y := (b - a).normalized()
	var z := Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP
	var l := a.distance_to(b)
	_dans(Instruments.dresser(a, y, z), func() -> void: f.tour(M, Vector3.ZERO, PackedVector2Array([Vector2(0, 0), Vector2(ra, 0), Vector2(rb, l), Vector2(0, l)]), cotes))


func _tour(m: int, c: Vector3, profil: Array, cotes := 20, lisse := true) -> void:
	_en(m)
	f.tour(M, c, PackedVector2Array(profil), cotes, lisse)


func _boite(m: int, c: Vector3, t: Vector3, dessous := true) -> void:
	_en(m)
	f.boite(M, c, t, 0.4, dessous)


func _fil(m: int, chemin: Array, r: float, cotes := 5, boucle := false, haut := Vector3.BACK) -> void:
	_en(m)
	f.moulure(M, PackedVector3Array(chemin), Fabrique.rond(r, cotes), haut, boucle)


## Une courbe qui passe par ces points (x croissants).
static func _courbe(p: Array, x: float) -> float:
	var n := p.size()
	if x <= p[0].x:
		return p[0].y
	if x >= p[n - 1].x:
		return p[n - 1].y
	var i := 0
	while x > p[i + 1].x:
		i += 1
	var a: Vector2 = p[i]
	var b: Vector2 = p[i + 1]
	var ta: float = (b.y - p[maxi(i - 1, 0)].y) / maxf(b.x - p[maxi(i - 1, 0)].x, 0.0001)
	var tb: float = (p[mini(i + 2, n - 1)].y - a.y) / maxf(p[mini(i + 2, n - 1)].x - a.x, 0.0001)
	var h := b.x - a.x
	var t := (x - a.x) / h
	return a.y * (2 * t * t * t - 3 * t * t + 1) + ta * h * (t * t * t - 2 * t * t + t) + b.y * (3 * t * t - 2 * t * t * t) + tb * h * (t * t * t - t * t)


func _tabouret(rond_ := false) -> void:
	var h := Instruments.SIEGE
	if rond_:
		_tour(VELOURS, Vector3.ZERO, [Vector2(0.155, h - 0.075), Vector2(0.172, h - 0.055), Vector2(0.172, h - 0.02), Vector2(0.14, h), Vector2(0.0, h + 0.004)], 22)
		_tour(OR, Vector3.ZERO, [Vector2(0.0, h - 0.085), Vector2(0.150, h - 0.085), Vector2(0.160, h - 0.070)], 22)
		_tige(ACIER, Vector3(0, 0.12, 0), Vector3(0, h - 0.08, 0), 0.016)
		for k in 3:
			var a := TAU * k / 3.0 + 0.5
			_tige(ACIER, Vector3(0, 0.26, 0), Vector3(sin(a) * 0.23, 0.01, cos(a) * 0.23), 0.010)
		return
	var coussin := func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0)
		var z := (v * 2.0 - 1.0)
		var bord := pow(maxf(absf(x), absf(z)), 6.0)
		return Vector3(x * 0.27, h - 0.045 * bord - 0.006 * sin(x * 9.0) * sin(z * 7.0), z * 0.175)
	_en(VELOURS)
	f.nappe(M, coussin, 12, 8, Vector2(0.5, 0.35), Vector3.UP)
	_boite(VELOURS, Vector3(0, h - 0.065, 0), Vector3(0.54, 0.05, 0.35))
	_boite(LAQUE, Vector3(0, h - 0.105, 0), Vector3(0.52, 0.045, 0.33))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_tour(LAQUE, Vector3(0.23 * x, 0, 0.135 * z), [Vector2(0.012, 0.0), Vector2(0.016, 0.03), Vector2(0.012, 0.06), Vector2(0.024, 0.24), Vector2(0.024, h - 0.12)], 10)


# --- Piano à queue ----------------------------------------------------------------------------------------------------------------------

const GALBE: Array[Vector2] = [Vector2(0.28, -0.73), Vector2(0.80, -0.73), Vector2(0.98, -0.665), Vector2(1.15, -0.50), Vector2(1.32, -0.27), Vector2(1.48, -0.05), Vector2(1.62, 0.09), Vector2(1.74, 0.19), Vector2(1.82, 0.31), Vector2(1.86, 0.47)]
const DOS: Array[Vector2] = [Vector2(0.28, 0.73), Vector2(1.60, 0.73), Vector2(1.74, 0.725), Vector2(1.82, 0.68), Vector2(1.86, 0.57)]


func _piano() -> void:
	_dans(Transform3D.IDENTITY, _tabouret)
	var contour := PackedVector3Array()
	for i in 29:
		var z := lerpf(0.30, 1.86, pow(i / 28.0, 0.8))
		contour.append(Vector3(_courbe(GALBE, z), 0.62, z))
	for i in range(28, -1, -1):
		var z := lerpf(0.30, 1.86, 1.0 - pow(1.0 - i / 28.0, 1.5) if i < 28 else 1.0)
		contour.append(Vector3(_courbe(DOS, z), 0.62, z))
	_en(LAQUE)
	f.moulure(M, contour, Fabrique.rect(0.05, 0.36, 0, 0.18), Vector3.UP)
	_fil(OR, Array(contour).map(func(p: Vector3) -> Vector3: return Vector3(p.x, 0.986, p.z)), 0.007, 5, false, Vector3.UP)
	_en(LAQUE)
	f.nappe(M, func(u: float, v: float) -> Vector3:
		var z := lerpf(0.32, 1.85, v)
		return Vector3(lerpf(_courbe(GALBE, z), _courbe(DOS, z), u), 0.63, z), 6, 12, Vector2(1.4, 1.5), Vector3.DOWN)
	# Le cadre doré, la table et les cordes.
	_en(OR)
	f.nappe(M, func(u: float, v: float) -> Vector3:
		var z := lerpf(0.58, 1.84, v)
		var x := lerpf(_courbe(GALBE, z) + 0.02, _courbe(DOS, z) - 0.02, u)
		return Vector3(x, 0.845 + 0.012 * sin(x * 24.0 + z * 7.0) * smoothstep(0.75, 0.95, z), z), 24, 22, Vector2(1.4, 1.3), Vector3.UP)
	for k in 26:
		var x := lerpf(-0.64, 0.60, k / 25.0)
		var fin := 0.92
		while fin < 1.76 and x > _courbe(GALBE, fin + 0.05) + 0.04:
			fin += 0.02
		_en(ACIER)
		f.moulure(M, PackedVector3Array([Vector3(x, 0.885, 0.66), Vector3(x + 0.03 * (fin - 0.7), 0.880, fin)]), Fabrique.rond(0.0028 if k < 16 else 0.0045, 3), Vector3.UP)
	_boite(EBENE, Vector3(-0.02, 0.900, 0.78), Vector3(1.28, 0.035, 0.035))
	_boite(ROUX, Vector3(-0.02, 0.86, 0.62), Vector3(1.38, 0.06, 0.06))
	# Le clavier entre ses joues.
	_boite(LAQUE, Vector3(0, 0.665, 0.42), Vector3(1.42, 0.09, 0.26))
	_boite(LAQUE, Vector3(0, 0.695, 0.318), Vector3(1.42, 0.075, 0.034))
	for s: float in [-1.0, 1.0]:
		_boite(LAQUE, Vector3(0.685 * s, 0.75, 0.43), Vector3(0.095, 0.13, 0.27))
	_boite(LAQUE, Vector3(0, 0.80, 0.545), Vector3(1.36, 0.18, 0.03))
	_boite(OR, Vector3(0, 0.862, 0.5285), Vector3(1.20, 0.005, 0.003))
	_boite(ROUGE, Vector3(0, 0.739, 0.522), Vector3(1.26, 0.006, 0.012))
	for midi in range(24, 109):
		var p := Instruments.touche(midi)
		if absf(p.x) > 0.635:
			continue
		if Instruments.est_noire(midi):
			_boite(EBENE, Vector3(p.x, 0.744, 0.473), Vector3(0.0115, 0.022, 0.098), false)
		else:
			_en(IVOIRE)
			f.pan(M, Vector3(p.x - 0.0110, 0.735, 0.340), Vector3(p.x + 0.0110, 0.735, 0.340), Vector3(p.x + 0.0110, 0.735, 0.522), Vector3(p.x - 0.0110, 0.735, 0.522), Vector3.UP, 0.12)
			f.pan(M, Vector3(p.x - 0.0110, 0.715, 0.340), Vector3(p.x + 0.0110, 0.715, 0.340), Vector3(p.x + 0.0110, 0.735, 0.340), Vector3(p.x - 0.0110, 0.735, 0.340), Vector3.FORWARD, 0.12)
	# Le pupitre et sa partition.
	_dans(Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3(0, 0.99, 0.66)), func() -> void:
		_boite(LAQUE, Vector3(0, 0.115, 0), Vector3(0.62, 0.23, 0.014))
		_boite(OR, Vector3(0, 0.235, 0), Vector3(0.62, 0.008, 0.018))
		_boite(LAQUE, Vector3(0, 0.012, -0.022), Vector3(0.62, 0.012, 0.040))
		for s: float in [-1.0, 1.0]:
			_boite(IVOIRE, Vector3(0.112 * s, 0.128, -0.011), Vector3(0.212, 0.205, 0.004))
			for k in 6:
				_boite(EBENE, Vector3(0.112 * s, 0.205 - 0.030 * k, -0.0137), Vector3(0.17, 0.0065, 0.001)))
	# Le couvercle, ouvert vers le public, et sa béquille.
	var angle := deg_to_rad(37.0)
	for face: float in [-1.0, 1.0]:
		_en(LAQUE)
		f.nappe(M, func(u: float, v: float) -> Vector3:
			var z := lerpf(0.60, 1.885, v)
			var r := lerpf(0.0, 0.745 - _courbe(GALBE, minf(z, 1.86)) + 0.015, u)
			return Vector3(0.752 - r * cos(angle), 0.99 + r * sin(angle), z) + Vector3(sin(angle), cos(angle), 0) * 0.010 * face, 14, 16, Vector2(1.4, 1.3), Vector3(sin(angle), cos(angle), 0) * face)
	var bord := []
	for i in 25:
		var z := lerpf(0.60, 1.885, i / 24.0)
		var r := 0.745 - _courbe(GALBE, minf(z, 1.86)) + 0.015
		bord.append(Vector3(0.752 - r * cos(angle), 0.99 + r * sin(angle), z))
	bord.push_front(Vector3(0.752, 0.99, 0.60))
	_fil(LAQUE, bord, 0.013, 6, false, Vector3(sin(angle), cos(angle), 0))
	_tige(LAQUE, Vector3(-0.66, 0.97, 0.93), Vector3(0.752 - 1.16 * cos(angle), 0.985 + 1.16 * sin(angle), 1.02), 0.010)
	# Trois pieds tournés et la lyre des pédales.
	for p: Vector3 in [Vector3(-0.60, 0, 0.46), Vector3(0.60, 0, 0.46), Vector3(0.42, 0, 1.56)]:
		_tour(OR, p, [Vector2(0.0, 0.0), Vector2(0.026, 0.012), Vector2(0.030, 0.035), Vector2(0.020, 0.06)], 12)
		_tour(LAQUE, p, [Vector2(0.024, 0.055), Vector2(0.040, 0.075), Vector2(0.030, 0.11), Vector2(0.046, 0.30), Vector2(0.060, 0.45), Vector2(0.046, 0.49), Vector2(0.070, 0.53), Vector2(0.070, 0.63)], 16)
	for s: float in [-1.0, 1.0]:
		_tige(LAQUE, Vector3(0.075 * s, 0.62, 0.66), Vector3(0.060 * s, 0.13, 0.60), 0.011)
	_boite(LAQUE, Vector3(0, 0.115, 0.60), Vector3(0.24, 0.05, 0.13))
	for k in 3:
		_boite(OR, Vector3(0.06 * (k - 1), 0.095, 0.49), Vector3(0.022, 0.010, 0.13))


# --- Batterie --------------------------------------------------------------------------------------------------------------------------------

## Un fût : l'origine au milieu de la peau, qui regarde vers +Y.
func _fut(r: float, h: float, peau_dessous := false) -> void:
	_tour(PRUNE, Vector3.ZERO, [Vector2(r, -h), Vector2(r, 0.0)], 32, false)
	for y: float in [-0.004, -h + 0.02]:
		_tour(OR, Vector3(0, y, 0), [Vector2(r + 0.001, -0.022), Vector2(r + 0.010, -0.020), Vector2(r + 0.010, 0.004), Vector2(r - 0.004, 0.008)], 32, false)
	_tour(PEAU, Vector3(0, -0.006, 0), [Vector2(r - 0.002, 0.0), Vector2(r * 0.55, 0.0), Vector2(0.0, 0.0)], 28, false)
	if peau_dessous:
		_tour(CUIR, Vector3(0, -h + 0.006, 0), [Vector2(0.0, 0.0), Vector2(r * 0.55, 0.0), Vector2(r - 0.002, 0.0)], 28, false)
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var d := Vector3(sin(a), 0, cos(a))
		_boite(OR, d * (r + 0.008) + Vector3(0, -h * 0.5, 0), Vector3(0.014, minf(h * 0.55, 0.10), 0.014))
		_tige(ACIER, d * (r + 0.010) + Vector3(0, -h + 0.02, 0), d * (r + 0.010) + Vector3(0, -0.02, 0), 0.0028, -1.0, 4)


## Une cymbale : l'origine à son centre, bombée vers +Y.
func _cymbale(r: float, bombe := 0.030) -> void:
	for face: float in [1.0, -1.0]:
		_en(BRONZE)
		f.nappe(M, func(u: float, v: float) -> Vector3:
			var d := r * v
			var y := bombe * (1.0 - smoothstep(0.0, 0.26, v)) * 0.9 + bombe * 0.55 * (1.0 - v)
			return Vector3(sin(u * TAU) * d, y + 0.0008 * face, cos(u * TAU) * d), 30, 9, Vector2.ONE, Vector3.UP * face)
	_tour(FEUTRE, Vector3(0, bombe * 1.3, 0), [Vector2(0.016, 0.0), Vector2(0.016, 0.016), Vector2(0.0, 0.018)], 8, false)


func _trepied(p: Vector3, h: float, r := 0.24, tourne := 0.0) -> void:
	_tige(ACIER, p + Vector3(0, 0.10, 0), p + Vector3(0, h, 0), 0.010)
	_tige(ACIER, p + Vector3(0, 0.10, 0), p + Vector3(0, h * 0.55, 0), 0.015)
	for k in 3:
		var a := TAU * k / 3.0 + tourne
		_tige(ACIER, p + Vector3(0, 0.27, 0), p + Vector3(sin(a) * r, 0.010, cos(a) * r), 0.009)


func _batterie() -> void:
	_tabouret(true)
	var c := Instruments.FRAPPES
	# Grosse caisse : couchée, le papillon des LIFE vers le public.
	_dans(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.05, 0.30, 1.16)), func() -> void: _fut(0.29, 0.42, true))
	for s: float in [-1.0, 1.0]:
		_tige(ACIER, Vector3(-0.05 + 0.26 * s, 0.20, 1.06), Vector3(-0.05 + 0.40 * s, 0.01, 1.16), 0.009)
	var s_ := f.surface("papillon_fond")
	var o := s_.v.size()
	f.lueur_propre = 1.05
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		f.sommet(s_, Vector3(-0.05 + q.x * 0.245, 0.31 + q.y * 0.245, 1.172), Vector3.BACK, Vector2(0.5 + 0.5 * q.x, 0.5 - 0.5 * q.y))
	f.carre(s_, o, o + 1, o + 2, o + 3)
	# La pédale et sa batte.
	_boite(ACIER, Vector3(-0.05, 0.035, 0.58), Vector3(0.09, 0.014, 0.27))
	_tige(ACIER, Vector3(-0.05, 0.05, 0.69), Vector3(-0.05, 0.27, 0.71), 0.006)
	_tige(FEUTRE, Vector3(-0.05, 0.30, 0.69), Vector3(-0.05, 0.30, 0.735), 0.024)
	# Caisse claire sur son pied.
	_dans(Transform3D(Basis(Vector3.RIGHT, -0.10), c[1]), func() -> void: _fut(0.178, 0.145))
	_trepied(Vector3(c[1].x, 0, c[1].z + 0.01), 0.46, 0.20)
	for k in 3:
		var a := TAU * k / 3.0
		_tige(ACIER, c[1] + Vector3(0, -0.20, 0.01), c[1] + Vector3(sin(a) * 0.17, -0.155, cos(a) * 0.17), 0.007)
	# Deux toms sur la grosse caisse, un tom basse sur trois pattes.
	for t: Array in [[c[3], 0.135, 0.19], [Vector3(-0.22, 0.845, 0.73), 0.15, 0.20]]:
		var ou: Vector3 = t[0]
		_dans(Transform3D(Basis(Vector3.RIGHT, -0.34) * Basis(Vector3.BACK, 0.10 * signf(ou.x)), ou), func() -> void: _fut(t[1], t[2], true))
		_tige(ACIER, Vector3(-0.05 + 0.05 * signf(ou.x), 0.58, 0.93), Vector3(ou.x * 0.55, 0.72, 0.86), 0.011)
		_tige(ACIER, Vector3(ou.x * 0.55, 0.72, 0.86), ou + Vector3(0, -0.13, 0.13), 0.011)
	_dans(Transform3D(Basis(Vector3.RIGHT, -0.06), c[4]), func() -> void: _fut(0.205, 0.37, true))
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		_tige(ACIER, c[4] + Vector3(sin(a) * 0.222, -0.16, cos(a) * 0.222), Vector3(c[4].x + sin(a) * 0.235, 0.01, c[4].z + cos(a) * 0.235), 0.008)
	# Charley, cymbale et crash.
	_trepied(Vector3(c[2].x, 0, c[2].z), c[2].y + 0.13, 0.20, 0.6)
	_dans(Transform3D(Basis.IDENTITY, c[2]), func() -> void: _cymbale(0.178, 0.026))
	_dans(Transform3D(Basis(Vector3.RIGHT, PI), c[2] - Vector3(0, 0.018, 0)), func() -> void: _cymbale(0.178, 0.022))
	_boite(ACIER, Vector3(c[2].x, 0.035, 0.30), Vector3(0.08, 0.012, 0.25))
	for t: Array in [[6, 0.255, Basis(Vector3.RIGHT, -0.28) * Basis(Vector3.BACK, -0.24)], [7, 0.220, Basis(Vector3.RIGHT, -0.34) * Basis(Vector3.BACK, 0.22)]]:
		var ou := c[int(t[0])]
		_dans(Transform3D(t[2], ou), func() -> void: _cymbale(t[1], 0.030))
		var pied := Vector3(ou.x * 1.12, 0, ou.z + 0.14)
		_trepied(pied, ou.y - 0.12, 0.24, 1.0)
		_tige(ACIER, pied + Vector3(0, ou.y - 0.12, 0), ou, 0.008)


func _baguette() -> void:
	_tour(EPICEA, Vector3.ZERO, [Vector2(0.0, -0.075), Vector2(0.007, -0.072), Vector2(0.0072, 0.22), Vector2(0.0034, 0.315), Vector2(0.0062, 0.326), Vector2(0.0, 0.338)], 7)


# --- Cordes : une caisse à fond bombé ------------------------------------------------------------------------------------------------------------

const VIOLE: Array[Vector2] = [Vector2(0.0, 0.10), Vector2(0.02, 0.48), Vector2(0.08, 0.80), Vector2(0.20, 1.0), Vector2(0.32, 0.88), Vector2(0.375, 0.80), Vector2(0.40, 0.66), Vector2(0.50, 0.545), Vector2(0.60, 0.60), Vector2(0.635, 0.72), Vector2(0.70, 0.79), Vector2(0.80, 0.80), Vector2(0.90, 0.68), Vector2(0.97, 0.40), Vector2(1.0, 0.13)]
const GUITARE: Array[Vector2] = [Vector2(0.0, 0.16), Vector2(0.02, 0.48), Vector2(0.10, 0.84), Vector2(0.24, 1.0), Vector2(0.40, 0.87), Vector2(0.56, 0.665), Vector2(0.66, 0.665), Vector2(0.80, 0.77), Vector2(0.90, 0.70), Vector2(0.97, 0.42), Vector2(1.0, 0.16)]


## La caisse : bas en y0, longue de `l`, large de deux fois `demi`, épaisse de `ep` ; la table regarde vers +Z.
func _caisse(forme: Array[Vector2], y0: float, l: float, demi: float, ep: float, bombe: float, table: int, dos: int) -> void:
	for face: float in [1.0, -1.0]:
		_en(table if face > 0.0 else dos)
		f.nappe(M, func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			var b := sin(PI * clampf(v, 0.02, 0.98))
			return Vector3(x * demi * _courbe(forme, v), y0 + l * v, face * (ep * 0.5 + bombe * (1.0 - pow(absf(x), 2.4)) * sqrt(b))), 12, 34, Vector2(demi * 2.0, l), Vector3.BACK * face)
	var tour: Array[Vector3] = []
	for i in 41:
		var v := i / 40.0
		tour.append(Vector3(demi * _courbe(forme, v), y0 + l * v, 0))
	for i in range(40, -1, -1):
		var v := i / 40.0
		tour.append(Vector3(-demi * _courbe(forme, v), y0 + l * v, 0))
	_en(dos)
	f.nappe(M, func(u: float, v: float) -> Vector3:
		var k := u * (tour.size() - 1)
		var i := mini(int(k), tour.size() - 2)
		return tour[i].lerp(tour[i + 1], k - i) + Vector3(0, 0, (v - 0.5) * ep), 90, 1, Vector2(l * 2.4, ep), Vector3.BACK)
	for face: float in [1.0, -1.0]:                       # le filet qui souligne le bord
		_fil(EBENE if face > 0.0 else dos, tour.map(func(p: Vector3) -> Vector3: return p * Vector3(0.985, 1, 1) + Vector3(0, 0, face * ep * 0.5)), l * 0.0065, 4, true)


## Le manche, la touche, la tête en volute et les chevilles d'un instrument à archet. `e` : longueur de la caisse.
func _manche_a_volute(y0: float, e: float, ep: float) -> void:
	var haut := y0 + e * 1.0
	var bout := y0 + e * 1.37
	var z := ep * 0.5
	_en(ROUX)
	f.moulure(M, PackedVector3Array([Vector3(0, haut - e * 0.03, z - e * 0.012), Vector3(0, bout, z + e * 0.004)]), Fabrique.rect(e * 0.074, e * 0.058), Vector3.BACK)
	# La touche, de la tête jusqu'au-dessus de la table.
	_en(EBENE)
	f.moulure(M, PackedVector3Array([Vector3(0, y0 + e * 0.66, z + e * 0.072), Vector3(0, bout, z + e * 0.036)]), PackedVector2Array([Vector2(-e * 0.056, -e * 0.012), Vector2(-e * 0.050, e * 0.004), Vector2(0, e * 0.012), Vector2(e * 0.050, e * 0.004), Vector2(e * 0.056, -e * 0.012)]), Vector3.BACK, false, PackedFloat32Array([1.0, 0.62]))
	# Le chevillier et la volute.
	_en(ROUX)
	f.moulure(M, PackedVector3Array([Vector3(0, bout, z + e * 0.004), Vector3(0, bout + e * 0.14, z - e * 0.016), Vector3(0, bout + e * 0.20, z - e * 0.030)]), Fabrique.rect(e * 0.070, e * 0.070), Vector3.BACK, false, PackedFloat32Array([1.0, 0.86, 0.70]))
	var v := Vector3(0, bout + e * 0.235, z - e * 0.012)
	for k: Array in [[0.050, 0.030], [0.034, 0.042], [0.018, 0.052]]:
		_tige(ROUX, v - Vector3(e * k[1], 0, 0), v + Vector3(e * k[1], 0, 0), e * k[0], -1.0, 16)
	for k in 4:
		var s := 1.0 if k % 2 == 0 else -1.0
		var y := bout + e * (0.035 + 0.030 * k)
		_tige(EBENE, Vector3(-s * e * 0.04, y, z - e * 0.010), Vector3(s * e * 0.105, y, z - e * 0.010), e * 0.010, e * 0.014, 8)
		_tige(EBENE, Vector3(s * e * 0.10, y, z - e * 0.010), Vector3(s * e * 0.150, y, z - e * 0.010), e * 0.026, e * 0.022, 8)


func _cordes_a_archet(y0: float, e: float, ep: float, bombe: float, grosseur: float) -> void:
	var z := ep * 0.5
	var chevalet := y0 + e * 0.47
	var haut := z + bombe + e * 0.092
	# Chevalet, cordier, ouïes.
	_en(EPICEA)
	f.moulure(M, PackedVector3Array([Vector3(-e * 0.060, chevalet, z + bombe * 0.8), Vector3(-e * 0.030, chevalet, haut - e * 0.02), Vector3(e * 0.030, chevalet, haut - e * 0.02), Vector3(e * 0.060, chevalet, z + bombe * 0.8)]), Fabrique.rect(e * 0.014, e * 0.032), Vector3.UP)
	_en(EBENE)
	f.moulure(M, PackedVector3Array([Vector3(0, y0 + e * 0.03, z + bombe * 0.55 + e * 0.02), Vector3(0, y0 + e * 0.32, z + bombe + e * 0.055)]), Fabrique.rect(e * 0.080, e * 0.022), Vector3.BACK, false, PackedFloat32Array([0.55, 1.0]))
	for s: float in [-1.0, 1.0]:
		var ouie := []
		for i in 13:
			var u := i / 12.0
			ouie.append(Vector3(s * e * (0.118 + 0.022 * sin((u - 0.5) * TAU * 0.92)), y0 + e * lerpf(0.385, 0.590, u), z + bombe * 0.80 + e * 0.004))
		_fil(EBENE, ouie, e * 0.0085, 4)
		for b: int in [0, 12]:
			_tige(EBENE, ouie[b] - Vector3(0, 0, e * 0.006), ouie[b] + Vector3(0, 0, e * 0.006), e * 0.014, -1.0, 8)
	for k in 4:
		var x := (k - 1.5) / 1.5
		_fil(ACIER, [Vector3(x * e * 0.022, y0 + e * 0.31, z + bombe + e * 0.060), Vector3(x * e * 0.034, chevalet, haut), Vector3(x * e * 0.018, y0 + e * 1.37, z + e * 0.052)], grosseur * (1.25 - 0.14 * k), 4)


func _contrebasse() -> void:
	var t := Instruments.dresser(Instruments.CONTREBASSE_BAS, Instruments.CONTREBASSE_HAUT - Instruments.CONTREBASSE_BAS, Instruments.CONTREBASSE_FACE)
	_dans(t, func() -> void:
		var e := 1.075
		var y0 := 0.185
		_caisse(VIOLE, y0, e, 0.325, 0.185, 0.030, ROUX, ROUX)
		_manche_a_volute(y0, e, 0.185)
		_cordes_a_archet(y0, e, 0.185, 0.030, 0.0026)
		_tige(ACIER, Vector3(0, 0.0, 0), Vector3(0, 0.20, 0), 0.006, 0.009)
		_tige(EBENE, Vector3(0, 0.155, 0), Vector3(0, 0.20, 0), 0.022))
	# La béquille qui la tient debout.
	_tige(ACIER, Vector3(0.10, 0.62, 0.34), Vector3(0.10, 0.02, 0.10), 0.009)
	_tige(ACIER, Vector3(-0.12, 0.02, 0.06), Vector3(0.32, 0.02, 0.06), 0.009)


## Le violon : l'origine au chevalet, contre la table ; +Y vers la volute.
func _violon() -> void:
	_dans(Transform3D(Basis.IDENTITY, Vector3(0, -0.47 * 0.357, -0.018)), func() -> void:
		var e := 0.357
		_caisse(VIOLE, 0.0, e, 0.104, 0.036, 0.012, ROUX, ROUX)
		_manche_a_volute(0.0, e, 0.036)
		_cordes_a_archet(0.0, e, 0.036, 0.012, 0.0009)
		_tour(EBENE, Vector3(0.045, 0.018, 0.020), [Vector2(0.034, 0.0), Vector2(0.034, 0.008), Vector2(0.024, 0.013), Vector2(0.0, 0.010)], 14))


## L'archet : l'origine à la hausse, +Y vers la pointe, la mèche du côté de +Z.
func _archet() -> void:
	var bois := []
	for i in 13:
		var u := i / 12.0
		bois.append(Vector3(0, lerpf(-0.03, 0.70, u), -0.004 + 0.016 * sin(PI * u)))
	_en(PALISSANDRE)
	f.moulure(M, PackedVector3Array(bois), Fabrique.rond(0.0045, 6), Vector3.BACK, false, PackedFloat32Array([1.1, 1.1, 1.05, 1.0, 1.0, 0.95, 0.95, 0.9, 0.85, 0.8, 0.75, 0.7, 0.7]))
	_boite(PEAU, Vector3(0, 0.345, 0.023), Vector3(0.010, 0.665, 0.0015))
	_boite(EBENE, Vector3(0, 0.016, 0.011), Vector3(0.012, 0.045, 0.022))
	_boite(IVOIRE, Vector3(0, 0.690, 0.009), Vector3(0.008, 0.016, 0.028))
	_tige(OR, Vector3(0, -0.045, -0.004), Vector3(0, -0.028, -0.004), 0.006)


## La guitare : l'origine au milieu de la rosace, contre la table ; +Y vers la tête.
func _guitare() -> void:
	var l := 0.490
	var bas := -0.315
	_dans(Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.050)), func() -> void:
		_caisse(GUITARE, bas, l, 0.186, 0.096, 0.004, EPICEA, PALISSANDRE))
	_tige(CUIR, Vector3(0, 0, -0.004), Vector3(0, 0, 0.0030), 0.043, -1.0, 24)
	for r: float in [0.047, 0.056]:
		var anneau := []
		for k in 28:
			anneau.append(Vector3(sin(TAU * k / 28.0) * r, cos(TAU * k / 28.0) * r, 0.003))
		_fil(OR if r < 0.05 else PRUNE, anneau, 0.0028, 4, true)
	_boite(EBENE, Vector3(0, -0.185, 0.006), Vector3(0.170, 0.026, 0.012))
	_boite(IVOIRE, Vector3(0, -0.185, 0.013), Vector3(0.080, 0.005, 0.006))
	# Manche, touche, frettes et tête.
	_en(PALISSANDRE)
	f.moulure(M, PackedVector3Array([Vector3(0, 0.165, -0.010), Vector3(0, 0.465, -0.010)]), PackedVector2Array([Vector2(-0.028, 0.012), Vector2(-0.022, -0.006), Vector2(0, -0.013), Vector2(0.022, -0.006), Vector2(0.028, 0.012)]), Vector3.BACK)
	_boite(EBENE, Vector3(0, 0.255, 0.006), Vector3(0.057, 0.425, 0.008))
	for k in 15:
		var y := 0.465 - 0.65 * (1.0 - pow(2.0, -(k + 1) / 12.0))
		_boite(OR, Vector3(0, y, 0.0105), Vector3(0.056, 0.0018, 0.0016))
	_boite(IVOIRE, Vector3(0, 0.468, 0.008), Vector3(0.056, 0.006, 0.012))
	_dans(Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 0.472, 0.0)), func() -> void:
		_boite(PALISSANDRE, Vector3(0, 0.090, -0.004), Vector3(0.070, 0.180, 0.016))
		_boite(OR, Vector3(0, 0.180, -0.004), Vector3(0.060, 0.004, 0.017))
		for s: float in [-1.0, 1.0]:
			for k in 3:
				_tige(OR, Vector3(0.034 * s, 0.045 + 0.045 * k, -0.004), Vector3(0.052 * s, 0.045 + 0.045 * k, -0.004), 0.003)
				_boite(IVOIRE, Vector3(0.058 * s, 0.045 + 0.045 * k, -0.004), Vector3(0.014, 0.018, 0.008)))
	for k in 6:
		var x := (k - 2.5) / 2.5
		_fil(ACIER if k < 3 else PEAU, [Vector3(x * 0.029, -0.183, 0.015), Vector3(x * 0.022, 0.468, 0.0145)], 0.0011 - 0.0001 * k, 3)
	# La sangle, roulée derrière.
	_fil(VELOURS, [Vector3(0.0, bas + 0.01, -0.06), Vector3(-0.10, bas + 0.10, -0.105), Vector3(-0.06, 0.05, -0.110), Vector3(0.0, 0.175, -0.06)], 0.012, 4)


func _pied_de_guitare() -> void:
	var p := Vector3(0.62, 0, 0.0)
	for s: float in [-1.0, 1.0]:
		_tige(OR, p + Vector3(0.0, 0.60, -0.03), p + Vector3(0.15 * s, 0.012, 0.16), 0.009)
		_tige(OR, p + Vector3(0.09 * s, 0.20, 0.09), p + Vector3(0.09 * s, 0.165, 0.24), 0.009)
		_tige(FEUTRE, p + Vector3(0.09 * s, 0.182, 0.13), p + Vector3(0.09 * s, 0.172, 0.23), 0.015)
	_tige(OR, p + Vector3(0.0, 0.60, -0.03), p + Vector3(0.0, 0.012, -0.22), 0.009)
	_tige(OR, p + Vector3(-0.10, 0.20, 0.09), p + Vector3(0.10, 0.20, 0.09), 0.008)


## Un guéridon et son coussin, pour les instruments qu'on pose.
func _gueridon(p: Vector3, h: float, r: float) -> void:
	_tour(LAQUE, p, [Vector2(0.15, 0.0), Vector2(0.16, 0.02), Vector2(0.10, 0.045), Vector2(0.035, 0.09), Vector2(0.028, 0.20), Vector2(0.050, 0.27), Vector2(0.026, 0.34), Vector2(0.022, h - 0.20), Vector2(0.045, h - 0.12), Vector2(r * 0.72, h - 0.04), Vector2(r, h - 0.03), Vector2(r, h - 0.012)], 24)
	_tour(OR, p, [Vector2(r + 0.001, h - 0.032), Vector2(r + 0.007, h - 0.022), Vector2(r + 0.001, h - 0.010)], 28)
	_tour(OR, p, [Vector2(0.052, 0.262), Vector2(0.057, 0.27), Vector2(0.052, 0.278)], 18)
	_tour(VELOURS, p, [Vector2(r - 0.005, h - 0.012), Vector2(r - 0.008, h + 0.010), Vector2(r - 0.035, h + 0.024), Vector2(r * 0.5, h + 0.026), Vector2(0.0, h + 0.024)], 26)


## La flûte : l'origine à l'embouchure, +Y vers la patte.
func _flute() -> void:
	_tige(ACIER, Vector3(0, -0.065, 0), Vector3(0, 0.605, 0), 0.0098, 0.0092, 12)
	_tige(OR, Vector3(0, -0.075, 0), Vector3(0, -0.062, 0), 0.0112, -1.0, 12)
	for y: float in [0.155, 0.170, 0.525, 0.600]:
		_tige(OR, Vector3(0, y, 0), Vector3(0, y + 0.007, 0), 0.0114, -1.0, 12)
	_dans(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.0085)), func() -> void:
		_tour(OR, Vector3.ZERO, [Vector2(0.0135, 0.0), Vector2(0.0125, 0.0035), Vector2(0.006, 0.0035)], 14))
	for k in 13:
		var y := 0.205 + 0.0262 * k
		_dans(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, 0.0092)), func() -> void:
			_tour(OR if k % 3 else ACIER, Vector3.ZERO, [Vector2(0.0098, 0.0), Vector2(0.0098, 0.004), Vector2(0.0, 0.0045)], 12, false))
	_tige(ACIER, Vector3(-0.0115, 0.195, 0.006), Vector3(-0.0115, 0.560, 0.006), 0.0024, -1.0, 5)


# --- Harpe ---------------------------------------------------------------------------------------------------------------------------------------------

func _harpe() -> void:
	_dans(Transform3D.IDENTITY, _tabouret)
	var x := Instruments.HARPE_X
	var bas := Instruments.HARPE_BAS
	var epaule := Instruments.HARPE_EPAULE
	var col := Instruments.HARPE_COLONNE
	var en := func(q: Vector2, dx := 0.0) -> Vector3: return Vector3(x + dx, q.y, q.x)
	# La cuvette et ses griffes.
	_dans(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.88)), func() -> void:
		_en(OR)
		f.nappe(M, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := lerpf(1.0, 0.72, smoothstep(0.0, 1.0, v))
			return Vector3(sin(a) * 0.165 * r, 0.035 + 0.125 * v, cos(a) * 0.235 * r), 26, 5, Vector2(1.2, 0.2), Vector3.UP, true)
		for k in 4:
			var a := PI * 0.25 + PI * 0.5 * k
			_tour(OR, Vector3(sin(a) * 0.135, 0, cos(a) * 0.19), [Vector2(0.0, 0.0), Vector2(0.026, 0.010), Vector2(0.020, 0.040), Vector2(0.0, 0.055)], 10))
	# La colonne cannelée, sa base et son chapiteau.
	var pied := Vector3(x, 0.14, 1.02)
	var tete: Vector3 = en.call(col)
	_dans(Instruments.dresser(pied, tete - pied, Vector3.BACK), func() -> void:
		var h := pied.distance_to(tete)
		_tour(OR, Vector3.ZERO, [Vector2(0.060, 0.0), Vector2(0.064, 0.03), Vector2(0.044, 0.06), Vector2(0.052, 0.10), Vector2(0.036, 0.15)], 18)
		_en(OR)
		f.nappe(M, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := lerpf(0.034, 0.029, v) * (1.0 + 0.10 * cos(a * 10.0))
			return Vector3(sin(a) * r, lerpf(0.15, h - 0.15, v), cos(a) * r), 60, 3, Vector2(0.2, h), Vector3.BACK, true)
		_tour(OR, Vector3(0, h - 0.16, 0), [Vector2(0.030, 0.0), Vector2(0.044, 0.02), Vector2(0.036, 0.045), Vector2(0.056, 0.10), Vector2(0.066, 0.15), Vector2(0.058, 0.165), Vector2(0.050, 0.20), Vector2(0.0, 0.225)], 20)
		for k in 8:                                       # feuilles du chapiteau
			var a := TAU * k / 8.0
			_tige(OR, Vector3(sin(a) * 0.036, h - 0.12, cos(a) * 0.036), Vector3(sin(a) * 0.074, h - 0.035, cos(a) * 0.074), 0.011, 0.004, 5))
	# La caisse : un demi-cône de bois, sous la table d'harmonie.
	var axe := (epaule - bas).normalized()
	var arriere := Vector2(-axe.y, axe.x) if axe.x < 0.0 else Vector2(axe.y, -axe.x)
	arriere = arriere if arriere.x < 0.0 else -arriere
	var demi := func(v: float) -> float: return lerpf(0.185, 0.060, pow(v, 0.9))
	_en(PALISSANDRE)
	f.nappe(M, func(u: float, v: float) -> Vector3:
		var a := lerpf(-PI * 0.5, PI * 0.5, u)
		var q := bas.lerp(epaule, v) + arriere * cos(a) * (demi.call(v) as float) * 0.95
		return Vector3(x + sin(a) * (demi.call(v) as float), q.y, q.x), 20, 16, Vector2(0.4, 1.2), Vector3(0, 0.3, -1.0), true)
	_en(EPICEA)
	f.nappe(M, func(u: float, v: float) -> Vector3:
		var q := bas.lerp(epaule, v)
		return Vector3(x + (u * 2.0 - 1.0) * (demi.call(v) as float), q.y, q.x), 8, 16, Vector2(0.4, 1.2), Vector3(0, 0.5, 1.0))
	for s: float in [-1.0, 1.0]:
		var bord := []
		for i in 13:
			var v := i / 12.0
			var q := bas.lerp(epaule, v)
			bord.append(Vector3(x + s * (demi.call(v) as float), q.y, q.x))
		_fil(OR, bord, 0.007, 5, false, Vector3(0, 0.5, 1.0))
	_fil(EBENE, [en.call(bas.lerp(epaule, 0.03)) + Vector3(0, 0.003, 0.004), en.call(bas.lerp(epaule, 0.96)) + Vector3(0, 0.003, 0.004)], 0.009, 4, false, Vector3.RIGHT)
	# La console, en col de cygne.
	var console := []
	for i in 21:
		var z := lerpf(epaule.x - 0.035, col.x - 0.01, i / 20.0)
		console.append(Vector3(x, Instruments.console_de_harpe(z) + 0.035, z))
	_en(OR)
	f.moulure(M, PackedVector3Array(console), Fabrique.rect(0.036, 0.082), Vector3.UP)
	_fil(PRUNE, console.map(func(p: Vector3) -> Vector3: return p + Vector3(0.020, 0, 0)), 0.008, 4, false, Vector3.UP)
	_fil(PRUNE, console.map(func(p: Vector3) -> Vector3: return p - Vector3(0.020, 0, 0)), 0.008, 4, false, Vector3.UP)
	_tige(PALISSANDRE, en.call(epaule - axe * 0.02), en.call(Vector2(epaule.x - 0.02, Instruments.console_de_harpe(epaule.x) + 0.02)), 0.052, 0.030, 14)
	# Les cordes : les do sont rouges, les fa sont bleus.
	for k in 33:
		var c := Instruments.corde_de_harpe(k / 32.0)
		var m := ROUGE if k % 7 == 2 else (BLEU if k % 7 == 5 else (ACIER if k < 9 else PEAU))
		_fil(m, [en.call(c[0], 0.0), en.call(c[1], 0.0)], lerpf(0.0021, 0.0011, k / 32.0), 4, false, Vector3.RIGHT)
		_tige(ACIER, en.call(c[1] + Vector2(0, 0.045), -0.026), en.call(c[1] + Vector2(0, 0.045), 0.026), 0.0035, -1.0, 5)


# --- Marimba ----------------------------------------------------------------------------------------------------------------------------------------------

func _marimba() -> void:
	var h := Instruments.MARIMBA_H
	for midi in range(45, 80):
		var p := Instruments.lame(midi)
		var u := (midi - 45) / 34.0
		var noire := Instruments.est_noire(midi)
		var long := lerpf(0.40, 0.25, u) * (0.88 if noire else 1.0)
		var bar := func(a: float, b: float) -> Vector3:
			var z := (b - 0.5) * long
			var x := (a - 0.5) * 0.060
			return Vector3(p.x + x, p.y + 0.010 - 0.006 * pow(absf(a * 2.0 - 1.0), 5.0), p.z + z)
		_en(PALISSANDRE)
		f.nappe(M, bar, 6, 3, Vector2(0.06, long), Vector3.UP)
		_boite(PALISSANDRE, p, Vector3(0.060, 0.014, long))
		for s: float in [-1.0, 1.0]:                          # les cordons qui portent les lames
			_tige(OR, p + Vector3(0, 0.005, s * long * 0.29), p + Vector3(0, 0.016, s * long * 0.29), 0.0045, -1.0, 6)
		var arc := 0.30 + 0.24 * absf(sin(PI * (u * 1.0 + 0.0))) if noire else lerpf(0.60, 0.20, u)
		_tour(OR, Vector3(p.x, 0, p.z), [Vector2(0.0, h - 0.05 - arc), Vector2(0.024, h - 0.05 - arc), Vector2(0.026, h - 0.04 - arc), Vector2(0.026, h - 0.035)], 12, false)
	# Le châssis : deux flasques et quatre longerons, sur roulettes.
	for s: float in [-1.0, 1.0]:
		var x := 0.845 * s
		var grave := s > 0.0
		_boite(PALISSANDRE, Vector3(x, h - 0.045, 0.555), Vector3(0.045, 0.10, 0.62 if grave else 0.50))
		for z: float in [0.32, 0.80]:
			_tour(PALISSANDRE, Vector3(x, 0, z), [Vector2(0.020, 0.06), Vector2(0.026, 0.12), Vector2(0.018, 0.20), Vector2(0.030, 0.50), Vector2(0.030, h - 0.08)], 12)
			_tour(OR, Vector3(x, 0, z), [Vector2(0.0, 0.0), Vector2(0.030, 0.012), Vector2(0.030, 0.045), Vector2(0.018, 0.065)], 12)
		_boite(PALISSANDRE, Vector3(x, 0.20, 0.56), Vector3(0.035, 0.05, 0.48))
	for z: float in [0.30, 0.58, 0.64, 0.84]:
		_boite(PALISSANDRE, Vector3(0, h - 0.030, z), Vector3(1.66, 0.026, 0.018))
	_boite(PALISSANDRE, Vector3(0, 0.20, 0.56), Vector3(1.66, 0.045, 0.030))


func _mailloche() -> void:
	_tige(EPICEA, Vector3(0, -0.05, 0), Vector3(0, 0.33, 0), 0.0042, 0.0036, 6)
	_tour(PRUNE, Vector3(0, 0.345, 0), [Vector2(0.0, -0.022), Vector2(0.013, -0.018), Vector2(0.0185, 0.0), Vector2(0.013, 0.018), Vector2(0.0, 0.022)], 12)
