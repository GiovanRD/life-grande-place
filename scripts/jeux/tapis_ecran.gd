class_name TapisEcran
extends Control
## Le tapis d'un jeu, à plat dans l'écran, pour y poser ses jetons du bout du doigt : la même image que le feutre de la
## table, avec les mises de chacun. Pour la roue de la fortune, qui n'a pas de feutre, cinq cases dessinées ici.

signal mise(case_: int)

const TEINTES_ROUE: Array[Color] = [Color("c23f7c"), Color("6a2fb0"), Color("c8662a"), Color("2f62b4"), Color("c79526")]      # celles de la roue

var jeu := ""
var etat := {}
var moi := 1
var ouvert := true                         # on peut miser

var _image: Texture2D
var _zone := Rect2()                       # la partie du feutre qu'on montre, en part de l'image
var _cases: Array[Rect2] = []
var _survol := -1


static func creer(quel: String, r: Rect2) -> TapisEcran:
	var t := TapisEcran.new()
	t.jeu = quel
	var place := r
	if quel != "roue":
		t._image = load("res://textures/feutre_%s.png" % quel)
		t._zone = DispositionTapis.de(quel, 0)
		for c in Regles.cases(quel):
			t._zone = t._zone.merge(DispositionTapis.de(quel, c))
		t._zone = t._zone.grow_individual(0.012, 0.018, 0.012, 0.018)
		var forme := t._zone.size * t._image.get_size()        # sans déformer l'image de plus d'un quart
		var h := clampf(r.size.x * forme.y / forme.x, r.size.y * 0.55, r.size.y)
		place = Rect2(r.position + Vector2(0, (r.size.y - h) * 0.5), Vector2(r.size.x, h))
	t.position = place.position
	t.size = place.size
	for c in Regles.cases(quel):
		if quel == "roue":
			t._cases.append(Rect2(0, c * place.size.y / 5.0 + 3.0, place.size.x, place.size.y / 5.0 - 6.0))
		else:
			var q := DispositionTapis.de(quel, c)
			t._cases.append(Rect2((q.position - t._zone.position) / t._zone.size * place.size, q.size / t._zone.size * place.size))
	return t


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		var p := (e as InputEventMouse).position
		var ici := -1
		for c in _cases.size():
			if _cases[c].has_point(p):
				ici = c
		if ici != _survol:
			_survol = ici
			queue_redraw()
		var b := e as InputEventMouseButton
		if b and b.pressed and b.button_index == MOUSE_BUTTON_LEFT and ici >= 0 and ouvert:
			accept_event()
			mise.emit(ici)


func _process(_d: float) -> void:
	if etat.get("phase", 0) == PartieTirage.RESULTAT:
		queue_redraw()


func montrer(e: Dictionary) -> void:
	etat = e
	queue_redraw()


func centre(c: int) -> Vector2:
	return _cases[c].get_center()


func _draw() -> void:
	if jeu == "roue":
		_dessiner_roue()
	else:
		draw_texture_rect_region(_image, Rect2(Vector2.ZERO, size), Rect2(_zone.position * _image.get_size(), _zone.size * _image.get_size()), Color(1.25, 1.2, 1.15))
		draw_rect(Rect2(Vector2.ZERO, size), Color("e2a94e"), false, 2.0)
	if _survol >= 0 and ouvert:
		draw_rect(_cases[_survol].grow(-1), Color(1, 0.92, 0.70, 0.20), true)
	if etat.is_empty():
		return
	if etat["phase"] == PartieTirage.RESULTAT:
		var f := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.008)
		for c in _cases.size():
			if Regles.rapport(jeu, c, etat["tirage"]) > 1.0:
				draw_rect(_cases[c].grow(-2), Color(1.0, 0.82, 0.32, 0.22 * f), true)
				draw_rect(_cases[c].grow(-2), Color(1.0, 0.86, 0.40, 0.4 + 0.6 * f), false, 4.0)
	for c in _cases.size():
		var a_moi := 0
		var autres: Array[int] = []
		for p: Dictionary in etat["places"]:
			if p.is_empty() or not (p["mises"] as Dictionary).has(c):
				continue
			if p["id"] == moi:
				a_moi = p["mises"][c]
			else:
				autres.append(p["mises"][c])
		var q := _cases[c]
		var r := clampf(minf(q.size.x, q.size.y) * 0.36, 13.0, 25.0)
		var o := q.get_center() + (Vector2(q.size.x * 0.32, 0) if jeu == "roue" else Vector2.ZERO)
		for k in autres.size():
			var g := TAU * k / 6.0 - 0.8
			DessinsJeu.jeton(self, o + Vector2(cos(g), sin(g)) * r * 1.05, r * 0.52, autres[k], "", 0.92)
		if a_moi > 0:
			DessinsJeu.jeton(self, o, r, a_moi, str(a_moi) if a_moi < 1000 else "%.1fk" % (a_moi / 1000.0) if a_moi % 1000 else "%dk" % (a_moi / 1000))


func _dessiner_roue() -> void:
	for c in _cases.size():
		var q := _cases[c]
		draw_rect(q, TEINTES_ROUE[c].darkened(0.30), true)
		draw_rect(q, Color("e2a94e"), false, 2.0)
		DessinsJeu.ecrire(self, Rect2(q.position + Vector2(24, 0), Vector2(200, q.size.y)), Regles.NOMS_ROUE[c], 26, Cadre.CREME, false)
		DessinsJeu.ecrire(self, Rect2(q.position + Vector2(230, 0), Vector2(110, q.size.y)), "x %d" % Regles.GAINS_ROUE[c], 30, Color("ffd35e"))
		DessinsJeu.ecrire(self, Rect2(q.position + Vector2(340, 0), Vector2(110, q.size.y)), "%d sur 24" % Regles.SECTEURS.count(c), 16, Color(1, 0.94, 0.86, 0.7))
