class_name Icones
## Atelier : dessine les seize icônes de l'interface dans une grille 4 x 4 (cases de 256). Blanc = la forme,
## noir = les creux ; la teinte dorée est donnée par shaders/icone.gdshader. Même ordre que Icone.CASES.

const B := Color.WHITE
const N := Color.BLACK


static func dessiner(n: Node2D) -> void:
	var dessins: Array[Callable] = [_emotions, _danses, _interactions, _promenades, _photo, _plein, _carte, _micro,
		_groupe, _bulle, _envoyer, _cloche, _menu, _discord, _papillon, _plus]
	for i in dessins.size():
		n.draw_set_transform(Vector2(i % 4, i / 4) * 256.0)
		dessins[i].call(n)
	n.draw_set_transform(Vector2.ZERO)


## Trait épais à bouts ronds.
static func _trait(n: Node2D, points: Array, l: float, c := B) -> void:
	for i in points.size() - 1:
		n.draw_line(points[i], points[i + 1], c, l, true)
	for p: Vector2 in points:
		n.draw_circle(p, l * 0.5, c, true, -1.0, true)


static func _rond(n: Node2D, c: Vector2, r: float, couleur := B) -> void:
	n.draw_circle(c, r, couleur, true, -1.0, true)


static func _ovale(n: Node2D, c: Vector2, r: Vector2, couleur := B) -> void:
	var p := PackedVector2Array()
	for i in 48:
		p.append(c + Vector2(cos(TAU * i / 48.0), sin(TAU * i / 48.0)) * r)
	n.draw_colored_polygon(p, couleur)


static func _forme(n: Node2D, points: Array, couleur := B, douce := false) -> void:
	var p := PackedVector2Array(points)
	n.draw_colored_polygon(Peintre.lisse(p, true, 8) if douce else p, couleur)


static func _emotions(n: Node2D) -> void:
	_rond(n, Vector2(128, 128), 94)
	_rond(n, Vector2(96, 106), 13, N)
	_rond(n, Vector2(160, 106), 13, N)
	var sourire := []
	for i in 15:
		var a := lerpf(0.30, PI - 0.30, i / 14.0)
		sourire.append(Vector2(128, 128) + Vector2(cos(a), sin(a)) * 54.0)
	_trait(n, sourire, 14, N)


static func _danses(n: Node2D) -> void:
	_rond(n, Vector2(134, 40), 21)
	_trait(n, [Vector2(132, 82), Vector2(124, 128)], 38)
	_trait(n, [Vector2(118, 76), Vector2(80, 90), Vector2(66, 44)], 16)
	_trait(n, [Vector2(146, 76), Vector2(184, 90), Vector2(196, 44)], 16)
	_trait(n, [Vector2(118, 138), Vector2(98, 180), Vector2(118, 226)], 21)
	_trait(n, [Vector2(132, 138), Vector2(160, 176), Vector2(150, 226)], 21)


static func _promenades(n: Node2D) -> void:
	_rond(n, Vector2(138, 38), 21)
	_trait(n, [Vector2(132, 82), Vector2(126, 128)], 38)
	_trait(n, [Vector2(122, 76), Vector2(94, 104), Vector2(84, 138)], 15)
	_trait(n, [Vector2(142, 78), Vector2(164, 110), Vector2(192, 120)], 15)
	_trait(n, [Vector2(122, 138), Vector2(110, 180), Vector2(76, 222)], 21)
	_trait(n, [Vector2(132, 138), Vector2(156, 176), Vector2(166, 226)], 21)


