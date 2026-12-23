class_name EcranChaudron
extends EcranDuJoueur
## L'écran de l'apprenti sorcier : huit ingrédients à jeter, ce que contient déjà le chaudron, et le grimoire des recettes
## trouvées. Les amis voient le même contenu : chacun peut ajouter le sien.

const REGLES := "Jetez trois ingrédients dans le chaudron, dans l'ordre que vous voulez. Vos amis peuvent y mettre les leurs : tout le monde partage la même potion.\n\nAu troisième, ça bout… puis pouf ! Tous ceux qui sont autour sont ensorcelés quelques secondes. Éloignez-vous si vous préférez regarder.\n\nDouze recettes sont à trouver. Le grimoire donne un indice pour chacune, et les gardiens aussi. Il vous manque un seul ingrédient ? L'effet arrive quand même, mais il dure moins longtemps.\n\nChaque recette découverte rapporte 100 pièces."

var au: AuChaudron

var _boutons: Array[Button] = []
var _statut: Label
var _etat: Label
var _vider: Button
var _grimoire: Button
var _pages: Cadre
var _creux: Control
var _t := 0.0


## Le dessin d'un ingrédient.
class Dessin extends Control:
	var numero := 0
	var taille := 40.0

	static func creer(i: int, centre: Vector2, t: float) -> Dessin:
		var d := Dessin.new()
		d.numero = i
		d.taille = t
		d.position = centre
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return d

	func _draw() -> void:
		tracer(self, numero, Vector2.ZERO, taille)

	static func _forme(points: Array, c: Vector2, k: float) -> PackedVector2Array:
		var p := PackedVector2Array()
		for q: Vector2 in points:
			p.append(c + q * k)
		return p

	static func tracer(sur: Control, i: int, c: Vector2, t: float) -> void:
		var k := t / 40.0
		var teinte: Color = Recettes.INGREDIENTS[i]["couleur"]
		var clair := teinte.lerp(Color.WHITE, 0.55)
		var sombre := teinte.darkened(0.45)
		sur.draw_circle(c, 22.0 * k, Color(teinte, 0.16), true, -1.0, true)
		match i:
			0:                                  # champignon
				sur.draw_colored_polygon(_forme([Vector2(-4, 0), Vector2(4, 0), Vector2(6, 15), Vector2(-6, 15)], c, k), clair)
				var h := []
				for a in 17:
					h.append(Vector2(-cos(PI * a / 16.0) * 16.0, 2.0 - sin(PI * a / 16.0) * 15.0))
				sur.draw_colored_polygon(_forme(h, c, k), teinte)
				for q: Vector2 in [Vector2(-7, -4), Vector2(2, -8), Vector2(8, -2)]:
					sur.draw_circle(c + q * k, 2.3 * k, Color.WHITE, true, -1.0, true)
			1:                                  # pétale
				var h := []
				for a in 25:
					var u := a / 24.0
					h.append(Vector2(sin(PI * u) * 10.0 * (0.7 + 0.5 * u), 16.0 - 33.0 * u))
				for a in 25:
					var u := 1.0 - a / 24.0
					h.append(Vector2(-sin(PI * u) * 8.0 * (0.7 + 0.5 * u), 16.0 - 33.0 * u))
				sur.draw_colored_polygon(_forme(h, c, k), teinte)
				sur.draw_polyline(_forme([Vector2(0, 14), Vector2(1, 2), Vector2(0, -13)], c, k), clair, 2.0 * k, true)
			2:                                  # aile d'or
				for s: float in [-1.0, 1.0]:
					sur.draw_colored_polygon(_forme([Vector2(0, 2), Vector2(5 * s, -12), Vector2(15 * s, -15), Vector2(17 * s, -5), Vector2(9 * s, 3)], c, k), teinte)
					sur.draw_colored_polygon(_forme([Vector2(0, 2), Vector2(9 * s, 4), Vector2(11 * s, 13), Vector2(4 * s, 14)], c, k), teinte.darkened(0.15))
				for q: Vector2 in [Vector2(-12, 16), Vector2(13, 17), Vector2(1, 18)]:
					sur.draw_circle(c + q * k, 1.6 * k, clair, true, -1.0, true)
			3:                                  # bave : une flaque qui coule
				sur.draw_circle(c + Vector2(-5, -3) * k, 9.0 * k, teinte, true, -1.0, true)
				sur.draw_circle(c + Vector2(6, -5) * k, 7.5 * k, teinte, true, -1.0, true)
				for q: Vector3 in [Vector3(-9, 13, 3.4), Vector3(0, 9, 3.0), Vector3(8, 15, 3.2)]:
					sur.draw_line(c + Vector2(q.x, -2) * k, c + Vector2(q.x, q.y) * k, teinte, q.z * 1.7 * k, true)
					sur.draw_circle(c + Vector2(q.x, q.y) * k, q.z * k, teinte, true, -1.0, true)
				sur.draw_circle(c + Vector2(-7, -6) * k, 2.4 * k, Color.WHITE, true, -1.0, true)
			4:                                  # gouttes
				for g: Vector3 in [Vector3(-3, 3, 9.5), Vector3(10, -7, 4.6)]:
					var o := c + Vector2(g.x, g.y) * k
					sur.draw_circle(o, g.z * k, teinte, true, -1.0, true)
					sur.draw_colored_polygon(PackedVector2Array([o + Vector2(-g.z * 0.90, -g.z * 0.42) * k, o + Vector2(0, -g.z * 2.0) * k, o + Vector2(g.z * 0.90, -g.z * 0.42) * k]), teinte)
					sur.draw_circle(o + Vector2(-g.z * 0.35, g.z * 0.1) * k, g.z * 0.25 * k, Color.WHITE, true, -1.0, true)
			5:                                  # écailles
				for q: Vector2 in [Vector2(-8, -8), Vector2(8, -8), Vector2(0, 2)]:
					var h := []
					for a in 17:
						h.append(q + Vector2(cos(PI * a / 16.0) * 9.0, sin(PI * a / 16.0) * 12.0))
					h.append(q + Vector2(-9, -3))
					h.append(q + Vector2(9, -3))
					sur.draw_colored_polygon(_forme(h, c, k), teinte)
					sur.draw_polyline(_forme(h.slice(0, 17), c, k), Color("ffd98a"), 1.6 * k, true)
			6:                                  # cristal
				sur.draw_colored_polygon(_forme([Vector2(-7, 15), Vector2(-9, -4), Vector2(-1, -18), Vector2(8, -5), Vector2(7, 15)], c, k), teinte)
				sur.draw_colored_polygon(_forme([Vector2(-1, -18), Vector2(8, -5), Vector2(7, 15), Vector2(1, 15), Vector2(1, -4)], c, k), sombre)
				sur.draw_polyline(_forme([Vector2(-9, -4), Vector2(1, -4), Vector2(8, -5)], c, k), clair, 1.5 * k, true)
			7:                                  # piment
				var h := []
				for a in 21:
					var u := a / 20.0
					h.append(Vector2(-9.0 + 20.0 * u * u, -9.0 + 26.0 * u) + Vector2(6.0, 1.5) * sqrt(1.0 - u))
				for a in 21:
					var u := 1.0 - a / 20.0
					h.append(Vector2(-9.0 + 20.0 * u * u, -9.0 + 26.0 * u) - Vector2(6.0, -1.5) * sqrt(1.0 - u))
				sur.draw_colored_polygon(_forme(h, c, k), teinte)
				sur.draw_polyline(_forme([Vector2(-9, -9), Vector2(-7, -15), Vector2(-2, -18)], c, k), Color("7bc04a"), 3.4 * k, true)


