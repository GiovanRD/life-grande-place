class_name EcranVitrine
extends EcranDuJoueur
## Le comptoir des lots : la collection du joueur, ce qu'il peut échanger contre ses tickets et la peluche qu'il porte sur l'épaule.

const PLACE := Rect2(700, 96, 812, 640)
const COLONNES := 4
const CASE := Vector2(182, 128)
const PORTRAIT := Vector2i(192, 192)

var au: AuArcade
var _tickets: Label
var _grille: Control
var _fiche: Control
var _choisi := 0


static func creer(a: AuArcade) -> EcranVitrine:
	var e := EcranVitrine.new()
	e.au = a
	e.chef = a.jeu
	return e


## Le portrait d'un lot (textures/lots.png, voir outils/portraits_lots.gd).
static func portrait(lot: int, r: Rect2) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = load("res://textures/lots.png")
	@warning_ignore("integer_division")
	a.region = Rect2(Vector2(lot % 4, lot / 4) * Vector2(PORTRAIT), PORTRAIT)
	var t := TextureRect.new()
	t.texture = a
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _ready() -> void:
	_preparer()
	var gauche := _coin(Vector2.ZERO)
	var plaque := Cadre.creer(Rect2(24, 18, 372, 88), 26.0)
	gauche.add_child(plaque)
	plaque.add_child(DessinsJeu.ticket(50.0))
	plaque.get_child(-1).position = Vector2(46, 44)
	_mot(plaque, Rect2(86, 8, 270, 38), "Le comptoir des lots", 23, Cadre.DORE)
	_tickets = _mot(plaque, Rect2(86, 44, 270, 32), "", 18)
	_gros(gauche, Rect2(24, 116, 128, 48), "Quitter", func() -> void: au.quitter(), 19)
	_cadre = Cadre.creer(PLACE, 26.0)
	_cadre.mouse_filter = Control.MOUSE_FILTER_STOP
	_cadre.teinter(Color(0.22, 0.09, 0.26, 0.93), Color(0.09, 0.035, 0.13, 0.96))
	_coin(Vector2(1, 0.5)).add_child(_cadre)
	chef.interface.faire_place(true, true)
	_choisi = maxi(Vitrine.porte, 0)
	rafraichir()


func action_principale() -> void:
	pass


func rafraichir() -> void:
	if not is_inside_tree():
		return
	_tickets.text = "%s ticket%s" % [DessinsJeu.somme(Vitrine.tickets), "s" if Vitrine.tickets > 1 else ""]
	if is_instance_valid(_grille):
		_grille.queue_free()
	_grille = Control.new()
	_grille.size = PLACE.size
	_grille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cadre.add_child(_grille)
	_mot(_grille, Rect2(28, 12, 500, 40), "Ma collection   %d / %d" % [Vitrine.combien_de_lots(), Lots.TOUS.size()], 24, Cadre.DORE)
	for i in Lots.TOUS.size():
		_faire_case(i)
	_faire_fiche()


func _faire_case(i: int) -> void:
	var f := Lots.TOUS[i]
	@warning_ignore("integer_division")
	var r := Rect2(Vector2(22, 58) + Vector2(i % COLONNES, i / COLONNES) * (CASE + Vector2(10, 6)), CASE)
	r.size.y -= 6.0
	var b := _gros(_grille, r, "", func() -> void:
		_choisi = i
		rafraichir())
	var s := b.get_theme_stylebox("normal") as StyleBoxFlat
	s.border_color = Color(Lots.TONS_RANGS[f["rang"]], 1.0 if i == _choisi else 0.45)
	s.set_border_width_all(3 if i == _choisi else 1)
	if i == _choisi:
		s.bg_color = Color(0.42, 0.19, 0.44, 0.96)
	var p := portrait(i, Rect2(42, 2, 98, 98))
	var nombre := Vitrine.lots[i]
	if nombre == 0:
		p.modulate = Color(0.10, 0.04, 0.16, 0.85)                 # une ombre : il reste à trouver
	b.add_child(p)
	_mot(b, Rect2(4, 96, 174, 24), f["nom"], 13, Cadre.CREME if nombre > 0 else Color(1, 0.94, 0.87, 0.5), true)
	if nombre > 1:
		_mot(b, Rect2(134, 4, 42, 26), "x%d" % nombre, 16, Cadre.DORE, true)
	if Vitrine.porte == i:
		var n := Cadre.creer(Rect2(6, 6, 58, 24), 12.0)
		n.teinter(Color("2f9a6a"), Color("1a5a48"))
		b.add_child(n)
		_mot(n, Rect2(0, 0, 58, 23), "Porté", 13, Color.WHITE, true)


func _faire_fiche() -> void:
	var f := Lots.TOUS[_choisi]
	var prix := Lots.PRIX[f["rang"]]
	var y := 600.0 - 8.0
	var a_lui := Vitrine.lots[_choisi] > 0
	_mot(_grille, Rect2(28, y - 2, 240, 28), f["nom"], 18, Cadre.CREME)
	_mot(_grille, Rect2(28, y + 20, 240, 22), Lots.NOMS_RANGS[f["rang"]], 14, Lots.TONS_RANGS[f["rang"]])
	var e := _gros(_grille, Rect2(280, y - 4, 262, 44), "Échanger : %d tickets" % prix, func() -> void: au.echanger(_choisi), 18)
	e.disabled = Vitrine.tickets < prix
	if not e.disabled:
		_dorer(e)
	var p := _gros(_grille, Rect2(556, y - 4, 228, 44), "Ne plus le porter" if Vitrine.porte == _choisi else "Le porter", func() -> void: au.porter(_choisi), 18)
	p.disabled = not a_lui
