class_name Interface
extends CanvasLayer
## L'interface du visuel, bouton par bouton. Les positions sont celles de l'image (1536 x 768), accrochées aux bords
## de l'écran : elles restent en place quand la fenêtre s'élargit. L'interface n'agit pas elle-même, elle prévient Jeu.

signal geste_choisi(nom: String, duree: float)
signal interaction(quoi: String)
signal promenade(nom: String)
signal message(texte: String)
signal photo
signal menu(quoi: String)
signal rejoindre(h: Habitant)
signal ecriture(en_cours: bool)
signal decision(oui: bool)                    # réponse à une invitation
signal danse_arretee                          # bouton « Arrêter de danser », ou invitation retirée
signal salon(quoi: String, valeur: String)    # ouvrir, wifi, rejoindre, quitter
signal vers_joueur(quoi: String, id: int)     # aller, danser
signal propose                                # « Jouer… » : ce qui est à portée de main

const LARGE := 1536.0
const HAUT := 768.0

var manche: Manche
var carte: Carte
var reseau: Reseau
var lieu: Lieu

var _zone: Control                     # tout, à l'intérieur de la zone sûre de l'écran
var _nom: Label
var _titre: Label
var _nom_lieu: Label
var _niveau: Label
var _visage: TextureRect
var _pieces: Label
var _pastille: Control
var _champ: LineEdit
var _journal: VBoxContainer
var _panneau: Control
var _panneau_nom := ""
var _annonce: Cadre
var place_annonces := Vector2(0.5, 84):      # leur centre (part de la largeur) et leur haut : un écran peut les décaler
	set(v):
		place_annonces = v
		if is_instance_valid(_annonce):
			_poser_annonce(_annonce.size.x)
var _eclair: ColorRect
var _nouvelles: Array[String] = []
var _bulles: Array[Dictionary] = []
var _question: Cadre                         # invitation reçue
var _bouton_danse: Button
var _coins: Array[Control] = []
var _barre: Cadre                            # où l'on écrit
var _bouton_propose: Button
var _texte_propose := ""
var _joue := false                           # installé à un jeu


func _ready() -> void:
	_zone = Control.new()
	_zone.set_anchors_preset(Control.PRESET_FULL_RECT)
	_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_zone)
	_faire_profil()
	_faire_lieu()
	_faire_pieces()
	_faire_colonne()
	_faire_bas()
	_eclair = ColorRect.new()
	_eclair.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eclair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eclair.color = Color(1, 1, 1, 0)
	add_child(_eclair)
	get_viewport().size_changed.connect(_ajuster)
	_ajuster()


## Encoche et coins ronds des téléphones.
func _ajuster() -> void:
	var m := Telephone.marges(get_viewport().get_visible_rect().size)
	_zone.offset_left = m.x
	_zone.offset_right = -m.y


## Un coin de l'écran dont l'intérieur garde les coordonnées du visuel.
func _coin(ancre: Vector2) -> Control:
	var c := Control.new()
	c.anchor_left = ancre.x
	c.anchor_right = ancre.x
	c.anchor_top = ancre.y
	c.anchor_bottom = ancre.y
	c.offset_left = -LARGE * ancre.x
	c.offset_right = -LARGE * ancre.x
	c.offset_top = -HAUT * ancre.y
	c.offset_bottom = -HAUT * ancre.y
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone.add_child(c)
	_coins.append(c)
	return c


func _ecrire(parent: Control, r: Rect2, t: String, taille: int, centre := false, couleur := Cadre.CREME) -> Label:
	var l := Cadre.texte(t, taille, couleur, centre)
	l.position = r.position
	l.size = r.size
	l.clip_text = true
	parent.add_child(l)
	return l


func _rond(parent: Control, centre: Vector2, r: float, icone: String, action: Callable, ecrit := "", dedans := false) -> BoutonRond:
	var b := BoutonRond.creer(centre, r, icone, ecrit, dedans)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


# --- Construction --------------------------------------------------------------------------------------------------------------

