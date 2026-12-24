class_name ChantierMobilier
extends ChantierArcade
## Ce qui meuble le Château LIFE : murs habillés, fenêtres, lustres, candélabres, sièges, cheminées, armures, coffres.
## Les pièces elles-mêmes sont dans chantier_chateau.gd.

const AMBRE := Color(1.0, 0.60, 0.28)
const ROSE := Color(1.0, 0.42, 0.52)
const VIOLET := Color(0.62, 0.34, 1.0)


# --- Murs -------------------------------------------------------------------------------------------------------------------------------

## Le repère d'un mur d'une pièce : x le long du mur, z vers la pièce, l'origine au milieu du mur, au sol. `cote` : n (-Z),
## s (+Z), o (-X) ou e (+X).
static func mur_de(piece: String, cote: String) -> Transform3D:
	var r: Rect2 = PlanChateau.PIECES[piece]
	var c := r.get_center()
	match cote:
		"n": return Transform3D(Basis.IDENTITY, Vector3(c.x, 0, r.position.y))
		"s": return Transform3D(Basis(Vector3.UP, PI), Vector3(c.x, 0, r.end.y))
		"o": return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(r.position.x, 0, c.y))
	return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(r.end.x, 0, c.y))


static func long_du_mur(piece: String, cote: String) -> float:
	var r: Rect2 = PlanChateau.PIECES[piece]
	return r.size.x if cote in ["n", "s"] else r.size.y


## Les ouvertures des portes de ce mur, dans son repère.
static func portes_du_mur(piece: String, cote: String) -> Array:
	var t := mur_de(piece, cote).affine_inverse()
	var r := []
	for d in PlanChateau.PORTES:
		if piece in [d[0], d[1]]:
			var q := t * Vector3(d[2].x, 0, d[2].y)
			if absf(q.z + 1.0) < 0.1 and absf(q.x) < long_du_mur(piece, cote) * 0.5:
				r.append(Fabrique.ouverture(q.x, d[3], 0.0, d[5], d[6]))
	return r


## Des points tous les `pas` mètres entre a et b : la lumière se calcule aux sommets.
static func ligne(a: Vector3, b: Vector3, pas := 1.0) -> PackedVector3Array:
	var n := maxi(ceili(a.distance_to(b) / pas), 1)
	var r := PackedVector3Array()
	for i in n + 1:
		r.append(a.lerp(b, float(i) / n))
	return r


## Les morceaux de mur entre les ouvertures, à la hauteur y.
static func troncons(x0: float, x1: float, trous: Array, y: float, marge: float) -> Array[Vector2]:
	var r: Array[Vector2] = []
	var gene := []                                       # [gauche, droite] : la largeur de chaque ouverture à cette hauteur
	for o: Dictionary in trous:
		var h: float = y - float(o["n"])
		var t: float = float(o["t"]) + marge
		if o["b"] - marge < y and h < t:
			var l: float = (float(o["l"]) + marge) * (sqrt(1.0 - h * h / (t * t)) if h > 0.0 else 1.0)
			gene.append([o["x"] - l, o["x"] + l])
	gene.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var x := x0
	for g: Array in gene:
		if g[0] > x + 0.05:
			r.append(Vector2(x, g[0]))
		x = maxf(x, g[1])
	if x1 > x + 0.05:
		r.append(Vector2(x, x1))
	return r


## Une moulure le long du mur, coupée par les ouvertures. x du profil : vers la pièce.
func _bandeau(m: String, y: float, profil: PackedVector2Array, trous: Array, long: float, marge := 0.30, z := 0.0) -> void:
	for t in troncons(-long * 0.5, long * 0.5, trous, y, marge):
		f.moulure(m, ligne(Vector3(t.x, y, z), Vector3(t.y, y, z)), profil, Vector3.UP)


## Un mur, ses portes et ses autres ouvertures, sa plinthe et sa corniche. Laisse le repère du mur en place.
func _paroi(piece: String, cote: String, m: String, trous: Array, haut: Variant = null, pas := 0.95) -> Array:
	var h: Variant = haut if haut != null else PlanChateau.HAUTEURS[piece]
	var forme: Callable = h if h is Callable else func(_x: float) -> float: return h
	var l := long_du_mur(piece, cote)
	f.pose = mur_de(piece, cote)
	var tous := portes_du_mur(piece, cote) + trous
	f.mur(m, -l * 0.5, l * 0.5, 0.0, forme, tous, 0.0, 1.0, pas)
	_bandeau("marbre_prune", 0.16, Fabrique.rect(0.10, 0.32, 0.04), tous, l, 0.30)
	_bandeau("or", 0.345, Fabrique.rect(0.07, 0.05, 0.05), tous, l, 0.30)
	return tous


## L'encadrement d'une porte : marbre prune, filets d'or, clef de voûte.
func _huisserie(o: Dictionary, blason := false) -> void:
	f.moulure("marbre_prune", Fabrique.contour(o, 0.13, 0.05), Fabrique.rect(0.26, 0.14), Vector3.BACK)
	f.moulure("or", Fabrique.contour(o, 0.0, 0.05), Fabrique.rect(0.06, 0.16), Vector3.BACK)
	f.moulure("or", Fabrique.contour(o, 0.29, 0.06), Fabrique.rect(0.07, 0.16), Vector3.BACK)
	var y: float = o["n"] + o["t"]
	if blason:
		_panneau("blason", Vector3(o["x"], y + 0.85, 0.16), Basis.IDENTITY, 1.30, 1.62)
	else:
		f.boite("or", Vector3(o["x"], y + 0.16, 0.13), Vector3(0.26, 0.46, 0.14), 0.6, true)
		f.ampoule(Vector3(o["x"], y + 0.16, 0.24), 0.16)


