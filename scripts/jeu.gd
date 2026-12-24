class_name Jeu
extends Node3D
## Chef d'orchestre : charge un lieu (la Grande Place, le Lac au papillon, l'Arcade LIFE, la Forêt de Vipéria…) et ses
## habitants, ouvre le choix du personnage, puis relie le joueur, ses amis du salon, les danses et l'interface. Le profil (personnage, nom, pièces, réglages) est
## gardé dans user://profil.cfg.
##
## Options de test : -- --direct (sans l'écran de choix), --lieu lac, arcade, theatre, chateau, viperia ou psykoria, --perso niham, --pseudo Nom, --neuf (n'utilise ni
## n'écrit le profil), --relais adresse.

signal pret
signal arrive_au(lieu_id: String)

const PROFIL := "user://profil.cfg"
const QUALITES := [["automatique", 0], ["haute", 0], ["moyenne", 1], ["légère", 2]]
const GRADES := {"yuston": "Officier LIFE", "niham": "Souveraine LIFE", "seigneur": "Souverain LIFE", "miss_tea": "Dame LIFE"}
const ACCEPTER := 1.4                      # secondes pour dire oui, avant de se rapprocher
const PORTEE := 4.5                        # à qui l'on peut s'adresser

static var qualite := 0
static var son := true

var lieu: Lieu
var foule: Foule
var envol: Envol
var joueur: Joueur
var interface: Interface
var accueil: Accueil
var reseau: Reseau
var amis := {}                             # les autres joueurs du salon : numéro -> JoueurDistant
var carte := Carte.new()
var ambiance: Ambiance
var salle: SalleDeJeux                     # qui joue à quoi à l'arcade, même quand on n'y est pas
var arcade: AuArcade                       # le joueur à l'arcade ; null ailleurs
var concert: Concert                       # qui joue de quoi sur la scène du théâtre
var scene: AuTheatre                       # le joueur au théâtre ; null ailleurs
var perso := "yuston"
var pseudo := ""
var pieces := 2500
var attrapes := 0

var cour: AuChateau                        # le joueur au château ; null ailleurs

var marmite: Marmite                       # le chaudron de Vipéria et les sorts en cours, même quand on n'y est pas
var chaudron: AuChaudron                   # le joueur dans la forêt ; null ailleurs
var rivage: Rivage                         # qui pêche au bord du lac, et le concours du salon
var bord: AuBord                           # le joueur au bord du lac ; null ailleurs

var village: AuVillage                     # le joueur à Psykoria ; null ailleurs

var film_vu := false                       # le film d'ouverture : joué tout seul la première fois
var _film: Ouverture

var _neuf := false
var _t := 0.0
var _voyage := false
var _voile: CanvasLayer
var _lent := 0.0
var _duos := {}                            # numéro -> Duo, pour les danses où il y a un joueur
var _numero := 0
var _invite := 0                           # l'ami à qui l'on tend la main
var _invite_par := 0                       # l'ami qui nous tend la main
var _a_garder := 0.0                       # secondes avant d'écrire le profil : pièces et tickets bougent souvent


func _ready() -> void:
	get_tree().auto_accept_quit = true
	var o := OS.get_cmdline_user_args()
	_neuf = "--neuf" in o
	_lire()
	var ou := "place"
	for i in o.size() - 1:
		if o[i] == "--perso" and Personnage.FICHES.has(o[i + 1]):
			perso = o[i + 1]
		elif o[i] == "--pseudo":
			pseudo = o[i + 1]
		elif o[i] == "--lieu" and o[i + 1] in Reseau.LIEUX:
			ou = o[i + 1]
	if Ouverture.existe() and ("--film" in o or not (film_vu or _neuf or "--direct" in o)):
		await _jouer_le_film()
	_montrer_voile(_s_illumine(ou))
	var apres_le_film := is_instance_valid(_film)
	if apres_le_film:                                      # sa dernière image se fond dans le voile, qui lui ressemble
		_film.fermer(0.6)
		await get_tree().create_timer(0.65).timeout
	await _souffler()
	reseau = Reseau.new()
	reseau.name = "Reseau"
	add_child(reseau)
	salle = SalleDeJeux.new()
	salle.name = "SalleDeJeux"
	salle.reseau = reseau
	add_child(salle)
	concert = Concert.new()
	concert.name = "Concert"
	concert.reseau = reseau
	add_child(concert)
	marmite = Marmite.new()
	marmite.name = "Marmite"
	marmite.reseau = reseau
	marmite.ma_place = func() -> Vector3: return Vector3.INF if joueur == null or accueil or _voyage else joueur.position
	add_child(marmite)
	marmite.sort.connect(_ensorceler)
	rivage = Rivage.new()
	rivage.name = "Rivage"
	rivage.reseau = reseau
	add_child(rivage)
	joueur = Joueur.new()
	joueur.autres = amis
	add_child(joueur)
	joueur.incarner(perso)
	joueur.camera.make_current()
	ambiance = Ambiance.new()
	add_child(ambiance)
	_construire_interface()
	interface.visible = false
	await _batir(ou)
	_regler_image()
	add_child(Telephone.new())
	_relier_reseau()
	await _souffler()
	if "--direct" in o:
		_entrer(perso, pseudo if pseudo != "" else String(Personnage.FICHES[perso]["nom"]))
	else:
		_choisir()
	if apres_le_film:
		_lever_le_voile()
	else:
		_voile.queue_free()
	pret.emit()


