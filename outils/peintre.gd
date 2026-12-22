class_name Peintre
extends Node2D
## Dessine les images du jeu (vitraux, papillons, bannières, fleurs). Utilisé seulement par outils/textures.gd :
## le jeu, lui, lit les PNG du dossier textures/.

const OR := Color("f3b64a")
const OR_CLAIR := Color("ffe7a3")
const OR_SOMBRE := Color("8a4a17")

var sujet := ""
var alea := RandomNumberGenerator.new()


func _draw() -> void:
	alea.seed = hash(sujet)
	match sujet:
		"aile": _aile()
		"vitrail": _vitrail()
		"papillon": papillon(Vector2(1024, 1000), 960.0, true)
		"banniere": _banniere()
		"rosace": _rosace()
		"feuillage": _feuillage()
		"fleche": _fleche()
		"icones": Icones.dessiner(self)
		"piece": Icones.piece(self)


# --- Outils -------------------------------------------------------------------------------------------------------

## Courbe lisse passant par les points donnés.
static func lisse(points: PackedVector2Array, ferme := false, pas := 10) -> PackedVector2Array:
	var s := PackedVector2Array()
	var n := points.size()
	for i in (n if ferme else n - 1):
		var a := points[(i - 1 + n) % n] if ferme or i > 0 else points[0]
		var b := points[i]
		var c := points[(i + 1) % n]
		var d := points[(i + 2) % n] if ferme or i + 2 < n else points[n - 1]
		for k in pas:
			s.append(b.cubic_interpolate(c, a, d, float(k) / pas))
	if not ferme:
		s.append(points[n - 1])
	return s


## Remplit un contour en éventail depuis `coeur` : `anneaux` = [[part du rayon, couleur], …] du centre au bord.
func eventail(contour: PackedVector2Array, coeur: Vector2, anneaux: Array) -> void:
	var n := contour.size()
	for a in anneaux.size() - 1:
		var r0: float = anneaux[a][0]
		var r1: float = anneaux[a + 1][0]
		var c0: Color = anneaux[a][1]
		var c1: Color = anneaux[a + 1][1]
		for i in n:
			var p := contour[i]
			var q := contour[(i + 1) % n]
			draw_primitive([coeur.lerp(p, r0), coeur.lerp(p, r1), coeur.lerp(q, r1), coeur.lerp(q, r0)], [c0, c1, c1, c0], PackedVector2Array())


## Pétale de vitrail : une bande le long de racine -> milieu -> bout, renflée, dorée au bord.
func petale(racine: Vector2, milieu: Vector2, bout: Vector2, largeur: float, couleurs: Array, plomb := 5.0) -> void:
	var n := 40
	var axe := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		axe.append(racine.lerp(milieu, t).lerp(milieu.lerp(bout, t), t))
	var haut := PackedVector2Array()
	var bas := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		var dir := (axe[mini(i + 1, n)] - axe[maxi(i - 1, 0)]).normalized()
		var l := largeur * pow(sin(PI * pow(t, 1.55) * 0.985 + 0.01), 0.62) * (0.35 + 0.65 * t)
		haut.append(axe[i] + dir.orthogonal() * l)
		bas.append(axe[i] - dir.orthogonal() * l)
	for i in n:
		var c0 := _degrade(couleurs, float(i) / n)
		var c1 := _degrade(couleurs, float(i + 1) / n)
		for bord: PackedVector2Array in [haut, bas]:
			draw_primitive([axe[i], bord[i], bord[i + 1], axe[i + 1]], [c0.lightened(0.18), c0.darkened(0.12), c1.darkened(0.12), c1.lightened(0.18)], PackedVector2Array())
	# Nervures : une au milieu, des petites en biais ; un verre sur deux est plus sombre.
	for k in range(2, 9):
		var i := k * n / 9
		for bord: PackedVector2Array in [haut, bas]:
			if (k + (1 if bord == haut else 0)) % 2 == 0:
				var j := mini(i + n / 9, n)
				var braise := Color(0.55, 0.10, 0.06, 0.30)
				draw_primitive([axe[i - 3], bord[i], bord[j], axe[j - 3]], [Color(braise, 0.05), braise, braise, Color(braise, 0.05)], PackedVector2Array())
			draw_line(axe[i - 3], bord[i].lerp(axe[i], 0.04), OR_SOMBRE, plomb * 0.75, true)
			draw_line(axe[i - 3], bord[i].lerp(axe[i], 0.04), OR, plomb * 0.35, true)
	draw_polyline(axe, OR_SOMBRE, plomb * 0.95, true)
	draw_polyline(axe, OR, plomb * 0.5, true)
	for bord: PackedVector2Array in [haut, bas]:
		draw_polyline(bord, OR_SOMBRE, plomb * 1.7, true)
		draw_polyline(bord, OR, plomb, true)
		draw_polyline(bord, OR_CLAIR, plomb * 0.35, true)


