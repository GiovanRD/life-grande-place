class_name PeintreChateau
extends PeintreTheatre
## Dessine les images du Château LIFE : la grande verrière du trône, les vitraux des fenêtres, le semis de papillons d'or
## des voûtes, le blason, les livres, les tapis, la tapisserie, les pièces d'or et la palette des petits objets.
## Les tableaux du grand hall sont des vues du jeu, peintes par outils/atelier_tableau.gdshader.

const TOILES := {
	"verriere": [1024, 1152, 2, false], "enseigne_chateau": [1024, 176, 2, false], "vitrail_royal": [512, 1152, 2, false], "semis": [512, 512, 4, false], "blason": [512, 640, 4, true],
	"livres": [1024, 768, 2, false], "tapis_persan": [768, 1152, 2, false], "tapisserie": [768, 1024, 2, false], "pieces_or": [512, 512, 4, false], "palette": [256, 256, 1, false],
}
## La palette : une image pour toutes les petites choses de couleur (fruits, livres ouverts, joyaux). Rangée par huit.
const PALETTE: Array[Color] = [
	Color("f4e6d2"), Color("c4281e"), Color("6f9a34"), Color("e8842a"), Color("5a2478"), Color("c88a4a"), Color("8a4420"), Color("f2b6c4"),
	Color("2f5a2c"), Color("f0c848"), Color("ffe9bc"), Color("241a20"), Color("2f5fae"), Color("1f9a68"), Color("d0183c"), Color("9a48d8"),
	Color("7a1426"), Color("3a2a5c"), Color("d8c4a0"), Color("5c3420"), Color("a83a5c"), Color("7fb8d8"), Color("fff6e4"), Color("46301e"),
]


func _draw() -> void:
	alea.seed = hash(sujet)
	match sujet:
		"verriere": _verriere()
		"enseigne_chateau": _enseigne_du_chateau()
		"vitrail_royal": _vitrail_royal()
		"semis": _semis()
		"blason": _blason()
		"livres": _livres()
		"tapis_persan": _tapis_persan()
		"tapisserie": _tapisserie()
		"pieces_or": _pieces_or()
		"palette":
			for i in 64:
				draw_rect(Rect2((i % 8) * 32, (i / 8) * 32, 32, 32), PALETTE[i % PALETTE.size()])


# --- Vitraux ------------------------------------------------------------------------------------------------------------------------

## Un morceau de verre entre ses plombs : clair au cœur, sombre au bord.
func _verre(p: PackedVector2Array, ton: Color, plomb := 7.0) -> void:
	var c := Vector2.ZERO
	for q in p:
		c += q / p.size()
	eventail(p, c, [[0.0, ton.lightened(0.20)], [0.6, ton], [1.0, ton.darkened(0.32)]])
	var f := p.duplicate()
	f.append(p[0])
	draw_polyline(f, Color("24100e"), plomb, true)
	draw_polyline(f, Color(OR, 0.75), plomb * 0.34, true)


## Le papillon de verre : quatre ailes découpées en cellules, violettes au bord, ambre au cœur.
func _papillon_de_verre(c: Vector2, r: float, fort := 1.0) -> void:
	for cote: float in [-1.0, 1.0]:
		for basse: bool in [true, false]:
			var pts := PackedVector2Array()
			for p: Vector2 in (AILE_BASSE if basse else AILE_HAUTE):
				pts.append(c + Vector2(p.x * cote, p.y) * r)
			var bord := lisse(pts, true, 8)
			var coeur := c + Vector2(0.05 * cote, 0.09 if basse else 0.0) * r
			var n := bord.size()
			var pas := 8
			for k in n / pas:
				var i0 := k * pas
				var coupes: Array[float] = [0.0, alea.randf_range(0.34, 0.46), alea.randf_range(0.66, 0.78), 1.0]
				for a in 3:
					var p := PackedVector2Array()
					for i in pas + 1:
						p.append(coeur.lerp(bord[(i0 + i) % n], coupes[a + 1]))
					if a == 0:
						p.append(coeur)
					else:
						for i in pas + 1:
							p.append(coeur.lerp(bord[(i0 + pas - i) % n], coupes[a]))
					var u := alea.randf()
					var ton: Color = [Color("ffd67a").lerp(Color("ffab3c"), u), Color("f07a24").lerp(Color("d8407a"), u), Color("7a28b8").lerp(Color("b02a90"), u)][a]
					_verre(p, ton.darkened(0.12 * (1.0 - fort)), r * 0.011)
			var ferme := bord.duplicate()
			ferme.append(bord[0])
			trait_or(ferme, r * 0.020)
	for cote: float in [-1.0, 1.0]:
		trait_or(lisse(PackedVector2Array([c + Vector2(0.01 * cote, -0.12) * r, c + Vector2(0.08 * cote, -0.34) * r, c + Vector2(0.24 * cote, -0.47) * r, c + Vector2(0.30 * cote, -0.42) * r]), false, 10), r * 0.012)
	eventail(ovale(c + Vector2(0, 0.10) * r, r * 0.040, r * 0.30), c + Vector2(0, 0.02) * r, [[0.0, Color("fff2c0")], [0.6, Color("f0a83c")], [1.0, Color("6a3010")]])


