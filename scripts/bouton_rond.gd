class_name BoutonRond
extends Button
## Bouton rond à icône dorée, avec son nom dessous s'il en a un. Répond aussi au deuxième doigt (le premier est
## souvent sur le manche).

var _cadre: Cadre


## `ecrit` : nom affiché ; `dedans` : le nom se met dans le rond (bouton Carte) au lieu d'en bas.
static func creer(centre: Vector2, r: float, icone: String, ecrit := "", dedans := false) -> BoutonRond:
	var b := BoutonRond.new()
	b.position = centre - Vector2.ONE * r
	b.size = Vector2.ONE * r * 2.0
	b._cadre = Cadre.creer(Rect2(Vector2.ZERO, b.size))
	b.add_child(b._cadre)
	var au_centre := Vector2.ONE * r
	b.add_child(Icone.creer(icone, au_centre + Vector2(0, -r * (0.20 if dedans else (0.06 if ecrit != "" else 0.0))), r * (1.14 if dedans else 1.34)))
	if ecrit != "" and dedans:
		var l := Cadre.texte(ecrit, 20, Cadre.CREME, true)
		l.position = Vector2(0, r * 1.34)
		l.size = Vector2(r * 2.0, 26)
		b.add_child(l)
	elif ecrit != "":
		var l := Cadre.texte(ecrit, 17, Cadre.CREME, true)
		var large := Cadre.police().get_string_size(ecrit, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18.0
		var fond := Cadre.creer(Rect2(Vector2(r - large * 0.5, r * 1.84 - 12), Vector2(large, 25)), 9.0)
		(fond.material as ShaderMaterial).set_shader_parameter("bord", 0.0)
		fond.teinter(Color(0.13, 0.05, 0.17, 0.80), Color(0.10, 0.03, 0.14, 0.86))
		b.add_child(fond)
		l.size = fond.size
		fond.add_child(l)
	return b


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	for s: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(func() -> void: _cadre.eclairer(0.5))
	mouse_exited.connect(func() -> void: _cadre.eclairer(0.0))
	button_down.connect(func() -> void: _cadre.eclairer(1.0))
	button_up.connect(func() -> void: _cadre.eclairer(0.0))


func _has_point(p: Vector2) -> bool:
	return p.distance_to(size * 0.5) <= size.x * 0.54


## Le premier doigt arrive deux fois, en souris imitée puis en doigt : un bouton qui répond dès l'appui se déclencherait deux fois.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and action_mode == ACTION_MODE_BUTTON_PRESS and Input.emulate_mouse_from_touch:
		accept_event()


func _input(e: InputEvent) -> void:
	var t := e as InputEventScreenTouch
	if t and t.index > 0 and t.pressed and is_visible_in_tree() and not disabled and _has_point(get_global_transform_with_canvas().affine_inverse() * t.position):
		get_viewport().set_input_as_handled()
		pressed.emit()
