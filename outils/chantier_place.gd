class_name ChantierPlace
extends RefCounted
## Tout ce qui entoure la place : fontaine LIFE, viaducs et leurs tours, lampadaires, bancs, bord du canal.

var f: Fabrique


func batir(atelier: Fabrique) -> void:
	f = atelier
	f.section = "fontaine"
	_fontaine()
	f.section = "viaduc_g"
	_viaduc(Plan.VIADUC_GAUCHE)
	f.section = "viaduc_d"
	_viaduc(Plan.VIADUC_DROIT)
	f.section = "place"
	_bordure()
	for l in Plan.LAMPES:
		_lampadaire(l)
	for b in Plan.BANCS:
		_banc(b)
	_belvedere()
	var alea := RandomNumberGenerator.new()
	alea.seed = 77
	ChantierLac.arche(f, Vector3(Plan.PORTAIL.x, 0, Plan.PORTAIL.y), 0.0, alea, "feuillage")        # vers le Lac au papillon
	f.section = "entree"
	ChantierArcade.new().entree(f, Plan.ARCADE)
	f.section = "entree_theatre"
	ChantierTheatre.new().entree(f, Plan.THEATRE)
	f.section = "entree_chateau"
	ChantierChateau.new().entree(f, Vector3(Plan.AXE_PALAIS, 0, -21.4))
	f.section = "entree_viperia"
	_vers_viperia()


## L'arche à la lune : la nuit de Vipéria en déborde, fougères et champignons poussent entre les dalles.
func _vers_viperia() -> void:
	f.ombrantes.append("pierre_usee")
	f.feuilles.append_array(["feuilles", "herbes", "fleurs_nuit"])
	var alea := RandomNumberGenerator.new()
	alea.seed = 31
	var ou := Plan.porte_viperia()
	ChantierViperia.arche_de_lune(f, ou, alea)
	f.lampe(ou * Vector3(0, 1.7, 1.1), Color(0.74, 0.50, 1.0) * 2.4, 5.0)      # la lueur de la forêt passe à travers l'arche
	f.lampe(ou * Vector3(0, 1.7, -1.1), Color(0.74, 0.44, 1.0) * 1.8, 4.0)
	for k in 30:                # au pied des piliers, devant et derrière ; le passage reste libre
		var s := 1.0 if k % 2 else -1.0
		var devant := 1.0 if k % 5 < 3 else -1.0
		var p := Vector3(s * alea.randf_range(1.02, 1.78), 0, devant * alea.randf_range(0.34, 0.72))
		var t := alea.randf_range(0.34, 0.62) * (1.15 - 0.35 * absf(p.z))
		var face := ou.basis * Vector3(0.35 * s, 0.1, devant).normalized() + Vector3(alea.randf_range(-0.5, 0.5), 0, alea.randf_range(-0.5, 0.5))
		ChantierViperia.carte(f, ou * (p + Vector3(0, t * 0.42, 0)), t, t, ou.basis * Vector3(0, 1, 0.4 * devant), [11, 0, 3, 12, 2][(k / 2) % 5], alea.randf_range(-0.2, 0.2), face, 0.8, alea.randf_range(0.7, 1.2))
	for q: Array in [[-1.78, 0.62, 0.50], [-1.52, 0.86, 0.32], [1.66, 0.74, 0.44], [1.42, 0.98, 0.27], [-1.20, 0.80, 0.22], [1.80, -0.55, 0.38], [-1.70, -0.60, 0.34]]:
		ChantierViperia.champignon(f, ou * Vector3(q[0], 0, q[1]), q[2], 0.14 + 0.22 * float(q[2]), alea)


# --- Fontaine --------------------------------------------------------------------------------------------------------