## Le film d'ouverture, avant tout le reste.
func _jouer_le_film() -> void:
	AudioServer.set_bus_mute(0, not son)
	_film = Ouverture.new()
	add_child(_film)
	_film.lancer()
	await _film.finie
	film_vu = true


## Après le film, on entre dans le jeu en douceur.
func _lever_le_voile() -> void:
	for i in 4:                                            # les matières du lieu se préparent derrière
		await get_tree().process_frame
	var voile := _voile
	var t := create_tween()
	t.tween_property(voile.get_node("Fond"), "modulate:a", 0.0, 0.8)
	t.tween_callback(voile.queue_free)


## Laisse l'écran s'afficher entre deux étapes du chargement.
func _souffler() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _s_illumine(ou: String) -> String:
	return {"place": "La Grande Place s'illumine…", "lac": "Le Lac au papillon s'illumine…", "arcade": "L'Arcade LIFE allume ses néons…", "theatre": "Le Théâtre des Ailes déploie ses vitraux…", "chateau": "Le Château LIFE ouvre ses portes…",
		"viperia": "La forêt de Vipéria s'éveille…", "psykoria": "Psykoria ouvre les yeux…"}[ou]


func _montrer_voile(texte: String) -> void:
	_voile = CanvasLayer.new()
	_voile.layer = 20
	add_child(_voile)
	var f := ColorRect.new()
	f.name = "Fond"
	f.color = Color("1c0d2b")
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.add_child(f)
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_CENTER)
	f.add_child(c)
	c.add_child(Icone.creer("papillon", Vector2(0, -90), 150))
	var l := Cadre.texte("LIFE", 74, Cadre.DORE, true)
	l.position = Vector2(-300, -20)
	l.size = Vector2(600, 90)
	c.add_child(l)
	var s := Cadre.texte(texte, 24, Cadre.CREME, true)
	s.position = Vector2(-300, 76)
	s.size = Vector2(600, 40)
	c.add_child(s)


# --- Les lieux ------------------------------------------------------------------------------------------------------------------------

func _batir(ou: String) -> void:
	lieu = Lieu.creer(ou)
	add_child(lieu)
	await _souffler()
	foule = Foule.new()
	foule.lieu = lieu
	foule.joueur = joueur
	add_child(foule)
	await _souffler()
	envol = Envol.new()
	envol.lieu = lieu
	add_child(envol)
	envol.attrape.connect(_papillon_attrape)
	joueur.lieu = lieu
	joueur.foule = foule
	joueur.replacer()
	carte.lieu = lieu
	carte.foule = foule
	carte.envol = envol
	interface.nommer(lieu)
	ambiance.placer(lieu)
	if ou == "arcade":
		arcade = AuArcade.creer(self)
		add_child(arcade)
	elif ou == "theatre":
		scene = AuTheatre.creer(self)
		add_child(scene)
	elif ou == "chateau":
		cour = AuChateau.creer(self)
		add_child(cour)
	elif ou == "lac":
		bord = AuBord.creer(self)
		add_child(bord)
	elif ou == "viperia":
		chaudron = AuChaudron.creer(self)
		add_child(chaudron)
	elif ou == "psykoria":
		village = AuVillage.creer(self)
		add_child(village)


func _quitter_lieu() -> void:
	if arcade:
		arcade.partir()
		arcade.free()
		arcade = null
	if scene:
		scene.partir()
		scene.free()
		scene = null
	if cour:
		cour.partir()
		cour.free()
		cour = null
	if chaudron:
		chaudron.partir()
		chaudron.free()
		chaudron = null
	if bord:
		bord.partir()
		bord.free()
		bord = null
	if village:
		village.partir()
		village.free()
		village = null
	for d: Duo in _duos.values():
		d.arreter(0.0)
	_duos.clear()
	joueur.lieu = null
	joueur.foule = null
	envol.free()
	foule.free()
	lieu.free()
	foule = null
	envol = null
	lieu = null


## Passe d'un lieu à l'autre, derrière un voile. `vue` : montrer d'abord le panorama du visuel.
func voyager(ou: String, vue := true, par_la_porte := false) -> void:
	if _voyage or accueil or ou not in Reseau.LIEUX or ou == lieu.id or joueur.danse:
		return
	_voyage = true
	if sur_place():
		sur_place().quitter()
	_retirer_invitation()
	_repondre(false)
	joueur.libre = false
	joueur.arreter_promenade()
	joueur.se_lever()
	joueur.perso.geste.arreter()
	interface.fermer()
	_montrer_voile(_s_illumine(ou))
	var fond: ColorRect = _voile.get_node("Fond")
	fond.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(fond, "modulate:a", 1.0, 0.35)
	await t.finished
	await _souffler()
	var de := lieu.id if par_la_porte else ""
	_quitter_lieu()
	await _batir(ou)
	if de != "":
		joueur.replacer(de)
	lieu.taille_reflet([256, 208, 160][Lieu.allege])
	if vue and lieu.a_ouverture:
		joueur.raccorder(lieu.ouverture, 2.6, 2.4)
	_voyage = false
	joueur.libre = true
	_se_presenter()
	_retrouver_amis()
	for i in 4:                                            # les matières du lieu se préparent sous le voile
		await get_tree().process_frame
	interface.annoncer("Bienvenue " + lieu.bienvenue + ", " + pseudo + " !")
	var voile := _voile
	t = create_tween()
	t.tween_property(fond, "modulate:a", 0.0, 0.6)
	t.tween_callback(voile.queue_free)
	arrive_au.emit(ou)