## Les deux pans d'un rideau de velours, retenus par une embrasse, dans une porte.
func _portiere(o: Dictionary, z := -0.30) -> void:
	var haut: float = o["n"] + o["t"] * 0.55
	var l: float = o["l"]
	for c: float in [-1.0, 1.0]:
		var s := f.surface("velours_prune")
		var debut := s.v.size()
		var forme := func(u: float, v: float) -> Vector3:
			var y := lerpf(haut, 0.03, v)
			var serre := lerpf(0.95, 0.30, smoothstep(0.0, 0.58, v)) if v < 0.58 else lerpf(0.30, 0.44, smoothstep(0.58, 1.0, v))
			var x := l - u * l * serre
			return Vector3(o["x"] + c * minf(x, l - 0.02), y, z + 0.06 * sin(u * TAU * 4.0 + v * 1.5) * (0.5 + 0.5 * v))
		f.nappe("velours_prune", forme, 26, 12, Vector2.ONE, Vector3.BACK)
		for i in range(debut, s.v.size()):
			s.uv2[i] = Vector2(1.0, clampf(0.42 - 0.5 * sin(s.uv[i].x * TAU * 4.0 + s.uv[i].y * 1.5), 0.0, 0.85))
		var corde := PackedVector3Array()
		var y := lerpf(haut, 0.03, 0.58)
		for i in 7:
			var a := PI * i / 6.0
			corde.append(Vector3(o["x"] + c * (l - 0.02 - 0.17 * l * (1.0 - cos(a))), y - 0.05 * sin(a), z + 0.09))
		f.moulure("or", corde, Fabrique.rond(0.030, 6), Vector3.UP)
	f.moulure("or", ligne(Vector3(o["x"] - l, haut + 0.02, z), Vector3(o["x"] + l, haut + 0.02, z)), Fabrique.rond(0.035, 6), Vector3.UP)


## Une haute fenêtre de vitrail. `couleur` : la lumière qu'elle jette dans la pièce.
func _fenetre(o: Dictionary, force := 1.0, couleur := AMBRE, m := "vitrail_royal") -> void:
	f.vitrail(m, o, -0.42, force)
	f.moulure("marbre_lisse", Fabrique.contour(o, 0.12, 0.04), Fabrique.rect(0.24, 0.16), Vector3.BACK)
	f.moulure("or", Fabrique.contour(o, 0.0, 0.03), Fabrique.rect(0.07, 0.12), Vector3.BACK)
	f.moulure("or", Fabrique.contour(o, 0.26, 0.05), Fabrique.rect(0.05, 0.08), Vector3.BACK)
	f.boite("marbre_lisse", Vector3(o["x"], o["b"] - 0.09, 0.06), Vector3(o["l"] * 2.0 + 0.7, 0.18, 0.34), 0.8, true)
	f.boite("or", Vector3(o["x"], o["b"] - 0.20, 0.03), Vector3(o["l"] * 2.0 + 0.5, 0.05, 0.22), 0.8, true)
	var y := lerpf(o["b"], o["n"], 0.55)
	f.lampe(Vector3(o["x"], y, 0.9), couleur * 6.0 * force, 5.2)
	f.lampe(Vector3(o["x"], 0.7, 1.9), couleur * 3.2 * force, 3.6)


## Un panneau de soie prune dans son cadre d'or.
func _soierie(x0: float, x1: float, y0: float, y1: float) -> void:
	f.pan("soierie", Vector3(x0, y0, 0.025), Vector3(x1, y0, 0.025), Vector3(x1, y1, 0.025), Vector3(x0, y1, 0.025), Vector3.BACK, 0.8)
	_cadre_long(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, 0.04), x1 - x0, y1 - y0, 0.07)
	_cadre_long(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, 0.04), x1 - x0 - 0.26, y1 - y0 - 0.26, 0.025)


func _cadre_long(p: Vector3, l: float, h: float, e: float, m := "or") -> void:
	var c: Array[Vector3] = [p + Vector3(-l, -h, 0) * 0.5, p + Vector3(l, -h, 0) * 0.5, p + Vector3(l, h, 0) * 0.5, p + Vector3(-l, h, 0) * 0.5]
	for i in 4:
		var d := (c[(i + 1) % 4] - c[i]).normalized() * e * 0.5
		f.moulure(m, ligne(c[i] - d, c[(i + 1) % 4] + d, 0.9), Fabrique.rect(e, e), Vector3.BACK)


## Lambris de bois : panneaux moulurés du sol à `h`, entre les ouvertures.
func _lambris(trous: Array, long: float, h: float, large := 1.05) -> void:
	for t in troncons(-long * 0.5, long * 0.5, trous, h * 0.5, 0.33):
		f.pan("bois_sculpte", Vector3(t.x, 0.0, 0.03), Vector3(t.y, 0.0, 0.03), Vector3(t.y, h, 0.03), Vector3(t.x, h, 0.03), Vector3.BACK, 0.8)
		var n := maxi(roundi((t.y - t.x) / large), 1)
		var l := (t.y - t.x) / n
		for i in n:
			_cadre_long(Vector3(t.x + (i + 0.5) * l, h * 0.55, 0.055), l - 0.18, h * 0.66, 0.05, "bois_sculpte")
			_cadre_long(Vector3(t.x + (i + 0.5) * l, h * 0.55, 0.055), l - 0.32, h * 0.66 - 0.14, 0.014)
		f.moulure("bois_sculpte", ligne(Vector3(t.x, h, 0.03), Vector3(t.y, h, 0.03)), Fabrique.rect(0.14, 0.09, 0.04), Vector3.UP)
		f.moulure("or", ligne(Vector3(t.x, h + 0.055, 0.03), Vector3(t.y, h + 0.055, 0.03)), Fabrique.rect(0.10, 0.025, 0.04), Vector3.UP)