func _couronne(c: Vector2, l: float, plein := true) -> void:
	var h := l * 0.62
	var p := PackedVector2Array([c + Vector2(-0.5 * l, 0.5 * h)])
	for k in 5:
		var x := (k / 4.0 - 0.5) * l * 1.12
		var haut := [0.30, 0.42, 0.62, 0.42, 0.30][k] as float
		p.append(c + Vector2(x, -haut * h))
		if k < 4:
			p.append(c + Vector2(((k + 0.5) / 4.0 - 0.5) * l * 1.02, 0.16 * h))
	p.append(c + Vector2(0.5 * l, 0.5 * h))
	if plein:
		eventail(p, c + Vector2(0, 0.28 * h), [[0.0, Color("fff0b8")], [0.6, Color("f6b84c")], [1.0, Color("b8701e")]])
	p.append(p[0])
	trait_or(p, l * 0.022)
	for k in 5:
		var x := (k / 4.0 - 0.5) * l * 1.12
		var haut := [0.30, 0.42, 0.62, 0.42, 0.30][k] as float
		draw_circle(c + Vector2(x, -haut * h), l * 0.045, OR_CLAIR, true, -1.0, true)
		draw_circle(c + Vector2((k / 4.0 - 0.5) * l * 0.78, 0.36 * h), l * 0.036, [Color("d0183c"), Color("9a48d8"), Color("ff9a2a"), Color("9a48d8"), Color("d0183c")][k], true, -1.0, true)


func _verriere() -> void:
	var t := Vector2(2048, 2304)
	var c := Vector2(1024, 1130)
	# Les rayons : des secteurs coupés par des cercles, prune en haut, ambre vers le bas.
	var secteurs := 40
	var rayons: Array[float] = [0, 260, 480, 700, 930, 1180, 1460, 1760]
	for s in secteurs:
		for a in rayons.size() - 1:
			var p := PackedVector2Array()
			var de := TAU * (s + 0.5 * (a % 2)) / secteurs
			var pas := TAU / secteurs
			for i in 5:
				p.append(c + Vector2.from_angle(de + pas * i / 4.0) * rayons[a + 1])
			for i in 5:
				p.append(c + Vector2.from_angle(de + pas * (4 - i) / 4.0) * maxf(rayons[a], 4.0))
			var m := (p[2] + p[7]) * 0.5
			var bas := clampf(m.y / t.y, 0.0, 1.0)
			var ton := _degrade([Color("2c1258"), Color("5a1a86"), Color("94266e"), Color("d0582c"), Color("f2a03a")], clampf(bas + alea.randf_range(-0.10, 0.10), 0.0, 1.0))
			if (s + a) % 4 == 0:
				ton = ton.lerp(Color("ffcf7a"), 0.35)
			ton = ton.lerp(Color("ffe2a0"), 0.55 * exp(-pow(m.distance_to(c) / 520.0, 2.0)))
			_verre(p, ton, 9.0)
	# Des tiges qui montent de chaque côté, avec leurs feuilles de verre.
	for cote: float in [-1.0, 1.0]:
		for k in 5:
			var y := 2130.0 - 330.0 * k
			var x := 1024.0 + cote * (700.0 + 90.0 * sin(k * 1.4))
			petale(Vector2(x, y), Vector2(x - cote * 120, y - 140), Vector2(x - cote * 60, y - 320), 62, [Color("ffe2a0"), Color("ff9a3a"), Color("d8407a"), Color("7a2090")], 9)
			petale(Vector2(x, y), Vector2(x + cote * 110, y - 110), Vector2(x + cote * 130, y - 290), 52, [Color("ffe2a0"), Color("c86ae6"), Color("6a2ab8")], 9)
		var tige := PackedVector2Array()
		for k in 40:
			var y := 2304.0 - 1900.0 * k / 39.0
			tige.append(Vector2(1024.0 + cote * (700.0 + 90.0 * sin((2130.0 - y) / 330.0 * 1.4)), y))
		trait_or(tige, 13)
	_papillon_de_verre(c + Vector2(0, 40), 860.0)
	_couronne(Vector2(1024, 420), 420.0)
	for k in 26:                                          # des étincelles d'or
		draw_circle(Vector2(alea.randf() * t.x, alea.randf() * t.y), alea.randf_range(5, 13), Color(1.0, 0.93, 0.68, 0.9), true, -1.0, true)
	# La bordure : de petits verres carrés.
	for k in 24:
		for cote in 2:
			var y := k * 96.0
			var x := 0.0 if cote == 0 else 1980.0
			_verre(PackedVector2Array([Vector2(x, y), Vector2(x + 68, y), Vector2(x + 68, y + 96), Vector2(x, y + 96)]), [Color("e8842a"), Color("7a28b8"), Color("c42a5c")][k % 3], 8.0)