func _faire_profil() -> void:
	var c := _coin(Vector2.ZERO)
	c.add_child(Cadre.creer(Rect2(46, 18, 343, 92), 44.0))
	var rond := Cadre.creer(Rect2(23, 10, 121, 117))
	c.add_child(rond)
	_visage = TextureRect.new()
	_visage.position = Vector2(29, 14)
	_visage.size = Vector2(109, 109)
	_visage.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_visage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/medaillon.gdshader")
	_visage.material = m
	c.add_child(_visage)
	c.add_child(Cadre.creer(Rect2(109, 84, 43, 43)))
	_niveau = _ecrire(c, Rect2(109, 84, 43, 42), "56", 21, true)
	c.add_child(Icone.creer("papillon", Vector2(174, 45), 32))
	_nom = _ecrire(c, Rect2(196, 24, 182, 42), "Yuston", 30)
	var trait_ := ColorRect.new()
	trait_.color = Color("d9a98a", 0.6)
	trait_.position = Vector2(162, 66)
	trait_.size = Vector2(196, 1.5)
	c.add_child(trait_)
	c.add_child(Icone.creer("discord", Vector2(174, 85), 29))
	_titre = _ecrire(c, Rect2(196, 70, 182, 29), "Officier LIFE", 19)
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(23, 10)
	b.size = Vector2(366, 117)
	for s: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void: menu.emit("personnage"))
	c.add_child(b)


func _faire_lieu() -> void:
	var c := _coin(Vector2(0.5, 0))
	c.add_child(Cadre.creer(Rect2(593, 18, 350, 49)))
	_nom_lieu = _ecrire(c, Rect2(652, 18, 232, 47), "Grande Place", 24, true)
	for x: float in [632.0, 904.0]:
		c.add_child(Icone.creer("papillon", Vector2(x, 43), 36, Color("ffd9f4"), Color("ea8ad6")))
	for y: float in [18.0, 66.0]:
		c.add_child(Etincelle.creer(Vector2(768, y), 11.0))


