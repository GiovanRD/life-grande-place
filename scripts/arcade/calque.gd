class_name Calque
extends Control
## Une feuille où dessinent les jeux d'écran. Tout y est fait de « pions » : de petites images blanches rangées dans une seule grande
## (textures/pions.png), posées, tournées et teintées. La carte graphique les pose par centaines d'un seul coup, alors qu'un rond ou
## un trait dessiné au calcul lui coûte chaque fois un aller-retour. C'est ce qui rend les jeux fluides, même sur un petit ordinateur.
##
## Un calque peut aussi servir de fond : il n'est alors redessiné que si on le demande.

const OR := Color("ffcf6a")
const CREME := Color("fff2dc")
const ROSE := Color("ff6ab4")

## Où est chaque pion dans l'image. PeintreArcade les peint exactement là.
const CASES := {
	"rond": Rect2(0, 0, 128, 128), "petit": Rect2(128, 0, 32, 32), "plein": Rect2(168, 8, 16, 16),
	"neon": Rect2(200, 0, 16, 64), "trait": Rect2(232, 0, 16, 64),
	"ailes_p": Rect2(256, 0, 64, 64), "sous_p": Rect2(320, 0, 64, 64), "corps_p": Rect2(384, 0, 64, 64), "cristal": Rect2(448, 0, 64, 64),
	"feuille": Rect2(128, 64, 64, 64), "fantome": Rect2(192, 64, 64, 64), "halo": Rect2(256, 64, 64, 64),
	"brique": Rect2(512, 0, 128, 64), "dure": Rect2(512, 64, 128, 64),
	"fleche": Rect2(640, 0, 128, 128), "fleche_bord": Rect2(768, 0, 128, 128), "fleur": Rect2(896, 0, 128, 128),
	"roche0": Rect2(0, 128, 128, 128), "roche1": Rect2(128, 128, 128, 128), "roche2": Rect2(256, 128, 128, 128), "roche3": Rect2(384, 128, 128, 128),
	"bord0": Rect2(512, 128, 128, 128), "bord1": Rect2(640, 128, 128, 128), "bord2": Rect2(768, 128, 128, 128), "bord3": Rect2(896, 128, 128, 128),
	"ailes": Rect2(0, 256, 256, 256), "sous": Rect2(256, 256, 256, 256), "corps": Rect2(512, 256, 256, 256),
	"anneau": Rect2(768, 256, 128, 128), "bille": Rect2(896, 256, 64, 64), "batte": Rect2(896, 320, 128, 64),
	"haie0": Rect2(768, 384, 64, 64), "haie1": Rect2(832, 384, 64, 64), "haie2": Rect2(896, 384, 64, 64), "haie3": Rect2(960, 384, 64, 64),
}
## La demi-case, pour un sujet de rayon 1.
const LARGE_ROND := 64.0 / 56.0
const LARGE_PETIT := 16.0 / 12.0
const LARGE_AILES := 1.10
const LARGE_ANNEAU := 64.0 / 46.0
const LARGE_ROCHE := 1.25
const LARGE_FLEUR := 1.15
const LARGE_NEON := 2.2                    # la demi-hauteur d'un trait de néon et de son halo, pour un tube large de 1
const LARGE_TRAIT := 32.0 / 48.0

static var _image: Texture2D

var format := Vector2(640, 640)
var peindre := Callable()                  # ce qui dessine ce fond ; il reçoit le calque
var _repere := Transform2D.IDENTITY


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _image == null and ResourceLoader.exists("res://textures/pions.png"):
		_image = load("res://textures/pions.png")
	resized.connect(queue_redraw)


## Une feuille tendue derrière celle-ci, que `dessin` remplit ; elle garde son dessin tant qu'on ne demande pas `queue_redraw`.
func calque_derriere(dessin: Callable) -> Calque:
	var c := Calque.new()
	c.peindre = dessin
	c.show_behind_parent = true
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	return c


func _draw() -> void:
	_cadrer()
	if peindre.is_valid():
		peindre.call(self)


## L'image de `format` points est agrandie à la taille de la feuille, sans être déformée.
func _cadrer() -> void:
	var e := minf(size.x / format.x, size.y / format.y)
	_repere = Transform2D(0.0, Vector2.ONE * e, 0.0, (size - format * e) * 0.5)
	draw_set_transform_matrix(_repere)


# --- Poser des pions ----------------------------------------------------------------------------------------------------------------------

func poser(nom: String, c: Vector2, demi: Vector2, couleur: Color, angle := 0.0) -> void:
	if angle == 0.0:
		draw_texture_rect_region(_image, Rect2(c - demi, demi * 2.0), CASES[nom], couleur)
		return
	draw_set_transform_matrix(_repere * Transform2D(angle, c))
	draw_texture_rect_region(_image, Rect2(-demi, demi * 2.0), CASES[nom], couleur)
	draw_set_transform_matrix(_repere)