func _degrade(couleurs: Array, t: float) -> Color:
	var x := t * (couleurs.size() - 1)
	var i := mini(int(x), couleurs.size() - 2)
	return (couleurs[i] as Color).lerp(couleurs[i + 1], smoothstep(0.0, 1.0, x - i))


func trait_or(p: PackedVector2Array, l: float) -> void:
	draw_polyline(p, OR_SOMBRE, l * 1.8, true)
	draw_polyline(p, OR, l, true)
	draw_polyline(p, OR_CLAIR, l * 0.35, true)


# --- Papillon doré ------------------------------------------------------------------------------------------------

## Demi-contours du papillon (moitié droite, unité = demi-envergure).
const AILE_HAUTE := [Vector2(0.03, 0.02), Vector2(0.14, -0.14), Vector2(0.36, -0.38), Vector2(0.62, -0.58), Vector2(0.86, -0.68), Vector2(0.99, -0.66), Vector2(0.97, -0.5), Vector2(0.88, -0.33), Vector2(0.82, -0.16), Vector2(0.68, -0.02), Vector2(0.46, 0.08), Vector2(0.2, 0.1)]
const AILE_BASSE := [Vector2(0.03, 0.06), Vector2(0.24, 0.09), Vector2(0.48, 0.09), Vector2(0.64, 0.2), Vector2(0.66, 0.36), Vector2(0.56, 0.46), Vector2(0.52, 0.6), Vector2(0.4, 0.64), Vector2(0.31, 0.56), Vector2(0.2, 0.52), Vector2(0.1, 0.32)]


func papillon(c: Vector2, r: float, detail: bool) -> void:
	for cote: float in [-1.0, 1.0]:
		for basse in [true, false]:
			var brut: Array = AILE_BASSE if basse else AILE_HAUTE
			var pts := PackedVector2Array()
			for p: Vector2 in brut:
				pts.append(c + Vector2(p.x * cote, p.y) * r)
			var contour := lisse(pts, true, 8)
			var coeur := c + Vector2(0.1 * cote, 0.07 if basse else 0.0) * r
			eventail(contour, coeur, [[0.0, Color("fff6d0")], [0.28, Color("ffdc7c")], [0.55, Color("ffab38")], [0.78, Color("f27a18")], [0.90, Color("ac420c")], [1.0, Color("4e1c06")]])
			var ferme := contour.duplicate()
			ferme.append(contour[0])
			if detail:
				# Nervures rayonnantes, puis points clairs sur le bord sombre.
				var n := contour.size()
				for k in range(1, 9):
					var i := int(n * (0.12 + 0.09 * k))
					var bout := contour[i % n].lerp(coeur, 0.1)
					var m := coeur.lerp(bout, 0.55) + (bout - coeur).orthogonal() * 0.05 * cote
					draw_polyline(lisse(PackedVector2Array([coeur, m, bout]), false, 10), Color("8a3a0c"), r * 0.011, true)
				for k in 26:
					var i := int(n * (0.2 + 0.62 * k / 26.0))
					draw_circle(contour[i % n].lerp(coeur, 0.055), r * 0.0095, Color("fff1c4"), true, -1.0, true)
			draw_polyline(ferme, Color("ffcf6a"), r * 0.014, true)
	# Corps et antennes.
	for cote: float in [-1.0, 1.0]:
		draw_polyline(lisse(PackedVector2Array([c + Vector2(0.01 * cote, -0.14) * r, c + Vector2(0.06 * cote, -0.3) * r, c + Vector2(0.17 * cote, -0.42) * r]), false, 10), Color("7a3a10"), r * 0.014, true)
		draw_circle(c + Vector2(0.17 * cote, -0.42) * r, r * 0.02, Color("ffcf6a"), true, -1.0, true)
	var corps := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		corps.append(c + Vector2(cos(a) * 0.034, sin(a) * 0.25 + 0.07) * r)
	eventail(corps, c + Vector2(0, 0.02) * r, [[0.0, Color("ffe9a0")], [0.6, Color("c46a1c")], [1.0, Color("4a1f08")]])