# --- Profil ------------------------------------------------------------------------------------------------------------------------

func _lire() -> void:
	var f := ConfigFile.new()
	if _neuf or f.load(PROFIL) != OK:
		return
	var q: String = str(f.get_value("joueur", "perso", perso))
	perso = q if Personnage.FICHES.has(q) else "yuston"
	pseudo = str(f.get_value("joueur", "pseudo", "")).left(16)
	pieces = clampi(int(f.get_value("joueur", "pieces", 2500)), 0, 999999)
	attrapes = maxi(int(f.get_value("joueur", "papillons", 0)), 0)
	qualite = clampi(int(f.get_value("reglages", "qualite", 0)), 0, QUALITES.size() - 1)
	son = bool(f.get_value("reglages", "son", true))
	Recettes.grimoire = clampi(int(f.get_value("joueur", "grimoire", 0)), 0, (1 << Recettes.RECETTES.size()) - 1)
	film_vu = bool(f.get_value("reglages", "film_vu", false))
	CarnetDePeche.lire(f)
	Vitrine.lire(f)


func _garder() -> void:
	if _neuf:
		return
	var f := ConfigFile.new()
	f.set_value("joueur", "perso", perso)
	f.set_value("joueur", "pseudo", pseudo)
	f.set_value("joueur", "pieces", pieces)
	f.set_value("joueur", "papillons", attrapes)
	f.set_value("joueur", "grimoire", Recettes.grimoire)
	f.set_value("reglages", "qualite", qualite)
	f.set_value("reglages", "son", son)
	f.set_value("reglages", "film_vu", film_vu)
	CarnetDePeche.garder(f)
	Vitrine.garder(f)
	f.save(PROFIL)


func _niveau() -> int:
	return 56 + attrapes / 10


# --- Pièces ------------------------------------------------------------------------------------------------------------------------

## Donne (ou retire) des pièces au joueur.
func gagner(n: int) -> void:
	pieces = clampi(pieces + n, 0, 999999)
	if interface:
		interface.compter(pieces)
	_a_garder = 1.5


## Le carnet de pêche ou les lots ont changé : le profil sera écrit dans un instant.
func garder_bientot() -> void:
	_a_garder = 1.5


## La peluche qu'il a choisie sur son épaule, et chez ses amis.
func porter_un_lot() -> void:
	joueur.perso.porter(Vitrine.porte)
	_se_presenter()


## Ce qu'on peut faire ici : les jeux de l'arcade, la scène du théâtre, le trône, le chaudron, la cantine d'Ajjumma, les pontons de pêche, ou rien (null).
func sur_place() -> Node:
	if arcade:
		return arcade
	if scene:
		return scene
	if cour:
		return cour
	if bord:
		return bord
	return chaudron if chaudron else village


## Installé devant une borne, à un instrument, au bord du lac…
func au_jeu() -> bool:
	return sur_place() != null and sur_place().occupe()


## La fenêtre se ferme juste après une partie : les pièces sont quand même gardées.
func _notification(quoi: int) -> void:
	if quoi in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED] and _a_garder > 0.0:
		_garder()


# --- Choix du personnage --------------------------------------------------------------------------------------------------------------

func _choisir() -> void:
	_arreter_danse()
	if joueur.danse:
		return                                              # on attend la fin de la révérence
	if sur_place():
		sur_place().quitter()
	joueur.libre = false
	joueur.arreter_promenade()
	joueur.se_lever()
	joueur.perso.geste.arreter()
	interface.visible = false
	joueur.replacer()
	# Le personnage se retourne vers nous ; la caméra le cadre à gauche, le lieu derrière lui.
	joueur.perso.rotation.y = deg_to_rad(12.0)
	joueur.perso.replacer()
	joueur.camera.look_at_from_position(joueur.position + Vector3(0.75, 1.35, 3.1), joueur.position + Vector3(0.62, 1.12, 0))
	accueil = Accueil.new()
	accueil.layer = 5
	add_child(accueil)
	accueil.choisi.connect(func(id: String) -> void:
		joueur.incarner(id)
		joueur.perso.rotation.y = deg_to_rad(12.0)
		joueur.perso.geste.jouer("saluer", 2.2))
	accueil.entrer.connect(_entrer)
	accueil.ouvrir(perso, pseudo)


func _entrer(id: String, nom: String) -> void:
	perso = id
	pseudo = Reseau.propre(nom, 16, String(Personnage.FICHES[id]["nom"]))
	_garder()
	if accueil:
		accueil.queue_free()
		accueil = null
	if joueur.perso.id != id:
		joueur.incarner(id)
	joueur.replacer()
	joueur.perso.geste.arreter()
	joueur.libre = true
	if lieu.a_ouverture and _t < 2.0:
		joueur.raccorder(lieu.ouverture, 2.6, 2.4)
	interface.visible = true
	interface.presenter(perso, pseudo, GRADES[perso], _niveau())
	interface.compter(pieces)
	interface.annoncer("Bienvenue " + lieu.bienvenue + ", " + pseudo + " !")
	_se_presenter()


