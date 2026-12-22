class_name Jeu
extends Node3D
## Chef d'orchestre : charge la place, ouvre le choix du personnage, puis relie le joueur, les habitants et
## l'interface. Le profil (personnage, nom, pièces, réglages) est gardé dans user://profil.cfg.
##
## Options de test : -- --direct (sans l'écran de choix), --perso niham, --pseudo Nom, --neuf (n'utilise ni n'écrit le profil).

signal pret

const PROFIL := "user://profil.cfg"
const QUALITES := [["automatique", 0.0], ["haute", 1.0], ["moyenne", 0.8], ["légère", 0.62]]
const GRADES := {"yuston": "Officier LIFE", "niham": "Souveraine LIFE", "seigneur": "Souverain LIFE", "miss_tea": "Dame LIFE"}
const PROMENADES := {
	"Tour de la fontaine": [Vector3(-8.6, 0, 3.0), Vector3(-6.4, 0, -6.4), Vector3(3.2, 0, -8.6), Vector3(8.8, 0, -2.0), Vector3(6.6, 0, 6.6), Vector3(-1.2, 0, 10.6)],
	"Devant le palais": [Vector3(9.8, 0, 3.0), Vector3(8.6, 0, -9.0), Vector3(3.3, 0, -14.6), Vector3(-5.0, 0, -13.2)],
	"Les bancs fleuris": [Vector3(-11.6, 0, 9.0), Vector3(-12.2, 0, 0.8), Vector3(-10.6, 0, -6.0)],
	"L'allée du jardin": [Vector3(3.6, 0, 16.0), Vector3(8.4, 0, 19.6), Vector3(3.0, 0, 25.4), Vector3(-4.4, 0, 24.6), Vector3(-4.29, 0, 19.66)],
}

static var qualite := 0
static var son := true

var place: Place
var foule: Foule
var envol: Envol
var joueur: Joueur
var interface: Interface
var accueil: Accueil
var carte := Carte.new()
var ambiance: Node
var perso := "yuston"
var pseudo := ""
var pieces := 2500
var attrapes := 0

var _neuf := false
var _t := 0.0
var _partenaire: Habitant
var _voile: CanvasLayer
var _lent := 0.0
var _echelle := 1.0


func _ready() -> void:
	get_tree().auto_accept_quit = true
	var o := OS.get_cmdline_user_args()
	_neuf = "--neuf" in o
	_lire()
	for i in o.size():
		if o[i] == "--perso" and i + 1 < o.size() and Personnage.FICHES.has(o[i + 1]):
			perso = o[i + 1]
		elif o[i] == "--pseudo" and i + 1 < o.size():
			pseudo = o[i + 1]
	_montrer_voile()
	await _souffler()
	place = Place.new()
	add_child(place)
	await _souffler()
	foule = Foule.new()
	add_child(foule)
	await _souffler()
	envol = Envol.new()
	add_child(envol)
	envol.attrape.connect(_papillon_attrape)
	joueur = Joueur.new()
	joueur.foule = foule
	add_child(joueur)
	joueur.incarner(perso)
	joueur.replacer()
	joueur.camera.make_current()
	joueur.promenade_finie.connect(func(nom: String) -> void:
		if PROMENADES.has(nom):
			interface.annoncer("Promenade terminée : " + nom + "."))
	if ResourceLoader.exists("res://scripts/ambiance.gd"):
		ambiance = (load("res://scripts/ambiance.gd") as GDScript).new()
		add_child(ambiance)
	_regler_image()
	_construire_interface()
	await _souffler()
	if "--direct" in o:
		_entrer(perso, pseudo if pseudo != "" else String(Personnage.FICHES[perso]["nom"]))
	else:
		_choisir()
	_voile.queue_free()
	pret.emit()


## Laisse l'écran s'afficher entre deux étapes du chargement.
func _souffler() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _montrer_voile() -> void:
	_voile = CanvasLayer.new()
	_voile.layer = 20
	add_child(_voile)
	var f := ColorRect.new()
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
	var s := Cadre.texte("La Grande Place s'illumine…", 24, Cadre.CREME, true)
	s.position = Vector2(-300, 76)
	s.size = Vector2(600, 40)
	c.add_child(s)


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


