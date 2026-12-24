class_name EcranArcade
extends EcranDuJoueur
## L'écran d'une borne de l'arcade. À gauche, le jeu et ses boutons ; au milieu, l'image des jeux d'écran, ou la salle elle-même pour
## les jeux d'adresse ; à droite, le score et le gros bouton A. Il lit les commandes : on glisse le doigt pour lancer, ou l'on maintient
## A et l'on relâche. Il ne décide de rien : AuArcade mène la partie.

enum Phase { ACCUEIL, JEU, FIN, ATTENTE }

const IMAGE := Rect2(462, 96, 656, 656)
const PLEIN := 1.05                        # secondes pour remplir la jauge
const GESTE := 1500.0                      # points par seconde d'un geste bien dosé
const VERT := Color("8ff0a0")
const FLECHES := {Vector2i.LEFT: KEY_LEFT, Vector2i.RIGHT: KEY_RIGHT, Vector2i.UP: KEY_UP, Vector2i.DOWN: KEY_DOWN}
const LETTRES := {Vector2i.LEFT: KEY_A, Vector2i.RIGHT: KEY_D, Vector2i.UP: KEY_W, Vector2i.DOWN: KEY_S}         # par leur place sur le clavier

var au: AuArcade
var jeu := ""
var genre := JeuxArcade.Genre.ECRAN
var phase := Phase.ACCUEIL
var image: JeuEcran                        # le jeu d'écran en cours

var _plaque: Cadre
var _tickets: Label
var _score: Cadre
var _score_mot: Label
var _score_nombre: Label
var _score_aide: Label
var _tableau: Control
var _ecran: Cadre                          # autour de l'image
var _carte: Control
var _a: BoutonA
var _manche: Manche
var _fleches: Array[Button] = []
var _dessin: Calque                        # la trace du doigt et l'aperçu du lancer
var _dessine := false                      # il y avait quelque chose à y voir
var _doigts := {}                          # doigt -> {de, points: [[heure, place]…]}
var _visee := 0.0
var _charge := 0.0
var _tenait := false
var _bloque := true                        # A doit d'abord être relâché
var _touches := {}                         # celles qui étaient enfoncées à l'image d'avant
var _t := 0.0
var _depuis := 0.0                         # dans cette phase
var _trace := []                           # [place, heure] : le dernier geste, qui s'efface
var _souris_vue := 9.0
var _vu_de := Transform3D.IDENTITY         # la caméra, à l'image d'avant
var _arret: ArretSurImage                  # la salle photographiée, derrière un jeu d'écran


static func creer(a: AuArcade) -> EcranArcade:
	var e := EcranArcade.new()
	e.au = a
	e.chef = a.jeu
	e.jeu = a.le_jeu()
	e.genre = JeuxArcade.genre(e.jeu)
	return e


func _ready() -> void:
	_preparer()
	var f := JeuxArcade.fiche(jeu)
	_dessin = Calque.new()
	_dessin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dessin.peindre = func(_c: Calque) -> void: _dessiner()
	_dessin.resized.connect(func() -> void: _dessin.format = _dessin.size)
	add_child(_dessin)
	var gauche := _coin(Vector2.ZERO)
	_plaque = Cadre.creer(Rect2(24, 18, 372, 88), 26.0)
	gauche.add_child(_plaque)
	_plaque.add_child(DessinsJeu.ticket(50.0))
	_plaque.get_child(-1).position = Vector2(46, 44)
	_mot(_plaque, Rect2(86, 8, 270, 38), f["nom"], 23, Cadre.DORE)
	_tickets = _mot(_plaque, Rect2(86, 44, 270, 32), "", 18)
	_gros(gauche, Rect2(24, 116, 128, 48), "Quitter", func() -> void: au.quitter(), 19)
	_gros(gauche, Rect2(160, 116, 128, 48), "Règles", _voir_les_regles, 19)
	_score = Cadre.creer(Rect2(1184, 96, 328, 150), 26.0)
	_coin(Vector2(1, 0)).add_child(_score)
	_score_mot = _mot(_score, Rect2(24, 10, 280, 28), "", 18, Color("d9b9d6"), true)
	_score_nombre = _mot(_score, Rect2(14, 34, 300, 64), "", 50, Cadre.CREME, true)
	_score_aide = _mot(_score, Rect2(14, 104, 300, 30), "", 18, Cadre.DORE, true)
	_tableau = Control.new()
	_tableau.position = Vector2(1184, 258)
	_tableau.size = Palmares.CASE * (328.0 / Palmares.CASE.x)
	_tableau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tableau.draw.connect(_dessiner_tableau)
	_coin(Vector2(1, 0)).add_child(_tableau)
	_a = BoutonA.new()
	_a.position = Vector2(1400, 624) - _a.size * 0.5
	_coin(Vector2(1, 1)).add_child(_a)
	if jeu == "meteores" or genre == JeuxArcade.Genre.PINCE:
		_manche = Manche.new()
		_manche.position = Vector2(150, 622) - _manche.size * 0.5
		_coin(Vector2(0, 1)).add_child(_manche)
	if jeu == "danse":
		_poser_les_fleches()
	if genre == JeuxArcade.Genre.ECRAN:
		_ecran = Cadre.creer(IMAGE.grow(10.0), 24.0)
		_ecran.teinter(Color(0.30, 0.13, 0.36, 1.0), Color(0.10, 0.04, 0.16, 1.0))
		_ecran.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_coin(Vector2(0.5, 1)).add_child(_ecran)
		_ouvrir_l_image()
	var e := au.epreuve()
	if e:
		e.marque.connect(_marque)
		e.change.connect(rafraichir)
		e.fini.connect(_fini)
	if au.pince():
		au.pince().fini.connect(_pince_finie)
		au.pince().sorti.connect(_lot_sorti)
	_passer(Phase.JEU if genre == JeuxArcade.Genre.PINCE and not Vitrine.record("pince") == 0 else Phase.ACCUEIL)
	rafraichir()


