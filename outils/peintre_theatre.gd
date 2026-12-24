class_name PeintreTheatre
extends PeintreArcade
## Dessine les images du Théâtre des Ailes : la grande aile de vitrail de la scène, le papillon du fond de scène, celui
## gravé au bout des bancs, la bannière prune, la grille des lanternes mauresques, les fleurs et le feuillage.

const IMAGES := {
	"aile_scene": [1536, 1100, 2, false], "papillon_fond": [512, 512, 4, false], "gravure": [256, 256, 4, false],
	"banniere_theatre": [256, 768, 2, true], "enseigne_theatre": [1024, 176, 2, false], "moucharabieh": [256, 384, 4, false], "feuillage_theatre": [1024, 1024, 2, true],
}


func _draw() -> void:
	alea.seed = hash(sujet)
	match sujet:
		"aile_scene": _aile_scene()
		"papillon_fond": _papillon_fond()
		"gravure": _gravure()
		"banniere_theatre": _banniere_prune()
		"moucharabieh": _moucharabieh()
		"enseigne_theatre": _enseigne_du_theatre()
		"feuillage_theatre": _planche()


# --- L'aile de vitrail --------------------------------------------------------------------------------------------------------------

func _aile_scene() -> void:
	var taille := Vector2(3072, 2200)
	draw_rect(Rect2(Vector2.ZERO, taille), Color("2a0f22"))
	var cadre := PlanTheatre.cadre_aile()
	var e := func(p: Vector2) -> Vector2: return Vector2((p.x - cadre.position.x) / cadre.size.x, (cadre.end.y - p.y) / cadre.size.y) * taille
	var brut := PlanTheatre.aile()
	var pts := PackedVector2Array()
	for p in brut:
		pts.append(e.call(p))
	var contour := lisse(pts, true, 12)
	var fond := PackedVector2Array(contour)
	draw_colored_polygon(fond, Color("6a1f78"))
	var racine: Vector2 = (pts[8] + pts[10]) * 0.5
	# Les bouts des nervures : le bord d'attaque depuis la racine, la pointe, puis le bord extérieur jusqu'au lobe.
	var brut_bouts := PackedVector2Array()
	for i in [7, 6, 5, 4, 3, 2, 1, 0, 23, 22, 21, 20, 19, 18, 17, 16, 15]:
		brut_bouts.append(pts[i])
	var bouts := lisse(brut_bouts, false, 12)
	var nb := bouts.size() - 1
	var secteurs := 18
	var creux := e.call(brut[13]) as Vector2
	var rayon := func(s: float, r: float) -> Vector2:
		var b := bouts[clampi(int(s * nb), 0, nb)].lerp(bouts[clampi(int(s * nb) + 1, 0, nb)], s * nb - int(s * nb))
		var bas := smoothstep(0.62, 1.0, s)
		var c := racine.lerp(b, 0.5).lerp(creux + Vector2(-60, -10), bas * 0.95) + (b - racine).orthogonal() * -0.07 * (1.0 - bas)
		return racine.lerp(c, r).lerp(c.lerp(b, r), r)
	for k in secteurs:
		var s0 := float(k) / secteurs
		var s1 := float(k + 1) / secteurs
		var coupes: Array[float] = [0.06]
		var r := 0.06
		while r < 0.90:
			r += alea.randf_range(0.07, 0.17) * lerpf(1.6, 0.85, r)
			coupes.append(minf(r, 0.965) if r < 0.90 else 0.965)
		for i in coupes.size() - 1:
			_cellule(rayon, s0, s1, coupes[i], coupes[i + 1], k / float(secteurs - 1))
	# Le plomb doré : nervures, puis cadre large et marge sombre piquée de lumières.
	for k in range(1, secteurs):
		var p := PackedVector2Array()
		for i in 25:
			p.append(rayon.call(float(k) / secteurs, i / 24.0))
		var gros := k % 3 == 0
		draw_polyline(p, Color("2c1410"), 22.0 if gros else 12.0, true)
		draw_polyline(p, OR.darkened(0.12), 11.0 if gros else 5.0, true)
		if gros:
			draw_polyline(p, OR_CLAIR, 3.5, true)
	var marge := PackedVector2Array()
	var i0 := int(nb * 0.36)
	for i in range(i0, nb + 1):
		marge.append(rayon.call(float(i) / nb, 0.972))
	draw_polyline(marge, Color("1a0a10"), 74.0, true)
	for i in range(0, marge.size(), 5):
		draw_circle(marge[i], 8.0 if i % 10 else 13.0, Color("ffe9c0"), true, -1.0, true)
	for i in 90:
		var p: Vector2 = rayon.call(alea.randf(), alea.randf_range(0.2, 0.95))
		draw_circle(p, alea.randf_range(3.0, 7.0), Color(1.0, 0.92, 0.72, alea.randf_range(0.3, 0.9)), true, -1.0, true)
	for g in 3:                 # la lumière à la pointe
		draw_circle(rayon.call(0.44, 0.90), 60.0 - 18.0 * g, Color(1.0, 0.80, 0.95, 0.16 + 0.25 * g), true, -1.0, true)
	contour.append(contour[0])
	draw_polyline(contour, Color("4a2210"), 74.0, true)
	draw_polyline(contour, Color("b8702c"), 46.0, true)
	draw_polyline(contour, Color("f0b45c"), 14.0, true)