## Une fenêtre haute : des losanges de prune et d'ambre, un papillon dans sa mandorle, une tige fleurie.
func _vitrail_royal() -> void:
	var t := Vector2(1024, 2304)
	var l := 128.0
	var h := 168.0
	for j in range(-1, 29):
		for i in range(-1, 9):
			var c := Vector2(i * l + (l * 0.5 if j % 2 else 0.0), j * h * 0.5)
			var bas := clampf(c.y / t.y, 0.0, 1.0)
			var ton := _degrade([Color("3a1668"), Color("6a2094"), Color("a83064"), Color("e07a30"), Color("ffc060")], clampf(bas + alea.randf_range(-0.12, 0.12), 0.0, 1.0))
			_verre(PackedVector2Array([c + Vector2(0, -h * 0.5), c + Vector2(l * 0.5, 0), c + Vector2(0, h * 0.5), c + Vector2(-l * 0.5, 0)]), ton, 7.0)
	var c := Vector2(512, 940)
	for g: Array in [[1.0, Color("3c1470")], [0.93, Color("8a2f9c")], [0.80, Color("e08a3c")], [0.55, Color("ffd88c")]]:
		eventail(ovale(c, 430.0 * float(g[0]), 560.0 * float(g[0]), 0.0, 48), c, [[0.0, (g[1] as Color).lightened(0.12)], [1.0, (g[1] as Color).darkened(0.10)]])
	for k in 32:
		var a := TAU * k / 32.0
		draw_line(c + Vector2(cos(a) * 120, sin(a) * 160), c + Vector2(cos(a) * 430, sin(a) * 560), Color("4a2014"), 6.0, true)
	for q: float in [1.0, 0.80]:
		var o := ovale(c, 430.0 * q, 560.0 * q, 0.0, 64)
		o.append(o[0])
		trait_or(o, 13)
	_papillon_de_verre(c + Vector2(0, 20), 385.0)
	for cote: float in [-1.0, 1.0]:                       # la tige et ses feuilles
		for k in 3:
			var y := 2220.0 - 220.0 * k
			petale(Vector2(512, y), Vector2(512 + cote * 170, y - 40), Vector2(512 + cote * 330, y - 200), 62, [Color("fff0c0"), Color("ffb04a"), Color("e8447a"), Color("8a2aa0")], 9)
		petale(Vector2(512, 250), Vector2(512 + cote * 150, 200), Vector2(512 + cote * 260, 60), 52, [Color("ffe2a0"), Color("c86ae6"), Color("5a24a0")], 9)
	trait_or(PackedVector2Array([Vector2(512, 1500), Vector2(512, 2304)]), 13)
	draw_rect(Rect2(Vector2(14, 14), t - Vector2(28, 28)), OR_SOMBRE, false, 34.0)
	draw_rect(Rect2(Vector2(14, 14), t - Vector2(28, 28)), OR, false, 14.0)


