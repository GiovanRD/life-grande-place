class_name Cadre
extends ColorRect
## Panneau prune à filet d'or, à coins ronds : la base de toute l'interface.

const CREME := Color("fdf0df")
const DORE := Color("f3cf97")

static var _police: FontVariation

var rayon := 20.0:
	set(v):
		rayon = v
		_regler()


static func creer(r: Rect2, coins := 999.0) -> Cadre:
	var c := Cadre.new()
	c.position = r.position
	c.size = r.size
	c.rayon = coins
	return c


func _init() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cadre.gdshader")
	material = m
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_regler)


func _regler() -> void:
	(material as ShaderMaterial).set_shader_parameter("taille", size)
	(material as ShaderMaterial).set_shader_parameter("rayon", rayon)


func eclairer(v: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("eclat", v)


func teinter(haut: Color, bas: Color) -> void:
	(material as ShaderMaterial).set_shader_parameter("fond_haut", haut)
	(material as ShaderMaterial).set_shader_parameter("fond_bas", bas)


## La police du jeu : celle de Godot, un peu engraissée pour rester lisible sur un petit écran.
static func police() -> Font:
	if _police == null:
		_police = FontVariation.new()
		_police.base_font = ThemeDB.fallback_font
		_police.variation_embolden = 0.35
	return _police


static func texte(t: String, taille: int, couleur := CREME, centre := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", police())
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_shadow_color", Color(0.06, 0.02, 0.09, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centre:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