## Un verre : violet près de la racine et du bord d'attaque, magenta au milieu, ambre vers le dehors.
func _cellule(rayon: Callable, s0: float, s1: float, r0: float, r1: float, rang: float) -> void:
	var p := PackedVector2Array()
	for i in 5:
		p.append(rayon.call(s0, lerpf(r0, r1, i / 4.0)))
	for i in 5:
		p.append(rayon.call(s1, lerpf(r1, r0, i / 4.0)))
	var r := (r0 + r1) * 0.5
	var ambre := smoothstep(0.50, 0.74, r + alea.randf_range(-0.07, 0.07)) * smoothstep(0.16, 0.38, rang)
	if rang > 0.86:
		ambre = 1.0 if r > 0.42 and r < 0.62 else ambre * 0.15
	elif rang < 0.5 and r > 0.82:
		ambre *= smoothstep(0.25, 0.60, rang)
	var chaud := exp(-pow((r - 0.48) / 0.13, 2.0)) * smoothstep(0.12, 0.35, rang) * (0.35 + 0.65 * alea.randf())
	var violet := Color("5e1a98").lerp(Color("3a1480"), alea.randf()).lerp(Color("8a1f8c"), smoothstep(0.15, 0.55, r) * alea.randf_range(0.5, 1.0))
	var ton := violet.lerp(Color("c23e3c"), chaud * 0.75).lerp(Color("a83c14").lerp(Color("cc6426"), alea.randf()), ambre)
	var centre := Vector2.ZERO
	for q in p:
		centre += q / p.size()
	eventail(p, centre, [[0.0, ton.lightened(0.16)], [0.55, ton.lightened(0.02)], [1.0, ton.darkened(0.34)]])
	p.append(p[0])
	draw_polyline(p, Color("3a1812"), 9.0, true)
	draw_polyline(p, Color(OR, 0.85), 3.6, true)


# --- Papillons ---------------------------------------------------------------------------------------------------------------------------