# --- Voûtes, blason --------------------------------------------------------------------------------------------------------------------

func _petit_papillon(c: Vector2, r: float, couleur: Color) -> void:
	for cote: float in [-1.0, 1.0]:
		for basse: bool in [true, false]:
			var pts := PackedVector2Array()
			for p: Vector2 in (AILE_BASSE if basse else AILE_HAUTE):
				pts.append(c + Vector2(p.x * cote, p.y) * r)
			draw_colored_polygon(lisse(pts, true, 6), couleur)
	draw_colored_polygon(ovale(c + Vector2(0, 0.10) * r, r * 0.05, r * 0.34), couleur.lightened(0.3))


func _etoile(c: Vector2, r: float, couleur: Color) -> void:
	var p := PackedVector2Array()
	for k in 16:
		p.append(c + Vector2.from_angle(TAU * k / 16.0) * r * (1.0 if k % 4 == 0 else (0.55 if k % 4 == 2 else 0.20)))
	draw_colored_polygon(p, couleur)


## Le semis des voûtes : papillons d'or et étoiles sur un bleu de nuit violet. L'image se répète.
func _semis() -> void:
	draw_rect(Rect2(0, 0, 2048, 2048), Color("251058"))
	for k in 260:
		var c := Vector2(alea.randf(), alea.randf()) * 2048.0
		var r := alea.randf_range(60, 260)
		for dx: float in [-2048.0, 0.0, 2048.0]:
			for dy: float in [-2048.0, 0.0, 2048.0]:
				draw_circle(c + Vector2(dx, dy), r, Color(Color("43208c") if k % 3 else Color("1a0c48"), 0.045), true, -1.0, true)
	for j in 5:
		for i in 5:
			var c := Vector2(i, j) * 512.0
			_petit_papillon(c, 150.0, Color("f0b450"))
			_petit_papillon(c + Vector2(256, 256), 150.0, Color("e0a040"))
			_etoile(c + Vector2(256, 0), 64.0, Color("ffe6a0"))
			_etoile(c + Vector2(0, 256), 64.0, Color("ffe6a0"))
	for k in 120:
		draw_circle(Vector2(alea.randf_range(20, 2028), alea.randf_range(20, 2028)), alea.randf_range(3, 8), Color(1.0, 0.92, 0.70, 0.8), true, -1.0, true)


func _ecu(c: Vector2, l: float, h: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-1, -0.86), Vector2(-0.5, -0.92), Vector2(0, -1.0), Vector2(0.5, -0.92), Vector2(1, -0.86), Vector2(0.98, -0.2), Vector2(0.86, 0.32), Vector2(0.5, 0.74), Vector2(0, 1.0), Vector2(-0.5, 0.74), Vector2(-0.86, 0.32), Vector2(-0.98, -0.2)]:
		p.append(c + q * Vector2(l, h))
	return lisse(p, true, 6)


func _blason() -> void:
	var c := Vector2(1024, 1500)
	var e := _ecu(c, 760, 960)
	eventail(e, c + Vector2(0, -120), [[0.0, Color("7a2a9c")], [0.55, Color("54187c")], [1.0, Color("2c0a48")]])
	var bord := e.duplicate()
	bord.append(e[0])
	trait_or(bord, 62)
	var d := _ecu(c, 660, 850)
	d.append(d[0])
	trait_or(d, 14)
	for cote: float in [-1.0, 1.0]:                       # des palmes, en pointe
		for k in 3:
			petale(c + Vector2(0, 780), c + Vector2(cote * (150 + 90 * k), 640 - 60 * k), c + Vector2(cote * (240 + 130 * k), 470 - 130 * k), 40, [Color("fff0b8"), OR, Color("b8701e")], 9)
	papillon(c + Vector2(0, -60), 610, true)
	_couronne(Vector2(1024, 330), 860)


# --- Livres, tapis, tapisserie --------------------------------------------------------------------------------------------------------