func _poser_les_fleches() -> void:
	for x: Array in [[Vector2(100, 640), 0.0, Vector2i.LEFT, "◀"], [Vector2(268, 640), 0.0, Vector2i.DOWN, "▼"], [Vector2(1268, 640), 1.0, Vector2i.UP, "▲"], [Vector2(1436, 640), 1.0, Vector2i.RIGHT, "▶"]]:
		var b := BoutonRond.new()
		b.size = Vector2.ONE * 148.0
		b.position = x[0] - b.size * 0.5
		b._cadre = Cadre.creer(Rect2(Vector2.ZERO, b.size))
		b.add_child(b._cadre)
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		_mot(b, Rect2(0, -4, 148, 148), x[3], 62, DanseNeons.TONS[DanseNeons.DIRS.find(x[2])], true)
		b.pressed.connect(func() -> void: _glisser(x[2]))
		_coin(Vector2(x[1], 1)).add_child(b)
		_fleches.append(b)


func _ouvrir_l_image() -> void:
	if is_instance_valid(image):
		image.queue_free()
	image = JeuEcran.creer(jeu)
	image.position = Vector2(10, 10)
	image.size = IMAGE.size
	_ecran.add_child(image)
	image.bruit.connect(func(nom: String, volume: float) -> void: chef.ambiance.bruit(nom, volume - 5.0))
	image.note.connect(func(demi: int, volume: float) -> void: chef.ambiance.note(demi, volume - 6.0))
	image.fini.connect(_fini)


# --- Les phases ------------------------------------------------------------------------------------------------------------------------------

func _passer(p: Phase) -> void:
	phase = p
	_depuis = 0.0
	_bloque = true
	_charge = 0.0
	_doigts.clear()
	if is_instance_valid(_carte):
		_carte.queue_free()
	_carte = null
	var joue := p == Phase.JEU
	_a.visible = genre in [JeuxArcade.Genre.LANCER, JeuxArcade.Genre.PINCE] and joue or jeu in ["flipper", "meteores", "cristaux"] and joue or p in [Phase.ACCUEIL, Phase.FIN]
	_a.jauge = 0.0 if genre == JeuxArcade.Genre.LANCER and joue else -1.0
	_a.mot = {Phase.ACCUEIL: "Jouer", Phase.FIN: "Rejouer"}.get(p, "") if not joue else {"flipper": "Lanceur", "meteores": "Tirer", "cristaux": "Lancer", "pince": "Attraper"}.get(jeu, "Lancer")
	for b in _fleches:
		b.visible = joue
	if p in [Phase.ACCUEIL, Phase.FIN] and not _fleches.is_empty():
		_a.visible = true
	if _manche:
		_manche.visible = joue
		_manche.lacher()
	_score.visible = genre != JeuxArcade.Genre.HOCKEY or p != Phase.ACCUEIL
	var ecran_plein := genre == JeuxArcade.Genre.ECRAN or genre == JeuxArcade.Genre.HOCKEY and p in [Phase.JEU, Phase.FIN]
	chef.interface.faire_place(ecran_plein or joue and genre != JeuxArcade.Genre.PINCE, ecran_plein)
	match p:
		Phase.ACCUEIL: _montrer_l_accueil()
		Phase.ATTENTE: _montrer_l_attente()
	rafraichir()


## A, Espace ou G quand on ne joue pas : commencer, ou recommencer.
func action_principale() -> void:
	if _depuis < 0.35 or is_instance_valid(_aide):
		return
	match phase:
		Phase.ACCUEIL: _commencer()
		Phase.FIN:
			if _depuis > 0.8:
				_commencer()


func _commencer() -> void:
	if genre == JeuxArcade.Genre.HOCKEY:
		if chef.salle.hockey_complet():
			if not chef.salle.match_en_cours():
				chef.salle.rejouer_au_hockey()
			_passer(Phase.JEU)
		else:
			_passer(Phase.ATTENTE)
		return
	if genre == JeuxArcade.Genre.ECRAN:
		if phase == Phase.FIN or image.termine or image.t > 0.0:
			_ouvrir_l_image()
	elif au.epreuve():
		au.epreuve().commencer()
	_visee = 0.0
	chef.ambiance.bruit("depart", -5.0)
	_passer(Phase.JEU)