static func _interactions(n: Node2D) -> void:
	_forme(n, [Vector2(10, 98), Vector2(48, 74), Vector2(82, 146), Vector2(42, 170)])
	_forme(n, [Vector2(246, 98), Vector2(208, 74), Vector2(174, 146), Vector2(214, 170)])
	_forme(n, [Vector2(56, 88), Vector2(100, 78), Vector2(128, 90), Vector2(158, 78), Vector2(200, 88), Vector2(208, 140), Vector2(188, 164), Vector2(150, 200), Vector2(126, 206), Vector2(100, 190), Vector2(62, 150)], B, true)
	_trait(n, [Vector2(132, 92), Vector2(102, 120), Vector2(112, 136), Vector2(146, 118), Vector2(196, 156)], 8, N)
	_trait(n, [Vector2(150, 200), Vector2(120, 172)], 7, N)
	_trait(n, [Vector2(172, 182), Vector2(138, 152)], 7, N)
	_trait(n, [Vector2(52, 72), Vector2(86, 148)], 8, N)
	_trait(n, [Vector2(204, 72), Vector2(170, 148)], 8, N)


static func _photo(n: Node2D) -> void:
	_trait(n, [Vector2(50, 92), Vector2(206, 92), Vector2(206, 188), Vector2(50, 188), Vector2(50, 92)], 32)
	n.draw_rect(Rect2(50, 92, 156, 96), B)
	_forme(n, [Vector2(88, 84), Vector2(102, 50), Vector2(154, 50), Vector2(168, 84)])
	_rond(n, Vector2(128, 138), 48, N)
	_rond(n, Vector2(128, 138), 35)
	_rond(n, Vector2(128, 138), 20, N)
	_rond(n, Vector2(200, 100), 9, N)


static func _plein(n: Node2D) -> void:
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var c := Vector2(128, 128)
			var s := Vector2(x, y)
			_trait(n, [c + Vector2(28, 28) * s, c + Vector2(82, 82) * s], 17)
			_trait(n, [c + Vector2(86, 42) * s, c + Vector2(86, 86) * s, c + Vector2(42, 86) * s], 17)


static func _carte(n: Node2D) -> void:
	for p: Array in [[Vector2(28, 112), Vector2(90, 134), Vector2(90, 228), Vector2(28, 204)], [Vector2(98, 134), Vector2(158, 112), Vector2(158, 204), Vector2(98, 228)], [Vector2(166, 112), Vector2(228, 134), Vector2(228, 228), Vector2(166, 204)]]:
		_trait(n, [p[0], p[1], p[2], p[3], p[0]], 10)
	_rond(n, Vector2(128, 74), 56, N)
	_forme(n, [Vector2(78, 98), Vector2(178, 98), Vector2(128, 186)], N)
	_rond(n, Vector2(128, 74), 46)
	_forme(n, [Vector2(86, 94), Vector2(170, 94), Vector2(128, 166)])
	_rond(n, Vector2(128, 72), 18, N)


static func _micro(n: Node2D) -> void:
	_trait(n, [Vector2(128, 62), Vector2(128, 118)], 66)
	var arc := []
	for i in 17:
		var a := PI * i / 16.0
		arc.append(Vector2(128, 122) + Vector2(cos(a), sin(a)) * 60.0)
	_trait(n, arc, 13)
	_trait(n, [Vector2(128, 184), Vector2(128, 220)], 13)
	_trait(n, [Vector2(92, 222), Vector2(164, 222)], 14)


static func _groupe(n: Node2D) -> void:
	for x: float in [58.0, 198.0]:
		_rond(n, Vector2(x, 98), 23)
		_forme(n, [Vector2(x - 44, 196), Vector2(x - 38, 146), Vector2(x, 126), Vector2(x + 38, 146), Vector2(x + 44, 196)], B)
	_forme(n, [Vector2(62, 222), Vector2(66, 146), Vector2(128, 106), Vector2(190, 146), Vector2(194, 222)], N, true)
	_rond(n, Vector2(128, 74), 39, N)
	_rond(n, Vector2(128, 74), 30)
	_forme(n, [Vector2(74, 214), Vector2(78, 150), Vector2(104, 122), Vector2(152, 122), Vector2(178, 150), Vector2(182, 214)])


