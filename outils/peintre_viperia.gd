class_name PeintreViperia
extends Peintre
## Dessine les images de la Forêt de Vipéria : glycines, feuilles de nuit, lys violets, herbes, fougères, lierre, et les
## trois lunes du chaudron.

const IMAGES := {"feuillage_viperia": [1024, 1024, 2, true], "herbes_viperia": [1024, 1024, 2, true], "trois_lunes": [768, 256, 2, true], "croissant": [256, 256, 2, true]}


func _draw() -> void:
	alea.seed = hash(sujet)
	match sujet:
		"feuillage_viperia":
			_glycine(Vector2(512, 0))
			_rameau_de_nuit(Vector2(1536, 512))
			_touffe_de_lys(Vector2(512, 1536))
			_buisson_de_nuit(Vector2(1536, 1536))
		"herbes_viperia":
			_lierre(Vector2(512, 14))
			_fougere(Vector2(1536, 1000))
			_herbes(Vector2(512, 2034))
			_brin_de_lierre(Vector2(1536, 1536))
		"trois_lunes": _trois_lunes()
		"croissant":
			draw_colored_polygon(PeintreArcade.croissant(Vector2(256, 256), 200.0, 92.0, 176.0), Color.WHITE)


# --- Glycine ----------------------------------------------------------------------------------------------------------------

## Une longue grappe : des fleurs rondes serrées en haut, des boutons au bout.
func _glycine(h: Vector2) -> void:
	draw_line(h + Vector2(0, 0), h + Vector2(6, 985), Color("3a2c48"), 8, true)
	for passe in 3:
		for k in [70, 95, 80][passe]:
			var t := pow(alea.randf(), 0.90)
			var y := 24.0 + 950.0 * t
			var l := 150.0 * pow(1.0 - t, 0.50) + 10.0
			var x := alea.randf_range(-1.0, 1.0) * l
			var r := lerpf(66.0, 20.0, t)
			var ton := Color("a25fe0").lerp(Color("7a35c0"), alea.randf()).lerp(Color("e6b4ff"), 0.22 * passe)
			_fleur_de_glycine(h + Vector2(x, y), r, ton.darkened(0.42 - 0.20 * passe + 0.15 * absf(x) / 180.0))


func _fleur_de_glycine(c: Vector2, r: float, ton: Color) -> void:
	var a := PI * 0.5 + alea.randf_range(-0.6, 0.6)
	for q: Array in [[-1.15, 1.0], [1.15, 1.0], [0.0, 0.9], [-0.5, 0.75], [0.5, 0.75]]:
		var p := PackedVector2Array()
		for b: Vector2 in [Vector2(0, 0), Vector2(0.35, 0.42), Vector2(0.86, 0.40), Vector2(1.06, 0.0), Vector2(0.86, -0.40), Vector2(0.35, -0.42)]:
			p.append(c + (b * r * float(q[1])).rotated(a + float(q[0])))
		eventail(lisse(p, true, 4), c + Vector2(r * 0.62, 0).rotated(a + float(q[0])), [[0.0, ton.lightened(0.34)], [0.65, ton], [1.0, ton.darkened(0.30)]])
	draw_circle(c, r * 0.16, Color("ffe9b8", 0.8), true, -1.0, true)


# --- Feuilles ----------------------------------------------------------------------------------------------------------------

## Une feuille en pointe, à nervure claire.
func _feuille_fine(c: Vector2, long: float, ang: float, clair: Color, sombre: Color, large := 0.30) -> void:
	var p := PackedVector2Array()
	for cote: float in [1.0, -1.0]:
		for k in 9:
			var t := k / 8.0 if cote > 0.0 else 1.0 - k / 8.0
			p.append(c + (Vector2(t, cote * large * pow(sin(PI * pow(t, 0.80)), 0.9)) * long).rotated(ang))
	eventail(p, c + Vector2(long * 0.45, long * 0.05).rotated(ang), [[0.0, clair], [0.55, clair.lerp(sombre, 0.4)], [1.0, sombre]])
	draw_line(c, c + Vector2(long * 0.96, 0).rotated(ang), clair.lightened(0.22), long * 0.018, true)
	for k in range(1, 5):
		for cote: float in [1.0, -1.0]:
			var a := c + Vector2(long * (0.12 + 0.17 * k), 0).rotated(ang)
			draw_line(a, a + Vector2(long * 0.15, long * 0.13 * cote).rotated(ang), Color(clair.lightened(0.12), 0.6), long * 0.010, true)