## Un tableau (image 0 à 3 de textures/tableaux.png) dans un cadre épais, avec sa petite lampe.
func _tableau(image: int, p: Vector3, l: float) -> void:
	var h := l * 0.5625
	var u := (image % 2) * 0.5
	var v := (image / 2) * 0.5
	_panneau("tableaux", p + Vector3(0, 0, 0.07), Basis.IDENTITY, l, h, u + 0.002, u + 0.498, v + 0.002, v + 0.498)
	_cadre_long(p + Vector3(0, 0, 0.06), l + 0.16, h + 0.16, 0.20)
	_cadre_long(p + Vector3(0, 0, 0.12), l + 0.10, h + 0.10, 0.07)
	_cadre_long(p + Vector3(0, 0, 0.12), l + 0.34, h + 0.34, 0.05)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_galbe("or", p + Vector3(q.x * (l * 0.5 + 0.10), q.y * (h * 0.5 + 0.10), 0.12), Basis(Vector3.BACK, PI * 0.25), Vector3(0.15, 0.15, 0.05), 0.8, 8, 5)
	f.moulure("or", PackedVector3Array([p + Vector3(-l * 0.22, h * 0.5 + 0.34, 0.34), p + Vector3(l * 0.22, h * 0.5 + 0.34, 0.34)]), Fabrique.rond(0.035, 6), Vector3.UP)
	for c: float in [-1.0, 1.0]:
		f.moulure("or", PackedVector3Array([p + Vector3(c * l * 0.16, h * 0.5 + 0.24, 0.10), p + Vector3(c * l * 0.16, h * 0.5 + 0.40, 0.22), p + Vector3(c * l * 0.16, h * 0.5 + 0.34, 0.34)]), Fabrique.rond(0.012, 5), Vector3.RIGHT)
	f.lampe(p + Vector3(0, h * 0.35, 0.8), Color(1.0, 0.76, 0.52) * 3.4, 2.8)


# --- Lumières ------------------------------------------------------------------------------------------------------------------------------

func _cierge(p: Vector3, h := 0.16, eclat := 0.20) -> void:
	f.tour("or", p + Vector3(0, -0.035, 0), PackedVector2Array([Vector2(0.012, 0), Vector2(0.046, 0.028), Vector2(0.040, 0.036)]), 7)
	f.tour("cierge", p, PackedVector2Array([Vector2(0.017, 0), Vector2(0.015, h), Vector2(0.0, h + 0.006)]), 6)
	f.ampoule(p + Vector3(0, h + 0.045, 0), eclat, Color(1.0, 0.66, 0.28))


## Un lustre à deux couronnes de bougies, pendeloques de cristal ; `p` : sa pointe du bas, `r` : son rayon, `haut` : la voûte.
func _lustre_royal(p: Vector3, r: float, haut: float, force := 1.0) -> void:
	var a_l_echelle := func(t: Array) -> PackedVector2Array:
		var c := PackedVector2Array()
		for q: Array in t:
			c.append(Vector2(q[0], q[1]) * r)
		return c
	f.tour("or", p, a_l_echelle.call([[0.0, -0.12], [0.07, -0.03], [0.03, 0.05], [0.12, 0.16], [0.17, 0.26], [0.08, 0.36], [0.05, 0.62], [0.13, 0.76], [0.06, 0.90], [0.04, 1.35], [0.09, 1.42], [0.03, 1.52]]), 12, true)
	f.tour("cristaux", p, a_l_echelle.call([[0.03, 0.02], [0.26, 0.09], [0.40, 0.22], [0.44, 0.36]]), 20)
	f.tour("cristaux", p, a_l_echelle.call([[0.60, 0.94], [0.30, 1.10], [0.14, 1.28], [0.06, 1.42]]), 18)
	for k in 2:
		var rr: float = r * [1.0, 0.60][k]
		var y: float = r * [0.40, 0.90][k]
		var n: int = [16, 9][k]
		var c := p + Vector3(0, y, 0)
		f.moulure("or", _cercle(c, rr, 36), Fabrique.rect(0.05, 0.075), Vector3.UP, true)
		f.moulure("or", _cercle(c + Vector3(0, 0.045, 0), rr + 0.02, 36), Fabrique.rect(0.07, 0.02), Vector3.UP, true)
		f.tour("cristaux", c, PackedVector2Array([Vector2(rr * 0.86, -0.30 * r), Vector2(rr * 0.97, -0.13 * r), Vector2(rr, -0.02)]), 26)
		for i in n:
			var a := TAU * i / n
			var d := Vector3(sin(a), 0, cos(a))
			_cierge(c + d * (rr + 0.02) + Vector3(0, 0.09, 0), 0.13 + 0.05 * r, 0.24)
			if i % 2 == 0:
				f.moulure("or", PackedVector3Array([p + d * 0.05 * r + Vector3(0, y - 0.10 * r, 0), c + d * rr * 0.45 + Vector3(0, -0.17 * r, 0), c + d * rr * 0.8 + Vector3(0, -0.09 * r, 0), c + d * rr]), Fabrique.rond(0.020, 4), Vector3(d.z, 0, -d.x))
	f.moulure("or", PackedVector3Array([p + Vector3(0, 1.5 * r, 0), Vector3(p.x, haut, p.z)]), Fabrique.rond(0.025, 5), Vector3.RIGHT)
	f.ampoule(p + Vector3(0, 0.45 * r, 0), 2.6 * r, Color(1.0, 0.50, 0.17) * 0.36)
	f.ampoule(p + Vector3(0, -0.10 * r, 0), 0.42)
	f.lampe(p + Vector3(0, 0.1, 0), Color(1.0, 0.68, 0.40) * 24.0 * r * force, 9.0 + 3.0 * r)
	f.lampe(p + Vector3(0, 1.4 * r, 0), CHAUD * 10.0 * r * force, 7.0)


