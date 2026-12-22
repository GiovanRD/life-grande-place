class_name EcranDuJoueur
extends Control
## Ce que partagent l'écran d'une table du casino et celui de l'orchestre : une plaque en haut à gauche, un panneau à droite,
## des boutons et des règles à relire. Les positions sont celles du visuel (1536 x 768), accrochées aux bords de l'écran.

const PANNEAU := Rect2(884, 96, 628, 584)

var chef: Jeu
var _cadre: Cadre                          # le panneau de droite
var _aide: Cadre


func _preparer() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ouvrir_panneau() -> void:
	_cadre = Cadre.creer(PANNEAU, 26.0)
	_cadre.mouse_filter = Control.MOUSE_FILTER_STOP
	_cadre.teinter(Color(0.22, 0.09, 0.26, 0.93), Color(0.09, 0.035, 0.13, 0.96))
	_coin(Vector2(1, 0.5)).add_child(_cadre)
	_cadre.modulate.a = 0.0
	_cadre.create_tween().tween_property(_cadre, "modulate:a", 1.0, 0.35)


func _coin(ancre: Vector2) -> Control:
	var c := Control.new()
	c.anchor_left = ancre.x
	c.anchor_right = ancre.x
	c.anchor_top = ancre.y
	c.anchor_bottom = ancre.y
	c.offset_left = -Interface.LARGE * ancre.x
	c.offset_right = c.offset_left
	c.offset_top = -Interface.HAUT * ancre.y
	c.offset_bottom = c.offset_top
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _mot(parent: Control, r: Rect2, t: String, taille: int, couleur := Cadre.CREME, centre := false) -> Label:
	var l := Cadre.texte(t, taille, couleur, centre)
	l.position = r.position
	l.size = r.size
	l.clip_text = true
	parent.add_child(l)
	return l


func _gros(parent: Control, r: Rect2, t: String, action: Callable, taille := 20) -> Button:
	var b := chef.interface.bouton(parent, r, t, action, taille)
	(b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Color(0.24, 0.10, 0.28, 0.92)
	(b.get_theme_stylebox("hover") as StyleBoxFlat).bg_color = Color(0.40, 0.18, 0.42, 0.95)
	b.add_theme_color_override("font_disabled_color", Color(1, 0.94, 0.87, 0.35))
	var eteint := (b.get_theme_stylebox("normal") as StyleBoxFlat).duplicate() as StyleBoxFlat
	eteint.bg_color.a = 0.45
	eteint.border_color.a = 0.2
	b.add_theme_stylebox_override("disabled", eteint)
	return b


## Le bouton le plus important du moment, tout en or.
func _dorer(b: Button) -> void:
	(b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Color("a8601c")
	(b.get_theme_stylebox("hover") as StyleBoxFlat).bg_color = Color("c87a26")
	(b.get_theme_stylebox("pressed") as StyleBoxFlat).bg_color = Color("8a4c14")


## Les règles, par-dessus le panneau ; un second appel les referme.
func _montrer_regles(titre: String, texte: String) -> void:
	if is_instance_valid(_aide):
		_aide.queue_free()
		_aide = null
		return
	_aide = Cadre.creer(Rect2(Vector2.ZERO, PANNEAU.size), 26.0)
	_aide.mouse_filter = Control.MOUSE_FILTER_STOP
	_aide.teinter(Color(0.24, 0.10, 0.30, 1.0), Color(0.10, 0.04, 0.15, 1.0))
	_cadre.add_child(_aide)
	_mot(_aide, Rect2(30, 18, 568, 42), titre, 28, Cadre.DORE)
	var t := Cadre.texte(texte, 20)
	t.name = "Regles"
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART             # avant la taille : sinon le texte garde sa largeur d'une seule ligne
	t.position = Vector2(30, 72)
	t.size = Vector2(568, 420)
	t.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_aide.add_child(t)
	_dorer(_gros(_aide, Rect2(194, 512, 240, 52), "J'ai compris", _montrer_regles.bind(titre, texte), 21))