func _fini() -> void:
	if phase != Phase.JEU:
		return
	var s := image.score if genre == JeuxArcade.Genre.ECRAN else au.epreuve().score
	var r := au.finir(jeu, s)
	await get_tree().create_timer(0.9).timeout               # le temps de voir ce qui s'est passé
	if is_inside_tree() and phase == Phase.JEU:
		_montrer_la_fin(s, r)


func rafraichir() -> void:
	if not is_inside_tree():
		return
	_tickets.text = "%s ticket%s" % [DessinsJeu.somme(Vitrine.tickets), "s" if Vitrine.tickets > 1 else ""]
	_tableau.queue_redraw()
	var record := Vitrine.record(jeu)
	match genre:
		JeuxArcade.Genre.PINCE:
			_score_mot.text = "Parties"
			_score_nombre.text = str(Vitrine.parties_de_pince())
			_score_aide.text = "%d offertes" % Vitrine.offerts if Vitrine.offerts > 1 else ("1 offerte" if Vitrine.offerts == 1 else "%d tickets la partie" % JeuxArcade.PRIX_PINCE)
		JeuxArcade.Genre.HOCKEY:
			var b: Array = chef.salle.hockey["buts"]
			var c := maxi(chef.salle.mon_camp(), 0)
			_score_mot.text = "Vous  –  " + _adversaire()
			_score_nombre.text = "%d – %d" % [b[c], b[1 - c]]
			_score_aide.text = "Premier à %d buts" % SalleDeJeux.BUTS
		JeuxArcade.Genre.ECRAN:
			_score_mot.text = "Score"
			_score_aide.text = "Record : %s" % DessinsJeu.somme(record) if record > 0 else "Pas encore de record"
		_:
			var e := au.epreuve()
			_score_nombre.text = str(e.score)
			if JeuxArcade.fiche(jeu).has("duree"):
				_score_mot.text = "Score   ·   %d s" % ceili(e.reste) if e.en_partie else "Score"
			else:
				_score_mot.text = ("Score   ·   encore %d" % e.essais) if e.en_partie else "Score"
			_score_aide.text = "Record : %s" % DessinsJeu.somme(record) if record > 0 else "Pas encore de record"


func _adversaire() -> String:
	if chef.salle.hockey["habitant"]:
		return chef.foule.hockeyeur.nom if chef.foule.hockeyeur else "un habitant"
	var id: int = chef.salle.hockey["joueurs"][1 - maxi(chef.salle.mon_camp(), 0)]
	return chef.amis[id].pseudo if chef.amis.has(id) else "…"


# --- Les cartes ------------------------------------------------------------------------------------------------------------------------------

func _faire_carte(r: Rect2) -> Cadre:
	if is_instance_valid(_carte):
		_carte.queue_free()
	_carte = _coin(Vector2(0.5, 0.5))
	var k := Cadre.creer(r, 30.0)
	k.mouse_filter = Control.MOUSE_FILTER_STOP
	k.teinter(Color(0.27, 0.11, 0.33, 0.96), Color(0.10, 0.04, 0.15, 0.98))
	_carte.add_child(k)
	k.modulate.a = 0.0
	k.create_tween().tween_property(k, "modulate:a", 1.0, 0.25)
	return k


func _paragraphe(parent: Control, r: Rect2, texte: String, taille: int, couleur := Cadre.CREME) -> void:
	var t := Cadre.texte(texte, taille, couleur)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.position = r.position
	t.size = r.size
	t.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	parent.add_child(t)


func _montrer_l_accueil() -> void:
	var f := JeuxArcade.fiche(jeu)
	var k := _faire_carte(Rect2(462, 150, 656, 500))
	_mot(k, Rect2(30, 18, 596, 46), f["nom"], 32, Cadre.DORE, true)
	_mot(k, Rect2(30, 60, 596, 28), f["quoi"], 18, Color("d9b9d6"), true)
	_paragraphe(k, Rect2(44, 104, 568, 190), f["regles"], 20)
	var c := Cadre.creer(Rect2(34, 306, 588, 96), 20.0)
	c.teinter(Color(0.42, 0.18, 0.40, 0.9), Color(0.26, 0.09, 0.28, 0.9))
	k.add_child(c)
	_paragraphe(c, Rect2(20, 12, 548, 76), JeuxArcade.comment(jeu), 19, Color("ffe6b0"))
	_dorer(_gros(k, Rect2(208, 420, 240, 58), "Jouer", _commencer, 24))