static func creer(a: AuChaudron) -> EcranChaudron:
	var e := EcranChaudron.new()
	e.au = a
	e.chef = a.jeu
	return e


func _ready() -> void:
	_preparer()
	var gauche := _coin(Vector2.ZERO)
	var plaque := Cadre.creer(Rect2(24, 18, 372, 84), 26.0)
	gauche.add_child(plaque)
	_mot(plaque, Rect2(22, 8, 330, 38), "Le chaudron", 26, Cadre.DORE)
	_statut = _mot(plaque, Rect2(22, 44, 330, 30), "", 18)
	_gros(gauche, Rect2(24, 112, 218, 46), "S'éloigner", func() -> void: au.quitter(), 18)
	_gros(gauche, Rect2(252, 112, 112, 46), "Règles", _montrer_aide, 18)
	_ouvrir_panneau()
	_mot(_cadre, Rect2(30, 14, 568, 42), "Trois ingrédients, et advienne que pourra", 24, Cadre.DORE)
	for i in Recettes.INGREDIENTS.size():
		var r := Rect2(24 + (i % 2) * 294, 64 + (i / 2) * 72, 286, 64)
		var b := _gros(_cadre, r, "", _jeter.bind(i), 19)
		b.name = "Ingredient_%d" % i
		b.add_child(Dessin.creer(i, Vector2(38, 32), 40.0))
		var l := _mot(b, Rect2(72, 0, 206, 64), Recettes.INGREDIENTS[i]["nom"], 19)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_boutons.append(b)
	_creux = Control.new()
	_creux.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_creux.position = Vector2(0, 412)
	_creux.draw.connect(_dessiner_creux)
	_cadre.add_child(_creux)
	_etat = _mot(_cadre, Rect2(24, 482, 580, 30), "", 19, Cadre.CREME, true)
	_grimoire = _gros(_cadre, Rect2(24, 520, 370, 48), "", _ouvrir_grimoire, 20)
	_vider = _gros(_cadre, Rect2(406, 520, 198, 48), "Vider", func() -> void: au.jeu.marmite.demander("vider"), 19)
	rafraichir()


func _process(delta: float) -> void:
	_t += delta
	_creux.queue_redraw()


func _montrer_aide() -> void:
	_montrer_regles("La magie de Vipéria", REGLES)


