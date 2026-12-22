class_name Carte
extends Control
## La carte du lieu où l'on est, dessinée d'après son plan. Toucher un endroit y envoie le joueur à pied.

signal destination(p: Vector3)

const ZONES := {"place": Rect2(-27.0, -34.0, 54.0, 68.0), "lac": Rect2(-50.0, -48.0, 100.0, 102.0)}       # mètres montrés (x, z)

var lieu: Lieu
var joueur: Joueur
var foule: Foule
var envol: Envol
var autres := {}                       # les autres joueurs du salon : numéro -> JoueurDistant


## La même carte, pour l'afficher dans un panneau.
func copie() -> Carte:
	var c := Carte.new()
	c.lieu = lieu
	c.joueur = joueur
	c.foule = foule
	c.envol = envol
	c.autres = autres
	return c


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _echelle() -> float:
	var z: Rect2 = ZONES[lieu.id]
	return minf(size.x / z.size.x, size.y / z.size.y)


func _vers(p: Vector2) -> Vector2:
	return size * 0.5 + (p - (ZONES[lieu.id] as Rect2).get_center()) * _echelle()


func _gui_input(e: InputEvent) -> void:
	var m := e as InputEventMouseButton
	if m and m.pressed and m.button_index == MOUSE_BUTTON_LEFT:
		var p := (m.position - size * 0.5) / _echelle() + (ZONES[lieu.id] as Rect2).get_center()
		if lieu.id == "lac" and not lieu.atteignable(p):       # l'allée est étroite : on accepte un doigt un peu à côté
			var q := lieu.borner(p)
			if q.distance_to(p) < 3.5:
				p = q
		if lieu.atteignable(p):
			accept_event()
			destination.emit(Vector3(p.x, lieu.sol(p), p.y))


func _draw() -> void:
	if not is_instance_valid(lieu):
		return
	if lieu.id == "lac":
		_dessiner_lac()
	else:
		_dessiner_place()
	_dessiner_passage()
	_dessiner_gens()


# --- La Grande Place -----------------------------------------------------------------------------------------------------------------

func _dessiner_place() -> void:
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
	_rond(c, 3.6, Color("f4e4e6"))
	_rond(c, 1.5, Color("f7a63a"))
	# Fontaine et filets d'or.
	for r: float in [14.9, 12.7, 8.75]:
		draw_arc(_vers(Vector2.ZERO), r * e, 0, TAU, 72, Color("e9b868", 0.7), 1.5, true)
	_rond(Vector2.ZERO, Plan.FONTAINE_MARCHE, Color("f0dccb"))
	_rond(Vector2.ZERO, Plan.FONTAINE_BASSIN - 0.5, Color("9f9cf0"))
	_rond(Vector2.ZERO, 2.4, Color("8a5a48"))
	for m: Array in Plan.MASSIFS:
		var a := deg_to_rad(m[4])
		var d: Vector2 = Vector2(cos(a), -sin(a)) * float(m[2])
		draw_line(_vers(Vector2(m[0], m[1]) - d), _vers(Vector2(m[0], m[1]) + d), Color("b04fd0"), m[3] * 2.0 * e, true)
	for b in Plan.BANCS:
		var d := Vector2(cos(deg_to_rad(b.z)), -sin(deg_to_rad(b.z)))
		draw_line(_vers(Vector2(b.x, b.y) - d), _vers(Vector2(b.x, b.y) + d), Color("7a4526"), 0.6 * e, true)
	for a in Plan.ARBRES:
		_rond(Vector2(a.x, a.y), 2.3 * a.z, Color("d68be8", 0.92))
	for l in Plan.LAMPES:
		_rond(Vector2(l.x, l.y), 0.45, Color("ffd98a"))