func _montrer_la_fin(s: int, r: Dictionary) -> void:
	_passer(Phase.FIN)
	var k := _faire_carte(Rect2(462, 176, 656, 440))
	_mot(k, Rect2(30, 20, 596, 46), "Nouveau record !" if r["record"] else "Partie terminée", 32, Cadre.DORE, true)
	_mot(k, Rect2(30, 76, 596, 90), DessinsJeu.somme(s), 72, Cadre.CREME, true)
	var unite: String = JeuxArcade.fiche(jeu)["unite"]
	_mot(k, Rect2(30, 160, 596, 30), unite if s > 1 else unite.trim_suffix("s"), 20, Color("d9b9d6"), true)
	var c := Cadre.creer(Rect2(148, 206, 360, 74), 22.0)
	c.teinter(Color("a8601c"), Color("6e2f12"))
	k.add_child(c)
	_mot(c, Rect2(10, 6, 340, 62), "+ %d ticket%s" % [r["tickets"], "s" if r["tickets"] > 1 else ""] if r["tickets"] > 0 else "Pas de ticket cette fois", 30, Color("ffe9b0"), true)
	_mot(k, Rect2(30, 288, 596, 34), "Ils servent à la pince et au comptoir des lots." if Vitrine.combien_de_lots() < 3 else "Votre record : %s" % DessinsJeu.somme(Vitrine.record(jeu)), 18, Cadre.CREME, true)
	_gros(k, Rect2(88, 346, 220, 58), "Autre jeu", func() -> void: au.quitter(), 22)
	_dorer(_gros(k, Rect2(348, 346, 220, 58), "Rejouer", _commencer, 24))


func _voir_les_regles() -> void:
	if phase == Phase.ACCUEIL or phase == Phase.ATTENTE:
		return
	if is_instance_valid(_aide):
		_aide.get_parent().queue_free()
		_aide = null
		return
	var coin := _coin(Vector2(0.5, 0.5))
	_aide = Cadre.creer(Rect2(462, 150, 656, 440), 30.0)
	_aide.mouse_filter = Control.MOUSE_FILTER_STOP
	_aide.teinter(Color(0.27, 0.11, 0.33, 0.98), Color(0.10, 0.04, 0.15, 0.99))
	coin.add_child(_aide)
	_mot(_aide, Rect2(30, 18, 596, 46), JeuxArcade.fiche(jeu)["nom"], 30, Cadre.DORE, true)
	_paragraphe(_aide, Rect2(44, 78, 568, 190), JeuxArcade.fiche(jeu)["regles"], 20)
	_paragraphe(_aide, Rect2(44, 276, 568, 76), JeuxArcade.comment(jeu), 19, Color("ffe6b0"))
	_dorer(_gros(_aide, Rect2(208, 364, 240, 54), "J'ai compris", _voir_les_regles, 21))


# --- Le hockey ------------------------------------------------------------------------------------------------------------------------------

func _montrer_l_attente() -> void:
	var k := _faire_carte(Rect2(462, 190, 656, 380))
	_mot(k, Rect2(30, 22, 596, 46), "Il faut être deux !", 32, Cadre.DORE, true)
	var dit := "Un ami du salon peut venir à l'autre bout de la glace : le match commence dès qu'il y est."
	if not chef.reseau.en_salon():
		dit = "Pour jouer avec un ami, ouvrez un salon (« Jouer ensemble », dans le menu) et retrouvez-vous ici."
	_paragraphe(k, Rect2(54, 86, 548, 90), dit, 21)
	var h := chef.foule.hockeyeur
	_paragraphe(k, Rect2(54, 182, 548, 70), "En attendant, %s veut bien faire un match avec vous." % (h.nom if h else "un habitant"), 20, Color("ffe6b0"))
	_gros(k, Rect2(48, 286, 180, 58), "Quitter", func() -> void: au.quitter(), 21)
	_dorer(_gros(k, Rect2(248, 286, 360, 58), "Jouer avec %s" % (h.nom if h else "un habitant"), func() -> void: chef.salle.jouer_avec_un_habitant(), 22))


var _buts_vus := [0, 0]

func hockey_change() -> void:
	var s := chef.salle
	var b: Array = (s.hockey["buts"] as Array).duplicate()
	var c := maxi(s.mon_camp(), 0)
	if phase in [Phase.ATTENTE, Phase.JEU, Phase.FIN] and s.match_en_cours():
		if phase != Phase.JEU:
			_passer(Phase.JEU)
		if b[c] > _buts_vus[c]:
			_flotter(_coin(Vector2(0.5, 0.5)), Vector2(768, 250), "But !", 60, VERT)
		elif b[1 - c] > _buts_vus[1 - c]:
			_flotter(_coin(Vector2(0.5, 0.5)), Vector2(768, 250), "But de %s" % _adversaire(), 40, Color("ff9ab0"))
		elif b == [0, 0]:
			_flotter(_coin(Vector2(0.5, 0.5)), Vector2(768, 250), "C'est parti !", 48, Cadre.DORE)
	elif phase == Phase.JEU and s.hockey_complet() and maxi(b[0], b[1]) >= SalleDeJeux.BUTS:
		var gagne: bool = b[c] > b[1 - c]
		var r := au.finir(jeu, Vitrine.record("hockey") + 1 if gagne else 0, AuArcade.TICKETS_HOCKEY[0 if not gagne else (1 if s.hockey["habitant"] else 2)])
		_passer(Phase.FIN)
		var k := _faire_carte(Rect2(462, 190, 656, 380))
		_mot(k, Rect2(30, 22, 596, 50), "Victoire !" if gagne else "Beau match !", 36, Cadre.DORE, true)
		_mot(k, Rect2(30, 84, 596, 80), "%d – %d" % [b[c], b[1 - c]], 62, Cadre.CREME, true)
		_mot(k, Rect2(30, 172, 596, 30), "contre " + _adversaire(), 20, Color("d9b9d6"), true)
		_mot(k, Rect2(30, 212, 596, 44), "+ %d tickets" % r["tickets"], 28, Color("ffe9b0"), true)
		_gros(k, Rect2(88, 286, 220, 58), "Autre jeu", func() -> void: au.quitter(), 22)
		_dorer(_gros(k, Rect2(348, 286, 220, 58), "Revanche", _commencer, 24))
	elif phase == Phase.JEU and not s.hockey_complet():
		chef.interface.annoncer("L'autre joueur a quitté la glace.")
		_passer(Phase.ATTENTE)
	elif phase == Phase.FIN and not s.hockey_complet():
		_passer(Phase.ATTENTE)
	_buts_vus = b
	rafraichir()


