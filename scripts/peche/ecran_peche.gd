class_name EcranPeche
extends EcranDuJoueur
## L'écran du pêcheur : à gauche, son niveau, sa canne et ses appâts ; à droite du personnage, la jauge où le poisson monte et
## descend ; en haut, la cible, ses forces, les hameçons et le taux de fuite ; en bas à droite, le grand bouton. Il ne décide de
## rien : il montre ce que lui dit AuBord.

const REGLES := "Lancez votre ligne et attendez. Quand un « ! » apparaît, ferrez avant que la jauge se vide : plus il y a de « ! », plus le poisson est gros.\n\nLe poisson monte et descend sur la jauge. Tirez quand il passe dans le vert, et si possible en plein milieu : un coup Parfait lui retire plus de forces et ne l'effraie pas.\n\nÀ chaque coup, il peut se décrocher : c'est le taux de fuite. Il grimpe quand on rate ou quand on laisse filer. Trois hameçons perdus, et il s'en va avec l'appât.\n\nChaque prise fait monter votre niveau : puissance, adresse et maîtrise. Échangez vos poissons au comptoir contre de meilleures cannes. Les quatre pontons du lac n'ont pas les mêmes poissons."
const VERT := Color("6fdc7a")
const VERT_CLAIR := Color("d8ffb0")

var au: AuBord

var _niveau: Label
var _reste: Label
var _barre_exp: Control
var _carte_canne: Button
var _nom_canne: Label
var _dessin_canne: DessinsPeche
var _carte_appat: Button
var _nom_appat: Label
var _dessin_appat: DessinsPeche
var _compte_appat: Label
var _rangee: Array[Button] = []
var _haut: Button                          # ranger la canne, ou laisser filer
var _action: BoutonRond
var _action_mot: Label
var _action_dessin: DessinsPeche
var _jauge: Control
var _cible: Cadre
var _cible_barre: Control
var _signes: Control                       # les « ! »
var _volet: VoletPeche
var _prise: Cadre
var _pv_vus := 1.0
var _fuite_vue := 0.0
var _casse := 0.0
var _t := 0.0


static func creer(a: AuBord) -> EcranPeche:
	var e := EcranPeche.new()
	e.au = a
	e.chef = a.jeu
	return e


func _ready() -> void:
	_preparer()
	_signes = _toile(self, _dessiner_signes)
	_signes.set_anchors_preset(Control.PRESET_FULL_RECT)
	var gauche := _coin(Vector2.ZERO)
	var plaque := Cadre.creer(Rect2(24, 18, 372, 88), 26.0)
	gauche.add_child(plaque)
	plaque.add_child(DessinsPeche.creer("poisson", 0, Vector2(46, 44), 1.15))
	_niveau = _mot(plaque, Rect2(88, 8, 180, 36), "", 24, Cadre.DORE)
	_reste = _mot(plaque, Rect2(222, 12, 130, 30), "", 16)
	_reste.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_barre_exp = _toile(plaque, func() -> void: _barre_de(_barre_exp, Rect2(0, 0, 264, 12), CarnetDePeche.experience / float(CarnetDePeche.besoin()), Color("ffcf6a"), Color("ff9a4a")))
	_barre_exp.position = Vector2(88, 54)
	_carte_canne = _gros(gauche, Rect2(24, 116, 300, 60), "", func() -> void: ouvrir("cannes"))
	_dessin_canne = DessinsPeche.creer("canne", 0, Vector2(34, 30), 1.0)
	_carte_canne.add_child(_dessin_canne)
	_nom_canne = _mot(_carte_canne, Rect2(68, 0, 224, 58), "", 19)
	_carte_appat = _gros(gauche, Rect2(24, 184, 300, 60), "", func() -> void: ouvrir("appats"))
	_dessin_appat = DessinsPeche.creer("appat", 0, Vector2(34, 30), 1.0)
	_carte_appat.add_child(_dessin_appat)
	_nom_appat = _mot(_carte_appat, Rect2(68, 0, 178, 58), "", 18)
	_compte_appat = _mot(_carte_appat, Rect2(236, 0, 52, 58), "", 24, Cadre.DORE)
	_compte_appat.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rangee = [_gros(gauche, Rect2(24, 252, 116, 46), "Comptoir", func() -> void: ouvrir("comptoir"), 18), _gros(gauche, Rect2(148, 252, 88, 46), "Carnet", func() -> void: ouvrir("carnet"), 18), _gros(gauche, Rect2(244, 252, 80, 46), "Règles", func() -> void: ouvrir("regles"), 18)]
	_haut = _gros(_coin(Vector2(1, 0)), Rect2(1284, 92, 224, 52), "", func() -> void: au.arreter(), 20)
	_faire_action()
	var milieu := _coin(Vector2(0.5, 0.5))
	_jauge = _toile(milieu, _dessiner_jauge)
	_jauge.position = Vector2(1196, 350)
	_cible = Cadre.creer(Rect2(498, 12, 540, 108), 26.0)
	_coin(Vector2(0.5, 0)).add_child(_cible)
	_mot(_cible, Rect2(26, 6, 240, 30), "Au bout de la ligne", 18, Cadre.DORE)
	_cible_barre = _toile(_cible, _dessiner_cible)
	rafraichir()
	passer(au.lutte.etape)