## Projeté sur le rideau : on l'ajoute à ce qu'il y a derrière, le noir ne se voit donc pas.
func _papillon_fond() -> void:
	draw_rect(Rect2(0, 0, 2048, 2048), Color.BLACK)
	var c := Vector2(1024, 1000)
	var r := 900.0
	for g in 10:
		draw_circle(c, r * (0.95 - 0.09 * g), Color(0.9, 0.35, 0.25, 0.030), true, -1.0, true)
	for cote: float in [-1.0, 1.0]:
		for basse in [true, false]:
			var pts := PackedVector2Array()
			for p: Vector2 in (AILE_BASSE if basse else AILE_HAUTE):
				pts.append(c + Vector2(p.x * cote, p.y) * r)
			var contour := lisse(pts, true, 8)
			var coeur := c + Vector2(0.10 * cote, 0.07 if basse else 0.0) * r
			eventail(contour, coeur, [[0.0, Color("fff0c8")], [0.22, Color("ffb860")], [0.5, Color("d2543c") if not basse else Color("c2387a")], [0.82, Color("8a2452")], [1.0, Color("5a1840")]])
	papillon_trait(c, r, Color(1.0, 0.6, 0.2, 0.25), r * 0.045)
	papillon_trait(c, r, Color("ffc46a"), r * 0.020)
	papillon_trait(c, r, Color("fff2cc"), r * 0.008)
	for g in 6:
		draw_circle(c, r * 0.26 * (1.0 - g / 6.0), Color(1.0, 0.85, 0.5, 0.13), true, -1.0, true)


func _gravure() -> void:
	draw_rect(Rect2(0, 0, 1024, 1024), Color.BLACK)
	var c := Vector2(512, 510)
	for g in 8:
		draw_circle(c, 470.0 * (1.0 - g / 8.0), Color(1.0, 0.45, 0.12, 0.028), true, -1.0, true)
	papillon_trait(c, 450.0, Color(1.0, 0.45, 0.1, 0.20), 46.0)
	papillon_trait(c, 450.0, Color("ffa63c"), 20.0)
	papillon_trait(c, 450.0, Color("fff0bc"), 9.0)


# --- Bannière ------------------------------------------------------------------------------------------------------------------------------

func _banniere_prune() -> void:
	var l := 512.0
	var h := 1536.0
	var pointe := 1240.0
	for y in 40:
		var y0 := y / 40.0 * h
		var y1 := (y + 1) / 40.0 * h
		var m0 := l * 0.5 * clampf((y0 - pointe) / (h - 60.0 - pointe), 0.0, 1.0)
		var m1 := l * 0.5 * clampf((y1 - pointe) / (h - 60.0 - pointe), 0.0, 0.999)
		var a := Color("64123e").lerp(Color("3c0a34"), y / 40.0)
		var b := Color("64123e").lerp(Color("3c0a34"), (y + 1) / 40.0)
		if m0 < l * 0.5:
			draw_primitive([Vector2(m0, y0), Vector2(l - m0, y0), Vector2(l - m1, y1), Vector2(m1, y1)], [a, a, b, b], PackedVector2Array())
	for cote: float in [-1.0, 1.0]:           # frange du bas
		for k in 17:
			var x := l * 0.5 + cote * (l * 0.5 - 8.0) * k / 16.0
			var y := h - 60.0 - (h - 60.0 - pointe) * k / 16.0
			draw_line(Vector2(x, y - 14), Vector2(x, y + 52), Color("d99a3c"), 7.0, true)
	draw_polyline(PackedVector2Array([Vector2(26, 26), Vector2(l - 26, 26), Vector2(l - 26, pointe - 6), Vector2(l * 0.5, h - 98), Vector2(26, pointe - 6), Vector2(26, 26)]), Color("c98a34"), 9, true)
	draw_polyline(PackedVector2Array([Vector2(54, 56), Vector2(l - 54, 56), Vector2(l - 54, pointe - 24), Vector2(l * 0.5, h - 160), Vector2(54, pointe - 24), Vector2(54, 56)]), Color("8a5424"), 3, true)
	var x := func(v: float) -> float: return l * 0.5 + v
	draw_line(Vector2(l * 0.5, 60), Vector2(l * 0.5, 430), Color("d99a3c"), 5, true)
	draw_line(Vector2(l * 0.5, 830), Vector2(l * 0.5, 1330), Color("d99a3c"), 5, true)
	for cote: float in [-1.0, 1.0]:
		draw_polyline(lisse(PackedVector2Array([Vector2(x.call(0), 240), Vector2(x.call(60 * cote), 200), Vector2(x.call(110 * cote), 130), Vector2(x.call(170 * cote), 100)])), Color("d99a3c"), 5, true)
		draw_polyline(lisse(PackedVector2Array([Vector2(x.call(0), 330), Vector2(x.call(28 * cote), 300), Vector2(x.call(12 * cote), 268)])), Color("d99a3c"), 4, true)
		draw_polyline(lisse(PackedVector2Array([Vector2(x.call(0), 940), Vector2(x.call(52 * cote), 985), Vector2(x.call(90 * cote), 960)])), Color("d99a3c"), 4, true)
		draw_polyline(lisse(PackedVector2Array([Vector2(x.call(0), 1270), Vector2(x.call(70 * cote), 1190), Vector2(x.call(0), 1090)])), Color("d99a3c"), 5, true)
		draw_polyline(lisse(PackedVector2Array([Vector2(x.call(10 * cote), 1180), Vector2(x.call(110 * cote), 1120), Vector2(x.call(150 * cote), 1160)])), Color("d99a3c"), 4, true)
	papillon(Vector2(256, 640), 196, true)