func _fontaine() -> void:
	var c := Vector3.ZERO
	var rm := Plan.FONTAINE_MARCHE
	var rb := Plan.FONTAINE_BASSIN
	f.tour("doree", c, PackedVector2Array([Vector2(rm + 0.5, 0), Vector2(rm + 0.5, 0.1), Vector2(rm + 0.25, 0.11), Vector2(rm + 0.25, 0.21), Vector2(rm, 0.22), Vector2(rm, 0.32), Vector2(rb - 0.1, 0.33)]), 64)
	# Bassin : plinthe, mur à panneaux, margelle épaisse.
	f.tour("doree", c, PackedVector2Array([Vector2(rb + 0.12, 0.32), Vector2(rb + 0.12, 0.52), Vector2(rb, 0.58), Vector2(rb - 0.06, 1.24), Vector2(rb + 0.05, 1.3), Vector2(rb + 0.22, 1.4), Vector2(rb + 0.26, 1.5), Vector2(rb + 0.2, 1.58), Vector2(rb - 0.4, 1.58), Vector2(rb - 0.4, 1.1)]), 72)
	f.tour("or", c, PackedVector2Array([Vector2(rb + 0.02, 1.22), Vector2(rb + 0.08, 1.25), Vector2(rb + 0.02, 1.29)]), 72)
	f.tour("or", c, PackedVector2Array([Vector2(rb + 0.06, 0.57), Vector2(rb + 0.1, 0.6), Vector2(rb + 0.02, 0.64)]), 72)
	for k in 16:
		var a := TAU * k / 16.0 + deg_to_rad(Plan.FONTAINE_ANGLE) + TAU / 32.0
		var d := Vector3(sin(a), 0, cos(a))
		var base := f.pose
		f.pose = Transform3D(Basis(Vector3.UP, a), d * rb)
		f.boite("doree", Vector3(0, 0.9, 0.02), Vector3(0.34, 0.72, 0.16), 0.8)
		_volute(Vector3(0, 0.92, 0.13), 0.24)
		f.pose = base
	# Vasques (dessinées un peu grandes, puis ramenées à la taille du visuel).
	f.pose = Transform3D(Basis.from_scale(Vector3(0.88, 0.83, 0.88)), Vector3(0, 0.255, 0))
	f.tour("vasque", c, PackedVector2Array([Vector2(1.5, 1.0), Vector2(1.45, 1.35), Vector2(0.8, 1.6), Vector2(0.62, 2.0), Vector2(0.8, 2.25), Vector2(1.5, 2.5), Vector2(2.5, 2.8), Vector2(3.15, 3.12), Vector2(3.35, 3.3), Vector2(3.35, 3.42), Vector2(3.2, 3.42), Vector2(2.6, 3.22), Vector2(0.6, 3.1)]), 48, true)
	f.tour("vasque", c, PackedVector2Array([Vector2(0.95, 3.1), Vector2(0.9, 3.3), Vector2(0.42, 3.5), Vector2(0.36, 3.75), Vector2(0.55, 3.95), Vector2(1.2, 4.15), Vector2(1.8, 4.4), Vector2(2.0, 4.52), Vector2(2.0, 4.62), Vector2(1.88, 4.62), Vector2(1.5, 4.48), Vector2(0.3, 4.42)]), 40, true)
	f.tour("bronze", c, PackedVector2Array([Vector2(0.4, 4.4), Vector2(0.34, 4.6), Vector2(0.14, 4.75), Vector2(0.2, 4.95), Vector2(0.08, 5.1), Vector2(0.0, 5.3)]), 12, true)
	for r: Vector2 in [Vector2(3.37, 3.36), Vector2(2.02, 4.57)]:
		f.tour("or", c, PackedVector2Array([Vector2(r.x, r.y - 0.06), Vector2(r.x + 0.06, r.y), Vector2(r.x, r.y + 0.06)]), 48)
	for k in 12:       # godrons d'or sous la grande vasque
		var a := TAU * k / 12.0
		var d := Vector3(sin(a), 0, cos(a))
		f.moulure("or", PackedVector3Array([d * 0.82 + Vector3(0, 2.24, 0), d * 1.6 + Vector3(0, 2.5, 0), d * 2.55 + Vector3(0, 2.79, 0), d * 3.2 + Vector3(0, 3.12, 0)]), Fabrique.rond(0.05, 4), d)
	f.pose = Transform3D.IDENTITY
	# Panneau LIFE.
	var base := f.pose
	f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(Plan.FONTAINE_ANGLE)), Vector3.ZERO)
	var z := rb + 0.2
	f.boite("doree", Vector3(0, 0.2, z + 0.25), Vector3(4.5, 0.42, 0.8), 0.9)
	f.boite("ardoise", Vector3(0, 0.94, z - 0.1), Vector3(3.5, 0.92, 0.4), 0.8)
	f.moulure("or", PackedVector3Array([Vector3(-1.78, 0.46, z + 0.1), Vector3(1.78, 0.46, z + 0.1), Vector3(1.78, 1.42, z + 0.1), Vector3(-1.78, 1.42, z + 0.1)]), Fabrique.rect(0.09, 0.1), Vector3(0, 0, 1), true)
	for x: float in [-2.05, 2.05]:
		f.boite("doree", Vector3(x, 0.9, z), Vector3(0.44, 1.2, 0.5), 0.8)
		_volute(Vector3(x, 1.0, z + 0.27), 0.26)
		_volute(Vector3(x, 0.62, z + 0.27), 0.18)
	_lettres(Vector3(0, 0.57, z + 0.1), 0.72)
	f.lampe(Vector3(0, 0.7, z + 1.4), Color(1.0, 0.56, 0.24) * 2.6, 4.0)
	for x: float in [-1.4, -0.5, 0.5, 1.4]:
		f.ampoule(Vector3(x, 0.44, z + 0.2), 0.2)
	f.pose = base
	# Tiges courbes qui portent les papillons des côtés.
	for a: float in [-68.0, 58.0]:
		var d := Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a)))
		var t := PackedVector3Array()
		for i in 15:
			var u := i / 14.0
			t.append(d * (rb + 0.55 + 0.45 * sin(PI * u)) + Vector3(0, 0.3 + 1.75 * u, 0) - d * 0.75 * u * u)
		f.moulure("bronze", t, Fabrique.rond(0.05, 6), d.cross(Vector3.UP))
	# Lumières : anneau d'ampoules, projecteurs dorés sur le mur, lueur blanche et mauve sous les chutes.
	var anneau := PackedVector3Array()
	for i in 73:
		var a := TAU * i / 72.0
		anneau.append(Vector3(sin(a) * (rm + 0.52), 0.08, cos(a) * (rm + 0.52)))
	f.guirlande(anneau, 0.4, 0.075, 1.2)
	for k in 14:
		var a := TAU * (k + 0.5) / 14.0
		var d := Vector3(sin(a), 0, cos(a))
		f.lampe(d * (rb + 0.7) + Vector3(0, 0.5, 0), Color(1.0, 0.5, 0.18) * 2.0, 3.6)
		f.lampe(d * 3.9 + Vector3(0, 1.5, 0), Color(0.95, 0.62, 1.0) * 2.4, 5.0)
	for k in 6:
		var a := TAU * k / 6.0
		var d := Vector3(sin(a), 0, cos(a))
		f.lampe(d * 1.5 + Vector3(0, 2.0, 0), Color(1.0, 0.55, 0.2) * 2.4, 4.0)
		f.lampe(d * 1.1 + Vector3(0, 3.7, 0), Color(1.0, 0.58, 0.3) * 1.8, 3.0)


