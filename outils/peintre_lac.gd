class_name PeintreLac
extends Peintre
## Dessine les images du Lac au papillon : les ailes de la statue, les vitres des lanternes, la glycine et les feuilles.

const SUJETS: Array[String] = ["statue_haute", "statue_basse", "lanterne", "feuillage_lac"]


func _draw() -> void:
	alea.seed = hash(sujet)
	match sujet:
		"statue_haute": _aile_statue(PlanLac.AILE_HAUTE, PlanLac.CADRE_HAUTE, Vector2(0.06, -0.04), Vector2(2048, 1536), true)
		"statue_basse": _aile_statue(PlanLac.AILE_BASSE, PlanLac.CADRE_BASSE, Vector2(0.05, 0.03), Vector2(1536, 1536), false)
		"lanterne": _lanterne()
		"feuillage_lac": _planche()


# --- Ailes de la statue ---------------------------------------------------------------------------------------------------

## Un vitrail qui rayonne depuis le corps : jaune au cœur, orange, rouge, puis une marge violette piquée de lumières.
func _aile_statue(brut: Array[Vector2], cadre: Rect2, racine: Vector2, taille: Vector2, haute: bool) -> void:
	var e := func(p: Vector2) -> Vector2: return (p - cadre.position) / cadre.size * taille
	draw_rect(Rect2(Vector2.ZERO, taille), Color("3a1236"))
	var pts := PackedVector2Array()
	for p in brut:
		pts.append(e.call(p))
	var bord := lisse(pts, true, 14)
	var r: Vector2 = e.call(racine)
	var n := bord.size()
	eventail(bord, r, [[0.0, Color("fff0a0")], [0.16, Color("ffcc50")], [0.36, Color("fc9826")], [0.56, Color("ea641a")], [0.70, Color("bc381c")], [0.79, Color("84203a")], [0.87, Color("541850")], [1.0, Color("3a1040")]])
	# Les cellules : trois couronnes de verres bombés, séparées par le plomb doré.
	var parts := 15 if haute else 13
	var debut := 0.03 if haute else 0.03
	var fin := 0.97 if haute else 0.95
	var couronnes: Array = [[0.10, 0.38, 1], [0.38, 0.61, 1], [0.61, 0.79, 2]]
	for c in couronnes.size():
		var r0: float = couronnes[c][0]
		var r1: float = couronnes[c][1]
		var nb: int = parts * int(couronnes[c][2])
		for k in nb:
			var i0 := int(n * lerpf(debut, fin, float(k) / nb))
			var i1 := int(n * lerpf(debut, fin, float(k + 1) / nb))
			_verre(r, bord[i0 % n], bord[i1 % n], bord[((i0 + i1) / 2) % n], r0, r1, c, alea.randf())
	# La marge : des ocelles d'or dans du violet.
	for k in (30 if haute else 22):
		var i := int(n * lerpf(0.06, 0.94, (k + alea.randf() * 0.5) / (30.0 if haute else 22.0)))
		var p := r.lerp(bord[i % n], alea.randf_range(0.86, 0.95))
		var t := alea.randf_range(9.0, 24.0)
		for g in 4:
			draw_circle(p, t * (2.2 - g * 0.5), Color(1.0, 0.55 + 0.12 * g, 0.14 + 0.16 * g, [0.16, 0.3, 0.7, 1.0][g]), true, -1.0, true)
	for anneau: float in [0.835, 0.965]:
		var p := PackedVector2Array()
		for i in n + 1:
			var vague := sin(i * TAU * parts * 1.0 / n) * (0.018 if anneau < 0.9 else 0.004)
			p.append(r.lerp(bord[i % n], anneau + vague))
		trait_or(p, 5.0)
	# Grandes nervures, de la racine au bord.
	for k in range(1, 7):
		var i := int(n * lerpf(debut, fin, k / 7.0)) % n
		var b := bord[i]
		var m := r.lerp(b, 0.5) + (b - r).orthogonal() * (0.05 if k < 4 else -0.05)
		trait_or(lisse(PackedVector2Array([r, m, b]), false, 18), 9.0)
	for k in 220:      # poussière de lumière
		var p := r.lerp(bord[alea.randi() % n], sqrt(alea.randf()) * 0.95)
		draw_circle(p, alea.randf_range(2.0, 5.0), Color(1.0, 0.96, 0.72, alea.randf_range(0.4, 1.0)), true, -1.0, true)
	for g in 8:        # le cœur rayonne
		draw_circle(r, taille.x * 0.30 * (1.0 - g / 8.0), Color(1.0, 0.93, 0.55, 0.07), true, -1.0, true)
	var ferme := bord.duplicate()
	ferme.append(bord[0])
	trait_or(ferme, 16.0)