func _faire_pieces() -> void:
	var c := _coin(Vector2(1, 0))
	c.add_child(Cadre.creer(Rect2(1146, 25, 200, 49)))
	var p := TextureRect.new()
	p.texture = load("res://textures/piece.png")
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.position = Vector2(1128, 17)
	p.size = Vector2(64, 64)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(p)
	_pieces = _ecrire(c, Rect2(1194, 25, 112, 48), "2 500", 26, true)
	_rond(c, Vector2(1321, 49), 20.0, "plus", func() -> void: annoncer("Attrapez les papillons d'or : 50 pièces chacun."))
	_rond(c, Vector2(1394, 49), 31.0, "cloche", _ouvrir_nouvelles)
	_pastille = Control.new()
	_pastille.position = Vector2(1417, 27)
	_pastille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pastille.draw.connect(func() -> void:
		_pastille.draw_circle(Vector2.ZERO, 11.0, Color("e02434"), true, -1.0, true)
		_pastille.draw_string(Cadre.police(), Vector2(-3, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE))
	c.add_child(_pastille)
	_rond(c, Vector2(1476, 49), 31.0, "menu", _ouvrir_menu)


func _faire_colonne() -> void:
	var c := _coin(Vector2(1, 0.5))
	_rond(c, Vector2(1463, 192), 42.0, "emotions", _ouvrir_gestes.bind("Émotions", Geste.EMOTIONS), "Émotions")
	_rond(c, Vector2(1463, 292), 42.0, "danses", _ouvrir_gestes.bind("Danses", Geste.DANSES), "Danses")
	_rond(c, Vector2(1463, 392), 42.0, "interactions", _ouvrir_interactions, "Interactions")
	_rond(c, Vector2(1463, 496), 42.0, "promenades", _ouvrir_promenades, "Promenades")
	var d := _coin(Vector2(1, 1))
	_rond(d, Vector2(1466, 611), 36.0, "photo", func() -> void: photo.emit())
	_rond(d, Vector2(1466, 703), 36.0, "plein", func() -> void: menu.emit("plein_ecran"))
	_rond(d, Vector2(1358, 685), 52.0, "carte", _ouvrir_carte, "Carte", true)
	_rond(d, Vector2(1238, 693), 45.0, "micro", func() -> void: annoncer("On ne se parle pas encore à voix haute : écrivez, vos amis vous lisent !"))
	_rond(d, Vector2(1136, 713), 32.0, "groupe", _ouvrir_salon)


func _faire_bas() -> void:
	var c := _coin(Vector2(0, 1))
	manche = Manche.new()
	manche.position = Vector2(165, 613) - Vector2.ONE * Manche.RAYON
	c.add_child(manche)
	_rond(c, Vector2(324, 713), 32.0, "bulle", _ouvrir_journal)
	# La barre de message s'étire entre les boutons de gauche et ceux de droite.
	var barre := Cadre.creer(Rect2(0, 0, 100, 52), 26.0)
	barre.anchor_right = 1.0
	barre.anchor_top = 1.0
	barre.anchor_bottom = 1.0
	barre.offset_left = 372
	barre.offset_right = 1084 - LARGE
	barre.offset_top = 688 - HAUT
	barre.offset_bottom = 740 - HAUT
	barre.mouse_filter = Control.MOUSE_FILTER_STOP
	_zone.add_child(barre)
	_barre = barre
	_champ = LineEdit.new()
	_champ.set_anchors_preset(Control.PRESET_FULL_RECT)
	_champ.offset_left = 22
	_champ.offset_right = -62
	_champ.placeholder_text = "Écrire un message…"
	_champ.max_length = 120
	_champ.flat = true
	for s: String in ["normal", "focus", "read_only"]:
		_champ.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_champ.add_theme_font_override("font", Cadre.police())
	_champ.add_theme_font_size_override("font_size", 21)
	_champ.add_theme_color_override("font_color", Cadre.CREME)
	_champ.add_theme_color_override("font_placeholder_color", Color("eadfe6"))
	_champ.add_theme_color_override("caret_color", Cadre.DORE)
	_champ.text_submitted.connect(func(_t: String) -> void: _envoyer())
	_champ.focus_entered.connect(func() -> void: ecriture.emit(true))
	_champ.focus_exited.connect(func() -> void: ecriture.emit(false))
	barre.add_child(_champ)
	var envoi := BoutonRond.creer(Vector2(0, 0), 25.0, "envoyer")
	envoi._cadre.visible = false
	envoi.anchor_left = 1.0
	envoi.anchor_right = 1.0
	envoi.offset_left = -64
	envoi.offset_right = -14
	envoi.offset_top = 1
	envoi.offset_bottom = 51
	envoi.pressed.connect(_envoyer)
	barre.add_child(envoi)
	_journal = VBoxContainer.new()
	_journal.anchor_top = 1.0
	_journal.anchor_bottom = 1.0
	_journal.offset_left = 384
	_journal.offset_right = 900
	_journal.offset_top = -HAUT + 520
	_journal.offset_bottom = -HAUT + 678
	_journal.alignment = BoxContainer.ALIGNMENT_END
	_journal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journal.add_theme_constant_override("separation", 2)
	_zone.add_child(_journal)


# --- Ce que Jeu met à jour --------------------------------------------------------------------------------------------------------

func nommer(l: Lieu) -> void:
	lieu = l
	_nom_lieu.text = l.titre
	_nom_lieu.add_theme_font_size_override("font_size", 24 if l.titre.length() < 14 else 22)


func presenter(id: String, pseudo: String, titre: String, niveau: int) -> void:
	_nom.text = pseudo
	_titre.text = titre
	_niveau.text = str(niveau)
	_visage.texture = load("res://textures/portrait_%s.png" % id)
	var t := 30
	while t > 16 and Cadre.police().get_string_size(pseudo, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x > 176.0:
		t -= 1
	_nom.add_theme_font_size_override("font_size", t)


func compter(pieces: int) -> void:
	_pieces.text = ("%d %03d" % [pieces / 1000, pieces % 1000]) if pieces >= 1000 else str(pieces)
	var t := create_tween()
	_pieces.modulate = Color(1.6, 1.4, 0.8)
	t.tween_property(_pieces, "modulate", Color.WHITE, 0.6)


## Une nouvelle dans la cloche.
func signaler(texte: String) -> void:
	_nouvelles.push_front(texte)
	_nouvelles.resize(mini(_nouvelles.size(), 7))
	_pastille.visible = true


## Un court message en haut de l'écran.
func _poser_annonce(large: float) -> void:
	_annonce.anchor_left = place_annonces.x
	_annonce.anchor_right = place_annonces.x
	_annonce.offset_left = -large * 0.5
	_annonce.offset_right = large * 0.5
	_annonce.offset_top = place_annonces.y
	_annonce.offset_bottom = place_annonces.y + 46


func annoncer(texte: String) -> void:
	if is_instance_valid(_annonce):
		_annonce.queue_free()
	var large := Cadre.police().get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 60.0
	_annonce = Cadre.creer(Rect2(0, 0, large, 46))
	_poser_annonce(large)
	_zone.add_child(_annonce)
	var l := Cadre.texte(texte, 20, Cadre.CREME, true)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	_annonce.add_child(l)
	_annonce.modulate.a = 0.0
	var t := _annonce.create_tween()
	t.tween_property(_annonce, "modulate:a", 1.0, 0.25)
	t.tween_interval(3.4)
	t.tween_property(_annonce, "modulate:a", 0.0, 0.5)
	t.tween_callback(_annonce.queue_free)


func eclair() -> void:
	_eclair.color.a = 0.85
	create_tween().tween_property(_eclair, "color:a", 0.0, 0.5)


func est_ouverte() -> bool:
	return is_instance_valid(_panneau)


func ecrire() -> void:
	fermer()
	_champ.grab_focus()


# --- Messages ------------------------------------------------------------------------------------------------------------------------

func _envoyer() -> void:
	var t := _champ.text.strip_edges()
	_champ.clear()
	_champ.release_focus()
	if t != "":
		message.emit(t)


var _lignes: Array[Array] = []       # [qui, texte]


func noter(qui: String, texte: String, couleur := Cadre.DORE) -> void:
	_lignes.append([qui, texte])
	if _lignes.size() > 40:
		_lignes.pop_front()
	var l := RichTextLabel.new()
	l.bbcode_enabled = false
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_habiller(l, 18)
	l.push_color(couleur)
	l.add_text(qui + " : ")
	l.pop()
	l.add_text(texte)
	_journal.add_child(l)
	while _journal.get_child_count() > 5:
		_journal.get_child(0).free()
	var t := l.create_tween()
	t.tween_interval(9.0)
	t.tween_property(l, "modulate:a", 0.0, 1.0)
	t.tween_callback(l.queue_free)


func _habiller(l: RichTextLabel, taille: int) -> void:
	l.add_theme_font_override("normal_font", Cadre.police())
	l.add_theme_font_size_override("normal_font_size", taille)
	l.add_theme_color_override("default_color", Cadre.CREME)
	l.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.08, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)


## Bulle de parole au-dessus de quelqu'un.
func bulle(qui: Node3D, texte: String, hauteur := 2.15, duree := 5.0) -> void:
	for b in _bulles:
		if b["qui"] == qui and is_instance_valid(b["cadre"]):
			(b["cadre"] as Control).queue_free()
	var l := Cadre.texte(texte, 18, Cadre.CREME, true)
	var large := minf(Cadre.police().get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 4.0, 300.0)
	var h := Cadre.police().get_multiline_string_size(texte, HORIZONTAL_ALIGNMENT_CENTER, large, 18).y
	h += 3.0 * maxf(roundf(h / Cadre.police().get_height(18)) - 1.0, 0.0)          # l'écart entre les lignes
	var c := Cadre.creer(Rect2(0, 0, large + 34, h + 20), 18.0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(17, 9)
	l.size = Vector2(large, h)
	c.add_child(l)
	c.visible = false
	add_child(c)
	move_child(c, 0)
	_bulles.append({"qui": qui, "cadre": c, "hauteur": hauteur, "fin": Time.get_ticks_msec() + duree * 1000.0})


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	for i in range(_bulles.size() - 1, -1, -1):
		var b := _bulles[i]
		if not is_instance_valid(b["cadre"]) or not is_instance_valid(b["qui"]) or Time.get_ticks_msec() > b["fin"]:
			if is_instance_valid(b["cadre"]):
				(b["cadre"] as Control).queue_free()
			_bulles.remove_at(i)
			continue
		var c: Control = b["cadre"]
		var p: Vector3 = (b["qui"] as Node3D).global_position + Vector3(0, b["hauteur"], 0)
		c.visible = cam != null and not cam.is_position_behind(p)
		if c.visible:
			var vue := get_viewport().get_visible_rect().size
			var q := cam.unproject_position(p) - Vector2(c.size.x * 0.5, c.size.y)
			# À une table, les bulles restent entre les boutons de gauche et le panneau du jeu.
			c.position = q.clamp(Vector2(384 if _joue else 12, 134), vue - c.size - Vector2(664 if _joue else 12, 96))


# --- Panneaux -----------------------------------------------------------------------------------------------------------------------------

func fermer() -> void:
	if is_instance_valid(_panneau):
		_panneau.queue_free()
	_panneau = null
	_panneau_nom = ""


## Ouvre un panneau (ou le referme s'il est déjà là). `r` en coordonnées du visuel, accroché en `ancre`.
func _ouvrir(nom: String, r: Rect2, ancre: Vector2) -> Cadre:
	var deja := _panneau_nom == nom
	fermer()
	if deja:
		return null
	_panneau_nom = nom
	# Un voile invisible : toucher à côté referme.
	var voile := Control.new()
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			fermer())
	add_child(voile)
	_panneau = voile
	var c := Cadre.creer(r, 26.0)
	c.anchor_left = ancre.x
	c.anchor_right = ancre.x
	c.anchor_top = ancre.y
	c.anchor_bottom = ancre.y
	c.offset_left = r.position.x - LARGE * ancre.x
	c.offset_right = r.end.x - LARGE * ancre.x
	c.offset_top = r.position.y - HAUT * ancre.y
	c.offset_bottom = r.end.y - HAUT * ancre.y
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.teinter(Color(0.25, 0.12, 0.32, 0.95), Color(0.11, 0.05, 0.16, 0.97))
	voile.add_child(c)
	_ecrire(c, Rect2(24, 12, r.size.x - 90, 36), nom, 24, false, Cadre.DORE)
	var x := Button.new()
	x.text = "×"
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.position = Vector2(r.size.x - 56, 8)
	x.size = Vector2(44, 44)
	x.add_theme_font_size_override("font_size", 32)
	x.add_theme_color_override("font_color", Cadre.CREME)
	x.pressed.connect(fermer)
	c.add_child(x)
	c.scale = Vector2.ONE * 0.94
	c.pivot_offset = r.size * 0.5
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.12)
	return c


