class_name Manche
extends Control
## Le manche en bas à gauche : au doigt ou à la souris. `valeur` va de -1 à 1 (x vers la droite, y vers l'avant).

const RAYON := 102.0
const BOULE := 43.0

var valeur := Vector2.ZERO

var _doigt := -1
var _souris := false


func _init() -> void:
	size = Vector2.ONE * RAYON * 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fond := Cadre.creer(Rect2(Vector2.ZERO, size))
	fond.teinter(Color(0.30, 0.16, 0.32, 0.52), Color(0.20, 0.09, 0.25, 0.66))
	fond.show_behind_parent = true
	add_child(fond)


func lacher() -> void:
	_doigt = -1
	_souris = false
	valeur = Vector2.ZERO
	queue_redraw()


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or e.device == InputEvent.DEVICE_ID_EMULATION:
		if e.device == InputEvent.DEVICE_ID_EMULATION and _doigt == 0 and e is InputEventMouse:
			get_viewport().set_input_as_handled()       # la souris simulée par le doigt du manche
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and _doigt < 0 and _dedans(t.position):
			_doigt = t.index
			_suivre(t.position)
		elif not t.pressed and t.index == _doigt:
			lacher()
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and (e as InputEventScreenDrag).index == _doigt:
		_suivre((e as InputEventScreenDrag).position)
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := e as InputEventMouseButton
		if m.pressed and _dedans(m.position):
			_souris = true
			_suivre(m.position)
		elif not m.pressed and _souris:
			lacher()
			get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and _souris:
		_suivre((e as InputEventMouseMotion).position)


func _local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p - size * 0.5


func _dedans(p: Vector2) -> bool:
	return _local(p).length() < RAYON * 1.15


func _suivre(p: Vector2) -> void:
	var v := _local(p) / (RAYON - BOULE * 0.6)
	v = v.limit_length(1.0)
	valeur = Vector2(v.x, -v.y) if v.length() > 0.12 else Vector2.ZERO
	queue_redraw()
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var c := size * 0.5
	for i in 4:
		var d := Vector2.from_angle(i * PI * 0.5)
		var o := d.orthogonal()
		var p := c + d * 80.0
		draw_polyline(PackedVector2Array([p - d * 11.0 + o * 12.0, p, p - d * 11.0 - o * 12.0]), Color("f6e3c8"), 4.0, true)
	var b := c + Vector2(valeur.x, -valeur.y) * (RAYON - BOULE)
	draw_circle(b, BOULE, Color("d9a987"), true, -1.0, true)
	draw_circle(b, BOULE - 2.5, Color("cbb9cc"), true, -1.0, true)
	draw_circle(b + Vector2(0, -5), BOULE - 9.0, Color("ded0df"), true, -1.0, true)
