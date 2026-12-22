class_name Carte
extends Control
## La carte de la place, dessinée d'après le plan. Toucher un endroit y envoie le joueur à pied.

signal destination(p: Vector3)

const ZONE := Rect2(-27.0, -34.0, 54.0, 68.0)       # mètres montrés (x, z)

var joueur: Joueur
var foule: Foule
var envol: Envol


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _echelle() -> float:
	return minf(size.x / ZONE.size.x, size.y / ZONE.size.y)


func _vers(p: Vector2) -> Vector2:
	return size * 0.5 + (p - ZONE.get_center()) * _echelle()


func _gui_input(e: InputEvent) -> void:
	var m := e as InputEventMouseButton
	if m and m.pressed and m.button_index == MOUSE_BUTTON_LEFT:
		var p := (m.position - size * 0.5) / _echelle() + ZONE.get_center()
		if Plan.dans_la_place(p, 1.2):
			accept_event()
			destination.emit(Vector3(p.x, 0, p.y))


func _draw() -> void:
	var e := _echelle()
	draw_rect(Rect2(Vector2.ZERO, size), Color("3a2a63"))
	# Canal, puis place.
	draw_colored_polygon(_contour(3.4), Color("5b62b8"))
	draw_colored_polygon(_contour(0.0), Color("8d7391"))
	draw_polyline(_ferme(_contour(0.0)), Color("ecc48e"), 3.0, true)
	for v: Array[Vector2] in [Plan.VIADUC_GAUCHE, Plan.VIADUC_DROIT]:
		var p := PackedVector2Array()
		for i in 21:
			p.append(_vers(Plan.viaduc(v, i / 20.0)[0]))
		draw_polyline(p, Color("e9d3cf"), 3.6 * e, true)
		draw_polyline(p, Color("c99c86"), 0.4 * e, true)
	# Palais : terrasse, toit et ses deux ailes.
	var c := Vector2(Plan.AXE_PALAIS, Plan.Z_FACADE - 2.5)
	for s: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([_vers(c + Vector2(2.0 * s, 0.5)), _vers(c + Vector2(15.0 * s, -3.5)), _vers(c + Vector2(19.0 * s, 0.5)), _vers(c + Vector2(9.0 * s, 3.0))]), Color("e2772e"))
		draw_polyline(PackedVector2Array([_vers(c + Vector2(2.0 * s, 0.5)), _vers(c + Vector2(15.0 * s, -3.5)), _vers(c + Vector2(19.0 * s, 0.5))]), Color("fff0e4"), 3.0, true)
	draw_circle(_vers(c), 3.6 * e, Color("f4e4e6"), true, -1.0, true)
	draw_circle(_vers(c), 1.5 * e, Color("f7a63a"), true, -1.0, true)
	# Fontaine et filets d'or.
	for r: float in [14.9, 12.7, 8.75]:
		draw_arc(_vers(Vector2.ZERO), r * e, 0, TAU, 72, Color("e9b868", 0.7), 1.5, true)
	draw_circle(_vers(Vector2.ZERO), Plan.FONTAINE_MARCHE * e, Color("f0dccb"), true, -1.0, true)
	draw_circle(_vers(Vector2.ZERO), (Plan.FONTAINE_BASSIN - 0.5) * e, Color("9f9cf0"), true, -1.0, true)
	draw_circle(_vers(Vector2.ZERO), 2.4 * e, Color("8a5a48"), true, -1.0, true)
	for m: Array in Plan.MASSIFS:
		var a := deg_to_rad(m[4])
		var d: Vector2 = Vector2(cos(a), -sin(a)) * float(m[2])
		draw_line(_vers(Vector2(m[0], m[1]) - d), _vers(Vector2(m[0], m[1]) + d), Color("b04fd0"), m[3] * 2.0 * e, true)
	for b in Plan.BANCS:
		var d := Vector2(cos(deg_to_rad(b.z)), -sin(deg_to_rad(b.z)))
		draw_line(_vers(Vector2(b.x, b.y) - d), _vers(Vector2(b.x, b.y) + d), Color("7a4526"), 0.6 * e, true)
	for a in Plan.ARBRES:
		draw_circle(_vers(Vector2(a.x, a.y)), 2.3 * a.z * e, Color("d68be8", 0.92), true, -1.0, true)
	for l in Plan.LAMPES:
		draw_circle(_vers(Vector2(l.x, l.y)), 0.45 * e, Color("ffd98a"), true, -1.0, true)
	if envol:
		for p in envol.presents():
			var q := _vers(Vector2(p.x, p.z))
			for s: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([q, q + Vector2(6.0 * s, -6), q + Vector2(7.0 * s, 0), q + Vector2(4.0 * s, 5)]), Color("ffd24a"))
	if foule:
		for h in foule.habitants:
			draw_circle(_vers(Vector2(h.position.x, h.position.z)), 3.6, Color("2a1236"), true, -1.0, true)
			draw_circle(_vers(Vector2(h.position.x, h.position.z)), 2.5, Color("fbe7f6"), true, -1.0, true)
	if joueur and joueur.perso:
		var q := _vers(Vector2(joueur.position.x, joueur.position.z))
		var d := Vector2(sin(joueur.perso.rotation.y), cos(joueur.perso.rotation.y))
		var o := d.orthogonal()
		draw_circle(q, 13, Color("2a1236", 0.8), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([q + d * 12, q - d * 7 + o * 8, q - d * 3, q - d * 7 - o * 8]), Color("ffb52e"))


func _contour(plus: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 72:
		var a := TAU * i / 72.0
		var rz := Plan.BORD_Z_PALAIS if sin(a) < 0.0 else Plan.BORD_Z_JARDIN
		p.append(_vers(Vector2(cos(a) * (Plan.BORD_X + plus), sin(a) * (rz + plus))))
	return p


func _ferme(p: PackedVector2Array) -> PackedVector2Array:
	p.append(p[0])
	return p