## Le rameau qui pend en haut de l'image : des feuilles presque noires, une lumière violette sur le bord.
func _rameau_de_nuit(c: Vector2) -> void:
	for branche in 2:
		var d := Vector2(-470, -400 + 330 * branche)
		var tige := lisse(PackedVector2Array([c + d, c + d + Vector2(300, 90), c + d + Vector2(600, 260), c + d + Vector2(860, 520)]), false, 12)
		draw_polyline(tige, Color("221722"), 13, true)
		for k in 17:
			var i := int((k + 0.6) / 17.0 * (tige.size() - 2))
			var axe := (tige[i + 1] - tige[i]).angle()
			var a := axe + (1.0 if k % 2 else -1.0) * alea.randf_range(0.5, 1.25)
			var nuit := alea.randf()
			_feuille_fine(tige[i], alea.randf_range(190, 280) * (1.0 - 0.25 * k / 17.0), a, Color("46552f").lerp(Color("5a5058"), nuit * 0.7), Color("161c10").lerp(Color("241f28"), nuit), 0.27)


func _buisson_de_nuit(c: Vector2) -> void:
	for passe in 4:
		for k in [120, 120, 100, 70][passe]:
			var a := alea.randf() * TAU
			var d: float = sqrt(alea.randf()) * [430.0, 400.0, 350.0, 280.0][passe] * (0.84 + 0.16 * sin(a * 5.0))
			var p := c + Vector2(cos(a), sin(a) * 0.92) * d + Vector2(4, -20) * passe
			var ton := Color("16211a").lerp(Color("4a6238"), 0.10 + 0.28 * passe).lerp(Color("5c4a78"), 0.18 * alea.randf())
			_feuille_fine(p, alea.randf_range(86, 150), a + alea.randf_range(-1.0, 1.0), ton.lightened(0.10), ton.darkened(0.55), 0.30)


# --- Lys ---------------------------------------------------------------------------------------------------------------------

## Un lys violet en étoile, vu d'un peu au-dessus : six pétales pointus, plus clairs au bord. `aplati` : la perspective.
func lys(c: Vector2, r: float, tourne: float, aplati := 0.8, ombre := 0.0) -> void:
	for passe in 2:
		for k in 3:
			var a := tourne + TAU * (k + 0.5 * passe) / 3.0 + alea.randf_range(-0.06, 0.06)
			var p := PackedVector2Array()
			var large := 0.27 if passe == 0 else 0.33
			for cote: float in [1.0, -1.0]:
				for i in 9:
					var t := i / 8.0 if cote > 0.0 else 1.0 - i / 8.0
					var q := Vector2(t, cote * large * pow(sin(PI * pow(t, 0.92)), 0.85)).rotated(a) * r
					p.append(c + Vector2(q.x, q.y * aplati))
			var m := Vector2(0.55, 0).rotated(a) * r
			var ton := (Color("a94fd8") if passe == 0 else Color("c069ea")).darkened(ombre)
			eventail(p, c + Vector2(m.x, m.y * aplati), [[0.0, ton.lightened(0.10)], [0.6, ton], [0.92, ton.lightened(0.28)], [1.0, ton.lightened(0.42)]])
			for n in 3:
				var fin := Vector2(0.86, (n - 1) * 0.10).rotated(a) * r
				draw_line(c, c + Vector2(fin.x, fin.y * aplati), Color(Color("6a2392").darkened(ombre), 0.55), r * 0.020, true)
			var fond := Vector2(0.34, 0).rotated(a) * r
			draw_line(c, c + Vector2(fond.x, fond.y * aplati), Color(Color("571a7c").darkened(ombre), 0.6), r * 0.09, true)
	for k in 6:
		var a := tourne + 0.3 + TAU * k / 6.0
		var bout := c + Vector2(cos(a), sin(a) * aplati) * r * 0.30
		draw_line(c, bout, Color("f0c8ff").darkened(ombre), r * 0.022, true)
		draw_circle(bout, r * 0.042, Color("ffe2a0").darkened(ombre), true, -1.0, true)