# --- Interface -------------------------------------------------------------------------------------------------------------------------

func _construire_interface() -> void:
	interface = Interface.new()
	interface.layer = 3
	interface.reseau = reseau
	add_child(interface)
	carte.joueur = joueur
	carte.autres = amis
	carte.destination.connect(func(p: Vector3) -> void: joueur.promener(PackedVector3Array([p]), ""))
	interface.carte = carte
	interface.signaler("Des papillons d'or volettent partout : chacun vaut 50 pièces.")
	interface.signaler("Invitez un habitant ou un ami à danser : bouton Interactions" + ("." if Telephone.est_la() else ", ou touche F."))
	interface.signaler("Jouez à plusieurs : le bouton aux deux silhouettes, en bas à droite.")
	interface.signaler("Le Lac au papillon : par l'arche fleurie ou le bouton Promenades.")
	interface.signaler("Nouveau : l'Arcade LIFE ! Entrée illuminée sur la Grande Place, ou bouton Promenades. Quinze jeux : flipper, basket, hockey à deux, pince aux peluches… On y gagne des tickets et des lots.")
	interface.signaler("Le Théâtre des Ailes : montez sur scène, prenez un instrument et jouez ensemble. Portail aux ailes d'or sur la Grande Place, ou bouton Promenades.")
	interface.signaler("Le Château LIFE : passez le pont de marbre, au pied du palais, et poussez la visite jusqu'au trône : s'y asseoir, c'est porter la couronne.")
	interface.signaler("Nouveau : la Forêt de Vipéria ! Sur la Grande Place, entre l'arche fleurie et l'arcade, passez sous l'arche au croissant de lune, ou bouton Promenades. On y mélange des potions à plusieurs, et leurs effets sont… surprenants.")
	interface.signaler("On dit qu'un passage est caché dans la forêt, contre un vieux mur. Il mènerait à un village dont personne ne donne le chemin.")
	interface.signaler("Nouveau : on pêche au Lac au papillon ! Quatre pontons, vingt-quatre poissons et quelques trésors. Montez sur un ponton et touchez « Pêcher ici ».")
	interface.geste_choisi.connect(func(nom: String, duree: float) -> void: _faire(nom, duree))
	interface.interaction.connect(_interagir)
	interface.promenade.connect(_partir_en_promenade)
	interface.message.connect(_parler)
	interface.photo.connect(_photographier)
	interface.menu.connect(_menu)
	interface.rejoindre.connect(func(h: Habitant) -> void: _aller_vers(h.position, h.nom))
	interface.ecriture.connect(func(oui: bool) -> void: joueur.libre = not oui and accueil == null and not _voyage)
	interface.decision.connect(_repondre)
	interface.danse_arretee.connect(_arreter_danse)
	interface.salon.connect(_salon)
	interface.vers_joueur.connect(_vers_ami)
	interface.propose.connect(func() -> void:
		if sur_place():
			sur_place().jouer())
	joueur.danse_quittee.connect(_arreter_danse)
	joueur.promenade_finie.connect(func(nom: String) -> void:
		if nom != "":
			interface.annoncer("Promenade terminée : " + nom + "."))


func _partir_en_promenade(nom: String) -> void:
	if nom.begins_with("> "):
		voyager(nom.substr(2))
	elif lieu.promenades.has(nom):
		joueur.promener(PackedVector3Array(lieu.promenades[nom]), nom)
		interface.annoncer(nom + " : laissez-vous guider, un pas suffit pour reprendre la main.")


func _menu(quoi: String) -> void:
	match quoi:
		"personnage":
			interface.fermer()
			if joueur.danse:
				_arreter_danse()
				interface.annoncer("Finissez d'abord votre révérence !")
			else:
				_choisir()
		"qualite":
			qualite = (qualite + 1) % QUALITES.size()
			_regler_image()
			_garder()
		"son":
			son = not son
			ambiance.regler(son)
			_garder()
		"retour":
			if joueur.danse == null:
				if sur_place():
					sur_place().quitter()
				joueur.arreter_promenade()
				joueur.se_lever()
				joueur.replacer()
		"film":
			_revoir_le_film()
		"plein_ecran":
			_plein_ecran()
		"quitter":
			_garder()
			reseau.quitter()
			get_tree().quit()


## Depuis le menu : le jeu se tait et attend, on revient exactement où l'on était.
func _revoir_le_film() -> void:
	if not Ouverture.existe() or is_instance_valid(_film) or _voyage or accueil or joueur.danse:
		return
	interface.fermer()
	joueur.arreter_promenade()
	var libre := joueur.libre                              # assis à une table, il ne l'était déjà plus
	joueur.libre = false
	ambiance.set_process(false)
	_film = Ouverture.new()
	add_child(_film)
	_film.lancer(true)
	await _film.finie
	_film.fermer()
	ambiance.set_process(true)
	joueur.libre = libre