# --- Aile du palais ------------------------------------------------------------------------------------------------

## Repère : le relevé fait sur le visuel, 600 x 300 unités (aile gauche : pointe à gauche, racine à droite).
const AILE_VERRE := [Vector2(40, 27), Vector2(110, 24), Vector2(180, 34), Vector2(260, 57), Vector2(330, 86), Vector2(400, 121), Vector2(460, 157), Vector2(515, 196), Vector2(480, 235), Vector2(420, 262), Vector2(330, 276), Vector2(235, 286), Vector2(195, 246), Vector2(150, 196), Vector2(110, 141), Vector2(75, 83), Vector2(52, 46)]


func _aile() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (4096.0 / 600.0))
	draw_rect(Rect2(0, 0, 600, 300), Color("2a1250"))
	var pts := PackedVector2Array(AILE_VERRE)
	var contour := lisse(pts, true, 6)
	eventail(contour, Vector2(400, 190), [[0.0, Color("e0489a")], [0.4, Color("a83aa8")], [0.72, Color("6a2a9c")], [0.9, Color("43207e")], [1.0, Color("2c1458")]])
	# Cellules violettes : des nervures partent de la racine vers tout le bord.
	var racine := Vector2(478, 222)
	var n := contour.size()
	for k in 30:
		var i := int(n * (0.02 + 0.93 * k / 30.0)) % n
		var b := contour[i]
		var m := racine.lerp(b, 0.6) + (b - racine).orthogonal() * alea.randf_range(-0.07, 0.07)
		draw_polyline(lisse(PackedVector2Array([racine, m, b]), false, 14), Color(OR, 0.8), 0.9, true)
	for anneau: float in [0.93, 0.84]:
		var p := PackedVector2Array()
		for i in n + 1:
			var vague := sin(i * 0.9) * 0.022
			p.append(racine.lerp(contour[i % n], anneau + vague))
		draw_polyline(p, Color(OR, 0.85), 1.0, true)
	for i in range(0, n, 3):      # verres plus clairs ici et là, entre les deux anneaux
		if alea.randf() < 0.45:
			var c := [Color("8c3fd0"), Color("d04a9e"), Color("5a35b8"), Color("e8702a")][alea.randi() % 4] as Color
			var a := racine.lerp(contour[i], 0.86)
			var d := racine.lerp(contour[(i + 2) % n], 0.86)
			var b := racine.lerp(contour[i], 0.985)
			var e := racine.lerp(contour[(i + 2) % n], 0.985)
			draw_primitive([a, b, e, d], [Color(c, 0.65), Color(c, 0.1), Color(c, 0.1), Color(c, 0.65)], PackedVector2Array())
	var feu := [Color("ffd98a"), Color("ffb03a"), Color("fb7c1a"), Color("ea4a0e"), Color("c02c10")]
	var braise := [Color("ffe6a4"), Color("ffc25a"), Color("f88c34"), Color("e85a34"), Color("b8346c")]
	var rose := [Color("ffd294"), Color("f79a44"), Color("e05a34"), Color("b83468"), Color("862478")]
	petale(Vector2(470, 212), Vector2(330, 118), Vector2(140, 74), 34, feu, 2.0)
	petale(Vector2(500, 200), Vector2(420, 135), Vector2(250, 72), 11, rose, 1.6)
	petale(Vector2(466, 218), Vector2(330, 160), Vector2(150, 128), 19, feu, 1.8)
	petale(Vector2(462, 224), Vector2(330, 190), Vector2(178, 172), 20, braise, 1.8)
	petale(Vector2(458, 232), Vector2(330, 218), Vector2(196, 214), 18, braise, 1.8)
	petale(Vector2(450, 240), Vector2(340, 246), Vector2(218, 254), 17, rose, 1.8)
	petale(Vector2(440, 250), Vector2(360, 266), Vector2(270, 279), 10, rose, 1.5)
	petale(Vector2(230, 47), Vector2(140, 33), Vector2(62, 34), 6.5, feu, 1.4)
	# Reflets : des points de lumière sur le plomb doré.
	for k in 130:
		var b := contour[alea.randi() % n]
		var p := racine.lerp(b, sqrt(alea.randf()) * 0.96)
		draw_circle(p, alea.randf_range(0.5, 1.2), Color(1, 0.95, 0.7, alea.randf_range(0.5, 1.0)), true, -1.0, true)
	var ferme := contour.duplicate()
	ferme.append(contour[0])
	trait_or(ferme, 2.6)