## Petite volute d'or dans le plan local z.
func _volute(p: Vector3, r: float) -> void:
	for c: float in [-1.0, 1.0]:
		var t := PackedVector3Array()
		for i in 13:
			var u := i / 12.0
			var a := u * TAU * 1.15 + PI * 0.5
			t.append(p + Vector3(cos(a) * r * (1.0 - 0.75 * u) * c, sin(a) * r * (1.0 - 0.75 * u), 0))
		f.moulure("or", t, Fabrique.rond(r * 0.13, 4), Vector3(0, 0, 1))


## LIFE en lettres à empattements, en relief. `h` : hauteur des lettres.
func _lettres(p: Vector3, h: float) -> void:
	var e := h * 0.2        # fût
	var m := h * 0.085      # empattement
	var x := -1.36
	for lettre in ["L", "I", "F", "E"]:
		var l: float = {"L": 0.6, "I": 0.36, "F": 0.58, "E": 0.62}[lettre] * h
		var pieces: Array[Rect2] = [Rect2(m, 0, e, h), Rect2(0, 0, e + 2 * m, m), Rect2(0, h - m, e + 2 * m, m)]
		if lettre != "I":
			if lettre in ["L", "E"]:
				pieces.append_array([Rect2(m, 0, l, m * 1.1), Rect2(l, 0, m, h * 0.26)] as Array[Rect2])
			if lettre in ["F", "E"]:
				pieces.append_array([Rect2(m, h - m * 1.1, l, m * 1.1), Rect2(l, h * 0.76, m, h * 0.24), Rect2(m, h * 0.47, l * 0.68, m), Rect2(l * 0.68, h * 0.38, m * 0.9, h * 0.26)] as Array[Rect2])
		for r in pieces:
			var c := r.get_center()
			f.boite("lettre", p + Vector3(x + c.x, c.y, 0.05), Vector3(r.size.x, r.size.y, 0.13), 1.0, true)
		x += l + h * 0.36


# --- Viaducs -----------------------------------------------------------------------------------------------------------