func _toile(parent: Control, dessin: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(dessin)
	parent.add_child(c)
	return c


## Le grand bouton répond dès qu'on le touche, pas quand on le relâche : ici, chaque dixième de seconde compte.
func _faire_action() -> void:
	var coin := _coin(Vector2(1, 1))
	_action = BoutonRond.new()
	_action.name = "Action"
	_action.position = Vector2(1404 - 88, 628 - 88)
	_action.size = Vector2(176, 176)
	_action._cadre = Cadre.creer(Rect2(Vector2.ZERO, _action.size))
	_action.add_child(_action._cadre)
	_action.pivot_offset = _action.size * 0.5
	_action.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_action.pressed.connect(func() -> void:
		if is_instance_valid(_volet):
			fermer_volet()
		else:
			au.agir())
	coin.add_child(_action)
	_action_dessin = DessinsPeche.creer("hamecon", 0, Vector2(90, 66), 1.9)
	_action.add_child(_action_dessin)
	_action_mot = _mot(_action, Rect2(8, 108, 160, 36), "", 24, Cadre.CREME, true)
	var photo := BoutonRond.creer(Vector2(1480, 494), 36.0, "photo")
	photo.pressed.connect(func() -> void: chef.interface.photo.emit())
	coin.add_child(photo)


# --- Ce qu'on lui dit ----------------------------------------------------------------------------------------------------------------------

## Espace ou G.
func action_principale() -> void:
	if is_instance_valid(_volet):
		fermer_volet()
	else:
		au.agir()


func rafraichir() -> void:
	_niveau.text = "Pêche · niv. %d" % CarnetDePeche.niveau
	_reste.text = "au sommet" if CarnetDePeche.niveau >= CarnetDePeche.NIVEAU_MAX else "encore %d" % (CarnetDePeche.besoin() - CarnetDePeche.experience)
	_barre_exp.queue_redraw()
	_nom_canne.text = Cannes.CANNES[CarnetDePeche.canne]["nom"]
	_dessin_canne.changer(CarnetDePeche.canne)
	@warning_ignore("integer_division")
	_nom_appat.text = Cannes.nom_appat(CarnetDePeche.appat % 3, CarnetDePeche.appat / 3)
	_nom_appat.add_theme_font_size_override("font_size", 18 if _nom_appat.text.length() < 19 else 16)
	_dessin_appat.changer(CarnetDePeche.appat)
	_compte_appat.text = str(CarnetDePeche.reste_appat())
	_compte_appat.add_theme_color_override("font_color", Cadre.DORE if CarnetDePeche.reste_appat() > 0 else Color("ff7a6a"))
	if is_instance_valid(_volet):
		_volet.refaire()


## L'étape vient de changer : ce qu'on montre, et ce que fait le grand bouton.
func passer(e: int) -> void:
	var libre := e in [Lutte.Etape.REPOS, Lutte.Etape.PRISE, Lutte.Etape.PERDU]
	for b: Button in [_carte_canne, _carte_appat] + _rangee:
		b.modulate.a = 1.0 if libre else 0.72                 # « ouvrir » ne répond pas pendant une partie
	if not libre:
		fermer_volet()
	if e != Lutte.Etape.PRISE:
		_fermer_prise()
	_haut.text = "Laisser filer" if e in [Lutte.Etape.TOUCHE, Lutte.Etape.COMBAT] else "Remonter la ligne" if e in [Lutte.Etape.LANCER, Lutte.Etape.ATTENTE] else "Ranger la canne"
	_action_mot.text = {Lutte.Etape.REPOS: "Lancer", Lutte.Etape.LANCER: "…", Lutte.Etape.ATTENTE: "Patience…", Lutte.Etape.TOUCHE: "Ferrez !", Lutte.Etape.COMBAT: "Tirez !", Lutte.Etape.PRISE: "Relancer", Lutte.Etape.PERDU: "…"}[e]
	var actif := e in [Lutte.Etape.REPOS, Lutte.Etape.TOUCHE, Lutte.Etape.COMBAT, Lutte.Etape.PRISE]
	_action.modulate = Color.WHITE if actif else Color(1, 1, 1, 0.55)
	_action.disabled = not actif
	var chaud := e in [Lutte.Etape.TOUCHE, Lutte.Etape.COMBAT]
	_action._cadre.teinter(Color("c8641e", 0.96) if chaud else Color(0.30, 0.13, 0.36, 0.94), Color("7a2c12", 0.96) if chaud else Color(0.13, 0.05, 0.18, 0.96))
	_cible.visible = e == Lutte.Etape.COMBAT
	_jauge.visible = e in [Lutte.Etape.TOUCHE, Lutte.Etape.COMBAT]
	if e == Lutte.Etape.COMBAT:
		_pv_vus = 1.0
		_fuite_vue = au.lutte.fuite
	elif e == Lutte.Etape.PERDU:
		_dire_perdu()
	rafraichir()


func montrer_coup(resultat: int, degats: int) -> void:
	var mots := ["Raté", "Bien", "Parfait !", "Trop tard"]
	var couleurs := [Color("ff8a7a"), VERT_CLAIR, Color("ffe27a"), Color("ff8a7a")]
	_flotter(_coin(Vector2(0.5, 0.5)), Vector2(1050, 150), mots[resultat], 40 if resultat == Lutte.Tir.PARFAIT else 32, couleurs[resultat])
	if degats > 0:
		_flotter(_coin(Vector2(0.5, 0)), Vector2(960, 122), "− %d" % degats, 26, couleurs[resultat])
	_action.scale = Vector2.ONE * 0.92
	_action.create_tween().tween_property(_action, "scale", Vector2.ONE, 0.18)


func perdre_hamecon(reste: int) -> void:
	_casse = 1.0
	if reste > 0:
		_flotter(_coin(Vector2(0.5, 0)), Vector2(620, 122), "Il a décroché un hameçon !", 22, Color("ff8a7a"))


## Un mot qui monte et s'efface.
func _flotter(coin: Control, centre: Vector2, t: String, taille: int, couleur: Color) -> void:
	var l := Cadre.texte(t, taille, couleur, true)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.16, 0.85))
	l.size = Vector2(420, 60)
	l.position = centre - l.size * 0.5
	coin.add_child(l)
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2.ONE * 0.7
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.10)
	tw.tween_interval(0.35)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(l, "position:y", l.position.y - 34.0, 0.35)
	tw.tween_callback(coin.queue_free)