func _garder() -> void:
	if _neuf:
		return
	var f := ConfigFile.new()
	f.set_value("joueur", "perso", perso)
	f.set_value("joueur", "pseudo", pseudo)
	f.set_value("joueur", "pieces", pieces)
	f.set_value("joueur", "papillons", attrapes)
	f.set_value("reglages", "qualite", qualite)
	f.set_value("reglages", "son", son)
	f.save(PROFIL)


func _niveau() -> int:
	return 56 + attrapes / 10


# --- Choix du personnage --------------------------------------------------------------------------------------------------------------

func _choisir() -> void:
	joueur.libre = false
	joueur.arreter_promenade()
	joueur.se_lever()
	joueur.perso.geste.arreter()
	interface.visible = false
	joueur.replacer()
	# Le personnage se retourne vers nous ; la caméra le cadre à gauche, la fontaine derrière lui.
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
	pseudo = nom.left(16)
	_garder()
	if accueil:
		accueil.queue_free()
		accueil = null
	if joueur.perso.id != id:
		joueur.incarner(id)
	joueur.replacer()
	joueur.perso.geste.arreter()
	joueur.libre = true
	interface.visible = true
	interface.presenter(perso, pseudo, GRADES[perso], _niveau())
	interface.compter(pieces)
	interface.annoncer("Bienvenue sur la Grande Place, " + pseudo + " !")


# --- Interface -------------------------------------------------------------------------------------------------------------------------

func _construire_interface() -> void:
	interface = Interface.new()
	interface.layer = 3
	add_child(interface)
	carte.joueur = joueur
	carte.foule = foule
	carte.envol = envol
	carte.destination.connect(func(p: Vector3) -> void: joueur.promener(PackedVector3Array([p]), ""))
	interface.carte = carte
	interface.signaler("Des papillons d'or volettent sur la place : chacun vaut 50 pièces.")
	interface.signaler("Les habitants proches répondent à vos messages.")
	interface.signaler("Bienvenue sur la Grande Place de LIFE.")
	interface.geste_choisi.connect(func(nom: String, duree: float) -> void: joueur.faire(nom, duree))
	interface.interaction.connect(_interagir)
	interface.promenade.connect(func(nom: String) -> void:
		if PROMENADES.has(nom):
			joueur.promener(PackedVector3Array(PROMENADES[nom]), nom)
			interface.annoncer(nom + " : laissez-vous guider, un pas suffit pour reprendre la main."))
	interface.message.connect(_parler)
	interface.photo.connect(_photographier)
	interface.menu.connect(_menu)
	interface.rejoindre.connect(func(h: Habitant) -> void: _rejoindre(h))
	interface.ecriture.connect(func(oui: bool) -> void: joueur.libre = not oui and accueil == null)


func _menu(quoi: String) -> void:
	match quoi:
		"personnage":
			interface.fermer()
			_choisir()
		"qualite":
			qualite = (qualite + 1) % QUALITES.size()
			_regler_image()
			_garder()
		"son":
			son = not son
			if ambiance:
				ambiance.call("regler", son)
			_garder()
		"retour":
			joueur.arreter_promenade()
			joueur.se_lever()
			joueur.replacer()
		"plein_ecran":
			_plein_ecran()
		"quitter":
			_garder()
			get_tree().quit()


func _plein_ecran() -> void:
	if OS.has_feature("mobile"):
		interface.annoncer("Le jeu est déjà en plein écran.")
		return
	var plein := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if plein else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _unhandled_key_input(e: InputEvent) -> void:
	var t := e as InputEventKey
	if t == null or not t.pressed or t.echo or accueil or interface == null or not interface.visible:
		return
	match t.physical_keycode:
		KEY_ENTER, KEY_KP_ENTER: interface.ecrire()
		KEY_ESCAPE:
			if interface.est_ouverte():
				interface.fermer()
			else:
				interface._ouvrir_menu()
		KEY_E: _interagir("saluer")
		KEY_C: _interagir("asseoir")
		KEY_M: interface._ouvrir_carte()
		KEY_P: _photographier()
		KEY_F11: _plein_ecran()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var tous := Geste.EMOTIONS if not t.shift_pressed else Geste.DANSES
			var nom: String = tous.keys()[t.physical_keycode - KEY_1]
			joueur.faire(nom, tous[nom][1])


# --- Rencontres ---------------------------------------------------------------------------------------------------------------------------