## Candélabre sur pied : cinq bougies.
func _candelabre(p: Vector3, h: float, force := 1.0) -> void:
	var g := clampf(h / 1.5, 0.42, 1.0)                  # plus il est petit, plus son pied est fin
	f.tour("or", p, PackedVector2Array([Vector2(0.20, 0) * g, Vector2(0.21, 0.03) * g, Vector2(0.12, 0.07) * g, Vector2(0.05, 0.12) * g, Vector2(0.03, 0.24) * g, Vector2(0.055, 0.30) * g, Vector2(0.022, 0.38) * g, Vector2(0.020, h * 0.62), Vector2(0.050, h * 0.66), Vector2(0.022, h * 0.72), Vector2(0.026, h - 0.14)]), 10, true)
	_cierge(p + Vector3(0, h - 0.10, 0), 0.15, 0.26)
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		var d := Vector3(sin(a), 0, cos(a))
		var bras := PackedVector3Array()
		for i in 7:
			var t := i / 6.0
			bras.append(p + d * (0.02 + 0.20 * sin(t * PI * 0.5)) + Vector3(0, h * 0.72 - 0.05 * sin(t * PI) + (h * 0.28 - 0.26) * t * t, 0))
		f.moulure("or", bras, Fabrique.rond(0.013, 5), Vector3(d.z, 0, -d.x))
		_cierge(bras[6] + Vector3(0, 0.035, 0), 0.13, 0.22)
	f.ampoule(p + Vector3(0, h, 0), 0.9 * g, Color(1.0, 0.52, 0.18) * 0.5)
	f.lampe(p + Vector3(0, h + 0.1, 0), CHAUD * 6.0 * force, 4.2)
	f.lampe(p + Vector3(0, 0.6, 0.0), CHAUD * 1.6 * force, 2.4)


## Applique à deux bougies, dans le repère d'un mur.
func _bras_de_lumiere(p: Vector3, force := 1.0) -> void:
	_galbe("or", p, Basis.IDENTITY, Vector3(0.10, 0.20, 0.04), 0.9, 10, 6)
	for x: float in [-1.0, 1.0]:
		var bras := PackedVector3Array()
		for i in 7:
			var t := i / 6.0
			bras.append(p + Vector3(x * 0.16 * sin(t * PI * 0.5), -0.06 - 0.06 * sin(t * PI) + 0.10 * t, 0.03 + 0.15 * t))
		f.moulure("or", bras, Fabrique.rond(0.014, 5), Vector3.UP)
		_cierge(bras[6] + Vector3(0, 0.035, 0), 0.14, 0.24)
	f.ampoule(p + Vector3(0, 0.22, 0.20), 0.75, Color(1.0, 0.52, 0.18) * 0.45)
	f.lampe(p + Vector3(0, 0.2, 0.5), CHAUD * 4.0 * force, 3.6)


# --- Sièges et meubles --------------------------------------------------------------------------------------------------------------------------

func _pied_or(a: Vector3, b: Vector3, r := 0.024) -> void:
	f.moulure("or", PackedVector3Array([a, a.lerp(b, 0.35) + (b - a).cross(Vector3.UP).cross(b - a).normalized() * 0.0, b]), Fabrique.rond(r, 6), Vector3.RIGHT)


## Chaise à haut dossier de velours prune.
func _chaise(p: Vector3, lacet: float) -> void:
	var avant := f.pose
	f.pose = avant * Transform3D(Basis(Vector3.UP, lacet), p)
	_galbe("velours_prune", Vector3(0, 0.425, 0), Basis.IDENTITY, Vector3(0.255, 0.055, 0.245), 0.36, 12, 6)
	f.boite("or", Vector3(0, 0.36, 0), Vector3(0.49, 0.06, 0.47), 1.0, true)
	for x: float in [-0.215, 0.215]:
		_pied_or(Vector3(x, 0, 0.21), Vector3(x, 0.34, 0.205))
		_pied_or(Vector3(x * 1.02, 0, -0.27), Vector3(x, 0.34, -0.215))
		f.moulure("or", PackedVector3Array([Vector3(x, 0.34, -0.225), Vector3(x, 0.80, -0.25), Vector3(x, 1.12, -0.30)]), Fabrique.rect(0.042, 0.042), Vector3.RIGHT)
		f.tour("or", Vector3(x, 1.12, -0.30), PackedVector2Array([Vector2(0.03, 0), Vector2(0.038, 0.03), Vector2(0.0, 0.08)]), 6)
	_galbe("velours_prune", Vector3(0, 0.80, -0.255), Basis(Vector3.RIGHT, -0.13), Vector3(0.205, 0.29, 0.045), 0.34, 12, 7)
	f.moulure("or", PackedVector3Array([Vector3(-0.215, 1.10, -0.297), Vector3(-0.10, 1.17, -0.303), Vector3(0, 1.21, -0.305), Vector3(0.10, 1.17, -0.303), Vector3(0.215, 1.10, -0.297)]), Fabrique.rect(0.05, 0.05), Vector3.BACK)
	f.pose = avant