func _dire_perdu() -> void:
	var c := _coin(Vector2(0.5, 0.5))
	var dit := "Vous l'avez relâché." if au.lutte.relachee else "Trop tard, il est parti." if au.lutte.trop_tard else "Il s'est échappé…"
	var k := Cadre.creer(Rect2(558, 250, 420, 104), 30.0)
	c.add_child(k)
	_mot(k, Rect2(10, 14, 400, 44), dit, 28, Cadre.DORE, true)
	_mot(k, Rect2(10, 58, 400, 30), "Un appât de perdu", 18, Cadre.CREME, true)
	var tw := k.create_tween()
	tw.tween_interval(AuBord.REVOIR - 0.4)
	tw.tween_property(k, "modulate:a", 0.0, 0.4)
	tw.tween_callback(c.queue_free)


## « Belle prise ! » : le poisson, ses mesures, son score.
func montrer_prise(espece: int, taille: float, r: Dictionary) -> void:
	_fermer_prise()
	var f := Poissons.TOUS[espece]
	var vrai := espece < Poissons.VRAIS
	_prise = Cadre.creer(Rect2(372, 176, 500, 372), 30.0)
	_prise.teinter(Color(0.27, 0.11, 0.33, 0.95), Color(0.10, 0.04, 0.15, 0.97))
	_coin(Vector2(0.5, 0.5)).add_child(_prise)
	_mot(_prise, Rect2(20, 12, 460, 42), "Belle prise !" if vrai else "Un trésor !", 30, Cadre.DORE, true)
	_mot(_prise, Rect2(20, 52, 460, 34), f["nom"], 23, Cadre.CREME, true)
	var im := TextureRect.new()
	im.texture = ModelePoisson.portrait(espece)
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	im.position = Vector2(26, 98)
	im.size = Vector2(240, 150)
	im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prise.add_child(im)
	var lignes: Array = []
	if vrai:
		lignes = [["Taille", Poissons.virgule(taille, 1) + " cm"], ["Poids", Poissons.dire_poids(Poissons.poids(espece, taille))], ["Score", str(Poissons.score(espece, taille))]]
	else:
		_mot(_prise, Rect2(284, 140, 196, 60), r["butin"], 20, Color("ffe27a"), true)
	for i in lignes.size():
		_mot(_prise, Rect2(284, 104 + 44 * i, 78, 36), lignes[i][0], 18, Color("d9a98a"))
		var l := _mot(_prise, Rect2(350, 104 + 44 * i, 130, 36), lignes[i][1], 22)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if vrai:
		_mot(_prise, Rect2(276, 234, 206, 34), "Nouveau record !" if r["record"] and not r["nouveau"] else ("Record : %d" % r["avant"] if not r["nouveau"] else ""), 19, Color("ffe27a") if r["record"] else Cadre.CREME, true)
	if r["nouveau"]:
		var n := Cadre.creer(Rect2(28, 92, 112, 34), 17.0)
		n.teinter(Color("d0423a"), Color("8a1f3a"))
		n.rotation = -0.10
		_prise.add_child(n)
		_mot(n, Rect2(0, 0, 112, 32), "Nouveau !", 18, Color.WHITE, true)
	_mot(_prise, Rect2(20, 268, 460, 32), "+ %d d'expérience" % f["exp"] + ("   ·   niveau %d !" % CarnetDePeche.niveau if r["niveaux"] > 0 else ""), 19, VERT_CLAIR, true)
	_gros(_prise, Rect2(60, 308, 180, 48), "Fermer", func() -> void: au.lutte.finir(), 19)
	_dorer(_gros(_prise, Rect2(260, 308, 180, 48), "Relancer", func() -> void: au.agir(), 20))
	_prise.modulate.a = 0.0
	var tw := _prise.create_tween()
	tw.tween_interval(0.55)                                    # le temps que la prise sorte de l'eau
	tw.tween_property(_prise, "modulate:a", 1.0, 0.25)