func rectangle(r: Rect2, couleur: Color) -> void:
	draw_texture_rect_region(_image, r, CASES["plein"], couleur)


func rond(c: Vector2, r: float, couleur: Color) -> void:
	var demi := Vector2.ONE * r * (LARGE_PETIT if r < 11.0 else LARGE_ROND)
	draw_texture_rect_region(_image, Rect2(c - demi, demi * 2.0), CASES["petit"] if r < 11.0 else CASES["rond"], couleur)


## Une lueur ronde, de plus en plus douce.
func lueur(c: Vector2, r: float, couleur: Color) -> void:
	draw_texture_rect_region(_image, Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2.0), CASES["halo"], couleur)


func rond_neon(c: Vector2, r: float, couleur: Color) -> void:
	poser("anneau", c, Vector2.ONE * r * LARGE_ANNEAU, couleur)


func _segment(nom: String, a: Vector2, b: Vector2, demi: float, couleur: Color) -> void:
	var v := b - a
	draw_set_transform_matrix(_repere * Transform2D(v.angle(), a))
	draw_texture_rect_region(_image, Rect2(0, -demi, v.length(), demi * 2.0), CASES[nom], couleur)


func trait_(a: Vector2, b: Vector2, couleur: Color, large: float) -> void:
	_segment("trait", a, b, large * LARGE_TRAIT, couleur)
	draw_set_transform_matrix(_repere)


## Un trait de néon : un halo, le tube, et son cœur plus clair. Les coins vifs sont arrondis.
func neon(p: PackedVector2Array, couleur: Color, large := 3.0) -> void:
	var clair := Color(couleur.lerp(Color.WHITE, 0.65), 0.9 * couleur.a)
	for i in p.size() - 1:
		_segment("neon", p[i], p[i + 1], large * LARGE_NEON, couleur)
	draw_set_transform_matrix(_repere)
	for i in range(1, p.size() - 1):
		if absf((p[i] - p[i - 1]).angle_to(p[i + 1] - p[i])) > 0.2:
			rond(p[i], large * 0.5, couleur)
	for i in p.size() - 1:
		_segment("trait", p[i], p[i + 1], large * 0.38 * LARGE_TRAIT, clair)
	draw_set_transform_matrix(_repere)


## Une forme pleine quelconque : elle coûte plus cher, on la garde pour les fonds.
func forme(p: PackedVector2Array, couleur: Color) -> void:
	draw_colored_polygon(p, couleur)


func ecrire(texte: String, c: Vector2, taille: int, couleur := CREME) -> void:
	var f := Cadre.police()
	var l := f.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	draw_string(f, c + Vector2(-l * 0.5 + 1, taille * 0.36 + 2), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(0.03, 0.01, 0.06, 0.85 * couleur.a))
	draw_string(f, c + Vector2(-l * 0.5, taille * 0.36), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


## Un papillon vu de dessus, ailes battantes ; `angle` : vers où il regarde (0 : vers la droite).
func papillon(c: Vector2, r: float, angle: float, haut: Color, bas: Color, battement := 1.0) -> void:
	var b := _repere * Transform2D(angle + PI * 0.5, c)
	var demi := Vector2.ONE * r * LARGE_AILES
	var ouvert := Rect2(Vector2(-demi.x * battement, -demi.y), Vector2(demi.x * battement, demi.y) * 2.0)
	var fin := "_p" if r < 40.0 else ""
	draw_set_transform_matrix(b)
	draw_texture_rect_region(_image, ouvert, CASES["sous" + fin], bas)
	draw_texture_rect_region(_image, ouvert, CASES["ailes" + fin], haut)
	draw_texture_rect_region(_image, Rect2(-demi, demi * 2.0), CASES["corps" + fin], Color(1, 1, 1, haut.a))
	draw_set_transform_matrix(_repere)


## Les vies qui restent, en petits papillons.
func montrer_vies(ou: Vector2, n: int) -> void:
	for i in n:
		papillon(ou + Vector2(i * 26.0, 0), 10.0, -PI * 0.5, OR, ROSE)


## Un contour adouci, fermé.
static func adoucir(p: PackedVector2Array, pas := 5) -> PackedVector2Array:
	var r := PackedVector2Array()
	var n := p.size()
	for i in n:
		for k in pas:
			r.append(p[i].cubic_interpolate(p[(i + 1) % n], p[(i - 1 + n) % n], p[(i + 2) % n], float(k) / pas))
	return r