## Bergère : assise profonde, joues et accoudoirs rembourrés.
func _bergere(p: Vector3, lacet: float, m := "velours_prune") -> void:
	var avant := f.pose
	f.pose = avant * Transform3D(Basis(Vector3.UP, lacet), p)
	_galbe(m, Vector3(0, 0.36, 0.04), Basis.IDENTITY, Vector3(0.31, 0.11, 0.33), 0.34, 12, 7)
	_galbe(m, Vector3(0, 0.78, -0.30), Basis(Vector3.RIGHT, -0.16), Vector3(0.33, 0.42, 0.10), 0.38, 14, 8)
	for x: float in [-1.0, 1.0]:
		_galbe(m, Vector3(x * 0.355, 0.52, 0.02), Basis.IDENTITY, Vector3(0.075, 0.12, 0.33), 0.42, 10, 7)
		_galbe(m, Vector3(x * 0.34, 0.86, -0.20), Basis(Vector3.UP, -x * 0.5), Vector3(0.07, 0.27, 0.15), 0.5, 9, 7)
		f.moulure("or", PackedVector3Array([Vector3(x * 0.36, 0.26, 0.36), Vector3(x * 0.37, 0.58, 0.36), Vector3(x * 0.35, 0.64, 0.30)]), Fabrique.rect(0.05, 0.04), Vector3.RIGHT)
		_pied_or(Vector3(x * 0.31, 0, 0.33), Vector3(x * 0.30, 0.26, 0.31), 0.030)
		_pied_or(Vector3(x * 0.29, 0, -0.36), Vector3(x * 0.28, 0.26, -0.30), 0.030)
	f.boite("or", Vector3(0, 0.255, 0.02), Vector3(0.70, 0.05, 0.70), 1.0, true)
	f.moulure("or", PackedVector3Array([Vector3(-0.30, 1.12, -0.38), Vector3(-0.15, 1.22, -0.40), Vector3(0, 1.26, -0.41), Vector3(0.15, 1.22, -0.40), Vector3(0.30, 1.12, -0.38)]), Fabrique.rect(0.05, 0.05), Vector3.BACK)
	_coussin("soie_or", Vector3(0, 0.60, -0.14), Basis(Vector3.RIGHT, -0.3), 0.36)
	f.pose = avant


## Donne une couleur de la palette à ce que `faire` construit avec la matière « palette ».
func _peint(couleur: int, faire: Callable) -> void:
	var s := f.surface("palette")
	var debut := s.v.size()
	faire.call()
	for i in range(debut, s.v.size()):
		s.uv[i] = Vector2(couleur % 8 + 0.5, couleur / 8 + 0.5) / 8.0


func _boule(couleur: int, p: Vector3, r: Vector3, tourne := Basis.IDENTITY, nu := 9, nv := 6) -> void:
	_peint(couleur, func() -> void: _galbe("palette", p, tourne, r, 1.0, nu, nv))


## Un guéridon de marbre sur pied d'or.
func _gueridon(p: Vector3, r: float, h: float) -> void:
	f.tour("or", p, PackedVector2Array([Vector2(r * 0.62, 0), Vector2(r * 0.55, 0.035), Vector2(0.07, 0.10), Vector2(0.045, 0.20), Vector2(0.08, h * 0.5), Vector2(0.045, h * 0.7), Vector2(r * 0.55, h - 0.05)]), 14, true)
	f.tour("marbre_prune", p, PackedVector2Array([Vector2(r * 0.92, h - 0.05), Vector2(r, h - 0.03), Vector2(r * 0.98, h), Vector2(0.0, h)]), 22)
	f.tour("or", p, PackedVector2Array([Vector2(r * 1.0, h - 0.045), Vector2(r * 1.03, h - 0.03), Vector2(r * 1.0, h - 0.012)]), 22)


## La cheminée, dans le repère d'un mur : manteau de marbre, hotte jusqu'à `haut`, le feu et ses chenets.
func _cheminee(x: float, l: float, h: float, haut: float) -> void:
	for c: float in [-1.0, 1.0]:
		f.boite("marbre_lisse", Vector3(x + c * (l * 0.5 + 0.20), h * 0.5, 0.36), Vector3(0.40, h, 0.72), 0.5)
		f.boite("marbre_prune", Vector3(x + c * (l * 0.5 + 0.20), 0.14, 0.40), Vector3(0.50, 0.28, 0.80), 0.6)
		f.boite("or", Vector3(x + c * (l * 0.5 + 0.20), h - 0.06, 0.40), Vector3(0.48, 0.10, 0.76), 0.6, true)
		_cadre_long(Vector3(x + c * (l * 0.5 + 0.20), h * 0.54, 0.73), 0.24, h * 0.56, 0.03)
	f.boite("marbre_lisse", Vector3(x, h + 0.12, 0.38), Vector3(l + 0.80, 0.26, 0.78), 0.6, true)
	f.boite("marbre_lisse", Vector3(x, h + 0.30, 0.40), Vector3(l + 1.10, 0.12, 0.94), 0.6, true)
	f.boite("or", Vector3(x, h + 0.225, 0.40), Vector3(l + 0.96, 0.035, 0.88), 0.8, true)
	f.boite("marbre_prune", Vector3(x, (h + 0.36 + haut) * 0.5, 0.24), Vector3(l + 0.50, haut - h - 0.36, 0.48), 0.8)
	# L'âtre.
	f.pan("noir", Vector3(x - l * 0.5, 0, 0.04), Vector3(x + l * 0.5, 0, 0.04), Vector3(x + l * 0.5, h, 0.04), Vector3(x - l * 0.5, h, 0.04), Vector3.BACK, 0.35)
	f.boite("noir", Vector3(x, 0.03, 0.40), Vector3(l, 0.06, 0.90), 0.5)
	for k in 5:
		var a := (k - 2) * 0.34
		f.moulure("bois_sculpte", PackedVector3Array([Vector3(x + (k - 2) * 0.10 - 0.42, 0.14 + 0.07 * (k % 2), 0.30 + 0.05 * (k % 3)), Vector3(x + (k - 2) * 0.06 + 0.40, 0.16 + 0.06 * ((k + 1) % 2) + absf(a) * 0.08, 0.40)]), Fabrique.rond(0.055, 7), Vector3.UP)
	for k in 14:
		f.ampoule(Vector3(x + alea.randf_range(-0.36, 0.36), alea.randf_range(0.09, 0.26), alea.randf_range(0.28, 0.46)), alea.randf_range(0.10, 0.22), Color(1.0, 0.30, 0.05))
	for q: Array in [[-0.20, 0.26, 0.72, 0.86], [0.18, 0.32, 0.80, 1.0], [0.0, 0.40, 0.92, 0.74]]:
		_panneau("feu", Vector3(x + float(q[0]) * l, 0.14 + float(q[3]) * 0.40, q[1]), Basis.IDENTITY, float(q[2]) * l * 0.72, float(q[3]) * 0.86, 0, 1, 0, 1, 1.0)
	for c: float in [-1.0, 1.0]:
		f.tour("or", Vector3(x + c * l * 0.34, 0.06, 0.66), PackedVector2Array([Vector2(0.09, 0), Vector2(0.03, 0.06), Vector2(0.025, 0.30), Vector2(0.065, 0.36), Vector2(0.06, 0.44), Vector2(0.0, 0.50)]), 9, true)
	f.ampoule(Vector3(x, 0.45, 0.55), 1.9, Color(1.0, 0.36, 0.08) * 0.42)
	f.lampe(Vector3(x, 0.55, 1.25), Color(1.0, 0.44, 0.14) * 10.0, 5.5)
	f.lampe(Vector3(x, 0.35, 0.40), Color(1.0, 0.36, 0.10) * 7.0, 1.6)