func _contour(plus: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 72:
		var a := TAU * i / 72.0
		var rz := Plan.BORD_Z_PALAIS if sin(a) < 0.0 else Plan.BORD_Z_JARDIN
		p.append(_vers(Vector2(cos(a) * (Plan.BORD_X + plus), sin(a) * (rz + plus))))
	return p


# --- Le Lac au papillon ---------------------------------------------------------------------------------------------------------------

func _dessiner_lac() -> void:
	var e := _echelle()
	draw_rect(Rect2(Vector2.ZERO, size), Color("45602f"))
	draw_colored_polygon(_rive(1.0), Color("6d8a45"))
	draw_colored_polygon(_rive(0.0), Color("5a55ad"))
	draw_polyline(_ferme(_rive(PlanLac.ALLEE_RECUL)), Color("e9cfae"), PlanLac.ALLEE_DEMI * 2.0 * e, true)
	draw_polyline(PackedVector2Array([_vers(PlanLac.PORTAIL), _vers(PlanLac.sur_la_rive(deg_to_rad(-11.0), PlanLac.ALLEE_RECUL))]), Color("e9cfae"), 2.0 * e, true)
	# Pont, digue, ponton.
	draw_line(_vers(PlanLac.PONT_B + Vector2(2.6, 0)), _vers(PlanLac.PONT_A), Color("f3e2d2"), 2.4 * e, true)
	draw_line(_vers(PlanLac.PONT_A), _vers(Vector2(5.8, -3.9)), Color("cbb8a8"), 1.9 * e, true)
	var p := PackedVector2Array()
	for q in PlanLac.PONTON:
		p.append(_vers(q))
	draw_polyline(p, Color("a8744c"), 1.9 * e, true)
	# L'île et son papillon.
	_rond(Vector2.ZERO, PlanLac.ILE, Color("7c9150"))
	draw_arc(_vers(Vector2.ZERO), PlanLac.ILE_ALLEE * e, 0, TAU, 48, Color("e9cfae"), 1.6 * e, true)
	for s: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([_vers(Vector2(0, 0.3)), _vers(Vector2(5.4 * s, -3.2)), _vers(Vector2(6.0 * s, -0.6)), _vers(Vector2(3.4 * s, 0.6)), _vers(Vector2(3.6 * s, 3.4)), _vers(Vector2(1.2 * s, 2.4))]), Color("ff9d3c"))
	_rond(PlanLac.PISTE, PlanLac.PISTE_R, Color("f4e0dc"))
	draw_arc(_vers(PlanLac.PISTE), PlanLac.PISTE_R * 0.8 * e, 0, TAU, 40, Color("e2a94e"), 1.5, true)
	for v in PlanLac.PAVILLONS:
		_rond(Vector2(v.x, v.y), v.z, Color("f4e4d4"))
		_rond(Vector2(v.x, v.y), v.z * 0.72, Color("a05bd0"))
	for b in PlanLac.BARQUES:
		var d := Vector2(sin(deg_to_rad(b.z)), cos(deg_to_rad(b.z))) * 1.8
		draw_line(_vers(Vector2(b.x, b.y) - d), _vers(Vector2(b.x, b.y) + d), Color("e0a040"), 1.5 * e, true)
	for a in PlanLac.ARBRES:
		_rond(Vector2(a.x, a.y), 2.6 * a.z, Color("d68be8", 0.92) if a.w > 0.5 else Color("35502a", 0.92))
	for l in PlanLac.LOTUS:
		if l.w > 0.5:
			_rond(Vector2(l.x, l.y), 0.7, Color("ff9ccc"))


func _rive(plus: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 96:
		p.append(_vers(PlanLac.sur_la_rive(TAU * i / 96.0, plus)))
	return p


# --- Ce qui bouge ------------------------------------------------------------------------------------------------------------------------

func _dessiner_passage() -> void:
	var q := _vers(Vector2(lieu.passage.x, lieu.passage.z))
	draw_circle(q, 11, Color("2a1236", 0.85), true, -1.0, true)
	for s: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([q, q + Vector2(6.5 * s, -6.5), q + Vector2(7.5 * s, 0), q + Vector2(4.5 * s, 5.5)]), Color("ffb0ee"))


func _dessiner_gens() -> void:
	if is_instance_valid(envol):
		for p in envol.presents():
			var q := _vers(Vector2(p.x, p.z))
			for s: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([q, q + Vector2(6.0 * s, -6), q + Vector2(7.0 * s, 0), q + Vector2(4.0 * s, 5)]), Color("ffd24a"))
	if is_instance_valid(foule):
		for h in foule.habitants:
			var q := _vers(Vector2(h.position.x, h.position.z))
			draw_circle(q, 3.6, Color("2a1236"), true, -1.0, true)
			draw_circle(q, 2.5, Color("fbe7f6"), true, -1.0, true)
	for id: int in autres:
		var j: JoueurDistant = autres[id]
		if j.visible:
			var q := _vers(Vector2(j.position.x, j.position.z))
			draw_circle(q, 7.0, Color("2a1236"), true, -1.0, true)
			draw_circle(q, 5.2, Color("7fe0c0"), true, -1.0, true)
			draw_string(Cadre.police(), q + Vector2(9, 5), j.pseudo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("d8fff0"))
	if joueur and joueur.perso:
		var q := _vers(Vector2(joueur.position.x, joueur.position.z))
		var d := Vector2(sin(joueur.perso.rotation.y), cos(joueur.perso.rotation.y))
		var o := d.orthogonal()
		draw_circle(q, 13, Color("2a1236", 0.8), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([q + d * 12, q - d * 7 + o * 8, q - d * 3, q - d * 7 - o * 8]), Color("ffb52e"))


func _rond(p: Vector2, r: float, couleur: Color) -> void:
	draw_circle(_vers(p), r * _echelle(), couleur, true, -1.0, true)


func _ferme(p: PackedVector2Array) -> PackedVector2Array:
	p.append(p[0])
	return p