## Un verre entre deux rayons : arrondi vers le bord, plus clair au milieu.
func _verre(r: Vector2, a: Vector2, b: Vector2, m: Vector2, r0: float, r1: float, rang: int, hasard: float) -> void:
	var pts := PackedVector2Array()
	pts.append(r.lerp(a, r0))
	for i in 7:
		var t := i / 6.0
		var q := a.lerp(m, t * 2.0) if t < 0.5 else m.lerp(b, t * 2.0 - 1.0)
		pts.append(r.lerp(q, r1 + 0.045 * sin(PI * t)))
	pts.append(r.lerp(b, r0))
	pts.append(r.lerp(m, r0 + 0.02))
	var tons: Array = [
		[Color("ffd766"), Color("fda42c")], [Color("fdac38"), Color("ec6a1c")], [Color("ee7428"), Color("b0341e")],
	][rang]
	var clair: Color = (tons[0] as Color).lerp(tons[1], hasard * 0.55)
	var sombre: Color = (tons[1] as Color).lerp(Color("c42a28"), hasard * 0.45)
	var centre := r.lerp(m, lerpf(r0, r1, 0.45))
	var q := lisse(pts, true, 3)
	eventail(q, centre, [[0.0, clair], [0.55, clair.lerp(sombre, 0.35)], [1.0, sombre]])
	q.append(q[0])
	draw_polyline(q, OR_SOMBRE, 6.5, true)
	draw_polyline(q, OR, 3.0, true)


# --- Vitre de lanterne ------------------------------------------------------------------------------------------------------

func _lanterne() -> void:
	var t := 512.0
	for g in 24:
		var k := g / 24.0
		draw_rect(Rect2(t * k * 0.5, t * k * 0.5, t * (1 - k), t * (1 - k)), Color("e8861e").lerp(Color("ffe9a6"), smoothstep(0.0, 0.8, k)))
	for cote: float in [-1.0, 1.0]:         # rinceaux
		for d: float in [-1.0, 1.0]:
			var c := Vector2(256 + 200 * cote, 256 + 200 * d)
			for k in 3:
				draw_arc(c - Vector2(46 * cote, 46 * d) * k * 0.7, 40.0 + 26 * k, 0, TAU, 30, Color("a8590f"), 7.0, true)
		draw_polyline(lisse(PackedVector2Array([Vector2(256 + 20 * cote, 500), Vector2(256 + 150 * cote, 400), Vector2(256 + 215 * cote, 256), Vector2(256 + 150 * cote, 110), Vector2(256 + 20 * cote, 14)])), Color("a8590f"), 9.0, true)
	var blanc := [[0.0, Color("ffffff")], [0.7, Color("fffbe6")], [1.0, Color("ffe9a8")]]
	for cote: float in [-1.0, 1.0]:
		for brut: Array in [AILE_BASSE, AILE_HAUTE]:
			var p := PackedVector2Array()
			for q: Vector2 in brut:
				p.append(Vector2(256, 270) + Vector2(q.x * cote * 0.92, q.y * 1.15) * 190.0)
			var c := lisse(p, true, 6)
			eventail(c, Vector2(256 + 14 * cote, 264), blanc)
			c.append(c[0])
			draw_polyline(c, Color("c9791c"), 5.0, true)
	draw_line(Vector2(256, 196), Vector2(256, 340), Color("a8590f"), 9.0, true)
	draw_rect(Rect2(0, 0, t, t), Color("8a4a17"), false, 26.0)
	draw_rect(Rect2(14, 14, t - 28, t - 28), Color("ffcf6a"), false, 6.0)


# --- Planche de végétation ----------------------------------------------------------------------------------------------------

func _planche() -> void:
	_glycine(Vector2(512, 0))
	_feuilles_dorees(Vector2(1536, 512))
	_massif(Vector2(512, 1536))
	_houppier(Vector2(1536, 1536))


## Une grappe de glycine qui pend : large en haut, en pointe en bas.
func _glycine(h: Vector2) -> void:
	draw_line(h + Vector2(0, 10), h + Vector2(10, 980), Color("5a7a34"), 7, true)
	for passe in 2:
		for k in 150:
			var t := pow(alea.randf(), 0.85)
			var y := 40.0 + 940.0 * t
			var l := 178.0 * pow(1.0 - t, 0.62) + 14.0
			var x := alea.randf_range(-1.0, 1.0) * l
			var c := h + Vector2(x, y)
			var r := lerpf(44.0, 19.0, t)
			var ton := Color("d58af0").lerp(Color("8a46c8"), alea.randf()).lerp(Color("f3b8ff"), 0.25 * passe)
			ton = ton.darkened(0.30 - 0.28 * passe + 0.2 * absf(x) / 200.0)
			for q in 3:
				var a := alea.randf() * TAU
				_petale_simple(c, r, a, ton.lightened(0.16), ton.darkened(0.2))
			draw_circle(c, r * 0.2, Color("ffe6a0").darkened(0.15), true, -1.0, true)


