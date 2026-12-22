class_name ChantierPalais
extends RefCounted
## Le palais aux ailes de papillon : flèche, cristal, toit en voile, façade de vitraux, grand arc et ailes.
## Repère local : u = x compté depuis l'axe de la flèche. Les courbes sont relevées sur le visuel.

## Bord avant du toit (u, hauteur) : de la flèche jusqu'à la terrasse.
const RIVE: Array[Vector2] = [Vector2(2.7, 17.4), Vector2(3.5, 15.4), Vector2(4.8, 14.1), Vector2(7.15, 13.4), Vector2(9.7, 12.9), Vector2(12.3, 12.2), Vector2(14.9, 11.2), Vector2(19.7, 9.7), Vector2(23.8, 8.3), Vector2(26.6, 6.6)]
## Bord arrière du toit.
const FAITE: Array[Vector2] = [Vector2(2.6, 18.0), Vector2(4.0, 16.0), Vector2(6.5, 14.8), Vector2(9.0, 14.0), Vector2(12.0, 13.2), Vector2(15.0, 12.3), Vector2(18.0, 11.3), Vector2(21.0, 10.2), Vector2(24.0, 9.0), Vector2(27.0, 7.2)]
## Flèche : (hauteur, bord extérieur, bord intérieur).
const FLECHE: Array[Vector3] = [Vector3(13.2, 5.2, 3.3), Vector3(14.2, 4.4, 2.85), Vector3(15.4, 3.6, 2.2), Vector3(17.3, 2.75, 1.45), Vector3(20.0, 1.95, 0.9), Vector3(23.0, 1.55, 0.66), Vector3(27.0, 1.28, 0.5), Vector3(32.0, 0.85, 0.3), Vector3(37.0, 0.42, 0.08)]
## Encadrement extérieur de l'aile, dans le repère du dessin (600 x 300).
const AILE_CADRE: Array[Vector2] = [Vector2(4, 22), Vector2(50, 7), Vector2(120, 8), Vector2(195, 18), Vector2(275, 42), Vector2(350, 74), Vector2(425, 112), Vector2(490, 146), Vector2(560, 172), Vector2(610, 178)]
const AILE_BAS: Array[Vector2] = [Vector2(4, 22), Vector2(30, 52), Vector2(52, 92), Vector2(86, 152), Vector2(128, 210), Vector2(172, 262), Vector2(212, 306)]

var f: Fabrique


func batir(atelier: Fabrique) -> void:
	f = atelier
	f.pose = Transform3D(Basis.IDENTITY, Vector3(Plan.AXE_PALAIS, 0, 0))
	f.courbure = _resserre
	f.section = "palais"
	_terrasse()
	_grand_arc()
	_facade()
	_toit()
	f.section = "fleche"
	_fleche()
	f.courbure = Callable()
	f.pose = Transform3D.IDENTITY
	for cote: float in [-1.0, 1.0]:
		f.section = "aile_g" if cote < 0 else "aile_d"
		_aile(cote)


## Sur le visuel, le palais est un peu plus court à droite de la flèche qu'à gauche : on le reproduit.
static func _resserre(q: Vector3) -> Vector3:
	var u := q.x - Plan.AXE_PALAIS
	var a := absf(u)
	var e := lerpf(1.0, 1.07, smoothstep(10.0, 25.0, a))
	if u > 0.0:
		e = lerpf(lerpf(1.0, 0.8, smoothstep(3.0, 10.0, a)), 0.88, smoothstep(10.0, 21.0, a))
	return Vector3(Plan.AXE_PALAIS + u * e, q.y, q.z)


static func courbe(points: Array[Vector2], n: int) -> PackedVector2Array:
	var s := PackedVector2Array()
	for i in n + 1:
		var x := float(i) / n * (points.size() - 1)
		var k := mini(int(x), points.size() - 2)
		s.append(points[k].cubic_interpolate(points[k + 1], points[maxi(k - 1, 0)], points[mini(k + 2, points.size() - 1)], x - k))
	return s