func _fermer_prise() -> void:
	if is_instance_valid(_prise):
		_prise.get_parent().queue_free()
	_prise = null


# --- Les volets ---------------------------------------------------------------------------------------------------------------------------------

## cannes, appats, comptoir, carnet ou regles ; le même une seconde fois le referme.
func ouvrir(nom: String) -> void:
	if au.lutte.en_cours():
		return
	var deja := is_instance_valid(_volet) and _volet.nom == nom
	fermer_volet()
	if deja:
		return
	_volet = VoletPeche.creer(self, nom)
	chef.interface.place_annonces = Vector2(0.39, 132)     # à gauche du volet
	_coin(Vector2(1, 0.5)).add_child(_volet)


func fermer_volet() -> void:
	if is_instance_valid(_volet):
		_volet.get_parent().queue_free()
		chef.interface.place_annonces = AuBord.ANNONCES
	_volet = null


# --- Dessins -----------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_casse = move_toward(_casse, 0.0, delta * 1.6)
	var l := au.lutte
	if l.etape == Lutte.Etape.COMBAT:
		_pv_vus = lerpf(_pv_vus, float(l.pv) / l.pv_max, 1.0 - exp(-delta * 9.0))
		_fuite_vue = lerpf(_fuite_vue, l.fuite, 1.0 - exp(-delta * 7.0))
		_cible_barre.queue_redraw()
	if _jauge.visible:
		_jauge.queue_redraw()
	if l.etape == Lutte.Etape.TOUCHE:
		_action.scale = Vector2.ONE * (1.0 + 0.05 * sin(_t * 16.0))
	_signes.queue_redraw()