func _touffe_de_lys(c: Vector2) -> void:
	for k in 90:
		var a := alea.randf_range(-PI, 0.0)
		var d := alea.randf_range(40, 420)
		var ton := Color("1c2a1c").lerp(Color("48603a"), alea.randf())
		_feuille_fine(c + Vector2(cos(a) * d * 0.95, 430 + sin(a) * d * 1.70), alea.randf_range(130, 220), a + alea.randf_range(-0.9, 0.9), ton, ton.darkened(0.6), 0.20)
	for passe in 2:
		for k in [15, 14][passe]:
			var a := alea.randf_range(-PI, 0.0)
			var d := sqrt(alea.randf()) * 400.0
			lys(c + Vector2(cos(a) * d, 330 + sin(a) * d * 1.70), alea.randf_range(88, 140), alea.randf() * TAU, alea.randf_range(0.62, 1.0), 0.40 - 0.36 * passe)


# --- Herbes, fougères, lierre -----------------------------------------------------------------------------------------------------

func _herbes(pied: Vector2) -> void:
	for k in 74:
		var x := alea.randf_range(-1.0, 1.0)
		var h := alea.randf_range(420, 980) * (1.0 - 0.35 * absf(x))
		var de := pied + Vector2(x * 210.0, 0)
		var vers := de + Vector2(x * 240.0 + alea.randf_range(-110, 110), -h)
		var milieu := de.lerp(vers, 0.5) + Vector2(-x * 90.0, -h * 0.13)
		var ton := Color("1b2a20").lerp(Color("5d7a48"), alea.randf()).lerp(Color("6a5a8c"), 0.35 * alea.randf())
		var l := alea.randf_range(9, 17)
		var gauche := PackedVector2Array()
		var droite := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			var p := de.lerp(milieu, t).lerp(milieu.lerp(vers, t), t)
			var e := l * (1.0 - t * t) + 0.6
			gauche.append(p - Vector2(e, 0))
			droite.append(p + Vector2(e, 0))
		for i in 12:
			var bas := ton.darkened(0.6 * (1.0 - i / 12.0))
			var haut := ton.darkened(0.6 * (1.0 - (i + 1) / 12.0))
			draw_primitive([gauche[i], droite[i], droite[i + 1], gauche[i + 1]], [bas.lightened(0.10), bas, haut, haut.lightened(0.10)], PackedVector2Array())


func _fougere(pied: Vector2) -> void:
	for f in 9:
		var x := lerpf(-1.0, 1.0, f / 8.0)
		var h := 900.0 * (1.0 - 0.42 * absf(x))
		var tige := lisse(PackedVector2Array([pied, pied + Vector2(x * 170, -h * 0.45), pied + Vector2(x * 360, -h * 0.82), pied + Vector2(x * 470, -h * 0.90 + 130 * absf(x))]), false, 9)
		var ton := Color("24382a").lerp(Color("55744a"), alea.randf_range(0.2, 1.0))
		draw_polyline(tige, ton.darkened(0.4), 7, true)
		for i in range(2, tige.size() - 1):
			var t := float(i) / tige.size()
			var axe := (tige[i + 1] - tige[i]).angle()
			for cote: float in [1.0, -1.0]:
				_feuille_fine(tige[i], 150.0 * pow(sin(PI * (0.10 + 0.86 * t)), 0.8), axe + cote * 1.10, ton.darkened(0.15 * cote), ton.darkened(0.6), 0.16)