## Trois rangées de reliures. Chacune fait un mètre de large et se répète.
func _livres() -> void:
	var cuirs: Array[Color] = [Color("6a1f22"), Color("4a1a5c"), Color("2a3a22"), Color("5a3418"), Color("1f2a4c"), Color("7a4a20"), Color("3a1420"), Color("8a2f3c"), Color("b08a50")]
	for r in 3:
		var y0 := r * 512.0
		draw_rect(Rect2(0, y0, 2048, 512), Color("120a0c"))
		var x := 0.0
		while x < 2048.0:
			var l := alea.randf_range(34, 88)
			if x + l > 2010.0:
				l = 2048.0 - x
			var h := alea.randf_range(350, 478)
			var ton := cuirs[alea.randi() % cuirs.size()].lerp(Color("2a1418"), alea.randf() * 0.35)
			var y := y0 + 508.0 - h
			for k in 6:                                      # le dos est rond
				var a := absf(k / 5.0 - 0.45)
				draw_rect(Rect2(x + l * k / 6.0 + 1.0, y, l / 6.0 + 1.0, h), ton.lightened(0.16 * (1.0 - a * 2.0)) if a < 0.5 else ton.darkened(0.35))
			var or_ := Color("e0a848").darkened(alea.randf() * 0.25)
			for q: float in ([0.10, 0.16, 0.84, 0.90] if alea.randf() < 0.6 else [0.08, 0.30, 0.52, 0.74, 0.92]):
				draw_rect(Rect2(x + 3, y + h * q, l - 6, 6), or_)
			if l > 50.0:
				draw_rect(Rect2(x + 9, y + h * 0.24, l - 18, h * 0.16), or_.darkened(0.55))
				for k in 3:
					draw_rect(Rect2(x + 15, y + h * (0.27 + 0.035 * k), l - 30, 5), or_)
				_petit_papillon(Vector2(x + l * 0.5, y + h * 0.62), l * 0.30, or_)
			draw_rect(Rect2(x, y, 3, h), Color("08040a"))
			x += l
		draw_rect(Rect2(0, y0, 2048, 26), Color(0, 0, 0, 0.55))


func _bordure(r: Rect2, large: float, fond: Color, motif: Color, pas: float) -> void:
	draw_rect(r, fond)
	for k in 4:
		var a := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][k] as Vector2
		var b := [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position][k] as Vector2
		var d := (b - a).normalized()
		var n := maxi(roundi((a.distance_to(b) - large) / pas), 1)
		var o := d.orthogonal() * -1.0
		if o.dot(r.get_center() - a) < 0.0:
			o = -o
		for i in n:
			var p := a + d * (large * 0.5 + (a.distance_to(b) - large) * i / n) + o * large * 0.5
			draw_colored_polygon(PackedVector2Array([p - d * pas * 0.36, p - o * large * 0.30, p + d * pas * 0.36, p + o * large * 0.30]), motif)
			draw_circle(p, large * 0.13, fond, true, -1.0, true)