# --- Armures, armes, coffres --------------------------------------------------------------------------------------------------------------------

func _lame(a: Vector3, b: Vector3, l: float, n: Vector3) -> void:
	var d := (b - a).normalized()
	var c := d.cross(n).normalized() * l * 0.5
	for s: float in [-1.0, 1.0]:
		f.pan("acier", a, a.lerp(b, 0.86) , b, a.lerp(b, 0.10) + c * s, (n + c.normalized() * s * 0.5).normalized(), 2.0)
		f.pan("acier", a, a + c * s, a.lerp(b, 0.86) + c * s, b, (n + c.normalized() * s * 0.5).normalized(), 2.0)


## Une épée, pointe en `b`.
func _epee(a: Vector3, b: Vector3, n: Vector3) -> void:
	var d := (b - a).normalized()
	var c := d.cross(n).normalized()
	_lame(a + d * 0.20, b, 0.075, n)
	f.moulure("or", PackedVector3Array([a + d * 0.19 - c * 0.13 - d * 0.02, a + d * 0.20, a + d * 0.19 + c * 0.13 - d * 0.02]), Fabrique.rect(0.035, 0.035), n)
	f.moulure("cuir", PackedVector3Array([a + d * 0.02, a + d * 0.19]), Fabrique.rond(0.017, 6), n)
	_galbe("or", a, Basis.IDENTITY, Vector3.ONE * 0.034, 1.0, 8, 6)