## Espace : referme ce qui est ouvert.
func action_principale() -> void:
	if is_instance_valid(_aide):
		_montrer_aide()
	elif is_instance_valid(_pages):
		_ouvrir_grimoire()


func _unhandled_key_input(e: InputEvent) -> void:
	var t := e as InputEventKey
	if t and t.pressed and not t.echo and t.physical_keycode >= KEY_1 and t.physical_keycode <= KEY_8:
		_jeter(t.physical_keycode - KEY_1)
		get_viewport().set_input_as_handled()


func _jeter(i: int) -> void:
	if not is_instance_valid(_aide) and not is_instance_valid(_pages) and not _boutons[i].disabled:
		au.verser(i)


func rafraichir() -> void:
	var m := au.jeu.marmite
	var dans: Array = m.etat["dans"]
	var plein := dans.size() >= Recettes.COMBIEN
	for b in _boutons:
		b.disabled = plein
	_vider.disabled = plein or dans.is_empty()
	var reste := Recettes.COMBIEN - dans.size()
	_etat.text = "Ça bout ! Reculez, ou restez…" if plein else ("Encore %d ingrédient%s" % [reste, "s" if reste > 1 else ""] if not dans.is_empty() else "Choisissez le premier ingrédient")
	_grimoire.text = "Grimoire : %d recette%s sur %d" % [Recettes.combien(), "s" if Recettes.combien() > 1 else "", Recettes.RECETTES.size()]
	var autour := au.jeu.amis.values().filter(func(a: JoueurDistant) -> bool: return a.visible and Vector2(a.position.x, a.position.z).length() < Marmite.PORTEE).size()
	_statut.text = "Avec %d ami%s autour" % [autour, "s" if autour > 1 else ""] if autour > 0 else "Vous êtes seul face à lui" if not au.jeu.reseau.en_salon() else "Vos amis peuvent vous rejoindre"


func _dessiner_creux() -> void:
	var m := au.jeu.marmite
	var dans: Array = m.etat["dans"]
	for k in Recettes.COMBIEN:
		var c := Vector2(134 + 180 * k, 20)
		var ici := k == dans.size()
		_creux.draw_circle(c, 31.0, Color(0.06, 0.02, 0.10, 0.85), true, -1.0, true)
		_creux.draw_arc(c, 31.0, 0, TAU, 40, Color(1.0, 0.78, 0.45, 0.55 + 0.35 * sin(_t * 4.0)) if ici else Color(0.89, 0.71, 0.55, 0.45), 2.4 if ici else 1.6, true)
		if k < dans.size():
			Dessin.tracer(_creux, dans[k], c, 40.0 + (3.0 * sin(_t * 14.0 + k) if m.bout() else 0.0))
			var par: int = m.etat["par"][k]
			var nom: String = au.jeu.amis[par].pseudo if au.jeu.amis.has(par) else ""
			if nom != "":
				_creux.draw_string(Cadre.police(), c + Vector2(38, 5), nom, HORIZONTAL_ALIGNMENT_LEFT, 100.0, 15, Color("9fe8d0"))
		else:
			_creux.draw_string(Cadre.police(), c + Vector2(-5, 8), str(k + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.94, 0.87, 0.35))


## Les douze recettes : celles qu'on a trouvées, et un indice pour les autres. Un second appel referme.
func _ouvrir_grimoire() -> void:
	if is_instance_valid(_pages):
		_pages.queue_free()
		_pages = null
		return
	_pages = Cadre.creer(Rect2(Vector2.ZERO, PANNEAU.size), 26.0)
	_pages.mouse_filter = Control.MOUSE_FILTER_STOP
	_pages.teinter(Color(0.24, 0.10, 0.30, 1.0), Color(0.10, 0.04, 0.15, 1.0))
	_cadre.add_child(_pages)
	_mot(_pages, Rect2(30, 10, 568, 40), "Le grimoire de Vipéria", 26, Cadre.DORE)
	for i in Recettes.RECETTES.size():
		var f := Recettes.RECETTES[i]
		var y := 54.0 + i * 38.5
		if i % 2 == 0:
			var fond := ColorRect.new()
			fond.color = Color(1, 0.85, 0.95, 0.05)
			fond.position = Vector2(20, y)
			fond.size = Vector2(588, 38.5)
			fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_pages.add_child(fond)
		if Recettes.connue(i):
			_mot(_pages, Rect2(32, y + 4, 300, 30), f["nom"], 19, Color("ffd98a"))
			for k in Recettes.COMBIEN:
				_pages.add_child(Dessin.creer(f["avec"][k], Vector2(430 + 62 * k, y + 19), 30.0))
		else:
			var l := _mot(_pages, Rect2(32, y, 566, 38), f["indice"], 15, Color(1, 0.94, 0.87, 0.78))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.size = Vector2(566, 38)
	_dorer(_gros(_pages, Rect2(194, 524, 240, 48), "Refermer", _ouvrir_grimoire, 20))