## L'enseigne de l'entrée, sur la Grande Place : lettres de lumière sur fond prune.
func _enseigne_du_theatre() -> void:
	var t := Vector2(2048, 352)
	for k in 30:
		var u := k / 29.0
		draw_rect(Rect2(0, t.y * u * 0.5, t.x, t.y * (1.0 - u)), Color("2a0a2c").lerp(Color("5a1748"), u))
	draw_rect(Rect2(18, 18, t.x - 36, t.y - 36), Color("d99a3c"), false, 7.0)
	draw_rect(Rect2(38, 38, t.x - 76, t.y - 76), Color("8a5424"), false, 3.0)
	ecrire_neon("THÉÂTRE DES AILES", t * 0.5, 146, "georgiab.ttf")
	for c: float in [-1.0, 1.0]:
		papillon_trait(Vector2(t.x * 0.5 + c * 910.0, t.y * 0.5), 62.0, Color("ffcf78"), 7.0)


# --- Grille de lanterne -------------------------------------------------------------------------------------------------------------------------

func _moucharabieh() -> void:
	var t := Vector2(1024, 1536)
	for g in 34:                 # la flamme derrière la grille : blanche en bas, ambre sombre vers les bords
		var k := g / 33.0
		eventail(ovale(Vector2(512, lerpf(768, 1010, k)), lerpf(1000, 90, k), lerpf(1300, 120, k), 0.0, 40), Vector2(512, 1000), [[0.0, Color("a5480e").lerp(Color("ffdc8c"), smoothstep(0.05, 1.0, k))], [1.0, Color("8a380a").lerp(Color("ffcf74"), smoothstep(0.05, 1.0, k))]])
	var fer := Color("3a1a08")
	var clair := Color("9a5a20")
	for passe in 2:              # quadrilobes : des cercles qui se croisent
		var ton := [fer, clair][passe] as Color
		var l: float = [46.0, 12.0][passe]
		for j in 6:
			for i in 5:
				var c := Vector2(256.0 * i, 128.0 + 256.0 * j)
				draw_arc(c, 172.0, 0, TAU, 48, ton, l, true)
				draw_circle(c + Vector2(128, 128), l * 0.9, ton, true, -1.0, true)
		draw_polyline(lisse(PackedVector2Array([Vector2(70, 1520), Vector2(70, 560), Vector2(200, 330), Vector2(512, 90), Vector2(824, 330), Vector2(954, 560), Vector2(954, 1520)])), ton, l * 1.7, true)
	draw_rect(Rect2(0, 0, t.x, t.y), fer, false, 120.0)
	draw_rect(Rect2(34, 34, t.x - 68, t.y - 68), Color("b8742e"), false, 14.0)