func _plein_ecran() -> void:
	if OS.has_feature("mobile"):
		interface.annoncer("Le jeu est déjà en plein écran.")
		return
	basculer_plein_ecran()


static func basculer_plein_ecran() -> void:
	var plein := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if plein else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _unhandled_key_input(e: InputEvent) -> void:
	var t := e as InputEventKey
	if t == null or not t.pressed or t.echo or accueil or _voyage or interface == null or not interface.visible:
		return
	if au_jeu() and t.physical_keycode in [KEY_E, KEY_F, KEY_C, KEY_M, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]:
		return
	match t.physical_keycode:
		KEY_ENTER, KEY_KP_ENTER: interface.ecrire()
		KEY_ESCAPE:
			if interface.est_ouverte():
				interface.fermer()
			elif joueur.danse or _invite != 0:
				_arreter_danse()
			elif au_jeu():
				sur_place().quitter()
			else:
				interface._ouvrir_menu()
		KEY_O: _repondre(true)
		KEY_N: _repondre(false)
		KEY_E: _interagir("saluer")
		KEY_F: _interagir("danser")
		KEY_C: _interagir("asseoir")
		KEY_J: interface._ouvrir_salon()
		KEY_G:
			if sur_place():
				sur_place().jouer()
		KEY_SPACE:
			if au_jeu() and is_instance_valid(sur_place().ecran):
				sur_place().ecran.action_principale()
		KEY_M: interface._ouvrir_carte()
		KEY_P: _photographier()
		KEY_F11: _plein_ecran()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var tous := Geste.EMOTIONS if not t.shift_pressed else Geste.DANSES
			var nom: String = tous.keys()[t.physical_keycode - KEY_1]
			_faire(nom, tous[nom][1])


# --- Rencontres ---------------------------------------------------------------------------------------------------------------------------

## Le joueur fait un geste, et ses amis le voient.
func _faire(nom: String, duree := 0.0) -> void:
	if joueur.danse == null:
		joueur.faire(nom, duree)
		reseau.faire(nom, duree)


func _parler(texte: String) -> void:
	interface.noter(pseudo, texte)
	interface.bulle(joueur, texte)
	reseau.dire(texte)
	if _ami_proche(6.0):                                    # on parle à un ami : les habitants se taisent
		return
	var h := foule.proche(joueur.position, 5.0)
	if h:
		await get_tree().create_timer(1.1).timeout
		if is_instance_valid(h):
			_faire_dire(h, foule.repondre_a(texte, h))


func _faire_dire(h: Habitant, texte: String, avec := "saluer") -> void:
	if not foule.danse(h):
		h.repondre(joueur.position, avec)
	interface.bulle(h, texte, 1.55 if h.vie == Habitant.Vie.ASSIS else 1.95)
	interface.noter(h.nom, texte, Color("f0a8e6"))


func _aller_vers(p: Vector3, nom: String) -> void:
	var d := joueur.position - p
	d.y = 0.0
	joueur.promener(PackedVector3Array([p + d.normalized() * 1.5]), "")
	interface.annoncer("En route vers %s." % nom)


func _ami_proche(portee: float) -> JoueurDistant:
	var gagnant: JoueurDistant = null
	for a: JoueurDistant in amis.values():
		var d := a.position.distance_to(joueur.position)
		if a.visible and d < portee:
			portee = d
			gagnant = a
	return gagnant


func _interagir(quoi: String) -> void:
	if joueur.danse or _invite != 0:
		return
	if quoi == "asseoir":
		if not joueur.s_asseoir():
			interface.annoncer("Il n'y a pas de siège libre tout près.")
		return
	if quoi == "trone":
		if cour:
			cour.jouer(true)
		return
	if quoi == "chaudron":
		if chaudron:
			chaudron.jouer(true)
		return
	if quoi == "pecher":
		if bord:
			bord.jouer(true)
		return
	if quoi == "comptoir":
		if arcade and not au_jeu():
			arcade.aller_au_comptoir()
		return
	if quoi.begins_with("borne "):
		if arcade:
			arcade.choisir(quoi.get_slice(" ", 1))
		return
	if quoi == "bol":
		if village:
			village.jouer(true)
		return
	if quoi.begins_with("instrument "):
		if scene:
			scene.aller_a(int(quoi.get_slice(" ", 1)))
		return
	# Le plus proche des deux, avec un avantage pour l'ami.
	var a := _ami_proche(PORTEE)
	var h := foule.proche(joueur.position, PORTEE)
	if a and h and h.position.distance_to(joueur.position) < a.position.distance_to(joueur.position) * 0.6:
		a = null
	if a:
		if quoi == "danser":
			_inviter(a)
		else:
			joueur.regarder(a.position)
			_faire("saluer", 2.4)
			interface.bulle(joueur, "Bonsoir, %s !" % a.pseudo)
		return
	if h == null:
		interface.annoncer("Approchez-vous de quelqu'un.")
		return
	joueur.regarder(h.position)
	match quoi:
		"saluer":
			_faire("saluer", 2.4)
			interface.bulle(joueur, "Bonsoir, %s !" % h.nom)
			await get_tree().create_timer(0.8).timeout
			if is_instance_valid(h):
				_faire_dire(h, "Bonsoir, %s !" % pseudo)
		"discuter":
			_faire("parler", 2.6)
			_faire_dire(h, foule.phrase(h), "parler")
		"danser":
			_inviter_habitant(h)