## Une armure de parade, debout sur son socle, une hallebarde à la main.
func _armure(p: Vector3, lacet: float) -> void:
	var avant := f.pose
	f.pose = Transform3D(Basis(Vector3.UP, lacet), p)
	f.boite("marbre_prune", Vector3(0, 0.08, 0), Vector3(0.84, 0.16, 0.74), 0.6)
	f.boite("or", Vector3(0, 0.17, 0), Vector3(0.78, 0.025, 0.68), 0.8)
	for x: float in [-1.0, 1.0]:
		_galbe("acier", Vector3(x * 0.13, 0.23, 0.06), Basis(Vector3.UP, x * 0.2), Vector3(0.062, 0.050, 0.15), 0.8, 10, 6)
		f.tour("acier", Vector3(x * 0.13, 0.22, 0), PackedVector2Array([Vector2(0.060, 0), Vector2(0.052, 0.08), Vector2(0.075, 0.24), Vector2(0.062, 0.40)]), 12, true)
		_galbe("or", Vector3(x * 0.13, 0.665, 0.025), Basis.IDENTITY, Vector3(0.075, 0.072, 0.075), 1.0, 10, 6)
		f.tour("acier", Vector3(x * 0.125, 0.68, 0), PackedVector2Array([Vector2(0.070, 0), Vector2(0.092, 0.16), Vector2(0.10, 0.34)]), 12, true)
		# L'épaule et le bras.
		_galbe("acier", Vector3(x * 0.285, 1.545, 0), Basis(Vector3.BACK, -x * 0.35), Vector3(0.125, 0.100, 0.13), 0.95, 12, 7)
		f.moulure("or", _cercle(Vector3(x * 0.30, 1.49, 0), 0.118, 14), Fabrique.rond(0.012, 5), Vector3.UP, true)
		var main := Vector3(0.40, 1.13, 0.20) if x > 0.0 else Vector3(-0.34, 0.90, 0.10)
		var coude := Vector3(0.40, 1.17, -0.04) if x > 0.0 else Vector3(-0.375, 1.17, -0.03)
		f.moulure("acier", PackedVector3Array([Vector3(x * 0.32, 1.50, 0), coude, main]), Fabrique.rond(0.056, 9), Vector3.BACK)
		_galbe("or", coude, Basis.IDENTITY, Vector3(0.070, 0.068, 0.075), 1.0, 9, 6)
		_galbe("acier", main, Basis.IDENTITY, Vector3(0.062, 0.072, 0.062), 0.8, 9, 6)
	f.tour("acier", Vector3(0, 0.90, 0), PackedVector2Array([Vector2(0.235, 0.0), Vector2(0.215, 0.10), Vector2(0.185, 0.20), Vector2(0.165, 0.27)]), 16)
	f.tour("or", Vector3(0, 1.15, 0), PackedVector2Array([Vector2(0.172, 0), Vector2(0.180, 0.025), Vector2(0.170, 0.05)]), 16)
	_galbe("acier", Vector3(0, 1.38, 0.005), Basis.IDENTITY, Vector3(0.225, 0.245, 0.165), 0.85, 16, 9)
	f.moulure("or", PackedVector3Array([Vector3(0, 1.17, 0.150), Vector3(0, 1.32, 0.176), Vector3(0, 1.46, 0.172), Vector3(0, 1.56, 0.138)]), Fabrique.rond(0.010, 5), Vector3.RIGHT)
	_panneau("gravure", Vector3(0, 1.41, 0.182), Basis.IDENTITY, 0.24, 0.24, 0, 1, 0, 1, 0.9)
	f.tour("acier", Vector3(0, 1.58, 0), PackedVector2Array([Vector2(0.125, 0), Vector2(0.085, 0.06), Vector2(0.090, 0.10)]), 14)
	# Le heaume : visière fendue, crête et panache prune.
	_galbe("acier", Vector3(0, 1.80, 0.005), Basis.IDENTITY, Vector3(0.112, 0.155, 0.135), 0.95, 14, 9)
	f.boite("noir", Vector3(0, 1.815, 0.125), Vector3(0.150, 0.014, 0.024), 1.0, true)
	for y: float in [1.72, 1.745, 1.77]:
		f.boite("noir", Vector3(0.0, y, 0.122), Vector3(0.045, 0.007, 0.024), 1.0, true)
	f.moulure("or", PackedVector3Array([Vector3(0, 1.70, 0.128), Vector3(0, 1.84, 0.142), Vector3(0, 1.94, 0.09), Vector3(0, 1.965, 0.0), Vector3(0, 1.92, -0.10)]), Fabrique.rect(0.016, 0.03), Vector3.RIGHT)
	for k in 6:
		var t := k / 5.0
		_galbe("velours_prune", Vector3(0, 2.02 + 0.085 * sin(t * PI) - 0.11 * t * t, 0.03 - 0.25 * t), Basis(Vector3.RIGHT, 0.5 + t), Vector3(0.028 + 0.012 * sin(t * PI), 0.050, 0.070), 1.0, 7, 5)
	# La hallebarde.
	f.moulure("bois_sculpte", PackedVector3Array([Vector3(0.40, 0.17, 0.22), Vector3(0.40, 2.30, 0.22)]), Fabrique.rond(0.018, 6), Vector3.RIGHT)
	_lame(Vector3(0.40, 2.28, 0.22), Vector3(0.40, 2.72, 0.22), 0.09, Vector3.BACK)
	for x: float in [-1.0, 1.0]:
		var fer := PackedVector2Array([Vector2(0.02, 2.16), Vector2(0.10, 2.20), Vector2(0.24, 2.05), Vector2(0.27, 2.25), Vector2(0.24, 2.44), Vector2(0.10, 2.30), Vector2(0.02, 2.34)]) if x > 0.0 else PackedVector2Array([Vector2(-0.02, 2.20), Vector2(-0.20, 2.24), Vector2(-0.02, 2.30)])
		for face: float in [-1.0, 1.0]:
			var s := f.surface("acier")
			var o := s.v.size()
			for q in fer:
				f.sommet(s, Vector3(0.40 + q.x, q.y, 0.22 + 0.012 * face), Vector3(q.x * 3.0 - 0.3, (q.y - 2.25) * 2.4, face).normalized(), q)
			var tri := Geometry2D.triangulate_polygon(fer)
			for i in range(0, tri.size(), 3):
				f.carre(s, o + tri[i], o + tri[i + 1], o + tri[i + 2], o + tri[i + 2])
	f.lampe(Vector3(0, 1.7, 0.9), Color(1.0, 0.72, 0.46) * 3.4, 2.6)
	f.pose = avant


## Un écu au papillon, deux épées croisées derrière, dans le repère d'un mur.
func _trophee(p: Vector3, t := 1.0) -> void:
	for x: float in [-1.0, 1.0]:
		_epee(p + Vector3(x * 0.62, 0.72, 0.05) * t, p + Vector3(-x * 0.58, -0.78, 0.05) * t, Vector3.BACK)
	_panneau("blason", p + Vector3(0, 0, 0.11), Basis.IDENTITY, 0.92 * t, 1.15 * t)
	f.lampe(p + Vector3(0, 0, 0.8), CHAUD * 2.4, 2.4)