# --- Fleurs et feuillage ---------------------------------------------------------------------------------------------------------------------------

func _planche() -> void:
	_epis(Vector2(512, 512))
	_pivoines(Vector2(1536, 512))
	_cosmos(Vector2(512, 1536))
	_fougere(Vector2(1536, 1536))


## Des épis de sauge violette, dressés.
func _epis(c: Vector2) -> void:
	for k in 46:
		var a := alea.randf_range(-PI * 0.92, -PI * 0.08)
		_feuille(c + Vector2(alea.randf_range(-250, 250), alea.randf_range(300, 480)), alea.randf_range(110, 190), a, Color("5a7a3a").lerp(Color("9a963e"), alea.randf() * 0.5), Color("1c2e1c"))
	for k in 9:
		var pied := c + Vector2(-320 + 80 * k + alea.randf_range(-24, 24), 490)
		var haut := c + Vector2(-400 + 100 * k + alea.randf_range(-40, 40), alea.randf_range(-480, -180))
		draw_line(pied, haut, Color("3c4a2a"), 9, true)
		var rose := alea.randf() < 0.3
		for i in 64:
			var t := pow(i / 63.0, 0.9)
			var p := pied.lerp(haut, lerpf(0.30, 1.0, t))
			var l := lerpf(66.0, 10.0, t)
			var ton := (Color("d860c8") if rose else Color("a24ae0")).lerp(Color("6a2ab8"), alea.randf() * 0.7)
			var q := p + Vector2(alea.randf_range(-1, 1) * l, alea.randf_range(-14, 14))
			for m in 2:
				_petale_simple(q, lerpf(34.0, 15.0, t), alea.randf_range(-PI, 0.0), ton.lightened(0.22), ton.darkened(0.25))


func _petale_simple(c: Vector2, r: float, ang: float, clair: Color, sombre: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(0, 0), Vector2(0.4, 0.42), Vector2(0.95, 0.36), Vector2(1.05, 0.0), Vector2(0.95, -0.36), Vector2(0.4, -0.42)]:
		p.append(c + (q * r).rotated(ang))
	eventail(lisse(p, true, 3), c + Vector2(r * 0.6, 0).rotated(ang), [[0.0, clair], [1.0, sombre]])


## De grosses pivoines blanches et roses.
func _pivoines(c: Vector2) -> void:
	for k in 80:
		var a := alea.randf_range(-PI, 0.0)
		_feuille(c + Vector2(cos(a) * alea.randf_range(40, 330), 330 + sin(a) * alea.randf_range(40, 440)), alea.randf_range(130, 210), a + alea.randf_range(-0.9, 0.9), Color("567a3c").lerp(Color("98923c"), alea.randf() * 0.4), Color("16281a"))
	for f: Vector4 in [Vector4(-250, 110, 170, 0.7), Vector4(230, 160, 180, 0.2), Vector4(-20, 250, 180, 0.9), Vector4(-130, -150, 185, 0.1), Vector4(170, -130, 190, 0.5)]:
		var o := c + Vector2(f.x, f.y)
		var bord := Color("f0d8ec").lerp(Color("e89ad0"), f.w)
		var coeur := Color("fff6e8").lerp(Color("ffd8e4"), f.w)
		for anneau in 7:
			var q := anneau / 6.0
			var n := int(lerpf(17.0, 6.0, q))
			for i in n:
				var a := TAU * (i + 0.5 * (anneau % 2) + alea.randf_range(-0.2, 0.2)) / n
				var r := f.z * lerpf(1.0, 0.28, q)
				var ton := bord.lerp(coeur, q)
				var p := PackedVector2Array()
				for u: Vector2 in [Vector2(0, 0), Vector2(0.35, 0.34), Vector2(0.80, 0.42), Vector2(1.02, 0.22), Vector2(0.95, 0.0), Vector2(1.03, -0.24), Vector2(0.80, -0.42), Vector2(0.35, -0.34)]:
					p.append(o + (u * r).rotated(a) + Vector2(0, -20.0 * q))
				eventail(lisse(p, true, 3), o + Vector2(r * 0.72, 0).rotated(a), [[0.0, ton.lightened(0.25)], [0.7, ton], [1.0, ton.darkened(0.26)]])