# --- Grandes fenêtres : un papillon de verre dans l'ogive ----------------------------------------------------------

func _vitrail() -> void:
	var l := 1024.0
	var h := 2048.0
	for y in 32:
		var a := _degrade([Color("4a1840"), Color("30123a"), Color("1c0e2c"), Color("341a2a"), Color("a85a22")], y / 32.0)
		var b := _degrade([Color("4a1840"), Color("30123a"), Color("1c0e2c"), Color("341a2a"), Color("a85a22")], (y + 1) / 32.0)
		draw_primitive([Vector2(0, y * h / 32), Vector2(l, y * h / 32), Vector2(l, (y + 1) * h / 32), Vector2(0, (y + 1) * h / 32)], [a, a, b, b], PackedVector2Array())
	# Rayons depuis le bas du papillon.
	var base := Vector2(512, 1000)
	for k in 15:
		var a := lerpf(-PI, 0.0, k / 14.0)
		draw_line(base, base + Vector2.from_angle(a) * 1300.0, Color(OR, 0.55), 5.0, true)
	var feu := [Color("fff6c8"), Color("ffd860"), Color("ff9c2a"), Color("f0561a"), Color("c22a52")]
	var rose := [Color("ffe2a0"), Color("ff9a5a"), Color("e8447a"), Color("b02a8a"), Color("7a2090")]
	for cote: float in [-1.0, 1.0]:
		petale(base + Vector2(14 * cote, -20), Vector2(512 + 230 * cote, 560), Vector2(512 + 180 * cote, 170), 120, rose, 12)
		petale(base + Vector2(14 * cote, 0), Vector2(512 + 290 * cote, 760), Vector2(512 + 450 * cote, 380), 130, feu, 12)
		petale(base + Vector2(10 * cote, 20), Vector2(512 + 280 * cote, 980), Vector2(512 + 430 * cote, 830), 95, feu, 12)
		petale(base + Vector2(8 * cote, 40), Vector2(512 + 150 * cote, 1180), Vector2(512 + 240 * cote, 1330), 70, rose, 10)
	petale(base, Vector2(512, 620), Vector2(512, 90), 60, feu, 10)
	# Meneaux et losanges du bas.
	for x: float in [0.02, 0.34, 0.66, 0.98]:
		draw_line(Vector2(l * x, 1100), Vector2(l * x, h), OR_SOMBRE, 26, true)
		draw_line(Vector2(l * x, 1100), Vector2(l * x, h), OR, 12, true)
	for y: float in [1360, 1700, 2030]:
		draw_line(Vector2(0, y), Vector2(l, y), OR_SOMBRE, 22, true)
		draw_line(Vector2(0, y), Vector2(l, y), OR, 10, true)
	for x: float in [0.18, 0.5, 0.82]:
		for y: float in [1530, 1865]:
			var c := Vector2(l * x, y)
			var p := PackedVector2Array([c + Vector2(0, -140), c + Vector2(110, 0), c + Vector2(0, 140), c + Vector2(-110, 0), c + Vector2(0, -140)])
			draw_primitive([p[0], p[1], p[2], p[3]], [Color(1, 0.8, 0.4, 0.55), Color(1, 0.5, 0.2, 0.25), Color(1, 0.8, 0.4, 0.6), Color(1, 0.5, 0.2, 0.25)], PackedVector2Array())
			draw_polyline(p, OR, 8, true)
	for k in 60:
		draw_circle(Vector2(alea.randf() * l, alea.randf() * h), alea.randf_range(4, 9), Color(1, 0.93, 0.65, 0.85), true, -1.0, true)


# --- Bannière --------------------------------------------------------------------------------------------------------