## Un grand tapis : trois bordures, un champ prune semé de fleurs, un médaillon au papillon.
func _tapis_persan() -> void:
	var t := Vector2(1536, 2304)
	draw_rect(Rect2(Vector2.ZERO, t), Color("2a0c1c"))
	_bordure(Rect2(24, 24, t.x - 48, t.y - 48), 70, Color("8a5a24"), Color("f0d09a"), 74)
	_bordure(Rect2(96, 96, t.x - 192, t.y - 192), 170, Color("5c1026"), Color("e0a050"), 150)
	_bordure(Rect2(268, 268, t.x - 536, t.y - 536), 60, Color("8a5a24"), Color("3a1450"), 62)
	var champ := Rect2(330, 330, t.x - 660, t.y - 660)
	draw_rect(champ, Color("3c1450"))
	for k in 340:                                            # rinceaux et fleurs
		var p := champ.position + Vector2(alea.randf_range(0.03, 0.97), alea.randf_range(0.02, 0.98)) * champ.size
		var q := (p - t * 0.5).abs()
		if q.x / 370.0 + q.y / 560.0 < 1.05:
			continue
		var a := alea.randf() * TAU
		if k % 3 == 0:
			for i in 6:
				draw_circle(p + Vector2.from_angle(a + TAU * i / 6.0) * 17.0, 12.0, [Color("d8607a"), Color("e8b868"), Color("a070d0")][k % 9 / 3], true, -1.0, true)
			draw_circle(p, 9.0, Color("fff0c8"), true, -1.0, true)
		else:
			draw_polyline(lisse(PackedVector2Array([p, p + Vector2.from_angle(a) * 34, p + Vector2.from_angle(a + 0.9) * 62])), Color("9a7a48"), 5.0, true)
	for g: Array in [[1.0, Color("8a5a24")], [0.94, Color("6a1230")], [0.74, Color("d8a458")], [0.70, Color("4a1868")]]:
		var m := PackedVector2Array()
		for i in 96:
			var a := TAU * i / 96.0
			m.append(t * 0.5 + Vector2(cos(a) * 390.0, sin(a) * 590.0) * float(g[0]) * (1.0 + 0.045 * cos(a * 16.0)))
		draw_colored_polygon(m, g[1])
	papillon(t * 0.5 + Vector2(0, 20), 250, true)
	for cote: float in [-1.0, 1.0]:
		_petit_papillon(t * 0.5 + Vector2(0, cote * 740), 90.0, Color("e0a848"))
	for y in range(0, int(t.y), 6):                       # le grain de la laine
		draw_line(Vector2(0, y), Vector2(t.x, y), Color(0, 0, 0, alea.randf_range(0.03, 0.13)), 3.0)


## La tapisserie de la salle de banquet : l'arbre de vie des LIFE, ses fruits d'or et ses papillons.
func _tapisserie() -> void:
	var t := Vector2(1536, 2048)
	for y in 32:
		var a := Color("2a1a58").lerp(Color("7a3a5c"), y / 32.0)
		draw_rect(Rect2(0, y * 64, t.x, 65), a)
	for k in 60:
		_etoile(Vector2(alea.randf_range(120, t.x - 120), alea.randf_range(120, 1000)), alea.randf_range(8, 22), Color(1.0, 0.86, 0.55, 0.85))
	for k in 5:                                              # les collines
		var p := PackedVector2Array([Vector2(0, t.y)])
		for i in 25:
			p.append(Vector2(t.x * i / 24.0, 1500 + 90 * k + 60.0 * sin(i * 0.42 + k * 1.9)))
		p.append(t)
		draw_colored_polygon(p, [Color("4a2f5c"), Color("5a3a48"), Color("4c4a34"), Color("3c4a2a"), Color("2c3a22")][k])
	var pied := Vector2(768, 1820)
	for cote: float in [-1.0, 1.0]:                       # tronc et branches
		for k in 7:
			var a := pied + Vector2(cote * 14.0 * k, -200.0 - 130.0 * k)
			var b := a + Vector2(cote * (330.0 - 22.0 * k), -250.0 + 6.0 * k)
			var m := a + Vector2(cote * 90.0, -250.0)
			var bras := lisse(PackedVector2Array([pied + Vector2(cote * (60 - 7 * k), 30), a, m, b]), false, 14)
			for i in bras.size() - 1:
				var u := float(i) / bras.size()
				draw_line(bras[i], bras[i + 1], Color("8a5a30").lerp(Color("c89a50"), u), lerpf(46.0, 9.0, u), true)
			for i in 9:
				var c := bras[int(lerpf(18, bras.size() - 1, i / 8.0))] + Vector2(alea.randf_range(-70, 70), alea.randf_range(-70, 60))
				_feuille(c, alea.randf_range(100, 160), alea.randf() * TAU, Color("7a8a3c").lerp(Color("c8a048"), alea.randf()), Color("2c4424"))
	for k in 24:
		var c := Vector2(768 + alea.randf_range(-480, 480), alea.randf_range(420, 1300))
		draw_circle(c, 30, Color("b8641c"), true, -1.0, true)
		draw_circle(c - Vector2(7, 8), 20, Color("ffc85a"), true, -1.0, true)
	for q: Array in [[Vector2(768, 330), 200.0], [Vector2(330, 620), 120.0], [Vector2(1210, 690), 130.0], [Vector2(400, 1420), 100.0], [Vector2(1150, 1450), 105.0]]:
		papillon(q[0], q[1], true)
	for k in 70:
		_fleur(Vector2(alea.randf_range(100, t.x - 100), alea.randf_range(1720, 1960)), alea.randf_range(22, 40), alea.randf() * TAU, [Color("f0b0d0"), Color("ffd890"), Color("c890f0")][k % 3], Color("8a3a7a"), Color("ffe08a"), 6)
	for k in 2:                                              # le cadre brodé
		draw_rect(Rect2(Vector2(38, 38), t - Vector2(76, 76)), [Color("4a1030"), Color("e0a848")][k], false, [76.0, 12.0][k])
	for i in 24:
		for cote in 2:
			_petit_papillon(Vector2(38 if cote == 0 else t.x - 38, 60 + i * 84.0), 26, Color("e0a848"))
	for i in 17:
		for cote in 2:
			_petit_papillon(Vector2(80 + i * 86.0, 38 if cote == 0 else t.y - 38), 26, Color("e0a848"))
	for y in range(0, int(t.y), 7):
		draw_line(Vector2(0, y), Vector2(t.x, y), Color(0, 0, 0, alea.randf_range(0.02, 0.12)), 3.0)