# --- Danser à deux ----------------------------------------------------------------------------------------------------------------------------

func _inviter_habitant(h: Habitant) -> void:
	_faire("inviter", 2.2)
	interface.bulle(joueur, "M'accordez-vous cette danse ?")
	await get_tree().create_timer(1.3).timeout
	if not is_instance_valid(h) or joueur.danse:
		return
	if h == foule.pecheur:
		_faire_dire(h, "Lâcher ma canne ? Jamais ! Venez plutôt pêcher avec moi.")
		return
	if h.vie == Habitant.Vie.ASSIS:
		_faire_dire(h, "Pas tout de suite, je me repose.")
		return
	if foule.danse(h):
		_faire_dire(h, "Je danse déjà, à tout à l'heure !")
		return
	_faire_dire(h, "Avec grand plaisir !", "accepter")
	var numero := foule.habitants.find(h)
	var ou := _ou_danser(joueur, h)
	if reseau.en_salon():
		reseau.danser_avec_habitant(numero, ou)
		return
	_numero -= 1
	var d := {"n": _numero, "m": 1, "s": -1 - numero, "lieu": lieu.id, "graine": randi() % 1000000, "debut": ACCEPTER + float(ou["approche"])}
	d.merge(ou)
	if lieu.id == "theatre":                                # sur la musique de l'orchestre
		d["debut"] = Concert.en_mesure(reseau.heure() + float(d["debut"])) - reseau.heure()
	_ouvrir_danse(d)


## Tend la main à un ami ; il a vingt-cinq secondes pour répondre.
func _inviter(a: JoueurDistant) -> void:
	if a.danse:
		interface.annoncer(a.pseudo + " danse déjà.")
		return
	if a.position.distance_to(joueur.position) > PORTEE:
		_aller_vers(a.position, a.pseudo)
		return
	_invite = a.id
	joueur.regarder(a.position)
	_faire("inviter", Reseau.PATIENCE_INVITATION)
	reseau.inviter(a.id)
	interface.bulle(joueur, "M'accordez-vous cette danse ?")
	interface.montrer_arret("Retirer l'invitation")


func _retirer_invitation() -> void:
	if _invite != 0:
		_invite = 0
		reseau.retirer_invitation()
		_faire("")
		interface.montrer_arret("")


func _sur_invitation(de: int) -> void:
	if not amis.has(de) or joueur.danse or accueil or _voyage or au_jeu():
		reseau.repondre(de, false)
		return
	_invite_par = de
	interface.demander("%s vous invite à danser" % amis[de].pseudo)
	interface.bulle(amis[de], "M'accordez-vous cette danse ?")
	ambiance.tinter()


## Accepter ou refuser l'invitation d'un ami.
func _repondre(oui: bool) -> void:
	if _invite_par == 0:
		return
	var a: JoueurDistant = amis.get(_invite_par)
	_invite_par = 0
	interface.ne_plus_demander()
	if a == null:
		return
	oui = oui and joueur.danse == null and a.danse == null
	_retirer_invitation()
	if oui:
		joueur.arreter_promenade()
		joueur.regarder(a.position)
		_faire("accepter", 1.5)
	elif not _voyage:
		joueur.regarder(a.position)
		_faire("refuser", 1.8)
	reseau.repondre(a.id, oui, _ou_danser(a, joueur) if oui else {})


func _sur_reponse(de: int, oui: bool) -> void:
	if de != _invite:
		return
	_invite = 0
	interface.montrer_arret("")
	if not oui:
		_faire("")
		if amis.has(de):
			interface.annoncer("%s ne peut pas danser pour l'instant." % amis[de].pseudo)


## Où ces deux-là vont tourner, et en combien de temps ils y seront.
func _ou_danser(m: Node3D, s: Node3D) -> Dictionary:
	var z := lieu.piste_libre((m.position + s.position) * 0.5)
	var centre := Vector3(z.x, z.y, z.z)
	var loin := maxf(m.position.distance_to(centre), s.position.distance_to(centre))
	var d := s.position - m.position
	return {"x": z.x, "y": z.y, "z": z.z, "lacet": atan2(d.x, d.z), "rayon": z.w, "approche": clampf(loin / 1.6, Duo.APPROCHE, 6.0)}


func _danseur(id: int) -> Node3D:
	if id < 0:
		return foule.habitants[-1 - id] if -1 - id < foule.habitants.size() else null
	return joueur if id == reseau.moi() else amis.get(id)