func _petale_simple(c: Vector2, r: float, ang: float, clair: Color, sombre: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(0, 0), Vector2(0.4, 0.42), Vector2(0.95, 0.36), Vector2(1.05, 0.0), Vector2(0.95, -0.36), Vector2(0.4, -0.42)]:
		p.append(c + (q * r).rotated(ang))
	eventail(lisse(p, true, 3), c + Vector2(r * 0.6, 0).rotated(ang), [[0.0, clair], [1.0, sombre]])


## Rameau du premier plan : de larges feuilles dentées, dorées par la lumière.
func _feuilles_dorees(c: Vector2) -> void:
	var tige := lisse(PackedVector2Array([c + Vector2(-480, -330), c + Vector2(-200, -160), c + Vector2(60, 60), c + Vector2(260, 330)]), false, 12)
	draw_polyline(tige, Color("4a3018"), 14, true)
	for k in 13:
		var i := int((k + 0.6) / 13.0 * (tige.size() - 2))
		var axe := (tige[i + 1] - tige[i]).angle()
		var cote := 1.0 if k % 2 else -1.0
		var a := axe + cote * alea.randf_range(0.6, 1.3)
		var long := alea.randf_range(230, 330) * (1.0 - 0.25 * k / 13.0)
		var dore := alea.randf()
		_feuille_dentee(tige[i], long, a, Color("8c9c34").lerp(Color("ecc04c"), dore), Color("344a1e").lerp(Color("7c6a20"), dore))


func _feuille_dentee(c: Vector2, long: float, ang: float, clair: Color, sombre: Color) -> void:
	var p := PackedVector2Array()
	var dents := 7
	for cote: float in [1.0, -1.0]:
		for k in dents * 2 + 1:
			var t := float(k) / (dents * 2)
			if cote < 0.0:
				t = 1.0 - t
			var l := 0.36 * pow(sin(PI * pow(t, 0.72)), 0.8) * (1.0 if k % 2 else 0.86)
			p.append(c + (Vector2(0.12 + 0.88 * t, l * cote) * long).rotated(ang))
	eventail(p, c + Vector2(long * 0.5, 0).rotated(ang), [[0.0, clair], [0.6, clair.lerp(sombre, 0.45)], [1.0, sombre]])
	draw_line(c, c + Vector2(long * 0.97, 0).rotated(ang), clair.lightened(0.3), long * 0.02, true)
	for k in range(1, 6):
		for cote: float in [1.0, -1.0]:
			var a := c + Vector2(long * (0.15 + 0.13 * k), 0).rotated(ang)
			draw_line(a, a + Vector2(long * 0.17, long * 0.2 * cote).rotated(ang), Color(clair.lightened(0.2), 0.7), long * 0.011, true)


## Massif : petites fleurs roses et violettes serrées dans un feuillage vert.
func _massif(c: Vector2) -> void:
	for k in 150:
		var a := alea.randf_range(-PI, 0.0)
		var d := alea.randf_range(30, 430)
		_feuille(c + Vector2(cos(a) * d * 1.02, 400 + sin(a) * d * 1.75), alea.randf_range(90, 150), a + alea.randf_range(-0.8, 0.8), Color("5c7a34").lerp(Color("a89a3a"), alea.randf() * 0.5), Color("1a2a18"))
	var tons := [[Color("ff9ae0"), Color("c03a9c")], [Color("f070d0"), Color("92248e")], [Color("d89aff"), Color("7a3ac8")], [Color("ffd0ee"), Color("e070b8")]]
	for passe in 2:
		for k in [70, 60][passe]:
			var a := alea.randf_range(-PI, 0.0)
			var d := sqrt(alea.randf()) * 420.0
			var ton: Array = tons[alea.randi() % 4]
			var ombre := 0.35 - 0.3 * passe
			_fleur(c + Vector2(cos(a) * d, 360 + sin(a) * d * 1.75), alea.randf_range(30, 56), alea.randf() * TAU, (ton[0] as Color).darkened(ombre), (ton[1] as Color).darkened(ombre), Color("ffd86a").darkened(ombre), 6)


## Houppier des grands arbres du fond : vert très sombre, doré du côté du couchant.
func _houppier(c: Vector2) -> void:
	for passe in 4:
		for k in [230, 230, 190, 120][passe]:
			var a := alea.randf() * TAU
			var bosse := 0.80 + 0.20 * sin(a * 6.0 + 1.0) * sin(a * 3.0)
			var d: float = sqrt(alea.randf()) * [450.0, 420.0, 370.0, 300.0][passe] * bosse
			var p := c + Vector2(cos(a) * d, sin(a) * d * 0.9) + Vector2(10, -26) * passe
			var lum := clampf(0.42 + (p.x - c.x) / 1400.0 - (p.y - c.y) / 620.0, 0.0, 1.0) * (0.12 + 0.30 * passe)
			_feuille(p, alea.randf_range(40, 74), alea.randf() * TAU, Color("2e4c2c").lerp(Color("c4a646"), lum), Color("12241a").lerp(Color("565424"), lum))