func _banniere() -> void:
	var l := 512.0
	var h := 2048.0
	var pointe := 1760.0
	for y in 40:
		var t := y / 40.0
		var a := _degrade([Color("2c1a78"), Color("3b1f8c"), Color("5a2098"), Color("7a2a96"), Color("5a1f78")], t)
		var b := _degrade([Color("2c1a78"), Color("3b1f8c"), Color("5a2098"), Color("7a2a96"), Color("5a1f78")], t + 1.0 / 40)
		var y0 := t * h
		var y1 := (t + 1.0 / 40) * h
		var m0 := l * 0.5 * clampf((y0 - pointe) / (h - pointe), 0.0, 1.0)
		var m1 := l * 0.5 * clampf((y1 - pointe) / (h - pointe), 0.0, 0.999)
		draw_primitive([Vector2(m0, y0), Vector2(l - m0, y0), Vector2(l - m1, y1), Vector2(m1, y1)], [a, a, b, b], PackedVector2Array())
	var bord := PackedVector2Array([Vector2(22, 20), Vector2(l - 22, 20), Vector2(l - 22, pointe - 8), Vector2(l * 0.5, h - 34), Vector2(22, pointe - 8), Vector2(22, 20)])
	trait_or(bord, 13)
	var dedans := PackedVector2Array([Vector2(58, 60), Vector2(l - 58, 60), Vector2(l - 58, pointe - 30), Vector2(l * 0.5, h - 105), Vector2(58, pointe - 30), Vector2(58, 60)])
	draw_polyline(dedans, Color(OR, 0.75), 4, true)
	for cote: float in [-1.0, 1.0]:       # filigranes en haut et en bas
		var x := func(v: float) -> float: return l * 0.5 + v * cote
		trait_or(PackedVector2Array([Vector2(x.call(0), 420), Vector2(x.call(150), 110)]), 6)
		trait_or(lisse(PackedVector2Array([Vector2(x.call(0), 560), Vector2(x.call(60), 400), Vector2(x.call(170), 300)])), 5)
		trait_or(lisse(PackedVector2Array([Vector2(x.call(0), 1880), Vector2(x.call(90), 1700), Vector2(x.call(0), 1440)])), 6)
		trait_or(lisse(PackedVector2Array([Vector2(x.call(0), 1790), Vector2(x.call(45), 1690), Vector2(x.call(0), 1560)])), 4)
		trait_or(lisse(PackedVector2Array([Vector2(x.call(30), 1840), Vector2(x.call(120), 1760), Vector2(x.call(185), 1600)])), 5)
	draw_line(Vector2(l * 0.5, 80), Vector2(l * 0.5, 640), Color(OR, 0.7), 4, true)
	papillon(Vector2(256, 1000), 210, true)


# --- Motif d'or du sol -----------------------------------------------------------------------------------------------

func _rosace() -> void:
	var c := Vector2(1024, 512)
	# Un papillon aux grandes ailes déployées : vu en rasant, il s'écrase ; il est donc dessiné très haut.
	for cote: float in [-1.0, 1.0]:
		for p: Array in [[Vector2(990, -250), Vector2(420, -60), 78.0], [Vector2(860, -90), Vector2(420, 20), 84.0], [Vector2(660, 60), Vector2(330, 50), 78.0],
				[Vector2(560, 250), Vector2(240, 80), 74.0], [Vector2(330, 390), Vector2(120, 170), 66.0], [Vector2(700, -330), Vector2(260, -150), 54.0]]:
			var bout: Vector2 = p[0]
			var m: Vector2 = p[1]
			_plume(c + Vector2(30 * cote, 0), c + Vector2(m.x * cote, m.y), c + Vector2(bout.x * cote, bout.y), p[2])
	for k in 4:
		var a := PI * 0.5 * k
		_plume(c, c + Vector2.from_angle(a) * 110, c + Vector2.from_angle(a) * (470.0 if k % 2 else 150.0), 40.0)
	draw_circle(c, 46, OR_SOMBRE, true, -1.0, true)
	draw_circle(c, 38, OR_CLAIR, true, -1.0, true)