func _viaduc(points: Array[Vector2]) -> void:
	# Table longueur -> position, pour poser les travées régulièrement le long de la courbe.
	var pas := 60
	var pos: Array = []
	var long := PackedFloat32Array([0.0])
	for i in pas + 1:
		pos.append(Plan.viaduc(points, float(i) / pas))
		if i > 0:
			long.append(long[i - 1] + (pos[i][0] as Vector2).distance_to(pos[i - 1][0]))
	var total := long[pas]
	var courbure := func(q: Vector3) -> Vector3:
		var s := clampf(q.x, 0.0, total)
		var i := clampi(long.bsearch(s) - 1, 0, pas - 1)
		var t := (s - long[i]) / (long[i + 1] - long[i])
		var p := (pos[i][0] as Vector2).lerp(pos[i + 1][0], t)
		var n := (pos[i][1] as Vector2).lerp(pos[i + 1][1], t).normalized()
		var d := (pos[i][2] as Vector2).lerp(pos[i + 1][2], t).normalized()
		p += d * (q.x - s) - n * q.z
		return Vector3(p.x, q.y, p.y)
	f.courbure = courbure
	var h := Plan.H_PONT
	var ep := 2.7            # mince : à travers les arches, on voit les cascades et la falaise
	var travee := 9.15
	# La deuxième travée depuis le palais est centrée sur z = -7,75, comme sur le visuel.
	var repere := 0.0
	for i in pas:
		if (pos[i][0] as Vector2).y >= -7.6 and (pos[i + 1][0] as Vector2).y < -7.6:
			repere = long[i]
	var centres: Array[float] = []
	for k in range(-3, 3):
		var s := repere + k * travee
		if s > 3.6 and s < total - 3.6:
			centres.append(s)
	var trous := []
	for s in centres:
		trous.append(Fabrique.ouverture(s, 3.5, -0.6, 1.95, 3.4))
	f.mur("marbre", 0.0, total, -0.6, func(_x: float) -> float: return h, trous, 0.0, ep, 1.0)
	f.pan("marbre", Vector3(0, h, 0.2), Vector3(total, h, 0.2), Vector3(total, h, -ep), Vector3(0, h, -ep), Vector3.UP, 1.6)
	var ligne := func(y: float, z: float) -> PackedVector3Array:
		var c := PackedVector3Array()
		for i in 49:
			c.append(Vector3(total * i / 48.0, y, z))
		return c
	f.moulure("marbre", ligne.call(h - 0.14, 0.2), Fabrique.rect(0.5, 0.28), Vector3.UP)
	f.moulure("marbre", ligne.call(h - 0.45, 0.1), Fabrique.rect(0.24, 0.2), Vector3.UP)
	f.moulure("or", ligne.call(h - 0.31, 0.24), Fabrique.rond(0.05), Vector3.UP)
	f.guirlande(ligne.call(h - 0.36, 0.34), 0.5, 0.1)
	f.balustrade(ligne.call(h, 0.12))
	f.balustrade(ligne.call(h, -ep + 0.2), 1.0, 4.5, false)
	for o: Dictionary in trous:
		var x: float = o["x"]
		f.moulure("marbre", Fabrique.contour(o, 0.28, 0.06), Fabrique.rect(0.5, 0.2), Vector3(0, 0, 1))
		f.moulure("or", Fabrique.contour(o, 0.02, 0.1), Fabrique.rond(0.05), Vector3(0, 0, 1))
		f.guirlande(Fabrique.contour(o, 0.08, 0.2), 0.42, 0.12, 1.3)
		f.boite("marbre", Vector3(x, 5.52, 0.18), Vector3(0.62, 0.8, 0.4), 1.0)
		f.boite("or", Vector3(x, 5.5, 0.4), Vector3(0.3, 0.42, 0.1), 1.0)
		for c: float in [-1.0, 1.0]:      # rinceaux d'or dans les écoinçons
			_volute(Vector3(x + 3.3 * c, 5.05, 0.08), 0.34)
			_volute(Vector3(x + 2.55 * c, 5.42, 0.08), 0.2)
			var tige := PackedVector3Array()
			for i in 9:
				var u := i / 8.0
				tige.append(Vector3(x + (3.75 - 0.25 * sin(PI * u)) * c, 2.6 + 2.2 * u, 0.06))
			f.moulure("or", tige, Fabrique.rond(0.035, 4), Vector3(0, 0, 1))
		for k in 5:                        # fils de lumière pendus sous la voûte
			var dx := lerpf(-2.4, 2.4, k / 4.0)
			var y := Fabrique.arc(o, x + dx)
			f.guirlande(PackedVector3Array([Vector3(x + dx, y - 0.1, -1.4 - (k % 2)), Vector3(x + dx, y - 1.2 - 1.5 * fmod(k * 0.618, 1.0), -1.4 - (k % 2))]), 0.28, 0.09, 0.5)
		f.lampe(Vector3(x - 2.6, 0.5, -1.6), Color(1.0, 0.50, 0.18) * 3.4, 6.0)
		f.lampe(Vector3(x + 2.6, 0.5, -1.6), Color(1.0, 0.50, 0.18) * 3.4, 6.0)
	# Piles : pilastre, bannière, lumière au pied.
	for k in centres.size() + 1:
		var s := (centres[0] - travee * 0.5) + k * travee
		if s < 0.5 or s > total - 0.5:
			continue
		f.boite("marbre", Vector3(s, 2.8, 0.14), Vector3(1.3, 6.8, 0.36), 0.9)
		f.boite("marbre", Vector3(s, 0.1, 0.26), Vector3(1.75, 1.3, 0.7), 0.9)
		f.moulure("or", PackedVector3Array([Vector3(s - 0.85, 5.72, 0.46), Vector3(s + 0.85, 5.72, 0.46)]), Fabrique.rond(0.05), Vector3.UP)
		f.etoffe(Vector3(s - 0.66, 5.7, 0.46), Vector3(s + 0.66, 5.7, 0.46), 4.3, Vector3(0, 0, 1))
		f.ampoule(Vector3(s, 0.95, 0.75), 0.4)
		f.lampe(Vector3(s, 0.9, 1.3), Color(1.0, 0.50, 0.18) * 3.0, 5.5)
	# Tours sur le tablier : coupole d'or et observatoire.
	var coupole := centres[centres.size() - 1] + 1.6
	var lunette := repere + 2.2
	for s: float in [coupole, lunette]:      # encorbellement qui porte l'arrière des tours
		f.boite("marbre", Vector3(s, h - 0.45, -ep - 0.4), Vector3(3.9, 0.9, 0.9), 1.0)
	f.courbure = Callable()
	var a: Vector3 = courbure.call(Vector3(coupole, h, -1.6))
	var a2: Vector3 = courbure.call(Vector3(coupole, h, 0.0))
	_tour_coupole(a, atan2(a2.x - a.x, a2.z - a.z))
	var b: Vector3 = courbure.call(Vector3(lunette, h, -1.6))
	var b2: Vector3 = courbure.call(Vector3(lunette, h, 0.0))
	_observatoire(b, atan2(b2.x - b.x, b2.z - b.z), signf(points[0].x))
	var fin: Vector3 = courbure.call(Vector3(1.5, h, -1.6))
	_tour_coupole(fin, 0.0)
	f.courbure = courbure
	# Fleurs sur le parapet, près du palais, et silhouettes de verdure.
	var alea := RandomNumberGenerator.new()
	alea.seed = 5
	for k in 46:
		var s := lerpf(total - 8.0, total, alea.randf())
		ChantierNature.carte(f, Vector3(s, h + 1.0 + alea.randf() * 0.35, -0.3 - alea.randf() * 0.6), alea.randf_range(0.8, 1.3), Vector3(alea.randf_range(-0.4, 0.4), 0.4, 1), 2, alea.randf_range(-0.3, 0.3))
	f.courbure = Callable()