# --- La pince -------------------------------------------------------------------------------------------------------------------------------

func _pince_finie(lequel: int, prise: bool) -> void:
	if phase != Phase.JEU:
		return
	if not prise:
		_flotter(_coin(Vector2(0.5, 0.5)), Vector2(828, 260), "Il a glissé…" if lequel >= 0 else "Raté !", 38, Color("ff9ab0"))
		chef.ambiance.bruit("oups", -3.0)
	if Vitrine.parties_de_pince() == 0:
		chef.interface.annoncer("Plus de partie : gagnez des tickets sur les autres jeux !")
	rafraichir()


func _lot_sorti(lequel: int) -> void:
	var lot: int = au.pince().lots[lequel]["lot"]
	chef.salle.dire_sorti(lequel)
	var nouveau := Vitrine.recevoir(lot)
	au.noter_les_lots()
	chef.garder_bientot()
	chef.ambiance.bruit("gain", -2.0)
	_montrer_le_lot(lot, nouveau)
	rafraichir()


func _montrer_le_lot(lot: int, nouveau: bool) -> void:
	var f := Lots.TOUS[lot]
	var k := _faire_carte(Rect2(522, 150, 480, 460))
	k.name = "Lot"
	_mot(k, Rect2(20, 18, 440, 44), "Gagné !", 34, Cadre.DORE, true)
	k.add_child(EcranVitrine.portrait(lot, Rect2(120, 64, 240, 240)))
	_mot(k, Rect2(20, 300, 440, 40), f["nom"], 26, Cadre.CREME, true)
	_mot(k, Rect2(20, 336, 440, 28), Lots.NOMS_RANGS[f["rang"]], 19, Lots.TONS_RANGS[f["rang"]], true)
	if nouveau:
		var n := Cadre.creer(Rect2(34, 76, 118, 36), 17.0)
		n.teinter(Color("d0423a"), Color("8a1f3a"))
		n.rotation = -0.10
		k.add_child(n)
		_mot(n, Rect2(0, 0, 118, 34), "Nouveau !", 18, Color.WHITE, true)
	_gros(k, Rect2(34, 384, 196, 54), "Le porter", func() -> void:
		if Vitrine.porte != lot:
			au.porter(lot)
		_fermer_carte(), 20)
	_dorer(_gros(k, Rect2(250, 384, 196, 54), "Super !", _fermer_carte, 21))


func _fermer_carte() -> void:
	if is_instance_valid(_carte):
		_carte.queue_free()
	_carte = null
	_bloque = true


# --- Les commandes ----------------------------------------------------------------------------------------------------------------------------

func _libre() -> bool:
	return chef.joueur.libre and not is_instance_valid(_aide)


func _a_enfonce() -> bool:
	if not _libre():
		return false
	return _a.tenu and _a.is_visible_in_tree() or Input.is_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)


## Une direction, au clavier : les flèches, ou Z Q S D (jamais la touche marquée A, qui est le bouton).
func _direction(d: Vector2i) -> bool:
	if not _libre():
		return false
	if Input.is_physical_key_pressed(FLECHES[d]):
		return true
	return Input.is_physical_key_pressed(LETTRES[d]) and not (d == Vector2i.LEFT and Input.is_key_pressed(KEY_A))


func _neuve(d: Vector2i) -> bool:
	var ici := _direction(d)
	var avant: bool = _touches.get(d, false)
	_touches[d] = ici
	return ici and not avant


func _axe() -> Vector2:
	var v := Vector2(float(_direction(Vector2i.RIGHT)) - float(_direction(Vector2i.LEFT)), float(_direction(Vector2i.DOWN)) - float(_direction(Vector2i.UP)))
	if v == Vector2.ZERO and _manche:
		v = Vector2(_manche.valeur.x, -_manche.valeur.y)
	if v == Vector2.ZERO:
		var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		v = j if j.length() > 0.2 else Vector2.ZERO
	return v.limit_length(1.0)