# --- Trésor --------------------------------------------------------------------------------------------------------------------------------

## Un lit de pièces d'or frappées du papillon, et quelques pierres. L'image se répète.
func _pieces_or() -> void:
	draw_rect(Rect2(0, 0, 2048, 2048), Color("6a3408"))
	for k in 900:
		var o := Vector2(alea.randf(), alea.randf()) * 2048.0
		var a := alea.randf() * PI
		var plat := alea.randf_range(0.55, 1.0)
		var ton := Color("ffd05c").lerp(Color("c8781c"), alea.randf() * 0.8)
		var joyau := k % 38 == 0
		for dx: float in [-2048.0, 0.0, 2048.0]:
			for dy: float in [-2048.0, 0.0, 2048.0]:
				var c := o + Vector2(dx, dy)
				if c.x < -130 or c.y < -130 or c.x > 2178 or c.y > 2178:
					continue
				if joyau:
					var pierre := [Color("e0204a"), Color("a050f0"), Color("28b87a"), Color("3a78e0")][k / 38 % 4] as Color
					eventail(ovale(c, 58, 46, a, 8), c - Vector2(10, 12), [[0.0, pierre.lightened(0.7)], [0.4, pierre], [1.0, pierre.darkened(0.5)]])
					continue
				draw_colored_polygon(ovale(c + Vector2(7, 12), 104, 104 * plat, a, 28), Color(0.16, 0.06, 0.02, 0.6))
				eventail(ovale(c, 102, 102 * plat, a, 28), c - Vector2(24, 28), [[0.0, ton.lightened(0.45)], [0.6, ton], [1.0, ton.darkened(0.35)]])
				var anneau := ovale(c, 82, 82 * plat, a, 28)
				anneau.append(anneau[0])
				draw_polyline(anneau, ton.darkened(0.42), 6.0, true)
				draw_set_transform(c, a, Vector2(1.0, plat))
				_petit_papillon(Vector2(0, 4), 58.0, ton.darkened(0.30))
				draw_set_transform(Vector2.ZERO)


# --- L'enseigne, au-dessus de la porte ------------------------------------------------------------------------------------------------

func _enseigne_du_chateau() -> void:
	var t := Vector2(2048, 352)
	for k in 30:
		var u := k / 29.0
		draw_rect(Rect2(0, t.y * u * 0.5, t.x, t.y * (1.0 - u)), Color("2a0a34").lerp(Color("4e1660"), u))
	draw_rect(Rect2(18, 18, t.x - 36, t.y - 36), Color("d99a3c"), false, 7.0)
	draw_rect(Rect2(38, 38, t.x - 76, t.y - 76), Color("8a5424"), false, 3.0)
	ecrire_neon("CHÂTEAU  LIFE", t * 0.5, 172, "georgiab.ttf")
	for c: float in [-1.0, 1.0]:
		papillon_trait(Vector2(t.x * 0.5 + c * 860.0, t.y * 0.5), 70.0, Color("ffcf78"), 7.0)