## Une barre arrondie : son creux, puis ce qu'il en reste.
static func _barre_de(sur: Control, r: Rect2, plein: float, haut: Color, bas: Color) -> void:
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.06, 0.02, 0.10, 0.88)
	fond.set_corner_radius_all(int(minf(r.size.y, r.size.x) * 0.5))
	fond.border_color = Color(0.89, 0.71, 0.55, 0.55)
	fond.set_border_width_all(1)
	sur.draw_style_box(fond, r)
	var dedans := r.grow(-2.0)
	dedans.size.x *= clampf(plein, 0.0, 1.0)
	if dedans.size.x > 2.0:
		var q := StyleBoxFlat.new()
		q.bg_color = haut.lerp(bas, 0.5)
		q.set_corner_radius_all(int(minf(dedans.size.y, dedans.size.x) * 0.5))
		sur.draw_style_box(q, dedans)
		sur.draw_rect(Rect2(dedans.position + Vector2(4, 1.5), Vector2(maxf(dedans.size.x - 8.0, 0.0), dedans.size.y * 0.30)), Color(1, 1, 1, 0.28))


func _dessiner_cible() -> void:
	var l := au.lutte
	_barre_de(_cible_barre, Rect2(26, 38, 488, 20), _pv_vus, Color("ff8a5a"), Color("e0365a"))
	for i in Lutte.HAMECONS:
		var tient := i < l.hamecons
		var c := Vector2(46 + 40 * i, 82)
		if i == l.hamecons and _casse > 0.0:
			c += Vector2(sin(_t * 60.0) * 3.0, 0) * _casse
		DessinsPeche.tracer_hamecon(_cible_barre, c, 0.86, Color("ffe2ac") if tient else Color(1, 0.94, 0.87, 0.28), not tient)
	var danger := Color("ffe2ac").lerp(Color("ff5a4a"), smoothstep(8.0, 40.0, _fuite_vue))
	_cible_barre.draw_string(Cadre.police(), Vector2(306, 90), "Fuite", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Cadre.CREME)
	_cible_barre.draw_string(Cadre.police(), Vector2(352, 92), Poissons.virgule(_fuite_vue, 1) + " %", HORIZONTAL_ALIGNMENT_RIGHT, 160.0, 26, danger)
	var marques := Poissons.marques(l.espece) if l.espece >= 0 else 0
	_cible_barre.draw_string(Cadre.police(), Vector2(350, 28), "!".repeat(marques), HORIZONTAL_ALIGNMENT_RIGHT, 162.0, 22, Color("ffd98a"))