func bouton(parent: Control, r: Rect2, t: String, action: Callable, taille := 20) -> Button:
	var b := Button.new()
	b.text = t
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Cadre.police())
	b.add_theme_font_size_override("font_size", taille)
	b.add_theme_color_override("font_color", Cadre.CREME)
	b.add_theme_color_override("font_hover_color", Color("ffe2ac"))
	b.add_theme_color_override("font_pressed_color", Color("ffe2ac"))
	for s: String in ["normal", "hover", "pressed", "focus"]:
		var f := StyleBoxFlat.new()
		f.bg_color = {"normal": Color(1, 0.85, 0.95, 0.09), "hover": Color(1, 0.80, 0.90, 0.22), "pressed": Color(1, 0.72, 0.5, 0.36), "focus": Color(0, 0, 0, 0)}[s]
		f.set_corner_radius_all(14)
		f.border_color = Color("e2b48c", 0.55 if s != "focus" else 0.0)
		f.set_border_width_all(1)
		b.add_theme_stylebox_override(s, f)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _ouvrir_gestes(titre: String, gestes: Dictionary) -> void:
	var c := _ouvrir(titre, Rect2(1010, 150 if titre == "Émotions" else 220, 386, 250), Vector2(1, 0.5))
	if c == null:
		return
	var i := 0
	for g: String in gestes:
		bouton(c, Rect2(20 + (i % 2) * 177, 58 + (i / 2) * 60, 169, 52), gestes[g][0], func() -> void:
			fermer()
			geste_choisi.emit(g, gestes[g][1]))
		i += 1