## Un coffre bardé d'or, ouvert et débordant de pièces, ou fermé.
func _coffre(p: Vector3, lacet: float, ouvert := true) -> void:
	var avant := f.pose
	f.pose = Transform3D(Basis(Vector3.UP, lacet), p)
	f.boite("bois_sculpte", Vector3(0, 0.26, 0), Vector3(1.05, 0.46, 0.62), 0.4)
	for x: float in [-0.50, -0.18, 0.18, 0.50]:
		f.boite("or", Vector3(x, 0.26, 0), Vector3(0.07, 0.49, 0.655), 0.8)
	for y: float in [0.05, 0.48]:
		f.boite("or", Vector3(0, y, 0), Vector3(1.09, 0.05, 0.66), 0.8, true)
	var couvercle := func(m: String, r: float, x0: float, x1: float) -> void:
		var base := f.pose
		f.pose = base * Transform3D(Basis(Vector3.RIGHT, -1.25 if ouvert else 0.0), Vector3(0, 0.505, -0.31))
		var profil := PackedVector2Array()
		for i in 11:
			profil.append(Vector2(-cos(PI * i / 10.0) * r, sin(PI * i / 10.0) * r * 0.86))
		f.moulure(m, ligne(Vector3(x0, 0, 0.31), Vector3(x1, 0, 0.31), 0.3), profil, Vector3.UP)
		for x: float in [x0, x1]:
			f.nappe(m, func(u: float, v: float) -> Vector3: return Vector3(x, sin(u * PI) * r * 0.86 * v, 0.31 - cos(u * PI) * r * v), 10, 1, Vector2(1, 1), Vector3(signf(x), 0, 0))
		f.pose = base
	couvercle.call("bois_sculpte", 0.31, -0.525, 0.525)
	for x: float in [-0.50, -0.18, 0.18, 0.50]:
		couvercle.call("or", 0.325, x - 0.035, x + 0.035)
	if ouvert:
		f.nappe("pieces_or", func(u: float, v: float) -> Vector3:
			var q := Vector2(u * 2.0 - 1.0, v * 2.0 - 1.0)
			return Vector3(q.x * 0.49, 0.46 + 0.20 * maxf(1.0 - q.length_squared() * 0.62, 0.0), q.y * 0.28), 10, 8, Vector2(1.5, 0.9), Vector3.UP)
		for k in 7:
			_boule([14, 15, 13, 12][k % 4], Vector3(alea.randf_range(-0.34, 0.34), 0.655, alea.randf_range(-0.14, 0.14)), Vector3.ONE * alea.randf_range(0.022, 0.04), Basis.IDENTITY, 6, 4)
		for k in 6:
			f.ampoule(Vector3(alea.randf_range(-0.4, 0.4), 0.68, alea.randf_range(-0.2, 0.2)), alea.randf_range(0.10, 0.20), Color(1.0, 0.80, 0.40))
		f.lampe(Vector3(0, 1.0, 0.2), Color(1.0, 0.74, 0.34) * 3.4, 2.2)
	f.boite("or", Vector3(0, 0.44, 0.335), Vector3(0.15, 0.18, 0.05), 1.0, true)
	f.boite("noir", Vector3(0, 0.43, 0.362), Vector3(0.025, 0.06, 0.01), 1.0)
	f.pose = avant


## Une couronne d'or et de velours : cinq fleurons, quatre arceaux, une boule au papillon. `p` : le bas du bandeau.
func _couronne(p: Vector3, r: float) -> void:
	f.tour("or", p, PackedVector2Array([Vector2(r * 1.00, 0), Vector2(r * 1.06, r * 0.05), Vector2(r * 1.00, r * 0.10), Vector2(r * 1.01, r * 0.36), Vector2(r * 1.08, r * 0.42), Vector2(r * 1.02, r * 0.48)]), 24)
	f.tour("or", p, PackedVector2Array([Vector2(r * 0.95, r * 0.48), Vector2(r * 0.95, 0.0)]), 24)
	_galbe("velours_prune", p + Vector3(0, r * 0.42, 0), Basis.IDENTITY, Vector3(r * 0.90, r * 0.62, r * 0.90), 0.9, 16, 8)
	for k in 8:
		var a := TAU * k / 8.0
		var d := Vector3(sin(a), 0, cos(a))
		_boule([14, 15, 13, 15][k % 4], p + d * r * 1.03 + Vector3(0, r * 0.23, 0), Vector3(r, r, r) * 0.085, Basis.IDENTITY, 7, 5)
		var fleur := p + d * r * 1.04 + Vector3(0, r * 0.46, 0)
		var h := r * (0.52 if k % 2 == 0 else 0.26)
		f.moulure("or", PackedVector3Array([fleur, fleur + Vector3(0, h * 0.55, 0) + d * r * 0.05, fleur + Vector3(0, h, 0) + d * r * 0.06]), Fabrique.rect(r * 0.20, r * 0.05), d, false, PackedFloat32Array([0.7, 1.15, 0.25]))
		_galbe("or", fleur + Vector3(0, h + r * 0.03, 0) + d * r * 0.06, Basis.IDENTITY, Vector3.ONE * r * 0.065, 1.0, 7, 5)
		if k % 2 == 0:
			var arceau := PackedVector3Array()
			for i in 9:
				var t := i / 8.0
				arceau.append(p + d * r * (1.0 - t * t) * 1.0 + Vector3(0, r * (0.50 + 0.78 * sin(t * PI * 0.5)), 0))
			f.moulure("or", arceau, Fabrique.rect(r * 0.09, r * 0.05), d)
	_galbe("or", p + Vector3(0, r * 1.36, 0), Basis.IDENTITY, Vector3.ONE * r * 0.13, 1.0, 9, 6)
	for x: float in [-1.0, 1.0]:                             # le petit papillon du sommet
		for q: Array in [[0.24, 0.17, 0.20], [0.17, 0.02, 0.13]]:
			_galbe("or", p + Vector3(x * r * float(q[0]) * 0.75, r * (1.58 + float(q[1])), 0), Basis(Vector3.BACK, x * 0.6), Vector3(r * float(q[2]), r * 0.10, r * 0.02), 1.0, 8, 5)


# --- Ambiance --------------------------------------------------------------------------------------------------------------------------------

## La lumière qui se promène dans une pièce claire : des lampes douces, sans ombre, tous les quatre ou cinq mètres.
func _ambiance(piece: String, couleur: Color, y := 2.6) -> void:
	var r := (PlanChateau.PIECES[piece] as Rect2).grow(-1.9)
	var nx := maxi(roundi(r.size.x / 4.6), 1)
	var nz := maxi(roundi(r.size.y / 4.6), 1)
	for i in nx + 1:
		for j in nz + 1:
			f.lampe(Vector3(r.position.x + r.size.x * i / nx, y, r.position.y + r.size.y * j / nz), couleur, 8.0)