func _glisser(d: Vector2i) -> void:
	if phase == Phase.JEU and is_instance_valid(image):
		image.glisse = d


## Ce qui n'a touché aucun bouton : le doigt (ou la souris) sur la salle ou sur l'image du jeu.
func _unhandled_input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION or not is_visible_in_tree():
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		_poser_ou_lever(t.index, t.position, t.pressed)
	elif e is InputEventScreenDrag:
		_suivre((e as InputEventScreenDrag).index, (e as InputEventScreenDrag).position)
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_poser_ou_lever(-1, (e as InputEventMouseButton).position, (e as InputEventMouseButton).pressed)
	elif e is InputEventMouseMotion:
		_souris_vue = 0.0
		if (e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
			_suivre(-1, (e as InputEventMouseMotion).position)
	elif e is InputEventKey and e.pressed and not e.echo and jeu == "taupes" and phase == Phase.JEU:
		var k := (e as InputEventKey).physical_keycode
		var n := k - KEY_1 if k >= KEY_1 and k <= KEY_9 else (k - KEY_KP_1 if k >= KEY_KP_1 and k <= KEY_KP_9 else -1)
		if n >= 0:                                              # 7 8 9 en haut, comme sur le pavé
			@warning_ignore("integer_division")
			au.taper((2 - n / 3) * 3 + n % 3)
			get_viewport().set_input_as_handled()


func _poser_ou_lever(id: int, p: Vector2, pose: bool) -> void:
	get_viewport().set_input_as_handled()
	if pose:
		_doigts[id] = {"de": p, "points": [[_t, p]], "fait": false}
		if phase == Phase.JEU and jeu == "taupes":
			var k := (au.epreuve() as Champignons).sous(chef.joueur.camera, p)
			if k >= 0:
				au.taper(k)
		if phase == Phase.JEU and is_instance_valid(image):
			image.doigt_neuf = true
			image.doigt = _sur_l_image(p)
			if jeu == "danse":
				var x := (image.doigt.x - DanseNeons.GAUCHE_X) / DanseNeons.COULOIR
				if x >= 0.0 and x < 4.0 and image.doigt.y > 0.0:
					_glisser(DanseNeons.DIRS[int(x)])
	elif _doigts.has(id):
		_suivre(id, p)
		var d: Dictionary = _doigts[id]
		_doigts.erase(id)
		if genre == JeuxArcade.Genre.LANCER and phase == Phase.JEU:
			_jeter_au_doigt(d)


func _suivre(id: int, p: Vector2) -> void:
	if not _doigts.has(id):
		return
	var d: Dictionary = _doigts[id]
	(d["points"] as Array).append([_t, p])
	if (d["points"] as Array).size() > 40:
		(d["points"] as Array).pop_front()
	# Glisser assez loin vaut une direction ; on peut enchaîner sans lever le doigt.
	if jeu in ["glouton", "chenille"]:
		var v: Vector2 = p - (d["de"] as Vector2)
		if v.length() > 34.0 * _echelle():
			_glisser(Vector2i(signi(int(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, signi(int(v.y))))
			d["de"] = p


func _echelle() -> float:
	return get_viewport_rect().size.y / Interface.HAUT


func _sur_l_image(p: Vector2) -> Vector2:
	return image.vers_image(image.get_global_transform_with_canvas().affine_inverse() * p)


## Un geste vers le haut : sa pente donne la visée, sa vitesse la force.
func _jeter_au_doigt(d: Dictionary) -> void:
	var l := mesurer(d["points"], _echelle())
	if l.is_empty():
		return
	_trace = d["points"]
	_tirer(l[0] + _visee, l[1])


## [visée, force], ou rien si ce n'était pas un lancer. `points` : [heure, place].
func mesurer(points: Array, echelle: float) -> Array:
	var fin: Array = points[points.size() - 1]
	var de: Array = fin
	for i in range(points.size() - 1, -1, -1):              # le dernier cinquième de seconde
		de = points[i]
		if fin[0] - de[0] > 0.18:
			break
	var v: Vector2 = (fin[1] - de[1]) / echelle
	var duree := maxf(fin[0] - de[0], 0.03)
	if v.y > -36.0:
		return []
	var pente := clampf(v.x / -v.y, -1.2, 1.2)
	var vite := v.length() / duree
	return [pente / 0.577, clampf(_ideale() + 0.17 * log(vite / GESTE) / log(2.0), 0.12, 1.15)]


func _ideale() -> float:
	return au.epreuve().ideale() if au.epreuve() else 0.7


func _tirer(visee: float, force: float) -> void:
	var e := au.epreuve()
	if e == null or not e.pret():
		return
	var ecart := force - e.ideale()
	if jeu in ["panier", "boites", "rampe"]:
		var dit := "Parfait !" if absf(ecart) < 0.055 else ("Trop court" if ecart < -0.13 else "Un peu court" if ecart < 0.0 else "Trop fort" if ecart > 0.13 else "Un peu fort")
		_flotter(_coin(Vector2(1, 1)), Vector2(1236, 566), dit, 26, VERT if absf(ecart) < 0.055 else Color("ffd08a"))
	au.lancer(visee, force)


# --- Image par image --------------------------------------------------------------------------------------------------------------------------

## La caméra est arrivée devant l'écran : la salle derrière ne sera plus redessinée.
func _figer_la_salle() -> void:
	var ici := chef.joueur.camera.global_transform
	if _t > 0.3 and ici.is_equal_approx(_vu_de):
		_arret = ArretSurImage.creer(chef.joueur.camera, chef.lieu)
		add_child(_arret)
	_vu_de = ici


func _process(delta: float) -> void:
	_t += delta
	if genre == JeuxArcade.Genre.ECRAN and _arret == null:
		_figer_la_salle()
	_depuis += delta
	_souris_vue += delta
	var a := _a_enfonce()
	_a.enfonce = a
	if _bloque:
		if not a:
			_bloque = false
		a = false
	if phase in [Phase.ACCUEIL, Phase.FIN]:
		if a and not _tenait:
			action_principale()
		_tenait = a
		_redessiner(false)
		return
	match genre:
		JeuxArcade.Genre.ECRAN: _mener_l_image(delta, a)
		JeuxArcade.Genre.LANCER: _mener_le_lancer(delta, a)
		JeuxArcade.Genre.PINCE: _mener_la_pince(a)
		JeuxArcade.Genre.HOCKEY: _mener_le_maillet()
	_tenait = a
	_redessiner(genre == JeuxArcade.Genre.LANCER and (not _doigts.is_empty() or not _trace.is_empty() or a or _axe() != Vector2.ZERO or absf(_visee) > 0.02))


## La trace et l'aperçu : une fois encore quand il n'y a plus rien, pour les effacer.
func _redessiner(utile: bool) -> void:
	if utile or _dessine:
		_dessin.queue_redraw()
	_dessine = utile


func _mener_l_image(delta: float, a: bool) -> void:
	if phase != Phase.JEU or not is_instance_valid(image):
		return
	image.axe = _axe()
	image.feu = a
	image.feu_neuf = image.feu_neuf or a and not _tenait
	for d: Vector2i in FLECHES:
		if _neuve(d):
			_glisser(d)
	image.gauche = _direction(Vector2i.LEFT)
	image.droite = _direction(Vector2i.RIGHT)
	var milieu := _ecran.get_global_rect().get_center().x if jeu == "flipper" else 0.0
	image.doigt = Vector2.INF
	for id: int in _doigts:
		var p: Vector2 = (_doigts[id]["points"] as Array).back()[1]
		image.doigt = _sur_l_image(p)
		if jeu == "flipper":
			if (get_global_transform_with_canvas().affine_inverse() * p).x + global_position.x < milieu:
				image.gauche = true
			else:
				image.droite = true
	if jeu == "cristaux" and _doigts.is_empty() and _souris_vue < 1.2 and image.axe == Vector2.ZERO and not Telephone.est_la():
		image.doigt = _sur_l_image(get_viewport().get_mouse_position())
	var avant := image.score
	image.faire_avancer(delta)
	if image.score != avant or _score_nombre.text == "":
		_score_nombre.text = DessinsJeu.somme(image.score)


func _mener_le_lancer(delta: float, a: bool) -> void:
	var e := au.epreuve()
	if e == null or phase != Phase.JEU:
		return
	_visee = clampf(_visee + _axe().x * delta * 1.15, -1.2, 1.2)
	var vise := _visee + (_a.ecart / 130.0 if _a.tenu else 0.0)
	if e is Flechettes:
		(e as Flechettes).vise = clampf(vise + _visee_du_doigt(), -1.5, 1.5)
	if a and e.pret():
		_charge += delta
		var k := fmod(_charge / PLEIN, 2.0)
		_a.jauge = k if k < 1.0 else 2.0 - k                    # elle monte, puis redescend
		au.armer(_a.jauge)
	elif not a and _tenait and _charge > 0.0:
		_tirer(vise if not _a_vient_du_doigt else _visee_au_lacher, _a.jauge)
		_charge = 0.0
		_a.jauge = 0.0
	elif not a:
		_charge = 0.0
		_a.jauge = 0.0
		au.armer(0.6 if _en_geste() else 0.0)
	_a_vient_du_doigt = _a.tenu
	if _a.tenu:
		_visee_au_lacher = vise
	_a.ideale = e.ideale()


var _a_vient_du_doigt := false
var _visee_au_lacher := 0.0


func _en_geste() -> bool:
	for id: int in _doigts:
		var p: Array = _doigts[id]["points"]
		if (p.back()[1] as Vector2).distance_to(_doigts[id]["de"]) > 20.0 * _echelle():
			return true
	return false


func _visee_du_doigt() -> float:
	for id: int in _doigts:
		var v: Vector2 = (_doigts[id]["points"] as Array).back()[1] - _doigts[id]["de"]
		if v.y < -30.0 * _echelle():
			return clampf(v.x / -v.y, -1.2, 1.2) / 0.577
	return 0.0


func _mener_la_pince(a: bool) -> void:
	var p := au.pince()
	if p == null or phase != Phase.JEU:
		return
	var v := _axe()
	p.vers = v if p.libre() and not is_instance_valid(_carte) else Vector2.ZERO
	if a and not _tenait and p.libre():
		if is_instance_valid(_carte):
			_fermer_carte()
		elif not au.plonger():
			chef.interface.annoncer("Il faut %d tickets : gagnez-en sur les autres jeux !" % JeuxArcade.PRIX_PINCE)
			chef.ambiance.bruit("oups", -4.0)
		rafraichir()


func _mener_le_maillet() -> void:
	var h := au.hockey
	if h.camp < 0:
		return
	var p := Vector2.INF
	for id: int in _doigts:
		p = (_doigts[id]["points"] as Array).back()[1]
	if p == Vector2.INF and not Telephone.est_la() and _souris_vue < 6.0:
		p = get_viewport().get_mouse_position()
	var v := _axe() * (1.0 if h.camp == 0 else -1.0)
	if v != Vector2.ZERO:
		h.but_du_doigt = h.maillets[h.camp] + v * 0.16
	elif p != Vector2.INF:
		h.but_du_doigt = h.sous(chef.joueur.camera, p - Vector2(0, (46.0 if Telephone.est_la() else 0.0) * _echelle()))
	else:
		h.but_du_doigt = Vector2.INF


# --- Ce qu'on dessine par-dessus -----------------------------------------------------------------------------------------------------------------

func _marque(points: int, ou: Vector3, mot: String) -> void:
	if phase != Phase.JEU:
		return
	var cam := chef.joueur.camera
	if cam.is_position_behind(ou):
		return
	var p := _dessin.get_global_transform_with_canvas().affine_inverse() * cam.unproject_position(ou)
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	var dit := mot if points == 0 else (("+%d" % points if points > 0 else "− %d" % -points) + ("  " + mot if mot != "" else ""))
	if dit == "":
		dit = "Raté…"
	_flotter(c, p, dit, 40 if points >= 3 or mot != "" else 32, VERT if points > 0 else Color("ff9ab0"))


## Un mot qui monte et s'efface ; `coin` disparaît avec lui.
func _flotter(coin: Control, centre: Vector2, t: String, taille: int, couleur: Color) -> void:
	var l := Cadre.texte(t, taille, couleur, true)
	l.add_theme_constant_override("outline_size", 9)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.16, 0.9))
	l.size = Vector2(620, 80)
	l.position = centre - l.size * 0.5
	coin.add_child(l)
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2.ONE * 0.6
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.45)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(l, "position:y", l.position.y - 40.0, 0.35)
	tw.tween_callback(coin.queue_free)


