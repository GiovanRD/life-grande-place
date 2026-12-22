class_name DessinsJeu
## Ce que tous les écrans de jeu dessinent : jetons, cartes, sommes d'argent. Toujours appelé depuis un _draw().

const JETONS: Array[int] = [10, 50, 100, 500, 1000]
const COULEURS := {10: Color("b8202c"), 50: Color("2f7a3e"), 100: Color("1b1720"), 500: Color("6a26ac"), 1000: Color("d08a1e")}
const CREME := Color("fff2dc")
const ORDRE_TONS := {10: 0, 50: 3, 100: 2, 500: 4, 1000: 1}         # la couleur du même jeton en 3D (shaders/jeton.gdshader)

static var _cartes: Texture2D


## 12 500, et non 12500.
static func somme(n: int) -> String:
	var t := str(absi(n))
	var r := ""
	for i in t.length():
		if i > 0 and (t.length() - i) % 3 == 0:
			r += " "
		r += t[i]
	return ("-" if n < 0 else "") + r


## Le plus gros jeton qui entre dans cette somme.
static func jeton_pour(montant: int) -> int:
	var j := JETONS[0]
	for v in JETONS:
		if v <= montant:
			j = v
	return j


static func jeton(c: CanvasItem, p: Vector2, r: float, valeur: int, texte := "", force := 1.0) -> void:
	var ton: Color = COULEURS[jeton_pour(valeur)]
	c.draw_circle(p + Vector2(0, r * 0.10), r * 1.02, Color(0, 0, 0, 0.45 * force), true, -1.0, true)
	c.draw_circle(p, r, Color(ton, force), true, -1.0, true)
	for k in 6:
		var a := TAU * k / 6.0
		c.draw_arc(p, r * 0.87, a - 0.20, a + 0.20, 6, Color(CREME, force), r * 0.22, true)
	c.draw_arc(p, r * 0.70, 0, TAU, 28, Color(1.0, 0.76, 0.38, force), maxf(r * 0.06, 1.0), true)
	if texte != "":
		var taille := int(r * (0.72 if texte.length() < 4 else (0.58 if texte.length() < 5 else 0.48)))
		var l := Cadre.police().get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		c.draw_string(Cadre.police(), p + Vector2(-l * 0.5, taille * 0.36), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(CREME, force))


## Une carte à plat ; Regles.CACHEE montre le dos.
static func carte(c: CanvasItem, r: Rect2, id: int, voile := 1.0) -> void:
	if _cartes == null:
		_cartes = load("res://textures/cartes.png")
	var t := _cartes.get_size() / Vector2(13, 5)
	var ou := Vector2(0, 4) if id == Regles.CACHEE else Vector2(id % 13, id / 13)
	c.draw_rect(Rect2(r.position + Vector2(2, 4), r.size).grow(-2), Color(0, 0, 0, 0.35), true)
	c.draw_texture_rect_region(_cartes, r, Rect2(ou * t, t), Color(voile, voile, voile))


static func ecrire(c: CanvasItem, r: Rect2, texte: String, taille: int, couleur := Cadre.CREME, centre := true) -> void:
	while taille > 10 and Cadre.police().get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x > r.size.x:
		taille -= 1
	var l := Cadre.police().get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var p := Vector2(r.position.x + ((r.size.x - l) * 0.5 if centre else 0.0), r.position.y + r.size.y * 0.5 + taille * 0.36)
	c.draw_string(Cadre.police(), p + Vector2(1, 2), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(0.05, 0.02, 0.08, 0.8 * couleur.a))
	c.draw_string(Cadre.police(), p, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


static var _fond: StyleBoxFlat

## Le fond prune à coins ronds des petites listes posées sur l'image.
static func fond(c: CanvasItem, r: Rect2) -> void:
	if _fond == null:
		_fond = StyleBoxFlat.new()
		_fond.bg_color = Color(0.13, 0.05, 0.18, 0.80)
		_fond.set_corner_radius_all(16)
		_fond.border_color = Color("e2b48c", 0.45)
		_fond.set_border_width_all(1)
	c.draw_style_box(_fond, r)