## Lance une danse annoncée par l'hôte (ou la nôtre, quand on joue seul).
func _ouvrir_danse(d: Dictionary) -> void:
	if lieu == null or d["lieu"] != lieu.id or _duos.has(d["n"]):
		return
	var m := _danseur(d["m"])
	var s := _danseur(d["s"])
	if m == null or s == null or (s is Habitant and foule.danse(s)):
		return
	var duo := Duo.creer(lieu, m, s, Vector3(d["x"], d["y"], d["z"]), d["lacet"], d["graine"], d["rayon"], d["approche"])
	duo.numero = d["n"]
	if reseau.en_salon():
		var r := reseau
		var debut: float = d["debut"]
		duo.horloge = func() -> float: return r.heure() - debut
	else:
		duo.temps = -float(d["debut"])
	_duos[d["n"]] = duo
	duo.finie.connect(func() -> void: _duos.erase(d["n"]))
	for q: Node3D in [m, s]:
		if not q is Habitant:
			q.call("commencer_danse", duo)
	if joueur in [m, s]:
		_invite = 0
		interface.fermer()
		interface.montrer_arret("Arrêter de danser")
		interface.discret(true)
		duo.commencee.connect(func() -> void: ambiance.caler(duo.temps))
		duo.finie.connect(func() -> void:
			interface.montrer_arret("")
			interface.discret(false))
	lieu.danser(duo)


func _fermer_danse(numero: int, quand: float) -> void:
	var duo: Duo = _duos.get(numero)
	if duo:
		if joueur in duo.danseurs():
			interface.montrer_arret("")
		duo.arreter(maxf(quand, 0.0))


## Le joueur veut s'arrêter : révérence, puis on le retrouve de dos.
func _arreter_danse() -> void:
	if _invite != 0:
		_retirer_invitation()
	elif joueur.danse and joueur.danse.etape != Duo.Etape.FIN:
		if joueur.danse.numero > 0 and reseau.en_salon():
			reseau.arreter_danse()
		else:
			interface.montrer_arret("")
			joueur.danse.arreter()


# --- Jouer ensemble ----------------------------------------------------------------------------------------------------------------------------

func _relier_reseau() -> void:
	reseau.mon_etat = _mon_etat
	reseau.change.connect(interface.rafraichir_salon)
	reseau.rompu.connect(func(pourquoi: String) -> void:
		interface.annoncer(pourquoi)
		interface.rafraichir_salon())
	reseau.arrive.connect(_ami_arrive)
	reseau.parti.connect(_ami_parti)
	reseau.presente.connect(func(id: int) -> void:
		if amis.has(id):
			var avant: String = amis[id].lieu_id
			amis[id].presenter(reseau.joueurs[id])
			amis[id].ici = lieu != null and amis[id].lieu_id == lieu.id
			if avant != amis[id].lieu_id:
				interface.noter(amis[id].pseudo, "part " + Lieu.LIEUX[amis[id].lieu_id]["vers"], Color("9fe8d0")))
	reseau.etat.connect(func(id: int, v: PackedFloat32Array) -> void:
		if amis.has(id):
			amis[id].recevoir(v))
	reseau.geste.connect(func(id: int, nom: String, duree: float) -> void:
		if amis.has(id) and amis[id].danse == null:
			amis[id].faire(nom, duree))
	reseau.parole.connect(func(id: int, texte: String) -> void:
		if amis.has(id):
			interface.noter(amis[id].pseudo, texte, Color("9fe8d0"))
			if amis[id].visible:
				interface.bulle(amis[id], texte, 2.30))
	reseau.invitation.connect(_sur_invitation)
	reseau.invitation_retiree.connect(func(de: int) -> void:
		if de == _invite_par:
			_invite_par = 0
			interface.ne_plus_demander())
	reseau.reponse.connect(_sur_reponse)
	reseau.danse_ouverte.connect(_ouvrir_danse)
	reseau.danse_fermee.connect(_fermer_danse)
	_se_presenter()


func _se_presenter() -> void:
	if lieu and pseudo != "":
		reseau.se_presenter({"pseudo": pseudo, "perso": perso, "lieu": lieu.id, "lot": Lots.TOUS[Vitrine.porte]["id"] if Vitrine.porte >= 0 else ""})


## Ce que les amis doivent savoir de nous, quinze fois par seconde (rien pendant un voyage ou le choix du personnage).
func _mon_etat() -> PackedFloat32Array:
	if lieu == null or _voyage or accueil:
		return PackedFloat32Array()
	var fait := JoueurDistant.ASSIS if joueur.assis and not joueur.debout else (JoueurDistant.FAIT_UN_GESTE if joueur.perso.geste.geste != "" else 0)
	var p := joueur.position
	return PackedFloat32Array([p.x, p.y, p.z, joueur.perso.rotation.y, joueur.vitesse_vue, joueur.hauteur(), fait])


## Une potion de Vipéria agit sur quelqu'un : nous, ou un ami.
func _ensorceler(id: int, effet: int, duree: float) -> void:
	var qui: Node3D = joueur if id == reseau.moi() else amis.get(id)
	if qui and duree <= 0.0:                               # le sort est levé
		var fini := qui.get_node_or_null("Envoutement") as Envoutement
		if fini:
			fini.reste = minf(fini.reste, Envoutement.PASSAGE)
	elif qui:
		var e := Envoutement.sur(qui)
		if not e.danse_forcee.is_connected(reseau.faire):
			e.danse_forcee.connect(reseau.faire)
		e.commencer(Recettes.fiche(effet)["effet"], duree)


func _ami_arrive(id: int) -> void:
	var a := JoueurDistant.creer(id, reseau.joueurs[id])
	amis[id] = a
	add_child(a)
	a.ici = lieu != null and a.lieu_id == lieu.id
	interface.annoncer(a.pseudo + " est là !")
	interface.noter(a.pseudo, "entre dans le salon", Color("9fe8d0"))
	ambiance.tinter()