func _tour_coupole(p: Vector3, lacet: float) -> void:
	var base := f.pose
	f.pose = Transform3D(Basis(Vector3.UP, lacet).scaled_local(Vector3(0.95, 1.2, 0.95)), p)
	var r := 1.42
	var cote := r * 2.0 * tan(PI / 8.0)
	f.tour("marbre", Vector3.ZERO, PackedVector2Array([Vector2(1.95, 0), Vector2(1.95, 0.35), Vector2(1.7, 0.5)]), 8, false, PI / 8, TAU + PI / 8)
	var repere := f.pose
	for k in 8:
		f.pose = repere * Transform3D(Basis(Vector3.UP, PI * 0.25 * k), Vector3.ZERO)
		var o := Fabrique.ouverture(0, 0.34, 0.9, 2.5, 0.62, true)
		f.mur("marbre", -cote / 2, cote / 2, 0.0, func(_x: float) -> float: return 3.75, [o], r, 0.22, 0.8)
		f.vitrail("vitre", o, r - 0.2, 0.75)
		f.moulure("or", Fabrique.contour(o, 0.05, r + 0.03), Fabrique.rect(0.06, 0.08), Vector3(0, 0, 1))
		f.pose = repere * Transform3D(Basis(Vector3.UP, PI * 0.25 * k + PI / 8), Vector3.ZERO)
		f.boite("marbre", Vector3(0, 1.9, r * 1.09), Vector3(0.24, 3.8, 0.24), 1.0)
		f.boite("or", Vector3(0, 3.35, r * 1.09 + 0.1), Vector3(0.2, 0.3, 0.14), 1.0)
		f.ampoule(Vector3(0, 3.62, r * 1.09 + 0.45), 0.26)
		f.guirlande(PackedVector3Array([Vector3(0, 0.6, r * 1.09 + 0.16), Vector3(0, 3.4, r * 1.09 + 0.16)]), 0.5, 0.08, 0.7)
		f.lampe(Vector3(0, 0.5, r + 0.9), Color(1.0, 0.52, 0.2) * 1.5, 3.4)
	f.pose = repere
	f.tour("marbre", Vector3.ZERO, PackedVector2Array([Vector2(1.6, 3.7), Vector2(1.95, 3.86), Vector2(2.05, 4.02), Vector2(1.7, 4.1)]), 16)
	f.tour("or", Vector3.ZERO, PackedVector2Array([Vector2(2.06, 3.92), Vector2(2.14, 4.0), Vector2(2.02, 4.08)]), 16)
	var dome := PackedVector2Array()
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		dome.append(Vector2(cos(a) * 1.66, 4.1 + sin(a) * 1.35))
	f.tour("coupole", Vector3.ZERO, dome, 20, true)
	for k in 10:
		var a := TAU * k / 10.0
		var c := PackedVector3Array()
		for q in dome:
			c.append(Vector3(sin(a) * q.x, q.y, cos(a) * q.x) * 1.01)
		f.moulure("bronze", c, Fabrique.rond(0.045, 4), Vector3(cos(a), 0, -sin(a)))
	f.tour("or", Vector3(0, 5.4, 0), PackedVector2Array([Vector2(0.24, 0), Vector2(0.1, 0.16), Vector2(0.16, 0.34), Vector2(0.04, 0.52), Vector2(0.0, 1.25)]), 8)
	f.ampoule(Vector3(0, 6.7, 0), 0.35)
	f.pose = base