static func _bulle(n: Node2D) -> void:
	_ovale(n, Vector2(128, 116), Vector2(98, 76))
	_forme(n, [Vector2(64, 160), Vector2(52, 220), Vector2(124, 184)])
	for x: float in [84.0, 128.0, 172.0]:
		_rond(n, Vector2(x, 116), 13, N)


static func _envoyer(n: Node2D) -> void:
	_forme(n, [Vector2(22, 118), Vector2(232, 30), Vector2(112, 158)])
	_forme(n, [Vector2(112, 158), Vector2(232, 30), Vector2(178, 210)])
	_forme(n, [Vector2(96, 168), Vector2(96, 224), Vector2(134, 186)])
	_trait(n, [Vector2(108, 162), Vector2(230, 32)], 7, N)


static func _cloche(n: Node2D) -> void:
	_forme(n, [Vector2(128, 40), Vector2(168, 56), Vector2(186, 96), Vector2(190, 142), Vector2(218, 178), Vector2(38, 178), Vector2(66, 142), Vector2(70, 96), Vector2(88, 56)], B, true)
	_trait(n, [Vector2(46, 180), Vector2(210, 180)], 14)
	_rond(n, Vector2(128, 206), 20)
	_rond(n, Vector2(128, 36), 13)


static func _menu(n: Node2D) -> void:
	for y: float in [74.0, 128.0, 182.0]:
		_trait(n, [Vector2(54, y), Vector2(202, y)], 21)


static func _discord(n: Node2D) -> void:
	_forme(n, [Vector2(66, 62), Vector2(104, 48), Vector2(116, 62), Vector2(140, 62), Vector2(152, 48), Vector2(190, 62), Vector2(220, 122), Vector2(228, 184), Vector2(180, 210), Vector2(162, 188), Vector2(94, 188), Vector2(76, 210), Vector2(28, 184), Vector2(36, 122)], B, true)
	_ovale(n, Vector2(94, 132), Vector2(19, 22), N)
	_ovale(n, Vector2(162, 132), Vector2(19, 22), N)


static func _papillon(n: Node2D) -> void:
	for cote: float in [-1.0, 1.0]:
		for brut: Array in [Peintre.AILE_BASSE, Peintre.AILE_HAUTE]:
			var p := PackedVector2Array()
			for q: Vector2 in brut:
				p.append(Vector2(128, 134) + Vector2(q.x * cote, q.y) * 118.0)
			var contour := Peintre.lisse(p, true, 8)
			n.draw_colored_polygon(contour, B)
			for k in range(1, 6):
				n.draw_line(Vector2(128 + 8 * cote, 138), contour[int(contour.size() * (0.14 + 0.12 * k))].lerp(Vector2(128, 138), 0.18), Color(0, 0, 0, 0.55), 4.0, true)
	_ovale(n, Vector2(128, 142), Vector2(7, 34), N)
	_trait(n, [Vector2(126, 112), Vector2(108, 84)], 4)
	_trait(n, [Vector2(130, 112), Vector2(148, 84)], 4)


static func _plus(n: Node2D) -> void:
	_trait(n, [Vector2(128, 58), Vector2(128, 198)], 20)
	_trait(n, [Vector2(58, 128), Vector2(198, 128)], 20)


## Pièce d'or frappée d'un papillon (en couleurs).
static func piece(n: Peintre) -> void:
	var c := Vector2(512, 512)
	_rond(n, c, 500, Color("7a4212"))
	_rond(n, c + Vector2(0, -8), 482, Color("f6c556"))
	_rond(n, c + Vector2(0, 6), 440, Color("a9671d"))
	n.eventail(_cercle(c, 418), c + Vector2(-120, -160), [[0.0, Color("fbd679")], [0.55, Color("e0a033")], [1.0, Color("a9641a")]])
	n.papillon(c + Vector2(0, 20), 350.0, true)
	for i in 40:
		_rond(n, c + Vector2.from_angle(TAU * i / 40.0) * 461.0, 9, Color("fff0b8"))


static func _cercle(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 72:
		p.append(c + Vector2.from_angle(TAU * i / 72.0) * r)
	return p