## La jauge verticale : le temps qui reste pour ferrer, puis la zone verte et le poisson qui va et vient.
func _dessiner_jauge() -> void:
	const H := 440.0
	const L := 34.0
	var l := au.lutte
	var cadre := Rect2(-L * 0.5, -H * 0.5, L, H)
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.07, 0.03, 0.12, 0.86)
	fond.set_corner_radius_all(17)
	fond.border_color = Color("f0c890")
	fond.set_border_width_all(2)
	fond.shadow_color = Color(0.05, 0.0, 0.08, 0.5)
	fond.shadow_size = 6
	_jauge.draw_style_box(fond, cadre)
	var dedans := cadre.grow(-4.0)
	if l.etape == Lutte.Etape.TOUCHE:
		var h := dedans.size.y * l.reste
		var plein := StyleBoxFlat.new()
		plein.bg_color = Color("ff4a3a").lerp(Color("ffd35c"), smoothstep(0.15, 0.75, l.reste))
		plein.set_corner_radius_all(13)
		_jauge.draw_style_box(plein, Rect2(dedans.position.x, dedans.end.y - h, dedans.size.x, h))
		return
	if l.etape != Lutte.Etape.COMBAT:
		return
	var y := func(u: float) -> float: return dedans.end.y - u * dedans.size.y
	var gele := l.pause > 0.0
	var a := 0.45 if gele and l.dernier in [Lutte.Tir.RATE, Lutte.Tir.RIEN] else 1.0
	var vert := StyleBoxFlat.new()
	vert.bg_color = Color(VERT, 0.85 * a)
	vert.set_corner_radius_all(8)
	_jauge.draw_style_box(vert, Rect2(dedans.position.x, y.call(l.centre + Lutte.ZONE), dedans.size.x, Lutte.ZONE * 2.0 * dedans.size.y))
	var clair := StyleBoxFlat.new()
	clair.bg_color = Color(Color("fffbd0"), a)
	clair.set_corner_radius_all(5)
	_jauge.draw_style_box(clair, Rect2(dedans.position.x, y.call(l.centre + Lutte.PARFAIT), dedans.size.x, Lutte.PARFAIT * 2.0 * dedans.size.y))
	var ici := Vector2(sin(_t * 60.0) * 2.0 if gele else 0.0, y.call(l.position))
	_jauge.draw_line(Vector2(-L * 0.5 - 6, ici.y), Vector2(L * 0.5 + 6, ici.y), Color(1, 1, 1, 0.9), 3.0, true)
	DessinsPeche.tracer_poisson(_jauge, ici + Vector2(1, 2), 1.36, Color(0.10, 0.02, 0.14, 0.6))
	DessinsPeche.tracer_poisson(_jauge, ici, 1.30, Color("ff9a4a") if not gele else Color("ffe27a"))


## Les « ! » au-dessus de l'eau, là où ça mord.
func _dessiner_signes() -> void:
	var l := au.lutte
	if l.etape != Lutte.Etape.TOUCHE or not is_instance_valid(au.pecheur):
		return
	var cam := chef.joueur.camera
	var p := au.pecheur.ou_est_la_ligne() + Vector3(0, 0.55, 0)
	if cam.is_position_behind(p):
		return
	var q := cam.unproject_position(p) - _signes.global_position
	var n := Poissons.marques(l.espece)
	var taille := int(78.0 * (1.0 + 0.7 * exp(-l.temps * 9.0) + 0.05 * sin(_t * 18.0)))
	var police := Cadre.police()
	var texte := "!".repeat(n)
	var large := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var c := [Color("fff0b4"), Color("ffc24a"), Color("ff7a3a")][n - 1] as Color
	_signes.draw_string_outline(police, q - Vector2(large * 0.5, 0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 14, Color(0.20, 0.03, 0.14, 0.9))
	_signes.draw_string(police, q - Vector2(large * 0.5, 0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, c)