func _ouvrir_liste(titre: String, y: float, choix: Array, action: Callable) -> void:
	var pas := minf(58.0, 612.0 / choix.size())             # une très longue liste se serre un peu
	var haut := 74 + choix.size() * pas
	var c := _ouvrir(titre, Rect2(1010, clampf(y, 84.0, maxf(758.0 - haut, 84.0)), 386, haut), Vector2(1, 0.5))        # une longue liste ne déborde pas de l'écran
	if c == null:
		return
	for i in choix.size():
		bouton(c, Rect2(20, 58 + i * pas, 346, pas - 8.0), choix[i][1], func() -> void:
			fermer()
			action.call(choix[i][0]))


func _ouvrir_interactions() -> void:
	var choix := [["danser", "Inviter à danser"], ["saluer", "Saluer quelqu'un"], ["discuter", "Faire la conversation"], ["asseoir", "S'asseoir"], ["retrouver", "Retrouver un habitant…"]]
	if lieu.id == "theatre":
		choix.push_front(["instrument", "Jouer d'un instrument…"])
	elif lieu.id == "chateau":
		choix.push_front(["trone", "Monter sur le trône"])
	elif lieu.id == "arcade":
		choix.pop_back()
		choix.push_front(["comptoir", "Voir les lots au comptoir"])
		choix.push_front(["adresse", "Jeux d'adresse…"])
		choix.push_front(["bornes", "Jeux d'écran…"])
	elif lieu.id == "lac":
		choix.push_front(["pecher", "Pêcher au bord du lac"])
	elif lieu.id == "viperia":
		choix.push_front(["chaudron", "Mélanger une potion"])
	elif lieu.id == "psykoria":
		choix.push_front(["bol", "Prendre un bol chez Ajjumma"])
	_ouvrir_liste("Interactions", 212, choix,
		func(q: String) -> void:
			if q == "retrouver":
				_ouvrir_habitants()
			elif q == "instrument":
				_ouvrir_instruments()
			elif q in ["bornes", "adresse"]:
				_ouvrir_jeux(q == "bornes")
			else:
				interaction.emit(q))


## Les jeux de l'arcade : on y va tout seul.
func _ouvrir_jeux(ecrans: bool) -> void:
	var choix := []
	for j: String in JeuxArcade.JEUX:
		if (JeuxArcade.genre(j) == JeuxArcade.Genre.ECRAN) == ecrans:
			choix.append(["borne " + j, JeuxArcade.JEUX[j]["nom"]])
	_ouvrir_liste("Jeux d'écran" if ecrans else "Jeux d'adresse", 150, choix, func(q: String) -> void: interaction.emit(q))