func _plume(racine: Vector2, milieu: Vector2, bout: Vector2, largeur: float) -> void:
	var n := 30
	var haut := PackedVector2Array()
	var bas := PackedVector2Array()
	var axe := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		axe.append(racine.lerp(milieu, t).lerp(milieu.lerp(bout, t), t))
	for i in n + 1:
		var t := float(i) / n
		var dir := (axe[mini(i + 1, n)] - axe[maxi(i - 1, 0)]).normalized()
		var l := largeur * sin(PI * pow(t, 0.75)) + 1.0
		haut.append(axe[i] + dir.orthogonal() * l)
		bas.append(axe[i] - dir.orthogonal() * l)
	for i in n:
		draw_primitive([axe[i], haut[i], haut[i + 1], axe[i + 1]], [OR_CLAIR, OR, OR, OR_CLAIR], PackedVector2Array())
		draw_primitive([axe[i], bas[i], bas[i + 1], axe[i + 1]], [OR, OR_SOMBRE.lightened(0.15), OR_SOMBRE.lightened(0.15), OR], PackedVector2Array())
	draw_polyline(haut, OR_CLAIR, 4, true)
	draw_polyline(bas, OR_SOMBRE, 4, true)


# --- Verrière de la flèche : un treillis d'or sur du feu ---------------------------------------------------------------

func _fleche() -> void:
	var l := 512.0
	var h := 2048.0
	for y in 40:
		var degr := [Color("4a1238"), Color("8c2a34"), Color("d8621c"), Color("ff9c2c"), Color("ffcf62"), Color("ff9a2c")]
		var a := _degrade(degr, y / 40.0)
		var b := _degrade(degr, (y + 1) / 40.0)
		var y0 := y * h / 40
		var y1 := (y + 1) * h / 40
		draw_primitive([Vector2(0, y0), Vector2(256, y0), Vector2(256, y1), Vector2(0, y1)], [a.darkened(0.45), a, b, b.darkened(0.45)], PackedVector2Array())
		draw_primitive([Vector2(256, y0), Vector2(512, y0), Vector2(512, y1), Vector2(256, y1)], [a, a.darkened(0.45), b.darkened(0.45), b], PackedVector2Array())
	for k in 12:
		var y := h * (k + 0.5) / 12.0
		for cote: float in [-1.0, 1.0]:
			trait_or(lisse(PackedVector2Array([Vector2(256, y + 120), Vector2(256 + 110 * cote, y + 40), Vector2(256 + 250 * cote, y - 110)])), 8)
			trait_or(lisse(PackedVector2Array([Vector2(256 + 250 * cote, y + 110), Vector2(256 + 150 * cote, y + 10), Vector2(256, y - 90)])), 6)
		draw_circle(Vector2(256, y + 60), 16, OR_CLAIR, true, -1.0, true)
	for x: float in [10.0, 256.0, 502.0]:
		trait_or(PackedVector2Array([Vector2(x, 0), Vector2(x, h)]), 12)


# --- Végétation : quatre images de 1024 dans une planche de 2048 --------------------------------------------------------

func _feuillage() -> void:
	_grappe(Vector2(512, 512))
	_rameau(Vector2(1536, 512))
	_bouquet(Vector2(512, 1536))
	_buisson(Vector2(1536, 1536))


func _fleur(c: Vector2, r: float, ang: float, clair: Color, sombre: Color, coeur: Color, petales := 5) -> void:
	for k in petales:
		var a := ang + TAU * k / petales
		var p := PackedVector2Array()
		for q: Vector2 in [Vector2(0, 0), Vector2(0.35, 0.26), Vector2(0.75, 0.36), Vector2(1.0, 0.16), Vector2(0.94, 0.0), Vector2(1.0, -0.16), Vector2(0.75, -0.36), Vector2(0.35, -0.26)]:
			p.append(c + (q * r).rotated(a))
		eventail(lisse(p, true, 3), c + Vector2(r * 0.55, 0).rotated(a), [[0.0, clair], [0.6, clair.lerp(sombre, 0.35)], [1.0, sombre]])
	draw_circle(c, r * 0.17, coeur, true, -1.0, true)


func _feuille(c: Vector2, long: float, ang: float, clair: Color, sombre: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(0, 0), Vector2(0.25, 0.17), Vector2(0.6, 0.2), Vector2(1.0, 0), Vector2(0.6, -0.2), Vector2(0.25, -0.17)]:
		p.append(c + (q * long).rotated(ang))
	eventail(lisse(p, true, 4), c + Vector2(long * 0.5, -long * 0.03).rotated(ang), [[0.0, clair], [1.0, sombre]])
	draw_line(c, c + Vector2(long * 0.95, 0).rotated(ang), clair.lightened(0.25), long * 0.025, true)


