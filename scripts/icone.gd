class_name Icone
extends TextureRect
## Une icône de l'interface, prise dans textures/icones.png (dessinée par outils/icones.gd).

const CASES: Array[String] = ["emotions", "danses", "interactions", "promenades", "photo", "plein", "carte", "micro",
	"groupe", "bulle", "envoyer", "cloche", "menu", "discord", "papillon", "plus"]

static var _matieres := {}


static func creer(nom: String, centre: Vector2, taille: float, haut := Color("fff2d4"), bas := Color("ebba80")) -> Icone:
	var i := Icone.new()
	var a := AtlasTexture.new()
	a.atlas = load("res://textures/icones.png")
	var k := CASES.find(nom)
	a.region = Rect2(Vector2(k % 4, k / 4) * 128.0, Vector2(128, 128))
	i.texture = a
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_SCALE
	i.size = Vector2.ONE * taille
	i.position = centre - i.size * 0.5
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cle := haut.to_html() + bas.to_html()
	if not _matieres.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/icone.gdshader")
		m.set_shader_parameter("haut", haut)
		m.set_shader_parameter("bas", bas)
		_matieres[cle] = m
	i.material = _matieres[cle]
	return i
