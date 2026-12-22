class_name ClavierEcran
extends Control
## Des touches à l'écran, à jouer à plusieurs doigts, à la souris ou au clavier. Il dit laquelle s'enfonce et laquelle se
## relève ; on peut glisser d'une touche à l'autre comme sur les cordes d'une harpe.

signal appuyee(k: int)
signal relachee(k: int)

## Chaque touche : r (où l'on appuie), vu (ce qu'on dessine), touche (du clavier), nom, couleur.
var touches: Array[Dictionary] = []
var glisse := true
var actif := true:
	set(v):
		actif = v
		if not v:
			tout_lacher()

var _tenues := {}                          # doigt, souris ou touche du clavier -> rang
var _eclat := PackedFloat32Array()
var _styles: Array[StyleBoxFlat] = []


func ajouter(r: Rect2, touche: Key, nom: String, couleur: Color, vu := Rect2()) -> void:
	touches.append({"r": r, "vu": vu if vu.has_area() else r, "touche": touche, "nom": nom, "couleur": couleur})
	_eclat.append(0.0)
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(14)
	s.set_border_width_all(2)
	_styles.append(s)


## Le nom de cette touche sur le clavier du joueur : la même place porte un A en Belgique et un Q en Suisse.
static func nom_de(touche: Key) -> String:
	if OS.has_feature("mobile"):
		return ""
	var ici := DisplayServer.keyboard_get_label_from_physical(touche)
	return OS.get_keycode_string(ici if ici != KEY_NONE else touche)


func tenue(k: int) -> bool:
	return k in _tenues.values()


func tout_lacher() -> void:
	for source: String in _tenues.keys():
		_relever(source)


func _enfoncer(source: String, k: int) -> void:
	if _tenues.get(source, -1) == k:
		return
	_relever(source)
	if k < 0 or not actif:
		return
	var deja := tenue(k)
	_tenues[source] = k
	_eclat[k] = 1.0
	if not deja:
		appuyee.emit(k)


func _relever(source: String) -> void:
	if not _tenues.has(source):
		return
	var k: int = _tenues[source]
	_tenues.erase(source)
	if not tenue(k):
		relachee.emit(k)


func _sous(p: Vector2) -> int:
	for k in touches.size():
		if (touches[k]["r"] as Rect2).has_point(p):
			return k
	return -1


func _gui_input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:              # la souris simulée par un doigt qu'on suit déjà
		accept_event()
	elif e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			_enfoncer("d%d" % t.index, _sous(t.position))
		else:
			_relever("d%d" % t.index)
		accept_event()
	elif e is InputEventScreenDrag:
		var g := e as InputEventScreenDrag
		if glisse and _tenues.has("d%d" % g.index):
			_enfoncer("d%d" % g.index, _sous(g.position))
		accept_event()
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := e as InputEventMouseButton
		if m.pressed:
			_enfoncer("souris", _sous(m.position))
		else:
			_relever("souris")
		accept_event()
	elif e is InputEventMouseMotion and glisse and _tenues.has("souris"):
		_enfoncer("souris", _sous((e as InputEventMouseMotion).position))


func _unhandled_key_input(e: InputEvent) -> void:
	var t := e as InputEventKey
	if t == null or not is_visible_in_tree():
		return
	for k in touches.size():
		if touches[k]["touche"] == t.physical_keycode:
			if t.pressed and not t.echo:
				_enfoncer("c%d" % t.physical_keycode, k)
			elif not t.pressed:
				_relever("c%d" % t.physical_keycode)
			get_viewport().set_input_as_handled()
			return


func _notification(quoi: int) -> void:
	if quoi in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_EXIT_TREE]:
		tout_lacher()


func _process(delta: float) -> void:
	for k in _eclat.size():
		_eclat[k] = 1.0 if tenue(k) else maxf(_eclat[k] - delta * 4.0, 0.0)
	queue_redraw()


func _draw() -> void:
	for k in touches.size():
		var t := touches[k]
		var r: Rect2 = t["vu"]
		var c: Color = t["couleur"]
		var s := _styles[k]
		s.bg_color = Color(c.darkened(0.62), 0.92).lerp(c, 0.75 * _eclat[k])
		s.border_color = Color(c, 0.75).lerp(Color("fff2dc"), _eclat[k])
		draw_style_box(s, r)
		var clef := nom_de(t["touche"])
		var bas := 26.0 if clef != "" else 0.0
		var lignes: PackedStringArray = String(t["nom"]).split(" ") if r.size.x < 80.0 else PackedStringArray([t["nom"]])
		var haut := (r.size.y - 4.0 - bas) * 0.5 - lignes.size() * 13.0
		for i in lignes.size():
			DessinsJeu.ecrire(self, Rect2(r.position + Vector2(3, 2 + haut + i * 26.0), Vector2(r.size.x - 6, 26)), lignes[i], 22)
		if clef != "":
			DessinsJeu.ecrire(self, Rect2(r.position.x + 4, r.end.y - bas - 6.0, r.size.x - 8, bas), clef, 16, Color(1, 0.94, 0.87, 0.62))