func _ami_parti(id: int, nom: String) -> void:
	if id == _invite:
		_invite = 0
		interface.montrer_arret("")
		joueur.perso.geste.arreter()
	if id == _invite_par:
		_invite_par = 0
		interface.ne_plus_demander()
	if amis.has(id):
		var a: JoueurDistant = amis[id]
		amis.erase(id)
		if a.danse:
			a.danse.abandonner()
		a.queue_free()
	interface.annoncer(nom + " a quitté le salon.")


## En arrivant quelque part : qui est là, et qui y danse.
func _retrouver_amis() -> void:
	for a: JoueurDistant in amis.values():
		a.ici = a.lieu_id == lieu.id
	for d: Dictionary in reseau.danses.values():
		_ouvrir_danse(d)


func _salon(quoi: String, valeur: String) -> void:
	match quoi:
		"ouvrir": reseau.ouvrir(true)
		"wifi": reseau.ouvrir(false)
		"rejoindre": reseau.rejoindre(valeur)
		"quitter": reseau.quitter()


func _vers_ami(quoi: String, id: int) -> void:
	var a: JoueurDistant = amis.get(id)
	if a == null or joueur.danse:
		return
	if sur_place():
		sur_place().quitter()
	if a.lieu_id != lieu.id and Lieu.LIEUX[a.lieu_id].has("cache"):         # on n'y va que par son portail
		if lieu.id != Lieu.LIEUX[a.lieu_id]["cache"]:
			await voyager(Lieu.LIEUX[a.lieu_id]["cache"], false)
			joueur.replacer(a.lieu_id)
		interface.annoncer("%s est %s : cherchez le portail, contre le vieux mur." % [a.pseudo, Lieu.LIEUX[a.lieu_id]["dans"]])
		return
	if a.lieu_id != lieu.id:
		await voyager(a.lieu_id, false)
		await get_tree().create_timer(0.5).timeout          # le temps de savoir où il est
		if not is_instance_valid(a):
			return
	if quoi == "danser":
		_inviter(a)
	else:
		_aller_vers(a.position, a.pseudo)


# --- Papillons et photos --------------------------------------------------------------------------------------------------------------------------

func _papillon_attrape(_ou: Vector3) -> void:
	if interface == null or not interface.visible:
		return
	gagner(50)
	attrapes += 1
	interface.compter(pieces)
	interface.presenter(perso, pseudo, GRADES[perso], _niveau())
	interface.annoncer("Papillon d'or attrapé : + 50 pièces")
	ambiance.tinter()
	_garder()


func _photographier() -> void:
	interface.fermer()
	interface.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	interface.visible = true
	var dossier := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) if not OS.has_feature("mobile") and not _neuf else ""
	dossier = dossier.path_join("LIFE Grande Place") if dossier != "" else "user://photos"
	DirAccess.make_dir_recursive_absolute(dossier)
	var nom := "LIFE " + Time.get_datetime_string_from_system(false, true).replace(":", "-") + ".png"
	interface.eclair()
	if im.save_png(dossier.path_join(nom)) == OK:
		interface.annoncer("Photo gardée dans vos images, dossier « LIFE Grande Place »." if not dossier.begins_with("user") else "Photo gardée : application Fichiers, dossier LIFE.")
	else:
		interface.annoncer("La photo n'a pas pu être enregistrée.")


# --- Fluidité ----------------------------------------------------------------------------------------------------------------------------------

func _regler_image() -> void:
	if qualite > 0:
		Lieu.allege = QUALITES[qualite][1]
	_lent = 0.0
	lieu.taille_reflet([256, 208, 160][Lieu.allege])
	if Telephone.est_la():
		get_viewport().scaling_3d_scale = Telephone.finesse(Vector2(get_window().size))


func _process(delta: float) -> void:
	if envol == null or joueur == null or _voyage:
		return
	_t += delta
	if _a_garder > 0.0:
		_a_garder -= delta
		if _a_garder <= 0.0:
			_garder()
	joueur.manche = interface.manche.valeur
	envol.avancer(delta, joueur.position if joueur.libre else Vector3(0, 0, 999))
	# Sous l'arche fleurie, ou par les portes d'or, on passe dans un autre lieu.
	for ou: String in lieu.passages:
		var z: Vector4 = lieu.passages[ou]
		if joueur.libre and joueur.danse == null and accueil == null and not au_jeu() and Vector2(joueur.position.x - z.x, joueur.position.z - z.z).length() < z.w:
			voyager(ou, true, true)
			return
	# Réglage automatique : si l'image rame plusieurs secondes de suite, on retire des détails. (Baisser la résolution ne
	# sert à rien ici : c'est le nombre d'objets qui coûte, et l'image intermédiaire double le temps sur un petit PC.)
	if qualite == 0 and _t > 4.0:
		_lent = _lent + delta if Engine.get_frames_per_second() < 27.0 else maxf(_lent - delta * 2.0, 0.0)
		if _lent > 4.0 and Lieu.allege < 2:
			Lieu.allege += 1
			_lent = 0.0
			lieu.taille_reflet([256, 208, 160][Lieu.allege])


func _exit_tree() -> void:
	carte.free()