func _ouvrir_instruments() -> void:
	var choix := []
	for i in Instruments.TOUS.size():
		choix.append(["instrument %d" % i, Instruments.TOUS[i]["nom"]])
	_ouvrir_liste("Instruments", 200, choix, func(q: String) -> void: interaction.emit(q))


func _ouvrir_promenades() -> void:
	var choix := []
	for nom: String in lieu.promenades:
		choix.append([nom, nom])
	for ou: String in Lieu.LIEUX:
		if ou != lieu.id and not Lieu.LIEUX[ou].has("cache"):
			choix.append(["> " + ou, Lieu.LIEUX[ou]["aller"]])
	_ouvrir_liste("Promenades", 330 - 29 * (choix.size() - 4), choix, func(q: String) -> void: promenade.emit(q))


func _ouvrir_menu() -> void:
	var choix := [["reprendre", "Reprendre"], ["personnage", "Changer de personnage"], ["qualite", "Image : " + Jeu.QUALITES[Jeu.qualite][0]], ["son", "Son : " + ("oui" if Jeu.son else "non")], ["retour", "Revenir à l'entrée"], ["film", "Revoir l'introduction"]]
	if not Telephone.est_la():                            # sur un téléphone, on quitte un jeu en balayant l'écran
		choix.append(["quitter", "Quitter le jeu"])
	_ouvrir_liste_haut("Menu", choix)


func _ouvrir_liste_haut(titre: String, choix: Array) -> void:
	var c := _ouvrir(titre, Rect2(1130, 92, 380, 74 + choix.size() * 56), Vector2(1, 0))
	if c == null:
		return
	for i in choix.size():
		bouton(c, Rect2(20, 58 + i * 56, 340, 48), choix[i][1], func() -> void:
			fermer()
			menu.emit(choix[i][0])
			if choix[i][0] in ["qualite", "son"]:
				_ouvrir_menu())


func _ouvrir_nouvelles() -> void:
	_pastille.visible = false
	var c := _ouvrir("Nouvelles", Rect2(1040, 92, 470, 330), Vector2(1, 0))
	if c == null:
		return
	var l := RichTextLabel.new()
	_habiller(l, 18)
	l.position = Vector2(24, 58)
	l.size = Vector2(424, 256)
	for n in _nouvelles:
		l.push_color(Cadre.DORE)
		l.add_text("•  ")
		l.pop()
		l.add_text(n + "\n")
	c.add_child(l)


func _ouvrir_journal() -> void:
	var c := _ouvrir("Conversation", Rect2(296, 330, 560, 340), Vector2(0, 1))
	if c == null:
		return
	var l := RichTextLabel.new()
	_habiller(l, 18)
	l.position = Vector2(24, 58)
	l.size = Vector2(514, 266)
	l.scroll_following = true
	if _lignes.is_empty():
		l.add_text("Rien pour l'instant. Écrivez un message : les habitants proches vous répondent.")
	for n in _lignes:
		l.push_color(Cadre.DORE)
		l.add_text(n[0] + " : ")
		l.pop()
		l.add_text(n[1] + "\n")
	c.add_child(l)


func _ouvrir_habitants() -> void:
	var gens := carte.foule.habitants if carte and carte.foule else ([] as Array[Habitant])
	var c := _ouvrir("%d habitants ici" % gens.size(), Rect2(926, 200, 470, 380), Vector2(1, 0.5))
	if c == null:
		return
	var d := ScrollContainer.new()
	d.position = Vector2(16, 56)
	d.size = Vector2(438, 310)
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c.add_child(d)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	d.add_child(g)
	for h in gens:
		var b := bouton(g, Rect2(), h.nom, func() -> void:
			fermer()
			rejoindre.emit(h), 18)
		b.custom_minimum_size = Vector2(134, 44)


# --- Jouer ensemble ------------------------------------------------------------------------------------------------------------------

const SALON := "Jouer ensemble"

func _ouvrir_salon() -> void:
	if reseau.en_salon():
		_salon_ouvert()
	elif reseau.en_connexion():
		var c := _ouvrir(SALON, Rect2(896, 420, 480, 180), Vector2(1, 1))
		if c:
			_ecrire(c, Rect2(24, 62, 432, 34), "Connexion en cours…", 20, true)
			bouton(c, Rect2(140, 112, 200, 48), "Annuler", func() -> void: salon.emit("quitter", ""))
	else:
		_salon_ferme()