func _dessiner() -> void:
	var t := _dessin.get_global_transform_with_canvas().affine_inverse()
	if genre == JeuxArcade.Genre.LANCER and phase == Phase.JEU:
		for id: int in _doigts:
			_tracer(_doigts[id]["points"], t, 1.0)
		if not _trace.is_empty():
			var reste: float = 1.0 - (_t - float(_trace.back()[0])) / 0.45
			if reste > 0.0:
				_tracer(_trace, t, reste)
			else:
				_trace = []
		_dessiner_l_apercu(t)


## La traîne d'or du doigt.
func _tracer(points: Array, t: Transform2D, force: float) -> void:
	var n := points.size()
	for i in range(1, n):
		var k := float(i) / n * force
		_dessin.trait_(t * (points[i - 1][1] as Vector2), t * (points[i][1] as Vector2), Color(1.0, 0.62, 0.86, 0.22 * k), 22.0 * k + 2.0)
		_dessin.trait_(t * (points[i - 1][1] as Vector2), t * (points[i][1] as Vector2), Color(1.0, 0.88, 0.55, 0.9 * k), 7.0 * k + 1.0)
	if n > 0:
		_dessin.rond(t * (points[n - 1][1] as Vector2), 9.0 * force, Color(1.0, 0.95, 0.8, 0.9 * force))


## Le début du trajet, en pointillé, quand on vise.
func _dessiner_l_apercu(t: Transform2D) -> void:
	var e := au.epreuve()
	if e == null or not e.pret():
		return
	var vise := _visee + (_a.ecart / 130.0 if _a.tenu else 0.0) + _visee_du_doigt()
	var force := _a.jauge if _charge > 0.0 else e.ideale()
	if _charge <= 0.0 and absf(vise) < 0.02 and not _en_geste():
		return
	var cam := chef.joueur.camera
	var points := e.apercu(vise, force)
	for i in points.size():
		var p := e.global_transform * points[i]
		if cam.is_position_behind(p):
			continue
		var k := 1.0 - float(i) / points.size()
		_dessin.rond(t * cam.unproject_position(p), 3.0 + 5.0 * k, Color(1.0, 0.90, 0.62, 0.20 + 0.70 * k))


## Le grand panneau des meilleurs scores, le même que sur la borne.
func _dessiner_tableau() -> void:
	Palmares.dessiner(_tableau, jeu, _tableau.size, au.meilleurs(jeu), chef.pseudo)
