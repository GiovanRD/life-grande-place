class_name BoutonA
extends Control
## Le gros bouton A : on le touche, ou on le maintient puis on le relâche pour lancer. Autour, la jauge de force et sa zone verte.
## Glisser le doigt dessus, à gauche ou à droite, fait viser. Il suit son propre doigt : l'autre main peut tenir le manche.

const RAYON := 84.0

var tenu := false                          # au doigt ou à la souris
var ecart := 0.0                           # de combien le doigt a glissé de côté (points)
var jauge := -1.0                          # 0 à 1 ; négative : pas de jauge
var ideale := 0.7
var mot := ""
var enfonce := false                       # aussi au clavier : pour le dessin

var _doigt := -1
var _souris := false
var _de := Vector2.ZERO
var _anneau: ColorRect                     # la jauge, dessinée par la carte graphique
var _dessine := ""                         # ce que montre le bouton : il n'est redessiné que si cela change


func _init() -> void:
	size = Vector2.ONE * RAYON * 2.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	var f := Cadre.creer(Rect2(Vector2.ZERO, size))
	f.show_behind_parent = true
	f.name = "Fond"
	add_child(f)
	_anneau = ColorRect.new()
	_anneau.size = Vector2.ONE * 230.0
	_anneau.position = (size - _anneau.size) * 0.5
	_anneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anneau.show_behind_parent = true
	_anneau.material = ShaderMaterial.new()
	(_anneau.material as ShaderMaterial).shader = load("res://shaders/jauge.gdshader")
	add_child(_anneau)


func _has_point(p: Vector2) -> bool:
	return p.distance_to(size * 0.5) < RAYON * 1.12


func lacher() -> void:
	_doigt = -1
	_souris = false
	tenu = false
	ecart = 0.0


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		if _doigt == 0 and e is InputEventMouse:
			get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and _doigt < 0 and _dedans(t.position):
			_doigt = t.index
			_prendre(t.position)
		elif not t.pressed and t.index == _doigt:
			lacher()
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and (e as InputEventScreenDrag).index == _doigt:
		ecart = (_local((e as InputEventScreenDrag).position) - _de).x
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := e as InputEventMouseButton
		if m.pressed and _dedans(m.position):
			_souris = true
			_prendre(m.position)
		elif not m.pressed and _souris:
			lacher()
			get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and _souris:
		ecart = (_local((e as InputEventMouseMotion).position) - _de).x


func _local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p


func _dedans(p: Vector2) -> bool:
	return _has_point(_local(p))


func _prendre(p: Vector2) -> void:
	tenu = true
	ecart = 0.0
	_de = _local(p)
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	_anneau.visible = jauge >= 0.0
	if jauge >= 0.0:
		(_anneau.material as ShaderMaterial).set_shader_parameter("jauge", jauge)
		(_anneau.material as ShaderMaterial).set_shader_parameter("ideale", ideale)
	var ici := mot + str(tenu or enfonce)
	if ici != _dessine:
		_dessine = ici
		(get_node("Fond") as Cadre).eclairer(1.0 if tenu or enfonce else 0.0)
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := RAYON
	var enfonce_ := tenu or enfonce
	var bas := c + Vector2(0, 3.0 if enfonce_ else 0.0)
	draw_circle(bas, r * 0.80, Color("ffcf6a") if enfonce_ else Color("c8741c"), true, -1.0, true)
	draw_circle(bas - Vector2(0, 4), r * 0.74, Color("e8963a") if enfonce_ else Color("a8561a"), true, -1.0, true)
	var f := Cadre.police()
	var taille := 78 if mot == "" else 62
	var l := f.get_string_size("A", HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var y := taille * 0.36 - (0.0 if mot == "" else 14.0)
	draw_string(f, bas + Vector2(-l * 0.5 + 2, y + 3), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(0.25, 0.06, 0.02, 0.7))
	draw_string(f, bas + Vector2(-l * 0.5, y), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color("fff6e0"))
	if mot != "":
		var t := 19
		var w := f.get_string_size(mot, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
		draw_string(f, bas + Vector2(-w * 0.5, 40), mot, HORIZONTAL_ALIGNMENT_LEFT, -1, t, Color("fff0d8"))