## Grappes de fleurs roses et mauves du grand arbre.
func _grappe(c: Vector2) -> void:
	var tons := [[Color("ffd3f4"), Color("e07ad8")], [Color("f7a6ee"), Color("b850c8")], [Color("e58ae8"), Color("8a3ab4")], [Color("ffe6f4"), Color("f09ada")]]
	for k in 26:
		var a := alea.randf() * TAU
		_feuille(c + Vector2.from_angle(a) * alea.randf_range(120, 330), alea.randf_range(70, 120), a + alea.randf_range(-0.7, 0.7), Color("6a5a3a"), Color("2f2430"))
	for passe in 3:
		for k in [120, 110, 70][passe]:
			var a := alea.randf() * TAU
			var d: float = sqrt(alea.randf()) * [430.0, 380.0, 300.0][passe] * (0.82 + 0.18 * sin(a * 5.0))
			var ton: Array = tons[[2, 1, 0][passe] if alea.randf() < 0.7 else alea.randi() % 4]
			var ombre := 0.32 - 0.16 * passe
			_fleur(c + Vector2.from_angle(a) * d, alea.randf_range(32, 50), alea.randf() * TAU, (ton[0] as Color).darkened(ombre), (ton[1] as Color).darkened(ombre), Color("ffe2a0").darkened(ombre))


## Rameau vert et or (branches du premier plan, arbustes clairs).
func _rameau(c: Vector2) -> void:
	for k in 5:
		var a := -PI * 0.5 + (k - 2) * 0.62
		var bout := c + Vector2(0, 300) + Vector2.from_angle(a) * 640.0
		draw_line(c + Vector2(0, 400), bout, Color("3a2430"), 12, true)
		for i in 9:
			var p := (c + Vector2(0, 400)).lerp(bout, 0.2 + 0.09 * i)
			for cote: float in [-1.0, 1.0]:
				var dore := pow(alea.randf(), 2.0)
				_feuille(p, alea.randf_range(110, 170), a + cote * alea.randf_range(0.5, 1.0), Color("6f8e3c").lerp(Color("e8c050"), dore), Color("22351f").lerp(Color("6c6a24"), dore))


## Massif de fleurs magenta et violettes.
func _bouquet(c: Vector2) -> void:
	for k in 90:
		var a := alea.randf_range(-PI, 0.0)
		var d := alea.randf_range(60, 420)
		_feuille(c + Vector2(cos(a) * d, 330 + sin(a) * d * 1.1), alea.randf_range(90, 150), a + alea.randf_range(-0.6, 0.6), Color("4c6a34").lerp(Color("a8862e"), alea.randf() * 0.5), Color("18261c"))
	var tons := [[Color("ff8af0"), Color("b01fa4")], [Color("f45fd8"), Color("8a1690")], [Color("c47bff"), Color("6a28c0")], [Color("ffc4f2"), Color("d850c0")]]
	for passe in 2:
		for k in [46, 40][passe]:
			var a := alea.randf_range(-PI, 0.0)
			var d := sqrt(alea.randf()) * 430.0
			var ton: Array = tons[alea.randi() % 4]
			var ombre := 0.35 - 0.3 * passe
			_fleur(c + Vector2(cos(a) * d, 310 + sin(a) * d * 1.45 - passe * 14), alea.randf_range(44, 74), alea.randf() * TAU, (ton[0] as Color).darkened(ombre), (ton[1] as Color).darkened(ombre), Color("ffd86a").darkened(ombre))


## Feuillage sombre des collines, doré d'un côté.
func _buisson(c: Vector2) -> void:
	for passe in 3:
		for k in [230, 190, 120][passe]:
			var a := alea.randf() * TAU
			var d: float = sqrt(alea.randf()) * [440.0, 400.0, 330.0][passe]
			var p := c + Vector2(cos(a) * d, sin(a) * d * 0.94) + Vector2(-20, -24) * passe
			var lum := clampf(0.5 - (p.x - c.x) / 900.0 - (p.y - c.y) / 700.0, 0.0, 1.0) * (0.25 + 0.38 * passe)
			_feuille(p, alea.randf_range(46, 84), alea.randf() * TAU, Color("2c3a34").lerp(Color("c89a4a"), lum), Color("141a24").lerp(Color("6a5230"), lum))
