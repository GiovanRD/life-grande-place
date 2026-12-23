class_name Accueil
extends CanvasLayer
## Écran de choix : les quatre membres de LIFE, le nom du joueur, et l'entrée dans le jeu. Le personnage choisi se
## montre dans le vrai décor.

signal choisi(id: String)
signal entrer(id: String, pseudo: String)

var id := "yuston"

var _nom: Label
var _titre: Label
var _champ: LineEdit
var _cartes := {}
var _zone: Control


func ouvrir(depart: String, pseudo: String) -> void:
	id = depart
	var z := Control.new()
	z.set_anchors_preset(Control.PRESET_FULL_RECT)
	z.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(z)
	_zone = z
	get_viewport().size_changed.connect(_ajuster)
	_ajuster()
	var haut := _groupe(z, Vector2(0.5, 0))
	haut.add_child(Cadre.creer(Rect2(-250, 22, 500, 62)))
	for x: float in [-206.0, 206.0]:
		haut.add_child(Icone.creer("papillon", Vector2(x, 53), 42, Color("ffd9f4"), Color("ea8ad6")))
	_poser(haut, Rect2(-190, 22, 380, 60), "Choisissez votre personnage", 25)
	# Fiche à droite : nom, titre, pseudo, entrée.
	var droite := _groupe(z, Vector2(1, 0.5))
	var fiche := Cadre.creer(Rect2(-500, -190, 440, 350), 28.0)
	fiche.mouse_filter = Control.MOUSE_FILTER_STOP
	droite.add_child(fiche)
	_nom = _poser(fiche, Rect2(20, 20, 400, 52), "", 38)
	_titre = _poser(fiche, Rect2(20, 72, 400, 32), "", 21)
	_titre.add_theme_color_override("font_color", Cadre.DORE)
	_poser(fiche, Rect2(20, 122, 400, 28), "Votre nom dans le jeu", 18)
	var fond := Cadre.creer(Rect2(50, 154, 340, 54), 27.0)
	fond.mouse_filter = Control.MOUSE_FILTER_PASS
	fiche.add_child(fond)
	_champ = LineEdit.new()
	_champ.position = Vector2(20, 2)
	_champ.size = Vector2(300, 50)
	_champ.max_length = 16
	_champ.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_champ.text = pseudo
	for s: String in ["normal", "focus"]:
		_champ.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_champ.add_theme_font_override("font", Cadre.police())
	_champ.add_theme_font_size_override("font_size", 23)
	_champ.add_theme_color_override("font_color", Cadre.CREME)
	_champ.add_theme_color_override("font_placeholder_color", Color(1, 0.94, 0.9, 0.55))
	_champ.text_submitted.connect(func(_t: String) -> void: _valider())
	fond.add_child(_champ)
	var b := Button.new()
	b.text = "Entrer dans le jeu"
	b.position = Vector2(50, 240)
	b.size = Vector2(340, 70)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Cadre.police())
	b.add_theme_font_size_override("font_size", 23)
	b.add_theme_color_override("font_color", Color("3a1a12"))
	b.add_theme_color_override("font_hover_color", Color("3a1a12"))
	b.add_theme_color_override("font_pressed_color", Color("3a1a12"))
	for s: String in ["normal", "hover", "pressed", "focus"]:
		var f := StyleBoxFlat.new()
		f.bg_color = {"normal": Color("f3b65e"), "hover": Color("ffcf82"), "pressed": Color("dc963e"), "focus": Color(0, 0, 0, 0)}[s]
		f.set_corner_radius_all(35)
		b.add_theme_stylebox_override(s, f)
	b.pressed.connect(_valider)
	fiche.add_child(b)
	# Les quatre portraits en bas.
	var bas := _groupe(z, Vector2(0.5, 1))
	var i := 0
	for q: String in Personnage.FICHES:
		var x := -330.0 + i * 172.0
		var c := Button.new()
		c.flat = true
		c.focus_mode = Control.FOCUS_NONE
		c.position = Vector2(x, -186)
		c.size = Vector2(144, 170)
		for s: String in ["normal", "hover", "pressed", "focus"]:
			c.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		var cadre := Cadre.creer(Rect2(0, 0, 144, 144))
		c.add_child(cadre)
		var p := TextureRect.new()
		p.texture = load("res://textures/portrait_%s.png" % q)
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.position = Vector2(8, 8)
		p.size = Vector2(128, 128)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/medaillon.gdshader")
		p.material = m
		c.add_child(p)
		_poser(c, Rect2(-14, 144, 172, 28), Personnage.FICHES[q]["nom"], 20)
		c.pressed.connect(_prendre.bind(q))
		bas.add_child(c)
		_cartes[q] = c
		i += 1
	_montrer()


## Encoche et coins ronds des téléphones.
func _ajuster() -> void:
	var m := Telephone.marges(get_viewport().get_visible_rect().size)
	_zone.offset_left = m.x
	_zone.offset_right = -m.y


func _groupe(z: Control, ancre: Vector2) -> Control:
	var c := Control.new()
	c.anchor_left = ancre.x
	c.anchor_right = ancre.x
	c.anchor_top = ancre.y
	c.anchor_bottom = ancre.y
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	z.add_child(c)
	return c


func _poser(parent: Control, r: Rect2, t: String, taille: int) -> Label:
	var l := Cadre.texte(t, taille, Cadre.CREME, true)
	l.position = r.position
	l.size = r.size
	parent.add_child(l)
	return l


func _prendre(q: String) -> void:
	if q != id:
		id = q
		_montrer()
		choisi.emit(q)


func _montrer() -> void:
	var f: Dictionary = Personnage.FICHES[id]
	_nom.text = f["nom"]
	_titre.text = f["titre"]
	_champ.placeholder_text = f["nom"]
	for q: String in _cartes:
		var c: Control = _cartes[q]
		c.modulate = Color.WHITE if q == id else Color(0.72, 0.68, 0.78, 0.9)
		c.pivot_offset = Vector2(72, 144)
		c.scale = Vector2.ONE * (1.08 if q == id else 0.94)


func _input(e: InputEvent) -> void:
	var t := e as InputEventKey
	if t == null or not t.pressed or t.echo or _champ.has_focus():
		return
	var tous := Personnage.FICHES.keys()
	var i := tous.find(id)
	match t.physical_keycode:
		KEY_LEFT: _prendre(tous[(i + 3) % 4])
		KEY_RIGHT: _prendre(tous[(i + 1) % 4])
		KEY_ENTER, KEY_KP_ENTER: _valider()


func _valider() -> void:
	var nom := _champ.text.strip_edges()
	entrer.emit(id, nom if nom != "" else String(Personnage.FICHES[id]["nom"]))