func _observatoire(p: Vector3, lacet: float, cote_place: float) -> void:
	var base := f.pose
	f.pose = Transform3D(Basis(Vector3.UP, lacet), p)
	var repere := f.pose
	f.boite("marbre", Vector3(0, 0.25, 0), Vector3(3.9, 0.5, 3.9), 1.2)
	for k in 4:
		f.pose = repere * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO)
		var o := Fabrique.ouverture(0, 0.52, 0.9, 2.3, 0.85, true)
		f.mur("marbre", -1.55, 1.55, 0.4, func(_x: float) -> float: return 4.0, [o], 1.55, 0.3, 0.8)
		f.vitrail("vitre", o, 1.3, 0.85)
		f.moulure("or", Fabrique.contour(o, 0.08, 1.6), Fabrique.rect(0.09, 0.1), Vector3(0, 0, 1))
		f.guirlande(Fabrique.contour(o, 0.2, 1.66), 0.4, 0.09)
		_volute(Vector3(-0.95, 3.4, 1.6), 0.24)
		_volute(Vector3(0.95, 3.4, 1.6), 0.24)
		f.lampe(Vector3(0, 0.6, 2.7), Color(1.0, 0.52, 0.2) * 2.0, 4.5)
		f.pose = repere * Transform3D(Basis(Vector3.UP, PI * 0.5 * k + PI * 0.25), Vector3.ZERO)
		f.boite("marbre", Vector3(0, 2.1, 2.16), Vector3(0.5, 3.9, 0.5), 1.0)
		f.tour("or", Vector3(0, 4.35, 2.1), PackedVector2Array([Vector2(0.24, 0), Vector2(0.1, 0.2), Vector2(0.15, 0.4), Vector2(0.0, 0.8)]), 6)
		f.ampoule(Vector3(0, 5.25, 2.1), 0.28)
	f.pose = repere
	f.boite("marbre", Vector3(0, 4.15, 0), Vector3(3.7, 0.3, 3.7), 1.2)
	f.moulure("or", PackedVector3Array([Vector3(-1.87, 4.1, 1.87), Vector3(1.87, 4.1, 1.87), Vector3(1.87, 4.1, -1.87), Vector3(-1.87, 4.1, -1.87)]), Fabrique.rond(0.05, 4), Vector3.UP, true)
	f.tour("marbre", Vector3(0, 4.3, 0), PackedVector2Array([Vector2(1.6, 0), Vector2(1.55, 0.35), Vector2(1.25, 0.75), Vector2(0.95, 1.1)]), 16, true)
	f.tour("coupole", Vector3(0, 5.35, 0), PackedVector2Array([Vector2(1.02, 0), Vector2(1.05, 0.12), Vector2(0.72, 0.3), Vector2(0.55, 0.62), Vector2(0.34, 0.95), Vector2(0.24, 1.2), Vector2(0.3, 1.3), Vector2(0.12, 1.45), Vector2(0.1, 2.0)]), 16, true)
	for k in 8:
		var a := TAU * k / 8.0
		f.moulure("or", PackedVector3Array([Vector3(sin(a) * 1.62, 4.35, cos(a) * 1.62), Vector3(sin(a) * 1.58, 4.66, cos(a) * 1.58), Vector3(sin(a) * 1.28, 5.06, cos(a) * 1.28), Vector3(sin(a) * 0.98, 5.4, cos(a) * 0.98)]), Fabrique.rond(0.05, 4), Vector3(cos(a), 0, -sin(a)))
	# La lunette pointe vers le haut, du côté du palais.
	f.pose = Transform3D(Basis.from_scale(Vector3.ONE * 1.3), p + Vector3(0, 7.8, 0))
	var dir := Vector3(-0.86 * cote_place, 0.46, -0.22).normalized()
	var q := Basis(Quaternion(Vector3.UP, dir))
	f.pose = f.pose * Transform3D(q, Vector3.ZERO)
	f.tour("or", Vector3.ZERO, PackedVector2Array([Vector2(0.0, -1.75), Vector2(0.14, -1.75), Vector2(0.14, -1.45), Vector2(0.2, -1.4), Vector2(0.2, -0.7), Vector2(0.27, -0.65), Vector2(0.27, 0.35), Vector2(0.35, 0.4), Vector2(0.35, 1.45), Vector2(0.44, 1.5), Vector2(0.44, 1.8), Vector2(0.3, 1.8), Vector2(0.0, 1.7)]), 14)
	for y: float in [-1.42, -0.68, 0.38, 1.3]:
		f.tour("bronze", Vector3(0, y, 0), PackedVector2Array([Vector2(0.3, -0.05), Vector2(0.42, 0), Vector2(0.3, 0.05)]), 14)
	f.ampoule(Vector3(0, 1.9, 0), 0.8)
	f.pose = Transform3D(Basis.from_scale(Vector3.ONE * 1.3), p + Vector3(0, 7.8, 0))
	for anneau in 3:
		var c := PackedVector3Array()
		var r: float = [1.05, 0.9, 0.98][anneau]
		var b := [Basis(Vector3.RIGHT, 0.15), Basis(Vector3.FORWARD, 1.2), Basis(Vector3.UP, 1.1)][anneau] as Basis
		for i in 28:
			c.append(b * Vector3(cos(TAU * i / 28.0) * r, sin(TAU * i / 28.0) * r, 0))
		f.moulure("or", c, Fabrique.rond(0.045, 4), b * Vector3(0, 0, 1), true)
	f.pose = base