func _salon_ferme() -> void:
	var c := _ouvrir(SALON, Rect2(896, 250, 480, 372), Vector2(1, 1))
	if c == null:
		return
	bouton(c, Rect2(24, 62, 432, 58), "Ouvrir un salon et inviter mes amis", func() -> void: salon.emit("ouvrir", ""), 21)
	_ecrire(c, Rect2(24, 132, 432, 28), "ou rejoindre un ami avec son code", 18, true)
	var fond := Cadre.creer(Rect2(24, 166, 280, 54), 27.0)
	fond.mouse_filter = Control.MOUSE_FILTER_PASS
	c.add_child(fond)
	var code := LineEdit.new()
	code.position = Vector2(16, 2)
	code.size = Vector2(248, 50)
	code.max_length = 15
	code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code.placeholder_text = "CODE"
	for s: String in ["normal", "focus"]:
		code.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	code.add_theme_font_override("font", Cadre.police())
	code.add_theme_font_size_override("font_size", 25)
	code.add_theme_color_override("font_color", Cadre.CREME)
	code.add_theme_color_override("font_placeholder_color", Color(1, 0.94, 0.9, 0.5))
	code.focus_entered.connect(func() -> void: ecriture.emit(true))
	code.focus_exited.connect(func() -> void: ecriture.emit(false))
	code.tree_exiting.connect(func() -> void: ecriture.emit(false))
	code.text_changed.connect(func(t: String) -> void:
		var k := code.caret_column
		code.text = t.to_upper()
		code.caret_column = k)
	code.text_submitted.connect(func(t: String) -> void: salon.emit("rejoindre", t))
	fond.add_child(code)
	bouton(c, Rect2(316, 168, 140, 50), "Rejoindre", func() -> void: salon.emit("rejoindre", code.text))
	_ecrire(c, Rect2(24, 236, 432, 26), "Sur le même Wi-Fi, sans Internet :", 17, true)
	bouton(c, Rect2(24, 268, 432, 44), "Ouvrir un salon sur mon Wi-Fi", func() -> void: salon.emit("wifi", ""), 18)
	_ecrire(c, Rect2(24, 322, 432, 26), "Vos amis entrent alors votre adresse à la place du code.", 15, true)


func _salon_ouvert() -> void:
	var autres := reseau.joueurs.keys().filter(func(id: int) -> bool: return id != reseau.moi())
	var h := 238 + maxi(autres.size(), 1) * 56
	var c := _ouvrir(SALON, Rect2(856, 622 - h, 520, h), Vector2(1, 1))
	if c == null:
		return
	var code := reseau.acces()
	if code != "":
		_ecrire(c, Rect2(24, 54, 472, 26), "Donnez ce code à vos amis :" if code.length() < 9 else "Donnez votre adresse à vos amis :", 17, true)
		_ecrire(c, Rect2(24, 80, 350, 52), code, 40 if code.length() < 9 else 21, true, Cadre.DORE)
		bouton(c, Rect2(384, 84, 112, 44), "Copier", func() -> void:
			DisplayServer.clipboard_set(code)
			annoncer("Copié : collez-le dans votre message."), 18)
	if autres.is_empty():
		_ecrire(c, Rect2(24, 146, 472, 40), "Personne d'autre pour l'instant…", 18, true)
	var y := 146.0
	for id: int in autres:
		var f: Dictionary = reseau.joueurs[id]
		var meme: bool = f["lieu"] == lieu.id
		_ecrire(c, Rect2(28, y, 216, 46), "%s%s" % [f["pseudo"], "" if meme else "  (%s)" % Lieu.LIEUX[f["lieu"]]["dans"]], 18)
		bouton(c, Rect2(250, y, 118, 46), "Rejoindre", func() -> void:
			fermer()
			vers_joueur.emit("aller", id), 17)
		var b := bouton(c, Rect2(376, y, 120, 46), "Danser", func() -> void:
			fermer()
			vers_joueur.emit("danser", id), 17)
		b.disabled = not meme
		b.modulate.a = 1.0 if meme else 0.45
		y += 56.0
	bouton(c, Rect2(140, h - 66, 240, 48), "Fermer le salon" if reseau.est_hote() else "Quitter le salon", func() -> void: salon.emit("quitter", ""), 18)


## La liste des joueurs a changé pendant que le panneau est ouvert.
func rafraichir_salon() -> void:
	if _panneau_nom == SALON and is_instance_valid(_panneau):
		fermer()
		_ouvrir_salon()


# --- Invitation et danse ---------------------------------------------------------------------------------------------------------------