static func hauteur(points: PackedVector2Array, u: float) -> float:
	for i in points.size() - 1:
		if u <= points[i + 1].x:
			var a := points[i]
			var b := points[i + 1]
			return lerpf(a.y, b.y, clampf((u - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0))
	return points[points.size() - 1].y


func _miroir(p: PackedVector2Array, cote: float, z: float) -> PackedVector3Array:
	var s := PackedVector3Array()
	for q in p:
		s.append(Vector3(q.x * cote, q.y, z))
	return s


# --- Terrasse ------------------------------------------------------------------------------------------------------

func _terrasse() -> void:
	var z := Plan.Z_TERRASSE
	var h := Plan.H_PONT
	for cote: float in [-1.0, 1.0]:
		var x0 := 10.4 * cote
		var x1 := 20.5 * cote
		f.pan("marbre", Vector3(x0, -0.6, z), Vector3(x1, -0.6, z), Vector3(x1, h, z), Vector3(x0, h, z), Vector3(0, 0, 1))
		for k in 4:
			var x := lerpf(x0 + 0.9 * cote, x1, k / 3.4)
			f.boite("marbre", Vector3(x, h * 0.5 - 0.3, z + 0.12), Vector3(0.7, h + 0.6, 0.3))
		var bord := PackedVector3Array([Vector3(x0, h, z), Vector3(x1, h, z)])
		f.moulure("marbre", bord, Fabrique.rect(0.55, 0.3, -0.1 * cote, -0.12), Vector3.UP)
		f.guirlande(PackedVector3Array([Vector3(x0, h - 0.32, z + 0.42), Vector3(x1, h - 0.32, z + 0.42)]), 0.4, 0.1)
		f.balustrade(PackedVector3Array([Vector3(x0, h, z - 0.1), Vector3((x0 + x1) * 0.5, h, z - 0.1), Vector3(x1, h, z - 0.1)]))
		f.pan("marbre", Vector3(x0, h, z), Vector3(28 * cote, h, z), Vector3(28 * cote, h, -40), Vector3(x0, h, -40), Vector3.UP, 2.0)
		f.lampe(Vector3(12.0 * cote, 0.6, z + 1.2), Color(1.0, 0.50, 0.2) * 3.0, 6.0)
	f.pan("marbre", Vector3(-10.4, h, z), Vector3(10.4, h, z), Vector3(10.4, h, -30), Vector3(-10.4, h, -30), Vector3.UP, 1.6)


# --- Grand arc devant la façade --------------------------------------------------------------------------------------

static func arc_h(u: float) -> float:
	return 6.0 + 3.8 * (1.0 - pow(clampf(absf(u) / 10.5, 0.0, 1.0), 1.65))


func _grand_arc() -> void:
	var z := -21.4
	var ep := 2.9
	var dessus := func(u: float) -> float: return arc_h(u)
	var trous := [Fabrique.ouverture(0, 3.1, 0.0, 5.5, 2.9, true)]
	for c: float in [-1.0, 1.0]:
		trous.append(Fabrique.ouverture(5.15 * c, 1.4, 0.0, 4.9, 2.2, true))
		trous.append(Fabrique.ouverture(8.05 * c, 1.0, 0.0, 3.7, 1.7, true))
	f.mur("marbre", -10.5, 10.5, -0.6, dessus, trous, z, 1.0, 0.9)
	for o: Dictionary in trous:
		f.vitrail("vitrail", o, z - 0.95, 1.0)
		var c := Fabrique.contour(o, 0.0, z + 0.04)
		f.moulure("or", c, Fabrique.rect(0.16, 0.16), Vector3(0, 0, 1))
		f.moulure("marbre", Fabrique.contour(o, 0.26, z + 0.04), Fabrique.rect(0.22, 0.24), Vector3(0, 0, 1))
		f.guirlande(Fabrique.contour(o, 0.12, z + 0.22), 0.36, 0.1)
		# Meneaux du vitrail.
		if o["l"] > 2.0:
			for x: float in [-1.0, 1.0]:
				f.boite("marbre", Vector3(o["x"] + x, 3.2, z - 0.75), Vector3(0.22, 6.8, 0.3), 1.0)
			f.boite("or", Vector3(o["x"], 4.9, z - 0.7), Vector3(6.0, 0.16, 0.2), 1.0)
	# Piliers et contreforts qui montent jusqu'à l'arc.
	for u: float in [-9.55, -6.8, -3.45, 3.45, 6.8, 9.55]:
		var h := arc_h(u) - 0.3
		f.boite("marbre", Vector3(u, h * 0.5 - 0.3, z + 0.22), Vector3(0.5, h + 0.6, 0.5), 0.9)
		f.boite("or", Vector3(u, h * 0.62, z + 0.5), Vector3(0.3, 0.3, 0.12), 1.0)
		f.boite("marbre", Vector3(u, 0.2, z + 0.35), Vector3(0.9, 1.5, 0.9), 0.9)
		f.lampe(Vector3(u, 0.9, z + 1.3), Color(1.0, 0.50, 0.18) * 3.4, 6.5)
		f.lampe(Vector3(u, 5.0, z + 1.0), Color(1.0, 0.52, 0.2) * 1.4, 4.0)
		f.ampoule(Vector3(u, 1.25, z + 0.95), 0.42)
	# Le tablier de l'arc : corniche, chemin de marche, deux garde-corps.
	var ligne := PackedVector3Array()
	var arriere := PackedVector3Array()
	for i in 41:
		var u := lerpf(-10.5, 10.5, i / 40.0)
		ligne.append(Vector3(u, arc_h(u), z))
		arriere.append(Vector3(u, arc_h(u), z - ep))
	f.moulure("marbre", ligne, Fabrique.rect(0.7, 0.42, 0.0, -0.1), Vector3.UP)
	f.moulure("marbre", _decaler(ligne, Vector3(0, -0.75, 0.05)), Fabrique.rect(0.3, 0.22), Vector3.UP)
	f.moulure("or", _decaler(ligne, Vector3(0, -0.42, 0.36)), Fabrique.rond(0.07), Vector3.UP)
	f.guirlande(_decaler(ligne, Vector3(0, -0.36, 0.46)), 0.3, 0.13, 1.3)
	f.guirlande(_decaler(ligne, Vector3(0, -0.95, 0.3)), 0.5, 0.09)
	f.nappe("marbre", func(a: float, b: float) -> Vector3:
		var u := lerpf(-10.5, 10.5, a)
		return Vector3(u, arc_h(u) + 0.02, z - ep * b), 30, 3, Vector2(21, 3), Vector3.UP)
	f.balustrade(_decaler(ligne, Vector3(0, 0.1, 0.05)), 1.0, 2.1)
	f.balustrade(_decaler(arriere, Vector3(0, 0.1, 0)), 1.0, 4.2, false)
	# Piles d'extrémité, avec leurs bannières.
	for c: float in [-1.0, 1.0]:
		var x := 11.1 * c
		f.boite("marbre", Vector3(x, 3.0, z + 0.1), Vector3(1.7, 7.4, 1.7), 1.0)
		f.boite("marbre", Vector3(x, 6.75, z + 0.1), Vector3(2.0, 0.3, 2.0), 1.0)
		f.tour("or", Vector3(x, 6.9, z + 0.1), PackedVector2Array([Vector2(0.55, 0), Vector2(0.6, 0.2), Vector2(0.2, 0.4), Vector2(0.34, 0.75), Vector2(0.0, 1.5)]), 8)
		f.ampoule(Vector3(x, 8.5, z + 0.1), 0.45)
		f.etoffe(Vector3(x - 0.62, 6.3, z + 1.05), Vector3(x + 0.62, 6.3, z + 1.05), 4.6, Vector3(0, 0, 1))
		f.moulure("or", PackedVector3Array([Vector3(x - 0.75, 6.32, z + 1.05), Vector3(x + 0.75, 6.32, z + 1.05)]), Fabrique.rond(0.06), Vector3.UP)
		f.lampe(Vector3(x, 0.7, z + 2.0), Color(1.0, 0.52, 0.2) * 3.0, 6.0)


func _decaler(c: PackedVector3Array, d: Vector3) -> PackedVector3Array:
	var s := PackedVector3Array()
	for p in c:
		s.append(p + d)
	return s


# --- Façade de vitraux sous le toit ------------------------------------------------------------------------------------

func _facade() -> void:
	var z := Plan.Z_FACADE
	var rive := courbe(RIVE, 40)
	var hb := Plan.H_PONT
	for c: float in [-1.0, 1.0]:
		var dessus := func(x: float) -> float: return hauteur(rive, absf(x)) - 0.25
		var trous := []
		for t: Array in [[6.6, 1.05, 9.7, 2.2], [9.4, 1.05, 9.2, 2.1], [12.2, 1.05, 8.6, 1.9], [15.0, 1.0, 7.9, 1.6], [17.6, 0.9, 7.4, 1.2]]:
			trous.append(Fabrique.ouverture(t[0] * c, t[1], hb + 0.25, t[2], t[3], true))
		f.mur("marbre", minf(2.9 * c, 21.0 * c), maxf(2.9 * c, 21.0 * c), hb, dessus, trous, z, 0.7, 0.8)
		for o: Dictionary in trous:
			f.vitrail("vitrail", o, z - 0.62, 1.25)
			f.moulure("or", Fabrique.contour(o, 0.0, z + 0.03), Fabrique.rect(0.12, 0.14), Vector3(0, 0, 1))
			f.moulure("marbre", Fabrique.contour(o, 0.22, z + 0.03), Fabrique.rect(0.18, 0.2), Vector3(0, 0, 1))
			f.guirlande(Fabrique.contour(o, 0.1, z + 0.18), 0.4, 0.09)
			f.lampe(Vector3(o["x"], hb + 0.7, z + 1.0), Color(1.0, 0.5, 0.18) * 2.2, 5.0)
			f.ampoule(Vector3(o["x"], hb + 0.45, z + 0.6), 0.3)
		for u: float in [5.2, 8.0, 10.8, 13.6, 16.35, 18.9]:
			var h := hauteur(rive, u) - 0.8
			f.boite("marbre", Vector3(u * c, (hb + h) * 0.5, z + 0.2), Vector3(0.42, h - hb, 0.5), 0.9)
			f.ampoule(Vector3(u * c, h - 0.7, z + 0.55), 0.3)
			f.lampe(Vector3(u * c, h - 0.7, z + 0.9), Color(1.0, 0.52, 0.2) * 1.2, 3.5)
			if u in [8.0, 13.6]:
				f.etoffe(Vector3(u * c - 0.38, h - 0.35, z + 0.52), Vector3(u * c + 0.38, h - 0.35, z + 0.52), 2.6, Vector3(0, 0, 1))


# --- Toit en voile -------------------------------------------------------------------------------------------------------

func _toit() -> void:
	var rive := courbe(RIVE, 40)
	var faite := courbe(FAITE, 40)
	for c: float in [-1.0, 1.0]:
		var bord := _miroir(rive, c, Plan.Z_FACADE + 1.1)
		var haut := _miroir(faite, c, -33.5)
		f.nappe("toit", func(a: float, b: float) -> Vector3:
			var x := a * 40.0
			var k := mini(int(x), 39)
			var p := bord[k].lerp(bord[k + 1], x - k)
			var q := haut[k].lerp(haut[k + 1], x - k)
			var r := p.lerp(q, b)
			r.y -= sin(PI * b) * 0.6
			return r, 30, 8, Vector2(22, 9), Vector3(0, 1, 0.2))
		# Le grand bandeau blanc de la rive, plus large vers la terrasse, et son dessous.
		var au := func(a: float, b: float) -> Vector3:
			var x := a * 40.0
			var k := mini(int(x), 39)
			var p := bord[k].lerp(bord[k + 1], x - k)
			return p + Vector3(0, 0.12 - lerpf(0.7, 1.45, a) * b, 0.18 + 0.35 * sin(PI * minf(b * 1.15, 1.0)) - 0.5 * b * b)
		f.nappe("toit", au, 44, 5, Vector2(26, 1.4), Vector3(0, 0, 1))
		f.nappe("marbre", func(a: float, b: float) -> Vector3: return au.call(a, 1.0) + Vector3(0, 0.15 * b, -1.4 * b), 40, 1, Vector2(26, 1.4), Vector3.DOWN)
		var bas := PackedVector3Array()
		for i in 41:
			bas.append(au.call(i / 40.0, 0.94) + Vector3(0, 0, 0.06))
		f.moulure("or", bas, Fabrique.rond(0.06), Vector3(0, 0, 1))
		f.guirlande(_decaler(bas, Vector3(0, 0.05, 0.12)), 0.36, 0.13, 1.2)
		f.guirlande(_decaler(bord, Vector3(0, 0.14, 0.3)), 0.8, 0.10, 0.5)
		f.moulure("marbre", haut, Fabrique.rect(0.6, 0.5), Vector3.UP)
		# Petits pinacles sur la rive.
		for u: float in [8.0, 10.8, 13.6]:
			var p := Vector3(u * c, hauteur(rive, u) + 0.05, Plan.Z_FACADE + 1.0)
			f.boite("marbre", p + Vector3(0, 0.25, 0), Vector3(0.55, 0.6, 0.55), 1.0)
			f.tour("marbre", p + Vector3(0, 0.5, 0), PackedVector2Array([Vector2(0.34, 0), Vector2(0.36, 0.12), Vector2(0.12, 0.3), Vector2(0.0, 1.35)]), 6)
			f.ampoule(p + Vector3(0, 1.95, 0), 0.26)


# --- Flèche --------------------------------------------------------------------------------------------------------------

func _au(h: float) -> Vector2:
	for i in FLECHE.size() - 1:
		if h <= FLECHE[i + 1].x:
			var a := FLECHE[i]
			var b := FLECHE[i + 1]
			var a0 := FLECHE[maxi(i - 1, 0)]
			var b1 := FLECHE[mini(i + 2, FLECHE.size() - 1)]
			var t := (h - a.x) / (b.x - a.x)
			return Vector2(cubic_interpolate(a.y, b.y, a0.y, b1.y, t), cubic_interpolate(a.z, b.z, a0.z, b1.z, t))
	var d := FLECHE[FLECHE.size() - 1]
	return Vector2(d.y, d.z)


func _fleche() -> void:
	var axe := -26.6
	var n := 34
	var bas := FLECHE[0].x
	var sommet := FLECHE[FLECHE.size() - 1].x
	# Deux grandes lames de pierre, et une troisième dans le dos.
	for lame in 3:
		var tourne := [0.0, PI, PI * 0.5][lame] as float
		var base := f.pose
		f.pose = base * Transform3D(Basis(Vector3.UP, tourne), Vector3(0, 0, axe))
		var prof := 1.0
		var sections := []
		for i in n + 1:
			var h := lerpf(bas, sommet, pow(float(i) / n, 1.25))
			var e := _au(h)
			var ep := lerpf(1.1, 0.22, pow(float(i) / n, 0.8)) * prof
			var m := (e.x + e.y) * 0.5
			sections.append([Vector3(e.y, h, ep * 0.55), Vector3(m, h, ep), Vector3(e.x, h, ep * 0.3), Vector3(e.x, h, -ep * 0.3), Vector3(m, h, -ep), Vector3(e.y, h, -ep * 0.55)])
		var s := f.surface("marbre")
		for k in 6:
			var debut := s.v.size()
			for i in n + 1:
				var a: Vector3 = sections[i][k]
				var b: Vector3 = sections[i][(k + 1) % 6]
				var centre: Vector3 = (sections[i][1] + sections[i][4]) * 0.5
				var suivant: Vector3 = sections[mini(i + 1, n)][k] - sections[maxi(i - 1, 0)][k]
				var nor := suivant.cross(b - a).normalized()
				if nor.dot((a + b) * 0.5 - centre) < 0.0:
					nor = -nor
				f.sommet(s, a, nor, Vector2(a.x + a.z, -a.y))
				f.sommet(s, b, nor, Vector2(b.x + b.z, -b.y))
			for i in n:
				var o := debut + i * 2
				f.carre(s, o, o + 1, o + 3, o + 2)
		var arete := PackedVector3Array()
		var dedans := PackedVector3Array()
		for i in n + 1:
			arete.append((sections[i][2] as Vector3) + Vector3(0.05, 0, 0.1))
			dedans.append((sections[i][0] as Vector3) + Vector3(-0.04, 0, 0.1))
		if lame < 2:
			# Le repère est retourné pour la lame gauche : les filets restent côté place.
			var vers := 1.0 if lame == 0 else -1.0
			for p in arete.size():
				arete[p].z *= vers
				dedans[p].z *= vers
			f.moulure("or", dedans, Fabrique.rond(0.07), Vector3(0, 0, vers))
			f.guirlande(arete, 0.42, 0.13, 1.0)
			f.guirlande(dedans, 0.36, 0.11, 1.0)
		f.pose = base
	# Verrière : une pyramide élancée derrière les lames.
	var s := f.surface("fleche")
	for face in 4:
		var rot := Basis(Vector3.UP, PI * 0.5 * face)
		var nv := 24
		var debut := s.v.size()
		for i in nv + 1:
			var h := lerpf(6.4, sommet - 1.5, float(i) / nv)
			var l := (_au(maxf(h, bas)).y + 0.15) * (1.0 if h > bas else lerpf(0.86, 1.0, (h - 6.4) / (bas - 6.4)))
			for c: float in [-1.0, 1.0]:
				f.sommet(s, Vector3(0, 0, axe) + rot * Vector3(l * c, h, l * 0.45), rot * Vector3(0, 0.1, 1).normalized(), Vector2(0.5 + 0.5 * c, 1.0 - float(i) / nv))
				s.uv2[s.uv2.size() - 1] = Vector2(1.0, h)
		for i in nv:
			var o := debut + i * 2
			f.carre(s, o, o + 1, o + 3, o + 2)
	# Traverses d'or de la verrière.
	for k in 9:
		var h := 12.0 + k * 2.1
		var l := _au(maxf(h, bas)).y + 0.1
		f.moulure("or", PackedVector3Array([Vector3(-l, h - 0.5 * l, axe + l * 0.45 + 0.1), Vector3(0, h + 0.4 * l, axe + l * 0.45 + 0.22), Vector3(l, h - 0.5 * l, axe + l * 0.45 + 0.1)]), Fabrique.rect(0.16, 0.12), Vector3(0, 0, 1))
	# Deux pinacles allumés de chaque côté.
	for c: float in [-1.0, 1.0]:
		_pinacle(Vector3(4.55 * c, 10.0, -23.7), 0.56, 6.6, 2.4)
		_pinacle(Vector3(5.75 * c, 10.0, -24.0), 0.32, 5.6, 1.8)
		_pinacle(Vector3(3.25 * c, 10.0, -24.0), 0.26, 2.6, 1.4)
	# Le cristal suspendu.
	var cr := f.surface("cristal")
	var centre := Vector3(0, 14.0, -23.4)
	# Taillé comme une pierre : deux ceintures décalées entre les pointes, vingt-huit facettes.
	var haut_cr := Vector3(0, 3.9, 0)
	var bas_cr := Vector3(0, -3.4, 0)
	for k in 7:
		var ceinture := func(i: float, r: float, y: float) -> Vector3:
			return Vector3(sin(TAU * i / 7.0 + 0.2) * r, y, cos(TAU * i / 7.0 + 0.2) * r)
		var p: Vector3 = ceinture.call(k, 1.45, 1.25)
		var p2: Vector3 = ceinture.call(k + 1.0, 1.45, 1.25)
		var q: Vector3 = ceinture.call(k - 0.5, 2.1, -0.35)
		var q2: Vector3 = ceinture.call(k + 0.5, 2.1, -0.35)
		for face: Array in [[haut_cr, p, p2], [p, q, q2], [p, q2, p2], [bas_cr, q, q2]]:
			var nor := ((face[1] - face[0]) as Vector3).cross(face[2] - face[0]).normalized()
			if nor.dot(face[0] + face[1] + face[2]) < 0.0:
				nor = -nor
			var o := cr.v.size()
			for c: int in 3:
				f.sommet(cr, centre + face[c], nor, Vector2(0.5 * c, float(c > 0)))
			var devant := (cr.v[o + 1] - cr.v[o]).cross(cr.v[o + 2] - cr.v[o]).dot(nor) > 0.0
			cr.idx.append_array([o, o + 2, o + 1] if devant else [o, o + 1, o + 2])
		for arete: Array in [[haut_cr, p], [p, q], [p, q2], [q, q2], [bas_cr, q]]:
			f.moulure("or", PackedVector3Array([centre + (arete[0] as Vector3) * 1.01, centre + (arete[1] as Vector3) * 1.01]), Fabrique.rond(0.028, 4), Vector3(0.3, 0.2, 1).normalized())
	f.lampe(centre + Vector3(0, 0, 1.5), Color(1.0, 0.55, 0.16) * 6.0, 10.0)
	f.ampoule(centre + Vector3(0, 0, 1.2), 3.6, Color(1.0, 0.5, 0.12) * 0.45)
	f.ampoule(centre + Vector3(0, -3.1, 0), 0.7)
	f.ampoule(Vector3(0, 27.6, axe + 0.9), 1.3, Color(1.0, 0.42, 0.9))
	f.ampoule(Vector3(0, sommet + 0.2, axe), 1.0)


func _pinacle(p: Vector3, l: float, corps: float, pointe: float) -> void:
	f.boite("marbre", p + Vector3(0, corps * 0.5 - 1.6, 0), Vector3(l * 2, corps + 3.2, l * 2), 1.0)
	f.boite("fleche", p + Vector3(0, corps * 0.55, 0.02), Vector3(l * 1.15, corps * 0.62, l * 2.06), 3.0)
	f.boite("marbre", p + Vector3(0, corps, 0), Vector3(l * 2.5, 0.22, l * 2.5), 1.0)
	f.tour("fleche", p + Vector3(0, corps + 0.1, 0), PackedVector2Array([Vector2(l * 1.15, 0), Vector2(l * 0.62, pointe * 0.45), Vector2(0.0, pointe)]), 4, false, PI * 0.25, TAU + PI * 0.25)
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		var d := Vector3(sin(a), 0, cos(a))
		var c := PackedVector3Array([p + Vector3(0, corps + 0.1, 0) + d * l * 1.2, p + Vector3(0, corps + pointe * 0.47, 0) + d * l * 0.66, p + Vector3(0, corps + pointe + 0.15, 0)])
		f.moulure("marbre", c, Fabrique.rond(0.1, 4), Vector3(d.z, 0, -d.x))
		if d.z > 0.0:
			f.guirlande(c, 0.4, 0.1)
			f.guirlande(PackedVector3Array([p + d * l * 1.45, p + Vector3(0, corps, 0) + d * l * 1.45]), 0.45, 0.09)
	f.ampoule(p + Vector3(0, corps + pointe + 0.25, 0), 0.5)


# --- Ailes ------------------------------------------------------------------------------------------------------------------

## Du repère du dessin au monde. L'aile avance un peu vers la place quand on va vers la pointe.
static func aile(q: Vector2, cote: float) -> Vector3:
	var px := 480.0 + q.x / 1.6304
	var t := clampf((848.0 - px) / 365.0, 0.0, 1.0)
	return Plan.ecran(px if cote < 0.0 else 1387.0 - (px - 483.0) * 0.915, (q.y + 210.0) / 1.6304, -29.0 + 3.2 * t * t)


func _aile(cote: float) -> void:
	var verre := Peintre.lisse(PackedVector2Array(Peintre.AILE_VERRE), true, 4)
	var idx := Geometry2D.triangulate_polygon(verre)
	var s := f.surface("aile")
	var debut := s.v.size()
	for q in verre:
		f.sommet(s, aile(q, cote), Vector3(0, 0, 1), q / Vector2(600, 300))
	for i in range(0, idx.size(), 3):
		var a := debut + idx[i]
		var b := debut + idx[i + 1]
		var c := debut + idx[i + 2]
		s.idx.append_array([a, b, c] if (s.v[b] - s.v[a]).cross(s.v[c] - s.v[a]).z < 0.0 else [a, c, b])
	# Cadre blanc : de l'ourlet du verre au bord extérieur, bombé vers la place.
	var haut := courbe(AILE_CADRE, 44)
	var bas := courbe(AILE_BAS, 34)
	var verre_haut := courbe([Vector2(44, 34), Vector2(110, 26), Vector2(180, 36), Vector2(260, 59), Vector2(330, 88), Vector2(400, 123), Vector2(460, 159), Vector2(515, 198), Vector2(545, 212), Vector2(600, 216)] as Array[Vector2], 44)
	var verre_bas := courbe([Vector2(44, 34), Vector2(60, 58), Vector2(80, 92), Vector2(112, 144), Vector2(152, 198), Vector2(197, 248), Vector2(238, 288)] as Array[Vector2], 34)
	for paire: Array in [[haut, verre_haut, 1.0], [bas, verre_bas, -1.0]]:
		var dehors: PackedVector2Array = paire[0]
		var dedans: PackedVector2Array = paire[1]
		var nb := dehors.size() - 1
		var au := func(a: float, b: float) -> Vector3:
			var x := a * nb
			var k := mini(int(x), nb - 1)
			var p := aile(dehors[k].lerp(dehors[k + 1], x - k), cote)
			var q := aile(dedans[k].lerp(dedans[k + 1], x - k), cote)
			var r := p.lerp(q, minf(b * 1.6, 1.0))
			if b > 0.625:
				r = q + Vector3(0, 0, -0.9 * (b - 0.625) / 0.375)
			r.z += 0.1 + 0.75 * sin(PI * minf(b * 1.6, 1.0) * 0.8 + 0.1)
			return r
		f.nappe("toit", au, 40, 8, Vector2(28, 2), Vector3(0, 0, 1))
		# La tranche, pour que l'aile ait une épaisseur.
		f.nappe("toit", func(a: float, b: float) -> Vector3: return au.call(a, 0.0) + Vector3(0, 0, -1.2 * b), 40, 1, Vector2(28, 1), Vector3(0, 1, 0) if paire[2] > 0.0 else Vector3(cote, -0.8, 0))
		var lisere := PackedVector3Array()
		var filet := PackedVector3Array()
		for i in 45:
			lisere.append(au.call(i / 44.0, 0.0) + Vector3(0, 0, 0.12))
			filet.append(au.call(i / 44.0, 0.6) + Vector3(0, 0, 0.1))
		f.guirlande(lisere, 0.46, 0.14, 1.6)
		f.moulure("or", filet, Fabrique.rond(0.09, 5), Vector3(0, 0, 1))
		f.guirlande(filet, 0.7, 0.1, 0.8)
	f.ampoule(aile(Vector2(2, 22), cote) + Vector3(0, 0, 0.6), 1.3, Color(1.0, 0.56, 0.36) * 0.8)
	# Lumière du vitrail sur le toit et la pierre.
	for q: Vector2 in [Vector2(180, 120), Vector2(300, 170), Vector2(420, 210), Vector2(260, 240)]:
		f.lampe(aile(q, cote) + Vector3(0, 0, 1.4), Color(1.0, 0.42, 0.24) * 2.2, 7.0)
	# Colonnes qui portent la pointe.
	for x: float in [110.0, 134.0]:
		var pied := aile(Vector2(x, 0), cote)
		var h := aile(Vector2(x, 216 if x > 120 else 186), cote).y + 0.4
		var base := Vector3(pied.x, 6.0, pied.z - 0.5)
		f.tour("marbre", base, PackedVector2Array([Vector2(0.7, 0), Vector2(0.7, 0.4), Vector2(0.44, 0.7), Vector2(0.38, h - 7.2), Vector2(0.6, h - 6.6), Vector2(0.6, h - 6.0)]), 10)
		f.guirlande(PackedVector3Array([base + Vector3(0, 0.5, 0.5), Vector3(base.x, h, base.z + 0.5)]), 0.7, 0.13)