# --- Mobilier ------------------------------------------------------------------------------------------------------------

func _lampadaire(l: Vector4) -> void:
	var h := l.z
	var e := h / 7.0
	var p := Vector3(l.x, 0, l.y)
	var base := f.pose
	f.pose = Transform3D(Basis(Vector3.UP, atan2(-l.x, -l.y + 6.0)), p)
	f.tour("bronze", Vector3.ZERO, PackedVector2Array([Vector2(0.62, 0), Vector2(0.62, 0.16), Vector2(0.5, 0.24), Vector2(0.46, 0.5), Vector2(0.36, 0.62), Vector2(0.3, 1.05), Vector2(0.36, 1.12), Vector2(0.2, 1.24)]) if h > 6 else PackedVector2Array([Vector2(0.42, 0), Vector2(0.42, 0.14), Vector2(0.32, 0.22), Vector2(0.26, 0.6), Vector2(0.3, 0.68), Vector2(0.15, 0.8)]), 8)
	var tete := h - 1.95 * e
	f.tour("bronze", Vector3.ZERO, PackedVector2Array([Vector2(0.15 * e, 0.7), Vector2(0.12 * e, tete * 0.55), Vector2(0.17 * e, tete * 0.56), Vector2(0.1 * e, tete * 0.58), Vector2(0.09 * e, tete - 0.75 * e), Vector2(0.2 * e, tete - 0.68 * e), Vector2(0.1 * e, tete - 0.55 * e), Vector2(0.17 * e, tete - 0.35 * e), Vector2(0.08 * e, tete - 0.2 * e), Vector2(0.3 * e, tete), Vector2(0.44 * e, tete + 0.06 * e), Vector2(0.4 * e, tete + 0.12 * e)]), 10)
	# Lanterne à six pans, plus large en haut.
	f.tour("vitre_lampe", Vector3(0, tete + 0.1 * e, 0), PackedVector2Array([Vector2(0.36 * e, 0), Vector2(0.58 * e, 1.05 * e)]), 6)
	for k in 6:
		var a := TAU * k / 6.0
		var d := Vector3(sin(a), 0, cos(a))
		f.moulure("bronze", PackedVector3Array([d * 0.375 * e + Vector3(0, tete + 0.08 * e, 0), d * 0.6 * e + Vector3(0, tete + 1.17 * e, 0)]), Fabrique.rond(0.032 * e, 4), Vector3(d.z, 0, -d.x))
	f.tour("bronze", Vector3(0, tete + 1.13 * e, 0), PackedVector2Array([Vector2(0.56 * e, 0), Vector2(0.72 * e, 0.02), Vector2(0.72 * e, 0.09 * e), Vector2(0.5 * e, 0.24 * e), Vector2(0.3 * e, 0.42 * e), Vector2(0.24 * e, 0.45 * e), Vector2(0.2 * e, 0.58 * e), Vector2(0.06 * e, 0.66 * e), Vector2(0.09 * e, 0.74 * e), Vector2(0.0, 0.88 * e)]), 6)
	f.ampoule(Vector3(0, tete + 0.55 * e, 0), 1.5 * e, Color(1.0, 0.55, 0.18) * 0.8)
	f.lampe(Vector3(0, tete + 0.6 * e, 0), Color(1.0, 0.56, 0.22) * 5.0 * e, 9.0 * e)
	if l.w != 0.0:
		var x := 0.2 * l.w
		f.moulure("bronze", PackedVector3Array([Vector3(0, 4.86, 0), Vector3(x * 6.2, 4.86, 0)]), Fabrique.rond(0.04), Vector3.UP)
		f.etoffe(Vector3(minf(x, x * 5.6), 4.82, 0.02), Vector3(maxf(x, x * 5.6), 4.82, 0.02), 3.3, Vector3(0, 0, 1))
	f.pose = base


