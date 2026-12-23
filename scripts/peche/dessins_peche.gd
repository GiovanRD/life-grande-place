class_name DessinsPeche
extends Control
## Les petits dessins de l'écran de pêche : hameçon, cannes, appâts et silhouette de poisson. Un seul dessin par nœud, ou les
## fonctions `tracer_…` pour qui dessine lui-même.

var quoi := ""
var lequel := 0
var echelle := 1.0


## `quoi` : hamecon, canne (lequel : son numéro), appat (lequel : sorte + 3 × qualité) ou poisson.
static func creer(quoi_: String, lequel_: int, centre: Vector2, k: float) -> DessinsPeche:
	var d := DessinsPeche.new()
	d.quoi = quoi_
	d.lequel = lequel_
	d.echelle = k
	d.position = centre
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d


func changer(i: int) -> void:
	lequel = i
	queue_redraw()


func _draw() -> void:
	match quoi:
		"hamecon": tracer_hamecon(self, Vector2.ZERO, echelle, Color("ffe2ac"))
		"canne": tracer_canne(self, lequel, Vector2.ZERO, echelle)
		"appat": tracer_appat(self, lequel, Vector2.ZERO, echelle)
		"poisson": tracer_poisson(self, Vector2.ZERO, echelle, Color("ffd98a"))


static func tracer_hamecon(sur: CanvasItem, c: Vector2, k: float, couleur: Color, casse := false) -> void:
	var p := PackedVector2Array([Vector2(4, -13), Vector2(4, 4)])
	for i in 10:
		var a := PI * i / 9.0
		p.append(Vector2(-4.0 + 8.0 * cos(a), 4.0 + 8.0 * sin(a)))
	p.append(Vector2(-12, -2))
	for i in p.size():
		p[i] = c + p[i] * k
	sur.draw_polyline(p, couleur, 3.2 * k, true)
	sur.draw_polyline(PackedVector2Array([c + Vector2(-12, -2) * k, c + Vector2(-6.5, 1.5) * k]), couleur, 2.6 * k, true)
	sur.draw_arc(c + Vector2(4, -16) * k, 3.2 * k, 0, TAU, 14, couleur, 2.2 * k, true)
	if casse:
		sur.draw_line(c + Vector2(-14, -14) * k, c + Vector2(12, 14) * k, Color("ff5a4a"), 3.4 * k, true)


static func tracer_canne(sur: CanvasItem, i: int, c: Vector2, k: float) -> void:
	var f := Cannes.CANNES[i]
	var teinte: Color = f["teinte"]
	var bas := c + Vector2(-17, 17) * k
	var haut := c + Vector2(15, -18) * k
	sur.draw_line(bas, bas.lerp(haut, 0.36), Color("e8b98a"), 6.0 * k, true)
	sur.draw_line(bas.lerp(haut, 0.36), haut, teinte.lightened(0.15), 3.6 * k, true)
	sur.draw_line(bas.lerp(haut, 0.33), bas.lerp(haut, 0.40), Color("ffd98a"), 7.0 * k, true)
	sur.draw_circle(bas.lerp(haut, 0.24) + Vector2(5, 5) * k, 4.6 * k, Color("ffd98a"), true, -1.0, true)
	sur.draw_circle(bas.lerp(haut, 0.24) + Vector2(5, 5) * k, 2.0 * k, Color("7a3f28"), true, -1.0, true)
	var fil := PackedVector2Array()
	for j in 9:
		var t := j / 8.0
		fil.append(haut + Vector2(3.0 * sin(t * PI), 27.0 * t) * k)
	sur.draw_polyline(fil, Color(f["fil"], 0.85), 1.4 * k, true)
	sur.draw_circle(fil[8], 2.6 * k, Color("ff6a4a"), true, -1.0, true)


static func tracer_appat(sur: CanvasItem, i: int, c: Vector2, k: float) -> void:
	@warning_ignore("integer_division")
	var qualite := i / 3
	var teinte: Color = Cannes.APPATS[i % 3]["teinte"]
	var clair := teinte.lerp(Color.WHITE, 0.5)
	if qualite > 0:                                            # de choix : un halo ; royal : une couronne d'éclats
		sur.draw_circle(c, 19.0 * k, Color(Color("ffd98a"), 0.16 * qualite), true, -1.0, true)
		sur.draw_arc(c, 19.0 * k, 0, TAU, 32, Color("ffd98a", 0.45 * qualite), 1.6 * k, true)
	match i % 3:
		0:                                                     # le ver luisant
			var p := PackedVector2Array()
			for j in 13:
				var t := j / 12.0
				p.append(c + Vector2(-13.0 + 26.0 * t, 6.0 * sin(t * TAU * 1.1)) * k)
			sur.draw_polyline(p, teinte.darkened(0.25), 9.0 * k, true)
			sur.draw_polyline(p, teinte, 6.0 * k, true)
			for j in [2, 5, 8]:
				sur.draw_circle(p[j], 2.0 * k, clair, true, -1.0, true)
			sur.draw_circle(p[12], 6.0 * k, Color("f6ffc4"), true, -1.0, true)
		1:                                                     # la mouche de soie
			for s: float in [-1.0, 1.0]:
				for bas in 2:
					var aile := PackedVector2Array()
					for j in 15:
						var a := TAU * j / 14.0
						aile.append(c + Vector2(s * (7.5 + 6.5 * cos(a)), (-6.0 if bas == 0 else 4.0) + 5.0 * sin(a)) * k)
					sur.draw_colored_polygon(aile, Color(clair, 0.85) if bas == 0 else Color(teinte, 0.85))
			sur.draw_line(c + Vector2(0, -9) * k, c + Vector2(0, 11) * k, teinte.darkened(0.4), 4.6 * k, true)
			sur.draw_circle(c + Vector2(0, -10) * k, 3.4 * k, Color("ffd98a"), true, -1.0, true)
		2:                                                     # le vairon d'argent
			tracer_poisson(sur, c, 0.78 * k, teinte)
			sur.draw_line(c + Vector2(-8, -1.5) * k, c + Vector2(6, -1.5) * k, clair, 2.0 * k, true)


## Un poisson de profil, la tête à gauche ; environ 48 x 24 à l'échelle 1.
static func tracer_poisson(sur: CanvasItem, c: Vector2, k: float, couleur: Color) -> void:
	var p := PackedVector2Array()
	for j in 17:
		var t := j / 16.0
		p.append(Vector2(-22.0 + 34.0 * t, -10.5 * pow(sin(PI * pow(t, 0.70)), 0.85)))
	p.append(Vector2(24, -10))
	p.append(Vector2(19, 0))
	p.append(Vector2(24, 10))
	for j in 16:
		var t := 1.0 - (j + 1) / 16.0
		p.append(Vector2(-22.0 + 34.0 * t, 10.5 * pow(sin(PI * pow(t, 0.70)), 0.85) if t > 0.0 else 0.0))
	p.remove_at(p.size() - 1)
	for j in p.size():
		p[j] = c + p[j] * k
	sur.draw_colored_polygon(p, couleur)
	sur.draw_polyline(p, couleur.lightened(0.35), 1.2 * k, true)
	sur.draw_circle(c + Vector2(-14, -2.5) * k, 2.4 * k, Color("2a1030"), true, -1.0, true)