## Fleurs simples, violettes et rose pâle, dans un feuillage sombre.
func _cosmos(c: Vector2) -> void:
	for k in 150:
		var a := alea.randf_range(-PI, 0.0)
		var d := alea.randf_range(30, 430)
		_feuille(c + Vector2(cos(a) * d * 1.02, 400 + sin(a) * d * 1.6), alea.randf_range(90, 160), a + alea.randf_range(-0.8, 0.8), Color("4e7034").lerp(Color("a0983e"), alea.randf() * 0.4), Color("14261a"))
	var tons := [[Color("a45ce8"), Color("5a24b4")], [Color("8a4ade"), Color("46209a")], [Color("ffd0ee"), Color("dc82c4")], [Color("c86ae6"), Color("7a2ab0")], [Color("b04ad0"), Color("641e90")]]
	for passe in 2:
		for k in [40, 34][passe]:
			var a := alea.randf_range(-PI, 0.0)
			var d := sqrt(alea.randf()) * 430.0
			var ton: Array = tons[alea.randi() % 5]
			var ombre := 0.34 - 0.32 * passe
			_fleur(c + Vector2(cos(a) * d, 330 + sin(a) * d * 1.6), alea.randf_range(58, 92), alea.randf() * TAU, (ton[0] as Color).darkened(ombre), (ton[1] as Color).darkened(ombre), Color("ffc84a").darkened(ombre), 6 if k % 2 else 7)


## Buisson de fougères : des frondes en gerbe, plus claires au bout.
func _fougere(c: Vector2) -> void:
	# Un buisson touffu : des rameaux en éventail, feuilles larges, du sombre au cœur vers le doré au bord.
	for passe in 4:
		for k in 15:
			var a := lerpf(-PI * 1.04, PI * 0.04, (k + alea.randf()) / 15.0)
			var long := alea.randf_range(360, 560) + 105.0 * (3 - passe) * absf(sin(a)) * 0.9
			var pied := c + Vector2(alea.randf_range(-150, 150), 440)
			var bout := pied + Vector2(cos(a) * long * 0.92, sin(a) * long * 1.18)
			var m := pied.lerp(bout, 0.55) + Vector2(alea.randf_range(-40, 40), -70)
			var avant := pied
			for i in range(1, 15):
				var t := i / 14.0
				var p := pied.lerp(m, t).lerp(m.lerp(bout, t), t)
				draw_line(avant, p, Color("2c3a1c"), 7.0 * (1.1 - t), true)
				var dir := (p - avant).angle()
				avant = p
				if t < 0.25:
					continue
				var cote := 1.0 if i % 2 == 0 else -1.0
				var clair := Color("37552a").lerp(Color("a89a42"), clampf(pow(t, 1.8) * (0.25 + 0.22 * passe) + alea.randf_range(-0.10, 0.12), 0.0, 1.0))
				_feuille(p, alea.randf_range(84, 150) * (1.05 - 0.35 * t), dir + cote * alea.randf_range(0.45, 1.15), clair, clair.darkened(0.58))
			_feuille(avant, alea.randf_range(90, 140), (bout - m).angle(), Color("7f8a3c"), Color("33441f"))


## Contour d'un ovale : demi-largeur, demi-hauteur, tourné de `a`.
static func ovale(c: Vector2, l: float, h: float, a := 0.0, n := 32) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		p.append(c + Vector2(cos(TAU * i / n) * l, sin(TAU * i / n) * h).rotated(a))
	return p