func _banc(b: Vector3) -> void:
	var base := f.pose
	f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(b.z)), Vector3(b.x, 0, b.y))
	for k in 4:
		f.boite("bois", Vector3(0, 0.46, -0.2 + k * 0.135), Vector3(2.0, 0.045, 0.11), 1.0, true)
	for k in 4:
		f.boite("bois", Vector3(0, 0.6 + k * 0.125, -0.3 - k * 0.035), Vector3(2.0, 0.1, 0.04), 1.0, true)
	for x: float in [-0.94, 0.0, 0.94]:
		var cadre := PackedVector3Array([Vector3(x, 0, 0.3), Vector3(x, 0.24, 0.2), Vector3(x, 0.43, 0.26), Vector3(x, 0.43, -0.24), Vector3(x, 0.7, -0.32), Vector3(x, 1.08, -0.46)])
		f.moulure("bronze", cadre, Fabrique.rect(0.05, 0.05), Vector3.RIGHT)
		f.moulure("bronze", PackedVector3Array([Vector3(x, 0, -0.42), Vector3(x, 0.26, -0.26), Vector3(x, 0.43, -0.2)]), Fabrique.rect(0.05, 0.05), Vector3.RIGHT)
		if x != 0.0:
			f.moulure("bronze", PackedVector3Array([Vector3(x, 0.43, 0.26), Vector3(x, 0.62, 0.3), Vector3(x, 0.68, 0.2), Vector3(x, 0.66, -0.3)]), Fabrique.rect(0.06, 0.04), Vector3.RIGHT)
	f.pose = base


# --- Bords ------------------------------------------------------------------------------------------------------------------

static func bord(marge := 0.0, pas := 120, z0 := -1.0, z1 := 1.0) -> PackedVector3Array:
	var c := PackedVector3Array()
	for i in pas + 1:
		var a := TAU * i / pas
		var rz := Plan.BORD_Z_PALAIS if cos(a) < 0.0 else Plan.BORD_Z_JARDIN
		var p := Vector3(sin(a) * (Plan.BORD_X + marge), 0, cos(a) * (rz + marge))
		if cos(a) >= z0 and cos(a) <= z1:
			c.append(p)
	return c


## Margelle claire au bord du canal, avec un fil de lumière.
func _bordure() -> void:
	var c := bord()
	f.moulure("marbre", c, Fabrique.rect(0.7, 0.7, 0, -0.2), Vector3.UP)
	f.guirlande(bord(0.3), 0.55, 0.1, 0.6)
	# Murs qui descendent dans l'eau.
	f.moulure("marbre", bord(0.3), Fabrique.rect(0.1, 1.2, 0, -0.5), Vector3.UP)


## Côté jardin, un garde-corps ferme la place : derrière, les collines.
func _belvedere() -> void:
	var c := PackedVector3Array()
	for i in 41:
		var a := lerpf(-1.25, 1.25, i / 40.0)
		c.append(Vector3(sin(a) * (Plan.BORD_X + 0.2), 0.1, cos(a) * (Plan.BORD_Z_JARDIN + 0.2)))
	f.balustrade(c, 1.05, 3.0)