## Du lierre qui retombe d'une arche.
func _lierre(h: Vector2) -> void:
	for brin in 5:
		var x := lerpf(-430, 430, (brin + 0.5) / 5.0)
		var long := alea.randf_range(520, 960)
		var tige := lisse(PackedVector2Array([h + Vector2(x, 0), h + Vector2(x + alea.randf_range(-60, 60), long * 0.35), h + Vector2(x + alea.randf_range(-70, 70), long * 0.7), h + Vector2(x + alea.randf_range(-60, 60), long)]), false, 8)
		draw_polyline(tige, Color("1e1a18"), 6, true)
		for k in int(long / 30.0):
			var i := int((k + 0.5) / (long / 30.0) * (tige.size() - 2))
			var ton := Color("222f1c").lerp(Color("5e7340"), alea.randf()).lerp(Color("574878"), 0.18 * alea.randf())
			_feuille_de_lierre(tige[i] + Vector2(alea.randf_range(-66, 66), alea.randf_range(-20, 20)), alea.randf_range(62, 104), PI * 0.5 + alea.randf_range(-0.9, 0.9), ton)


## Quelques grandes feuilles, pour ce que l'on voit de près.
func _brin_de_lierre(c: Vector2) -> void:
	var tige := lisse(PackedVector2Array([c + Vector2(-60, -500), c + Vector2(60, -220), c + Vector2(-50, 120), c + Vector2(40, 470)]), false, 8)
	draw_polyline(tige, Color("241d18"), 12, true)
	for k in 13:
		var i := int((k + 0.5) / 13.0 * (tige.size() - 2))
		var cote := 1.0 if k % 2 else -1.0
		var ton := Color("25331e").lerp(Color("6b8248"), alea.randf())
		_feuille_de_lierre(tige[i] + Vector2(cote * alea.randf_range(120, 250), alea.randf_range(-40, 40)), alea.randf_range(120, 175), PI * 0.5 - cote * alea.randf_range(0.2, 0.9), ton)


func _feuille_de_lierre(c: Vector2, r: float, ang: float, ton: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.55, 0.0), Vector2(-0.75, 0.55), Vector2(-0.10, 0.52), Vector2(0.15, 0.85), Vector2(0.45, 0.35), Vector2(1.15, 0.0), Vector2(0.45, -0.35), Vector2(0.15, -0.85), Vector2(-0.10, -0.52), Vector2(-0.75, -0.55)]:
		p.append(c + (q * r).rotated(ang))
	eventail(p, c, [[0.0, ton.lightened(0.12)], [0.7, ton], [1.0, ton.darkened(0.55)]])
	for a: float in [0.0, 1.1, -1.1]:
		draw_line(c + Vector2(-r * 0.4, 0).rotated(ang), c + Vector2(r * 0.8, 0).rotated(ang + a * 0.6), Color(ton.lightened(0.28), 0.55), r * 0.045, true)


# --- Le signe des trois lunes ------------------------------------------------------------------------------------------------------

func _trois_lunes() -> void:
	var c := Vector2(768, 256)
	draw_circle(c, 168.0, Color("f2c8d8"), true, -1.0, true)
	for k in 46:                               # les mers de la pleine lune
		var a := alea.randf() * TAU
		var d := sqrt(alea.randf()) * 140.0
		draw_circle(c + Vector2(cos(a), sin(a)) * d, alea.randf_range(8, 34), Color("a5729a", 0.22), true, -1.0, true)
	for cote: float in [-1.0, 1.0]:
		var p := PackedVector2Array()
		for i in 25:
			var a := lerpf(-1.25, 1.25, i / 24.0)
			p.append(c + Vector2(cote * (290.0 + cos(a) * 190.0), sin(a) * 186.0))
		for i in 25:
			var a := lerpf(1.02, -1.02, i / 24.0)
			p.append(c + Vector2(cote * (222.0 + cos(a) * 150.0), sin(a) * 207.0))
		draw_colored_polygon(p, Color("eebfd2"))