func _parler(texte: String) -> void:
	interface.noter(pseudo, texte)
	interface.bulle(joueur, texte)
	var h := foule.proche(joueur.position, 5.0)
	if h:
		await get_tree().create_timer(1.1).timeout
		if is_instance_valid(h):
			_faire_dire(h, Foule.repondre_a(texte))


func _faire_dire(h: Habitant, texte: String) -> void:
	h.repondre(joueur.position)
	interface.bulle(h, texte, 1.55 if h.vie == Habitant.Vie.ASSIS else 1.95)
	interface.noter(h.nom, texte, Color("f0a8e6"))


func _tourner_vers(h: Habitant) -> void:
	var d := h.position - joueur.position
	joueur.perso.rotation.y = atan2(d.x, d.z)


func _interagir(quoi: String) -> void:
	if quoi == "asseoir":
		if not joueur.s_asseoir():
			interface.annoncer("Approchez-vous d'un banc libre pour vous asseoir.")
		return
	var h := foule.proche(joueur.position, 4.0)
	if h == null:
		interface.annoncer("Approchez-vous d'un habitant.")
		return
	joueur.faire("saluer", 2.4)
	_tourner_vers(h)
	match quoi:
		"saluer":
			interface.bulle(joueur, "Bonsoir, %s !" % h.nom)
			await get_tree().create_timer(0.8).timeout
			_faire_dire(h, "Bonsoir, %s !" % pseudo)
		"discuter":
			_faire_dire(h, Foule.PHRASES.pick_random())
		"danser":
			if h.vie == Habitant.Vie.ASSIS or h.vie == Habitant.Vie.VALSE:
				_faire_dire(h, "Pas tout de suite, je me repose." if h.vie == Habitant.Vie.ASSIS else "Je danse déjà, à tout à l'heure !")
				return
			_faire_dire(h, "Avec grand plaisir !")
			var d := h.position - joueur.position
			d.y = 0.0
			joueur.position = h.position - d.normalized() * 1.0
			h.repondre(joueur.position, "valse", 12.0)
			joueur.faire("couple", 12.0)
			_tourner_vers(h)


func _rejoindre(h: Habitant) -> void:
	var d := joueur.position - h.position
	d.y = 0.0
	joueur.promener(PackedVector3Array([h.position + d.normalized() * 1.5]), "")
	interface.annoncer("En route vers %s." % h.nom)


func _papillon_attrape(_lieu: Vector3) -> void:
	if interface == null or not interface.visible:
		return
	pieces = mini(pieces + 50, 999999)
	attrapes += 1
	interface.compter(pieces)
	interface.presenter(perso, pseudo, GRADES[perso], _niveau())
	interface.annoncer("Papillon d'or attrapé : + 50 pièces")
	if ambiance:
		ambiance.call("tinter")
	_garder()


# --- Photo -----------------------------------------------------------------------------------------------------------------------------------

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
		interface.annoncer("Photo gardée dans vos images, dossier « LIFE Grande Place »." if not dossier.begins_with("user") else "Photo gardée par le jeu.")
	else:
		interface.annoncer("La photo n'a pas pu être enregistrée.")


# --- Fluidité ----------------------------------------------------------------------------------------------------------------------------------

func _regler_image() -> void:
	_echelle = QUALITES[qualite][1] if qualite > 0 else _echelle
	_appliquer_echelle()


func _appliquer_echelle() -> void:
	get_viewport().scaling_3d_scale = _echelle
	place.taille_reflet(int(256 * clampf(_echelle, 0.5, 1.0)))


func _process(delta: float) -> void:
	if envol == null or joueur == null:
		return
	_t += delta
	if interface:
		joueur.manche = interface.manche.valeur
	envol.avancer(delta, joueur.position if joueur.libre else Vector3(0, 0, 999))
	# Réglage automatique : si l'image rame plusieurs secondes de suite, on allège le rendu.
	if qualite == 0 and _t > 4.0:
		_lent = _lent + delta if Engine.get_frames_per_second() < 27.0 else maxf(_lent - delta * 2.0, 0.0)
		if _lent > 4.0 and _echelle > 0.6:
			_echelle = maxf(_echelle - 0.15, 0.6)
			_lent = 0.0
			_appliquer_echelle()


func _exit_tree() -> void:
	carte.free()