## « … vous invite à danser » : la réponse part par le signal decision.
func demander(texte: String) -> void:
	ne_plus_demander()
	_question = Cadre.creer(Rect2(0, 0, 460, 132), 28.0)
	_question.anchor_left = 0.5
	_question.anchor_right = 0.5
	_question.anchor_top = 1.0
	_question.anchor_bottom = 1.0
	_question.offset_left = -230
	_question.offset_right = 230
	_question.offset_top = -HAUT + 470
	_question.offset_bottom = -HAUT + 602
	_question.mouse_filter = Control.MOUSE_FILTER_STOP
	_question.teinter(Color(0.32, 0.14, 0.38, 0.95), Color(0.14, 0.06, 0.20, 0.97))
	_zone.add_child(_question)
	_ecrire(_question, Rect2(16, 12, 428, 40), texte, 22, true, Cadre.DORE)
	bouton(_question, Rect2(30, 64, 220, 50), "Accepter  (O)", func() -> void: decision.emit(true), 21)
	bouton(_question, Rect2(262, 64, 168, 50), "Refuser  (N)", func() -> void: decision.emit(false), 19)
	_question.scale = Vector2.ONE * 0.9
	_question.pivot_offset = Vector2(230, 66)
	_question.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_question, "scale", Vector2.ONE, 0.25)


func ne_plus_demander() -> void:
	if is_instance_valid(_question):
		_question.queue_free()
	_question = null


func demande_en_cours() -> bool:
	return is_instance_valid(_question)


## Pendant une danse, l'écran se dégage : il ne reste que les messages et le bouton pour arrêter.
func discret(oui: bool) -> void:
	if oui:
		manche.lacher()
	for c in _coins:
		c.visible = true
		var t := c.create_tween()
		t.tween_property(c, "modulate:a", 0.0 if oui else 1.0, 0.5)
		t.tween_callback(func() -> void: c.visible = c.modulate.a > 0.5)


## Le bouton qui arrête la danse (ou retire l'invitation) ; un texte vide l'enlève.
func montrer_arret(texte: String) -> void:
	if is_instance_valid(_bouton_danse):
		_bouton_danse.queue_free()
	_bouton_danse = null
	if texte == "":
		return
	proposer("")
	_bouton_danse = _bouton_du_milieu(texte, func() -> void: danse_arretee.emit(), 150.0)


## Un bouton bien visible, en bas au milieu.
func _bouton_du_milieu(texte: String, action: Callable, demi: float) -> Button:
	var b := bouton(_zone, Rect2(), texte, action, 21)
	for s: String in ["normal", "hover", "pressed"]:
		(b.get_theme_stylebox(s) as StyleBoxFlat).bg_color = {"normal": Color(0.22, 0.09, 0.28, 0.92), "hover": Color(0.36, 0.16, 0.42, 0.95), "pressed": Color(0.52, 0.26, 0.40, 0.95)}[s]
	b.anchor_left = 0.5
	b.anchor_right = 0.5
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = -demi
	b.offset_right = demi
	b.offset_top = -HAUT + 622
	b.offset_bottom = -HAUT + 674
	return b


# --- Installé à un jeu (voir AuArcade) ----------------------------------------------------------------------------------------------------------

## Propose ce qui est à portée de main ; un texte vide retire le bouton.
func proposer(texte: String) -> void:
	if is_instance_valid(_bouton_danse):
		texte = ""
	if texte == _texte_propose:
		return
	_texte_propose = texte
	if is_instance_valid(_bouton_propose):
		_bouton_propose.queue_free()
	_bouton_propose = null
	if texte != "":
		_bouton_propose = _bouton_du_milieu(texte, func() -> void: propose.emit(), 205.0)


## À une table, il ne reste que les pièces, le menu et les messages : la place est à l'écran du jeu.
func a_table(oui: bool) -> void:
	fermer()
	manche.lacher()
	for c in _coins:
		if not c.is_ancestor_of(_pieces):
			c.visible = not oui
			c.modulate.a = 1.0
	_barre.offset_right = (866 if oui else 1084) - LARGE
	_joue = oui
	faire_place(false, false)


## Pendant une partie : range la barre où l'on écrit, et les derniers messages s'ils cachent le jeu.
func faire_place(barre: bool, messages: bool) -> void:
	_barre.visible = not barre
	_journal.visible = not messages
	if barre and _champ.has_focus():
		_champ.release_focus()


func accueillir(ecran: Control) -> void:
	_zone.add_child(ecran)
	_zone.move_child(ecran, 0)


func _ouvrir_carte() -> void:
	var c := _ouvrir("Carte : " + lieu.titre, Rect2(478, 84, 580, 596), Vector2(0.5, 0.5))
	if c == null:
		return
	var m := carte.copie()
	m.position = Vector2(20, 54)
	m.size = Vector2(540, 496)
	m.destination.connect(func(p: Vector3) -> void:
		fermer()
		carte.destination.emit(p))
	c.add_child(m)
	_ecrire(c, Rect2(20, 556, 540, 30), "Touchez un endroit pour y aller à pied.", 17, true)
