extends SceneTree
## Essai du jeu complet, sans joueur : lance jeu.tscn, passe par ses écrans et ses boutons, photographie, et compte les
## défauts. En plusieurs parties, d'une minute environ chacune :
##   outils\tester.ps1 -Script res://outils/essai.gd -Fenetre -Suite "C:/images ecrans --neuf"
##   … place : marcher, toujours de dos, gestes, sièges        … lac : le voyage, les chemins, l'eau
##   … danse : inviter un habitant, la valse, s'arrêter         … salon : deux jeux qui se rejoignent et dansent
##   … relais : la même chose, par le vrai relais d'Internet
##   … amis : danser avec un habitant devant un ami, partir en pleine danse, passer sous l'arche
##   … arcade : y entrer par la place, la carte, le chemin de chaque borne
##   … porte : aller au théâtre à pied, y danser en mesure, y choisir un instrument de loin
##   avec --lieu arcade en plus : bornes (les jeux d'écran), adresse (les lancers), suivis si l'on veut du nom des jeux ; pince (et
##   le comptoir), hockey, arcade2 et hockey2 (à deux) ;
##   tel_arcade, -Taille 1280x590 : les bornes sur un iPhone, avec son encoche ;
##   fluide [jeux] : la durée des images pendant chaque jeu
##   avec --lieu theatre en plus : theatre (le lieu, l'orchestre), concert (jouer seul), concert2 (à deux)
##   … film --film (en plus de --neuf) : le film d'ouverture, le bouton Passer, le revoir depuis le menu
##   … film_entier --film : le film jusqu'au bout, sans sauter d'image, puis l'entrée dans le jeu (deux minutes : -Limite 160)
##   … telephone --film, -Taille 1280x590 : l'encoche, le clavier et les menus d'un iPhone, imités sur PC
##   … palais : entrer au château à pied, par le pont, et en ressortir
##   avec --lieu chateau en plus : chateau (le lieu, la carte, les chemins), chateau2 (les pièces, leurs habitants, les
##   sièges), trone (la couronne et la cour), trone2 (le même sacre, vu par deux joueurs)
##   … passages : de la place à la forêt à pied, puis le portail caché, Psykoria, et retour
##   avec --lieu viperia en plus : viperia (le lieu, la carte, les chemins), chaudron (mélanger, le grimoire), sorts (tous les
##   effets, un par un), chaudron2 (la même potion, à deux) ; avec --lieu psykoria : psykoria (le village, la cantine)
##   avec --lieu lac en plus : peche (un poisson du lancer à la prise, le comptoir, le carnet), peche2 (à deux, le concours)

var _jeu: Jeu
var _dossier := ""
var _fautes := 0
var _n := 0
var _vues: Array[SubViewport] = []


func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	var o := OS.get_cmdline_user_args()
	_dossier = o[0]
	match o[1]:
		"ecrans": await _ecrans()
		"place": await _place()
		"lac": await _lac()
		"danse": await _danse()
		"salon": await _salon(false)
		"amis": await _amis()
		"relais": await _salon(true)
		"arcade": await _arcade()
		"bornes": await _bornes()
		"adresse": await _adresse()
		"pince": await _pince()
		"hockey": await _hockey()
		"tel_arcade": await _telephone_arcade()
		"fluide": await _fluide()
		"pese": await _pese()
		"arcade2": await _arcade_a_deux()
		"hockey2": await _hockey_a_deux()
		"theatre": await _theatre()
		"porte": await _porte()
		"film": await _film()
		"film_entier": await _film_entier()
		"telephone": await _telephone()
		"palais": await _palais()
		"chateau": await _chateau()
		"chateau2": await _visite()
		"trone": await _trone()
		"trone2": await _trone_a_deux()
		"concert": await _concert()
		"concert2": await _concert_a_deux()
		"viperia": await _viperia()
		"chaudron": await _chaudron()
		"sorts": await _sorts()
		"chaudron2": await _chaudron_a_deux()
		"psykoria": await _psykoria()
		"passages": await _passages()
		"peche": await _peche()
		"peche2": await _peche_a_deux()
	print("---- ", _n, " vérifications, ", _fautes, " défaut(s)")
	quit(0 if _fautes == 0 else 1)


# --- Outils -------------------------------------------------------------------------------------------------------------------------

func _verifier(bon: bool, quoi: String) -> void:
	_n += 1
	if not bon:
		_fautes += 1
	print("  ok    " if bon else "  FAUTE ", quoi)


func _images(n: int) -> void:
	for i in n:
		await process_frame


func _attendre(s: float) -> void:
	await create_timer(s).timeout


func _jusqua(vrai: Callable, limite := 12.0) -> bool:
	var fin := Time.get_ticks_msec() + limite * 1000.0
	while not vrai.call():
		if Time.get_ticks_msec() > fin:
			return false
		await process_frame
	return true


func _photo(nom: String, vue: Viewport = root) -> void:
	await process_frame
	vue.get_texture().get_image().save_jpg("%s/e_%s.jpg" % [_dossier, nom], 0.9)


func _mesurer(n: int) -> float:
	var t := Time.get_ticks_usec()
	await _images(n)
	return snappedf((Time.get_ticks_usec() - t) / 1000.0 / n, 0.1)


func _lancer(direct: bool) -> void:
	var debut := Time.get_ticks_msec()
	_jeu = (load("res://jeu.tscn") as PackedScene).instantiate()
	root.add_child(_jeu)
	await _jeu.pret
	print("chargement ", Time.get_ticks_msec() - debut, " ms")
	if direct:
		if _jeu.accueil:
			_jeu.accueil._valider()
		await _images(6)


func _poids(quoi: String) -> void:
	print(quoi, " : ", await _mesurer(50), " ms/image, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " appels, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " triangles")


# --- Parties ---------------------------------------------------------------------------------------------------------------------------

func _ecrans() -> void:
	await _lancer(false)
	await _images(10)
	_verifier(_jeu.accueil != null, "l'écran de choix s'ouvre")
	await _photo("choix")
	for q: String in ["niham", "seigneur", "miss_tea"]:
		_jeu.accueil._prendre(q)
		await _images(8)
		_verifier(_jeu.joueur.perso.id == q, "le personnage " + q + " s'affiche")
	_jeu.accueil._prendre("yuston")
	await _images(3)
	_jeu.accueil._valider()
	await _images(12)
	_verifier(_jeu.interface.visible and _jeu.accueil == null, "on entre sur la place")
	_jeu.interface._annonce.queue_free()
	await _images(2)
	await _photo("jeu")
	await _poids("jeu")
	_jeu.foule.visible = false
	_jeu.foule.process_mode = Node.PROCESS_MODE_DISABLED
	await _images(3)
	await _poids("sans la foule")
	_jeu.foule.visible = true
	_jeu.foule.process_mode = Node.PROCESS_MODE_INHERIT
	var i := _jeu.interface
	for p: Array in [["emotions", i._ouvrir_gestes.bind("Émotions", Geste.EMOTIONS)], ["danses", i._ouvrir_gestes.bind("Danses", Geste.DANSES)], ["interactions", i._ouvrir_interactions], ["promenades", i._ouvrir_promenades],
			["menu", i._ouvrir_menu], ["nouvelles", i._ouvrir_nouvelles], ["habitants", i._ouvrir_habitants], ["salon", i._ouvrir_salon], ["carte", i._ouvrir_carte]]:
		(p[1] as Callable).call()
		await _images(9)
		_verifier(i.est_ouverte(), "le panneau " + p[0] + " s'ouvre")
		if p[0] in ["interactions", "promenades", "salon", "carte"]:
			await _photo("panneau_" + p[0])
		i.fermer()
		await _images(2)
	_jeu.reseau.rejoindre("12")
	_verifier(not _jeu.reseau.en_connexion(), "un mauvais code est refusé tout de suite")
	i.demander("Niham vous invite à danser")
	i.montrer_arret("Arrêter de danser")
	await _attendre(0.4)
	await _photo("question")


func _touche(quelle: Key) -> void:
	for appui in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = quelle
		e.keycode = quelle
		e.pressed = appui
		Input.parse_input_event(e)
		await _images(2)


## Un vrai appui du doigt au milieu de `c`, comme sur un téléphone.
func _doigt(c: Control) -> void:
	for appui in [true, false]:
		var e := InputEventScreenTouch.new()
		e.pressed = appui
		e.position = root.get_final_transform() * (c.get_global_transform_with_canvas() * (c.size * 0.5))
		Input.parse_input_event(e)
		await _images(3)


func _film() -> void:
	_jeu = (load("res://jeu.tscn") as PackedScene).instantiate()
	root.add_child(_jeu)
	await _images(3)
	var f := _jeu._film
	_verifier(f != null and f._film.is_playing(), "le film est la première chose que l'on voit")
	_verifier(_jeu.lieu == null, "le jeu n'est pas encore chargé")
	await _attendre(4.6)
	_verifier(f._film.stream_position > 3.8, "il avance : %.1f s" % f._film.stream_position)
	_verifier(not f._bouton.visible, "rien ne le recouvre")
	await _photo("film")
	await _touche(KEY_SPACE)
	await _attendre(0.5)
	_verifier(f._bouton.visible and not f._fini, "une touche montre le bouton Passer")
	await _photo("film_passer")
	var debut := Time.get_ticks_msec()
	await _touche(KEY_SPACE)
	_verifier(f._fini, "la suivante passe le film")
	await _jeu.pret
	print("du film à l'écran de choix : ", Time.get_ticks_msec() - debut, " ms")
	_verifier(_jeu.accueil != null and _jeu.film_vu, "l'écran de choix s'ouvre, le film est noté comme vu")
	await _attendre(1.2)
	_verifier(_jeu.get_children().filter(func(n: Node) -> bool: return n is Ouverture).is_empty() and not is_instance_valid(_jeu._voile), "il ne reste rien par-dessus")
	await _photo("film_apres")
	_jeu.accueil._valider()
	await _images(12)
	# Le revoir depuis le menu.
	_jeu._menu("film")
	await _attendre(1.5)
	f = _jeu._film
	_verifier(is_instance_valid(f) and f._film.is_playing() and f._film.stream_position > 0.7, "il se revoit depuis le menu")
	_verifier(_jeu.ambiance._musique.stream_paused and not _jeu.joueur.libre, "le jeu se tait et attend")
	await _touche(KEY_ESCAPE)
	await _attendre(1.8)
	_verifier(not is_instance_valid(f) and _jeu.joueur.libre and not _jeu.ambiance._musique.stream_paused, "Échap : on est de retour dans le jeu")


func _film_entier() -> void:
	_jeu = (load("res://jeu.tscn") as PackedScene).instantiate()
	root.add_child(_jeu)
	await _images(3)
	var f := _jeu._film
	var fini := [false]
	f.finie.connect(func() -> void: fini[0] = true)
	var debut := Time.get_ticks_msec()
	var avant := debut
	var pire := 0
	var longues := 0
	var n := 0
	var ecart := 0.0
	var fort := -80.0
	while not fini[0] and Time.get_ticks_msec() - debut < 110000:
		await process_frame
		var t := Time.get_ticks_msec()
		pire = maxi(pire, t - avant)
		longues += int(t - avant > 50)
		n += 1
		avant = t
		fort = maxf(fort, maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0)))
		if f._film.is_playing() and f._film.stream_position > 0.5:
			ecart = maxf(ecart, absf((t - debut) / 1000.0 - f._film.stream_position))
	print("%d images en %.1f s, la plus longue %d ms, %d de plus de 50 ms, retard au plus %.2f s" % [n, (Time.get_ticks_msec() - debut) / 1000.0, pire, longues, ecart])
	_verifier(fini[0], "le film va jusqu'au bout tout seul")
	_verifier(longues < 20 and ecart < 0.6, "il est fluide")
	_verifier(fort > -20.0 and fort < 0.0, "on l'entend, sans saturer : %.1f dB au plus fort" % fort)
	await _photo("film_fin")
	await _attendre(0.3)
	await _photo("film_voile")
	if _jeu.accueil == null:
		await _jeu.pret
	await _attendre(1.2)
	_verifier(_jeu.accueil != null, "puis le jeu s'ouvre")
	await _photo("film_jeu")


## Tous les boutons visibles tiennent-ils entre les deux marges ? Rend ceux qui dépassent.
func _hors_marges(n: Node, gauche: float, droite: float) -> Array[String]:
	var dehors: Array[String] = []
	for c: Node in n.find_children("*", "BaseButton", true, false) + n.find_children("*", "BoutonRond", true, false) + n.find_children("*", "LineEdit", true, false):
		var r := (c as Control).get_global_rect()
		if (c as Control).is_visible_in_tree() and (r.position.x < gauche - 1.0 or r.end.x > droite + 1.0):
			dehors.append("%s %.0f-%.0f" % [c.get("text") if c.get("text") else c.name, r.position.x, r.end.x])
	return dehors


func _telephone() -> void:
	const M := 116.0                                       # l'encoche d'un iPhone récent, dans les unités du jeu
	Telephone.essai = Vector3(M, M, 0)
	_jeu = (load("res://jeu.tscn") as PackedScene).instantiate()
	root.add_child(_jeu)
	await _images(3)
	var large := root.get_visible_rect().size.x
	var haut := root.get_visible_rect().size.y
	_verifier(_jeu._film._bouton.get_global_rect().end.x <= large - M, "le bouton Passer est hors de l'encoche")
	_jeu._film.passer()
	await _jeu.pret
	await _attendre(1.2)
	_verifier(_hors_marges(_jeu.accueil, M, large - M).is_empty(), "l'écran de choix tient dans l'écran : %s" % [_hors_marges(_jeu.accueil, M, large - M)])
	await _photo("tel_choix")
	var champ: LineEdit = _jeu.accueil._champ
	champ.grab_focus()
	Telephone.essai.z = haut * 0.55
	await _attendre(0.9)
	var bas := champ.get_global_rect().end.y + _jeu.accueil.offset.y
	_verifier(bas < haut * 0.45 and bas > haut * 0.25, "le nom que l'on écrit reste au-dessus du clavier (%.0f sur %.0f)" % [bas, haut * 0.45])
	await _photo("tel_choix_clavier")
	Telephone.essai.z = 0.0
	champ.release_focus()
	await _attendre(0.9)
	_verifier(absf(_jeu.accueil.offset.y) < 1.0, "l'écran redescend quand le clavier se range")
	_jeu.accueil._valider()
	await _attendre(1.5)
	var i := _jeu.interface
	_verifier(_hors_marges(i, M, large - M).is_empty(), "les boutons du jeu aussi : %s" % [_hors_marges(i, M, large - M)])
	_verifier(root.scaling_3d_scale == Telephone.finesse(Vector2(root.size)) and is_equal_approx(Telephone.finesse(Vector2(2556, 1179)), 860.0 / 1179.0), "la finesse de l'image s'adapte")
	await _photo("tel_jeu")
	i.ecrire()
	Telephone.essai.z = haut * 0.55
	await _attendre(0.9)
	_verifier(i._champ.get_global_rect().end.y + i.offset.y < haut * 0.45, "le message que l'on écrit reste au-dessus du clavier")
	await _photo("tel_message")
	var t := InputEventScreenTouch.new()                   # toucher la place range le clavier
	t.position = Vector2(large * 0.5, 60)
	t.pressed = true
	Input.parse_input_event(t)
	await _images(3)
	_verifier(not i._champ.has_focus(), "toucher ailleurs range le clavier")
	t = t.duplicate()
	t.pressed = false
	Input.parse_input_event(t)
	Telephone.essai.z = 0.0
	await _attendre(0.9)
	i._ouvrir_salon()
	await _images(4)
	var code: LineEdit = i.find_children("*", "LineEdit", true, false).filter(func(n: Node) -> bool: return n != i._champ)[0]
	code.grab_focus()
	Telephone.essai.z = haut * 0.55
	await _attendre(0.9)
	_verifier(code.get_global_rect().end.y + i.offset.y < haut * 0.45, "le code du salon aussi")
	await _photo("tel_salon")
	Telephone.essai.z = 0.0
	i.fermer()
	await _attendre(0.9)
	_verifier(absf(i.offset.y) < 1.0, "tout est redescendu")
	i._ouvrir_menu()
	await _images(4)
	var ecrits := i.find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
	_verifier("Reprendre" in ecrits and not "Quitter le jeu" in ecrits, "pas de « Quitter le jeu » sur un téléphone")
	await _photo("tel_menu")
	Telephone.essai = Vector3.ZERO


## L'écart entre son dos et la caméra, mesuré à chaque image pendant `duree` secondes.
func _pire_ecart(duree: float) -> float:
	var pire := 0.0
	var fin := Time.get_ticks_msec() + duree * 1000.0
	while Time.get_ticks_msec() < fin:
		await process_frame
		pire = maxf(pire, _jeu.joueur.ecart_de_dos())
	return pire


func _place() -> void:
	await _lancer(true)
	var j := _jeu.joueur
	var m := _jeu.interface.manche
	var depart := j.position
	m.valeur = Vector2(0, 0.8)
	await _attendre(1.2)
	_verifier(j.position.z < depart.z - 1.0, "le manche fait avancer vers le palais")
	await _photo("marche")
	# Dans toutes les directions, il ne montre jamais son visage.
	var pire := 0.0
	for v: Vector2 in [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(0, 1), Vector2(0, -1), Vector2(-0.3, -0.95)]:
		m.valeur = v
		pire = maxf(pire, await _pire_ecart(0.7))
	_verifier(pire < deg_to_rad(66.0), "toujours de dos en marchant (écart le plus grand : %d°)" % rad_to_deg(pire))
	m.valeur = Vector2(0, -1)
	var avant := j.position
	var dos := j.lacet
	await _attendre(1.0)
	_verifier((j.position - avant).dot(Vector3(sin(dos), 0, cos(dos))) > 0.5, "vers l'arrière, il recule")
	await _photo("recule")
	m.valeur = Vector2.ZERO
	j.promener(PackedVector3Array([Vector3(-9.0, 0, 9.0), Vector3(9.0, 0, 9.0)]), "")
	pire = await _pire_ecart(3.0)
	_verifier(pire < deg_to_rad(66.0) and j.en_promenade(), "toujours de dos en promenade (%d°)" % rad_to_deg(pire))
	j.arreter_promenade()
	j.position = Vector3(0, 0, 8.6)
	j.lacet = 0.0
	m.valeur = Vector2(0, 1)
	await _attendre(0.8)
	_verifier(Vector2(j.position.x, j.position.z).length() > 6.6, "la fontaine arrête le joueur")
	m.valeur = Vector2.ZERO
	_verifier(j._pousser(Vector2(90, 0)).x < Plan.BORD_X, "on ne sort pas de la place")
	# Saluer quelqu'un derrière soi : la caméra passe derrière le joueur.
	var h := _jeu.foule.habitants[5]
	j.position = h.position + Vector3(0.2, 0, -1.6)
	j.lacet = 0.0
	j.perso.rotation.y = PI
	await _images(3)
	_jeu._interagir("saluer")
	pire = await _pire_ecart(1.6)
	_verifier(pire < deg_to_rad(66.0), "toujours de dos en saluant quelqu'un derrière soi (%d°)" % rad_to_deg(pire))
	await _photo("saluer")
	# Droit sur quelqu'un : on le contourne.
	h = _jeu.foule.habitants[4]
	j.position = h.position + Vector3(0, 0, 1.3)
	j.lacet = 0.0
	avant = j.position
	m.valeur = Vector2(0, 0.8)
	await _attendre(1.6)
	m.valeur = Vector2.ZERO
	_verifier(j.position.z < avant.z - 1.8, "on contourne quelqu'un au lieu de buter dessus")
	j.position = Vector3(-12.4, 0, 1.0)
	await _images(2)
	_verifier(j.s_asseoir(), "un banc libre est tout près")
	pire = 0.0
	var limite := Time.get_ticks_msec() + 8000
	while not j.assis and Time.get_ticks_msec() < limite:
		pire = maxf(pire, await _pire_ecart(0.1))
	pire = maxf(pire, await _pire_ecart(1.5))
	_verifier(pire < deg_to_rad(66.0), "toujours de dos en s'asseyant (%d°)" % rad_to_deg(pire))
	_verifier(j.assis and j.perso.geste.geste == "assis" and j.position.y >= 0.0, "le joueur reste assis")
	await _photo("assis")
	j.se_lever()
	j.replacer()
	for g: String in ["reverence", "coeur", "toupie"]:
		_jeu._faire(g, 3.0)
		await _attendre(1.1)
		await _photo("geste_" + g)
	j.perso.geste.arreter()
	# Les gens, de près.
	for k: Array in [["groupe", Vector3(-10.6, 1.5, 9.4), Vector3(-13.2, 1.1, 6.6)], ["banc", Vector3(-12.6, 1.4, 7.6), Vector3(-16.2, 0.8, 6.3)], ["cercle", Vector3(7.0, 1.5, 11.6), Vector3(9.6, 1.1, 9.9)], ["valseurs", Vector3(6.3, 1.5, 1.6), Vector3(9.7, 1.0, -1.4)]]:
		j.set_process(false)
		j.camera.look_at_from_position(k[1], k[2])
		_jeu.interface.visible = false
		await _attendre(0.9)
		await _photo("gens_" + k[0])


func _lac() -> void:
	await _lancer(true)
	var debut := Time.get_ticks_msec()
	_jeu.voyager("lac")
	_verifier(await _jusqua(func() -> bool: return _jeu.lieu != null and _jeu.lieu.id == "lac" and not _jeu._voyage, 25.0), "on arrive au lac")
	print("voyage : ", Time.get_ticks_msec() - debut, " ms")
	await _attendre(1.3)
	_jeu.interface.visible = false
	await _photo("lac_ouverture")
	_jeu.interface.visible = true
	await _poids("lac, vue du visuel")
	await _attendre(3.6)
	await _photo("lac_joueur")
	var j := _jeu.joueur
	_verifier(j.ecart_de_dos() < 0.1 and j.camera.global_position.distance_to(j.position) < 3.2, "la caméra vient se placer derrière le joueur")
	_jeu.interface._ouvrir_carte()
	await _images(9)
	await _photo("lac_carte")
	_jeu.interface.fermer()
	# Chaque chemin mène à bon port, sans marcher sur l'eau.
	var lac := _jeu.lieu as Lac
	var pire := 0.0
	for nom: String in lac.promenades:
		var de := lac.depart
		for p: Vector3 in lac.promenades[nom]:
			var r := lac.itineraire(de, p)
			var bout := r[r.size() - 1]
			_verifier(r.size() > 0 and Vector2(bout.x - p.x, bout.z - p.z).length() < 6.0, "%s : un chemin existe (%d points)" % [nom, r.size()])
			for i in r.size() - 1:
				for k in 5:
					var q := r[i].lerp(r[i + 1], k / 5.0)
					pire = maxf(pire, lac.borner(Vector2(q.x, q.z)).distance_to(Vector2(q.x, q.z)))
			de = p
	_verifier(pire < 0.9, "les chemins restent sur le sol (écart le plus grand : %.2f m)" % pire)
	# Marcher tout droit vers l'eau : on s'arrête au bord.
	var m := _jeu.interface.manche
	m.valeur = Vector2(0, 1)
	await _attendre(2.0)
	m.valeur = Vector2.ZERO
	var q := Vector2(j.position.x, j.position.z)
	_verifier(lac.borner(q).distance_to(q) < 0.02, "on ne marche pas sur l'eau")
	await _photo("lac_bord")
	# Une vraie promenade jusqu'au pavillon, et un siège.
	j.replacer()
	j.promener(PackedVector3Array(lac.promenades["Le pavillon fleuri"]), "")
	var pire_dos := await _pire_ecart(6.0)
	_verifier(pire_dos < deg_to_rad(66.0), "toujours de dos sur le ponton (%d°)" % rad_to_deg(pire_dos))
	await _photo("lac_ponton")
	await _jusqua(func() -> bool: return not j.en_promenade(), 14.0)
	_verifier(Vector2(j.position.x + 15.6, j.position.z - 26.6).length() < 1.5, "on arrive au pavillon")
	_verifier(j.s_asseoir() and await _jusqua(func() -> bool: return j.assis, 8.0), "on s'assoit dans le pavillon")
	await _attendre(1.8)
	await _photo("lac_assis")
	j.se_lever()
	j.set_process(false)
	_jeu.interface.visible = false
	for k: Array in [["piste", Vector3(-1.6, 1.9, 48.4), Vector3(3.0, 1.1, 43.4)], ["ile", Vector3(5.5, 2.9, 13.5), Vector3(1.0, 2.2, 6.0)], ["pont", Vector3(33.0, 2.6, -3.0), Vector3(24.0, 2.6, -7.0)], ["cercle", Vector3(-8.4, 1.8, 43.6), Vector3(-11.4, 1.3, 40.6)]]:
		j.camera.look_at_from_position(k[1], k[2])
		await _attendre(0.9)
		await _photo("lac_" + k[0])


func _danse() -> void:
	await _lancer(true)
	var j := _jeu.joueur
	var h := _jeu.foule.habitants[4]
	j.position = h.position + Vector3(1.2, 0, 1.2)
	j.lacet = 0.7
	await _images(4)
	_jeu._interagir("danser")
	await _attendre(1.2)
	await _photo("danse_invite")
	_verifier(await _jusqua(func() -> bool: return j.danse != null, 4.0), "l'habitante accepte")
	_verifier(await _jusqua(func() -> bool: return j.danse != null and j.danse.etape == Duo.Etape.DANSE, 7.0), "la valse commence")
	print("figures : ", j.danse.choreo.noms)
	# Elle ne s'arrête pas quand on ne touche à rien ; on photographie, et on suit les pieds.
	var g := Vector3.ZERO
	var glisse := 0.0
	var temps := 0
	for k in 10:
		var fin := Time.get_ticks_msec() + 1500
		while Time.get_ticks_msec() < fin:
			await process_frame
			var os := j.perso.squelette
			var pied := os.global_transform * os.get_bone_global_pose(os.find_bone("mixamorig_LeftToeBase")).origin
			if pied.y < 0.045 and g != Vector3.ZERO and g.y < 0.045:
				glisse += Vector2(pied.x - g.x, pied.z - g.z).length()
				temps += 1
			g = pied
		await _photo("danse_%d" % k)
	print("pied au sol : ", temps, " images, glissement moyen ", snappedf(glisse / maxf(temps, 1) * 1000.0, 0.01), " mm/image")
	_verifier(j.danse != null, "la danse dure tant qu'on veut")
	await _poids("pendant la danse")
	_jeu.interface.manche.valeur = Vector2(0, 1)
	await _images(4)
	_jeu.interface.manche.valeur = Vector2.ZERO
	_verifier(j.danse != null and j.danse.etape == Duo.Etape.FIN, "bouger arrête la danse")
	for k in 3:
		await _attendre(0.9)
		await _photo("danse_fin_%d" % k)
	_verifier(await _jusqua(func() -> bool: return j.danse == null, 4.0), "la révérence se termine")
	await _attendre(1.4)
	_verifier(j.ecart_de_dos() < 0.02, "on retrouve le joueur de dos (écart %.2f, raccord %.2f)" % [j.ecart_de_dos(), j._raccord])
	await _photo("danse_apres")
	_jeu.interface.manche.valeur = Vector2(0, 1)
	var avant := j.position
	await _attendre(0.8)
	_verifier(j.position.distance_to(avant) > 0.7, "on peut repartir")


## Deux jeux côte à côte, chacun avec sa propre connexion.
func _deux_jeux() -> Array[Jeu]:
	_vues.clear()
	var jeux: Array[Jeu] = []
	for k in 2:
		var v := SubViewport.new()
		v.name = "Vue%d" % k
		v.size = Vector2i(900, 450)
		v.size_2d_override = Vector2i(1536, 768)
		v.size_2d_override_stretch = true
		v.own_world_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(v)
		set_multiplayer(SceneMultiplayer.new(), v.get_path())
		var jeu: Jeu = (load("res://jeu.tscn") as PackedScene).instantiate()
		jeu.name = "Jeu"
		v.add_child(jeu)
		await jeu.pret
		jeu.reseau.ecoute = "127.0.0.1"
		jeu.reseau.rompu.connect(func(p: String) -> void: print("  jeu ", k + 1, " : ", p))
		if jeu.accueil:
			jeu.accueil._prendre(["yuston", "niham"][k])
			jeu.accueil._champ.text = ["Yuston", "Niham"][k]
			jeu.accueil._valider()
		_vues.append(v)
		jeux.append(jeu)
	return jeux


func _salon(par_relais: bool) -> void:
	var jeux := await _deux_jeux()
	var vues := _vues
	var a := jeux[0]
	var b := jeux[1]
	a.reseau.ouvrir(par_relais)
	_verifier(await _jusqua(func() -> bool: return a.reseau.en_salon()), "le salon s'ouvre")
	if not a.reseau.en_salon():
		return
	print("accès : ", a.reseau.acces().length(), " caractères")
	b.reseau.rejoindre(a.reseau.acces().to_lower() if par_relais else "127.0.0.1")
	_verifier(await _jusqua(func() -> bool: return b.reseau.en_salon() and a.amis.size() == 1), "l'ami entre avec le code")
	if a.amis.is_empty():
		return
	_verifier((a.amis.values()[0] as JoueurDistant).pseudo == "Niham" and (b.amis[1] as JoueurDistant).pseudo == "Yuston", "chacun voit le nom de l'autre")
	await _attendre(1.5)
	print("horloges : écart de ", snappedf((a.reseau.heure() - b.reseau.heure()) * 1000.0, 0.1), " ms, aller-retour ", snappedf(b.reseau._mesures[0].x * 1000.0, 0.1), " ms")
	b.joueur.position = a.joueur.position + Vector3(1.6, 0, -1.6)
	await _attendre(0.9)
	var vu: JoueurDistant = a.amis.values()[0]
	_verifier(vu.visible and vu.position.distance_to(b.joueur.position) < 0.1, "l'hôte voit son ami au bon endroit")
	b._parler("Coucou Yuston !")
	b._faire("saluer", 3.0)
	await _attendre(1.0)
	_verifier(vu.perso.geste.geste == "saluer", "l'hôte voit son ami saluer")
	await _photo("salon_salut", vues[0])
	a.interface._ouvrir_salon()
	await _images(10)
	await _photo("salon_liste", vues[0])
	a.interface.fermer()
	# Invitation refusée, puis acceptée.
	b._interagir("danser")
	_verifier(await _jusqua(func() -> bool: return a.interface.demande_en_cours(), 4.0), "l'invitation arrive")
	await _attendre(1.2)
	await _photo("salon_invitation", vues[0])
	a._repondre(false)
	_verifier(await _jusqua(func() -> bool: return b._invite == 0, 4.0), "le refus arrive")
	await _attendre(1.0)
	_verifier(b.joueur.perso.geste.geste == "" and b.joueur.danse == null, "après un refus, la main se baisse")
	b._interagir("danser")
	await _jusqua(func() -> bool: return a.interface.demande_en_cours(), 4.0)
	await _attendre(0.8)
	a._repondre(true)
	_verifier(await _jusqua(func() -> bool: return a.joueur.danse != null and b.joueur.danse != null, 5.0), "la danse s'ouvre chez les deux")
	await _attendre(1.0)
	await _photo("salon_accepte", vues[1])
	_verifier(await _jusqua(func() -> bool: return a.joueur.danse.etape == Duo.Etape.DANSE and b.joueur.danse.etape == Duo.Etape.DANSE, 9.0), "ils dansent tous les deux")
	await _attendre(3.0)
	var da := a.joueur.danse
	var db := b.joueur.danse
	print("décalage de la valse : ", snappedf((da.temps - db.temps) * 1000.0, 0.1), " ms")
	_verifier(absf(da.temps - db.temps) < 0.08 and da.choreo.noms.slice(0, 3) == db.choreo.noms.slice(0, 3), "la même danse au même moment")
	_verifier(a.joueur.position.distance_to((b.amis[1] as Node3D).position) < 0.12, "les pas sont les mêmes des deux côtés")
	for k in 3:
		await _photo("salon_danse_a%d" % k, vues[0])
		await _photo("salon_danse_b%d" % k, vues[1])
		await _attendre(2.2)
	b._arreter_danse()
	_verifier(await _jusqua(func() -> bool: return da.etape == Duo.Etape.FIN and db.etape == Duo.Etape.FIN, 3.0), "s'arrêter arrête la danse chez les deux")
	await _attendre(1.6)
	await _photo("salon_reverence", vues[0])
	_verifier(await _jusqua(func() -> bool: return a.joueur.danse == null and b.joueur.danse == null, 5.0), "chacun reprend sa liberté")
	# L'un part au lac, l'autre le rejoint.
	b.voyager("lac", false)
	_verifier(await _jusqua(func() -> bool: return b.lieu != null and b.lieu.id == "lac" and not b._voyage, 25.0), "l'ami part au lac")
	await _attendre(0.5)
	_verifier(not vu.visible, "il disparaît de la place")
	a._vers_ami("aller", vu.id)
	_verifier(await _jusqua(func() -> bool: return a.lieu != null and a.lieu.id == "lac" and vu.visible, 25.0), "on le rejoint au lac")
	await _attendre(1.0)
	await _photo("salon_lac", vues[0])
	b.reseau.quitter()
	_verifier(await _jusqua(func() -> bool: return a.amis.is_empty(), 6.0), "son départ est vu")
	a.reseau.quitter()
	_verifier(not a.reseau.en_salon(), "le salon se ferme")


func _amis() -> void:
	var jeux := await _deux_jeux()
	var a := jeux[0]
	var b := jeux[1]
	a.reseau.ouvrir(false)
	b.reseau.rejoindre("127.0.0.1")
	_verifier(await _jusqua(func() -> bool: return b.reseau.en_salon() and a.amis.size() == 1), "les deux joueurs sont ensemble")
	await _attendre(1.0)
	# L'invité danse avec un habitant ; l'hôte le voit.
	var h := b.foule.habitants[4]
	b.joueur.position = h.position + Vector3(1.0, 0, 1.0)
	a.joueur.position = h.position + Vector3(3.5, 0, 1.5)
	await _attendre(0.6)
	b._interagir("danser")
	_verifier(await _jusqua(func() -> bool: return b.joueur.danse != null, 5.0), "l'invité danse avec un habitant")
	var vu: JoueurDistant = a.amis.values()[0]
	_verifier(await _jusqua(func() -> bool: return vu.danse != null, 2.0), "l'hôte voit son ami danser")
	await _attendre(4.0)
	_verifier(a.foule.danse(a.foule.habitants[4]) and vu.position.distance_to(b.joueur.position) < 0.12, "avec le même habitant, au même endroit")
	await _photo("amis_habitant", _vues[0])
	# L'hôte ne peut pas inviter quelqu'un qui danse, ni son habitant.
	a.joueur.position = vu.position + Vector3(1.6, 0, 0)
	await _attendre(0.3)
	a._interagir("danser")
	await _attendre(0.4)
	_verifier(a._invite == 0 and a.joueur.danse == null, "on n'invite pas quelqu'un qui danse déjà")
	b._arreter_danse()
	_verifier(await _jusqua(func() -> bool: return b.joueur.danse == null and vu.danse == null, 6.0), "l'invité s'arrête, l'hôte le voit")
	# L'habitant rentre chez lui.
	_verifier(await _jusqua(func() -> bool: return h.position.distance_to(h._chez) < 0.4, 9.0), "l'habitant reprend sa place")
	# Une invitation qu'on retire, puis une danse abandonnée d'un coup.
	b.joueur.position = a.joueur.position + Vector3(1.4, 0, 0.4)
	await _attendre(0.5)
	a._inviter(vu)
	_verifier(await _jusqua(func() -> bool: return b.interface.demande_en_cours(), 3.0), "l'hôte invite à son tour")
	a._arreter_danse()
	_verifier(await _jusqua(func() -> bool: return not b.interface.demande_en_cours(), 3.0), "il peut retirer son invitation")
	await _attendre(0.4)
	a._inviter(vu)
	await _jusqua(func() -> bool: return b.interface.demande_en_cours(), 3.0)
	b._repondre(true)
	_verifier(await _jusqua(func() -> bool: return a.joueur.danse != null and a.joueur.danse.etape == Duo.Etape.DANSE, 9.0), "ils dansent")
	await _attendre(1.0)
	b.reseau.quitter()
	_verifier(await _jusqua(func() -> bool: return a.joueur.danse == null and a.amis.is_empty(), 6.0), "si l'ami s'en va en pleine danse, on reprend la main")
	_verifier(await _jusqua(func() -> bool: return b.joueur.danse == null, 6.0), "et lui aussi")
	_verifier(a.interface._coins[0].visible, "les boutons reviennent")
	# L'arche fleurie, dans les deux sens.
	for ou: String in ["lac", "place"]:
		var z: Vector4 = a.lieu.passages[ou]
		var d := Vector3(a.lieu.depart.x - z.x, 0, a.lieu.depart.z - z.z).normalized()
		a.joueur.position = Vector3(z.x, z.y, z.z) + d * (z.w + 0.8)
		a.joueur.promener(PackedVector3Array([Vector3(z.x, z.y, z.z)]), "")
		_verifier(await _jusqua(func() -> bool: return a.lieu != null and a.lieu.id == ou and not a._voyage, 14.0), "passer sous l'arche mène : " + ou)
		await _attendre(0.8)


# --- L'arcade ------------------------------------------------------------------------------------------------------------------------------

## Les jeux nommés à la fin de la ligne de commande, ou tous ceux-là.
func _demandes(tous: Array) -> Array:
	var o := Array(OS.get_cmdline_user_args())
	var r := tous.filter(func(q: String) -> bool: return q in o)
	return r if not r.is_empty() else tous


## Un doigt posé en `de`, qui glisse jusqu'en `a` en `duree` secondes, puis se lève. Places sur l'image du jeu (1536 x 768).
func _glisser(de: Vector2, a: Vector2, duree: float) -> void:
	var t := root.get_final_transform()
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.pressed = true
	e.position = t * de
	Input.parse_input_event(e)
	var debut := Time.get_ticks_msec()
	var ici := de
	while true:
		await process_frame
		var k := minf((Time.get_ticks_msec() - debut) / 1000.0 / duree, 1.0)
		var d := InputEventScreenDrag.new()
		d.index = 1
		d.position = t * de.lerp(a, k)
		d.relative = t.basis_xform(de.lerp(a, k) - ici)
		ici = de.lerp(a, k)
		Input.parse_input_event(d)
		if k >= 1.0:
			break
	e = InputEventScreenTouch.new()
	e.index = 1
	e.pressed = false
	e.position = t * a
	Input.parse_input_event(e)
	await _images(2)


## La touche marquée A, sur un clavier français.
func _touche_a(enfoncee: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_A
	e.physical_keycode = KEY_Q
	e.pressed = enfoncee
	Input.parse_input_event(e)
	await process_frame


func _ecran_arcade() -> EcranArcade:
	return _jeu.arcade.ecran as EcranArcade


## S'installe devant la première borne libre de ce jeu, en arrivant d'un pas derrière.
func _a_la_borne(quoi: String) -> void:
	for b in PlanArcade.BORNES.size():
		if PlanArcade.BORNES[b][0] == quoi and _jeu.arcade._libre(b) >= 0:
			var k := _jeu.arcade._libre(b)
			var p := JeuxArcade.place(b, k)
			var a := JeuxArcade.angle(b, k)
			_jeu.joueur.position = p - Vector3(sin(a), 0, cos(a)) * 0.7
			await _attendre(0.35)
			var propose := _jeu.arcade._plus_proche(AuArcade.PROCHE)
			_verifier(propose[0] >= 0 and PlanArcade.BORNES[propose[0]][0] == quoi, "près de la borne, le jeu propose : " + quoi)
			_jeu.arcade.jouer()
			break
	_verifier(await _jusqua(func() -> bool: return _jeu.arcade.installe, 6.0) and _ecran_arcade() != null, "il s'installe : " + quoi)
	await _attendre(0.9)


func _quitter_la_borne() -> void:
	_jeu.arcade.quitter()
	await _attendre(0.5)
	_verifier(not _jeu.joueur.assis and _jeu.interface._coins[0].visible, "il s'en va, les boutons reviennent")


## De la place jusqu'à l'arcade, la salle, sa carte, et le chemin de chaque borne.
func _arcade() -> void:
	await _lancer(true)
	var z: Vector4 = _jeu.lieu.passages["arcade"]
	_jeu.joueur.position = Vector3(6.5, 0, 18.5)
	await _attendre(0.5)
	_jeu.joueur.promener(PackedVector3Array([Vector3(z.x, z.y, z.z)]), "")
	_verifier(await _jusqua(func() -> bool: return _jeu.lieu != null and _jeu.lieu.id == "arcade" and not _jeu._voyage, 16.0), "on entre à l'arcade par la Grande Place")
	await _attendre(5.0)
	await _photo("arcade_arrivee")
	await _poids("arcade")
	_jeu.interface._ouvrir_carte()
	await _attendre(0.4)
	await _photo("arcade_carte")
	_jeu.interface.fermer()
	_jeu.interface._ouvrir_interactions()
	await _attendre(0.3)
	await _photo("arcade_menu")
	_jeu.interface.fermer()
	_jeu.interface._ouvrir_jeux(false)
	await _attendre(0.3)
	await _photo("arcade_menu_jeux")
	_jeu.interface.fermer()
	for b in PlanArcade.BORNES.size():
		for k in (JeuxArcade.fiche(PlanArcade.BORNES[b][0])["places"] as Array).size():
			var p := JeuxArcade.place(b, k)
			var libre := _jeu.lieu.pousser(Vector2(p.x, p.z), 0.28)
			var chemin := _jeu.lieu.itineraire(_jeu.lieu.depart, p)
			var ecart := libre.distance_to(Vector2(p.x, p.z))
			_verifier(ecart < 0.12 and chemin.size() > 1 and Vector2(chemin[-2].x - p.x, chemin[-2].z - p.z).length() < 1.0, "place accessible : %s %d.%d (écart %.2f, %d étapes, dernière à %.2f)" % [PlanArcade.BORNES[b][0], b, k, ecart, chemin.size(), Vector2(chemin[-2].x - p.x, chemin[-2].z - p.z).length() if chemin.size() > 1 else -1.0])
	for h in _jeu.foule.habitants:
		if h not in _jeu.foule.a_l_arcade.values():
			for b in PlanArcade.BORNES.size():
				for q in JeuxArcade.emprise(b):
					if Vector2(h.position.x - q.x, h.position.z - q.y).length() < q.z + 0.12:
						_verifier(false, "%s est dans la borne %d (%s)" % [h.nom, b, PlanArcade.BORNES[b][0]])
	# À pied, d'un bout à l'autre, jusqu'à une borne choisie dans la liste.
	_jeu._interagir("borne rampe")
	_verifier(await _jusqua(func() -> bool: return _jeu.arcade.installe, 25.0), "il va tout seul à la rampe")
	await _quitter_la_borne()
	for v: Array in [["arcade_entree", Vector3(0.2, 0, 12.6), PI], ["arcade_fond", Vector3(0.4, 0, -2.0), PI], ["arcade_retour", Vector3(0.5, 0, 7.0), 0.0], ["arcade_danse", Vector3(0.3, 0, -8.6), PI], ["arcade_bowling", Vector3(-7.0, 0, 11.8), PI], ["arcade_basket", Vector3(5.6, 0, -1.2), PI * 0.8], ["arcade_adresse", Vector3(-6.0, 0, -1.6), PI * 1.25]]:
		_jeu.joueur.position = v[1]
		_jeu.joueur.lacet = v[2]
		await _attendre(1.2)
		await _photo(v[0])


## Les jeux d'écran : l'accueil, une partie au clavier et au doigt, la fin et ses tickets.
func _bornes() -> void:
	await _lancer(true)
	for quoi: String in _demandes(["glouton", "meteores", "cristaux", "chenille", "memoire", "danse", "flipper"]):
		await _a_la_borne(quoi)
		var e := _ecran_arcade()
		_verifier(e.phase == EcranArcade.Phase.ACCUEIL and e._carte != null, "les règles d'abord")
		await _photo("arcade_%s_accueil" % quoi)
		await _touche_a(true)                              # A commence la partie…
		await _images(3)
		await _touche_a(false)
		_verifier(e.phase == EcranArcade.Phase.JEU, "A commence la partie")
		await _attendre(1.7)
		var i := e.image
		var c := e._ecran.get_global_transform_with_canvas() * (e._ecran.size * 0.5)
		match quoi:
			"glouton":
				await _touche(KEY_LEFT)
				_verifier((i as Glouton).voulue == Vector2i.LEFT, "la flèche dirige la luciole")
				await _glisser(c, c + Vector2(130, 0), 0.12)
				_verifier((i as Glouton).voulue == Vector2i.RIGHT, "le doigt aussi")
			"chenille":
				var n := (i as Chenille)._file.size()
				await _glisser(c, c + Vector2(4, 120), 0.10)
				_verifier((i as Chenille)._file.size() > n or (i as Chenille).dir == Vector2i.DOWN, "la chenille suit le doigt")
			"meteores":
				await _touche_a(true)
				await _attendre(0.5)
				_verifier(not (i as Meteores).tirs.is_empty(), "A tire")
				await _touche_a(false)
				var avant := (i as Meteores).vitesse
				await _glisser(e._manche.get_global_transform_with_canvas() * (e._manche.size * 0.5), e._manche.get_global_transform_with_canvas() * (e._manche.size * 0.5) + Vector2(70, 0), 0.5)
				_verifier((i as Meteores).vitesse != avant, "le manche dirige le vaisseau")
			"cristaux":
				_verifier((i as Cristaux).collee, "la perle attend")
				await _touche_a(true)
				await _touche_a(false)
				_verifier(not (i as Cristaux).collee, "A lance la perle")
				await _glisser(c, c + Vector2(180, 0), 0.4)
				_verifier((i as Cristaux).raquette > 400.0, "la raquette suit le doigt (%d)" % (i as Cristaux).raquette)
			"memoire":
				_verifier(await _jusqua(func() -> bool: return not (i as Memoire).ecoute, 5.0), "à lui de jouer")
				var k: int = (i as Memoire).suite[0]
				await _touche([KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT][k])
				await _attendre(0.2)
				_verifier(i.score == 1 or (i as Memoire).suite.size() == 2, "la bonne note est comptée")
			"danse":
				await _jusqua(func() -> bool: return (i as DanseNeons).temps > 0.0, 5.0)
				for q in 30:
					for f in (i as DanseNeons).fleches:
						if f["etat"] == 0 and absf(f["quand"] - (i as DanseNeons).temps) < 0.09:
							_glisser_fleche(e, f["couloir"])
							break
					await _attendre(0.1)
				_verifier((i as DanseNeons).reussies > 2, "les flèches du bas marquent (%d)" % (i as DanseNeons).reussies)
			"flipper":
				await _touche_a(true)
				await _attendre(0.9)
				await _touche_a(false)
				await _attendre(0.6)
				_verifier((i as Flipper).lancee or (i as Flipper).bille.y < 500.0, "A lance la bille")
				var t := InputEventScreenTouch.new()
				t.index = 1
				t.pressed = true
				t.position = root.get_final_transform() * Vector2(260, 500)
				Input.parse_input_event(t)
				await _attendre(0.2)
				_verifier((i as Flipper).battes[0] > 0.9 and (i as Flipper).battes[1] < 0.1, "le doigt à gauche lève la batte gauche")
				t = t.duplicate()
				t.pressed = false
				Input.parse_input_event(t)
		await _attendre(0.5)
		await _photo("arcade_%s" % quoi)
		var tickets := Vitrine.tickets
		i.score = maxi(i.score, int(JeuxArcade.fiche(quoi)["ticket"]) * 6)
		i.finir()
		_verifier(await _jusqua(func() -> bool: return e.phase == EcranArcade.Phase.FIN, 2.5), "la partie finit")
		_verifier(Vitrine.tickets >= tickets + 6, "des tickets : + %d" % (Vitrine.tickets - tickets))
		await _attendre(0.9)
		if quoi in ["glouton", "flipper"]:
			await _photo("arcade_%s_fin" % quoi)
		e.action_principale()
		await _images(3)
		_verifier(e.phase == EcranArcade.Phase.JEU and e.image.score == 0, "on rejoue")
		await _quitter_la_borne()


func _glisser_fleche(e: EcranArcade, couloir: int) -> void:
	e._fleches[[0, 1, 2, 3][couloir]].pressed.emit()


## Les jeux d'adresse : lancer du doigt, lancer en gardant A, marquer, finir.
func _adresse() -> void:
	await _lancer(true)
	for quoi: String in _demandes(["panier", "rampe", "boites", "flechettes", "quilles", "taupes"]):
		await _a_la_borne(quoi)
		var e := _ecran_arcade()
		var p := _jeu.arcade.epreuve()
		await _photo("arcade_%s_accueil" % quoi)
		e.action_principale()
		_verifier(e.phase == EcranArcade.Phase.JEU and p.en_partie, "la partie commence")
		await _attendre(0.6)
		if quoi == "taupes":
			var champi := p as Champignons
			for n in 150:
				for k in 9:
					if champi._trous[k]["vers"] > 0.5 and champi._trous[k]["haut"] > 0.6 and champi._trous[k]["sorte"] != Champignons.Sorte.HERISSON:
						var ou := _jeu.joueur.camera.unproject_position(champi.global_transform * (Champignons.trou(k) + Vector3(0, 0.1, 0)))
						await _glisser(ou, ou, 0.02)
						if champi.score == 3:
							await _photo("arcade_taupes")
				await process_frame
				if champi.score > 5:
					break
				await _attendre(0.05)
			_verifier(champi.score > 3, "taper marque : %d" % champi.score)
		else:
			await _glisser(Vector2(760, 620), Vector2(762, 420), 0.13)
			_verifier(not p.pret() or p._lances >= 1, "glisser le doigt lance")
			await _attendre({"panier": 0.45, "rampe": 0.6, "boites": 0.22, "flechettes": 0.2, "quilles": 1.0}[quoi])
			await _photo("arcade_%s_vol" % quoi)
			for n in 3:
				var images := Engine.get_process_frames()
				var depuis := Time.get_ticks_msec()
				var la := await _jusqua(func() -> bool: return p.pret() and not p.en_vol(), 9.0)
				_verifier(la, "l'objet suivant arrive (%d images en %.1f s)" % [Engine.get_process_frames() - images, (Time.get_ticks_msec() - depuis) / 1000.0])
				var avant := p._lances
				await _touche_a(true)
				await _jusqua(func() -> bool: return e._a.jauge >= p.ideale() - 0.012, 2.0)
				if n == 0:
					await _photo("arcade_%s_jauge" % quoi)
					await _jusqua(func() -> bool: return e._a.jauge <= p.ideale() + 0.012 and e._charge > EcranArcade.PLEIN, 2.0)
				await _touche_a(false)
				await _images(2)
				_verifier(p._lances == avant + 1, "relâcher A lance")
			await _attendre(1.3 if quoi != "quilles" else 3.2)
			_verifier(p.score > 0, "bien dosé, on marque : %d" % p.score)
			await _photo("arcade_%s" % quoi)
		var tickets := Vitrine.tickets
		p.reste = 0.05
		p.essais = 0 if p.essais < 90 else p.essais
		if not JeuxArcade.fiche(quoi).has("duree"):
			p.arreter()
			p.fini.emit()
		_verifier(await _jusqua(func() -> bool: return e.phase == EcranArcade.Phase.FIN, 4.0), "la partie finit")
		_verifier(Vitrine.tickets > tickets, "des tickets : + %d" % (Vitrine.tickets - tickets))
		await _attendre(0.5)
		if quoi == "panier":
			await _photo("arcade_panier_fin")
		await _quitter_la_borne()


## La pince, le comptoir, et la peluche sur l'épaule.
func _pince() -> void:
	await _lancer(true)
	await _a_la_borne("pince")
	var e := _ecran_arcade()
	var p := _jeu.arcade.pince()
	await _photo("arcade_pince_accueil")
	_verifier(Vitrine.parties_de_pince() == 3, "trois parties offertes")
	e.action_principale()
	await _attendre(0.4)
	var de := p.place
	await _touche_longue(KEY_RIGHT, 0.4)
	_verifier(p.place.x > de.x + 0.03, "la flèche déplace la pince")
	await _photo("arcade_pince")
	# On se place au-dessus d'un lot, et l'on recommence jusqu'à en sortir un.
	Vitrine.gagner(200)
	var eus := Vitrine.combien_de_lots()
	for n in 6:
		for x in p.lots:
			if x["m"] != null and (x["p"] as Vector3).x > -0.1:
				p.place = Vector2((x["p"] as Vector3).x, (x["p"] as Vector3).z)
				break
		var avant := Vitrine.parties_de_pince()
		await _touche_a(true)
		await _images(3)
		await _touche_a(false)
		_verifier(Vitrine.parties_de_pince() == avant - 1, "une partie de moins")
		if n == 0:
			await _attendre(1.6)
			await _photo("arcade_pince_plonge")
			await _attendre(1.0)
			await _photo("arcade_pince_remonte")
		await _jusqua(func() -> bool: return p.libre(), 9.0)
		await _attendre(0.3)
		if Vitrine.combien_de_lots() > eus:
			break
	_verifier(Vitrine.combien_de_lots() > eus, "un lot est sorti")
	await _attendre(0.3)
	await _photo("arcade_pince_gagne")
	await _quitter_la_borne()
	# Le comptoir.
	_jeu._interagir("comptoir")
	_verifier(await _jusqua(func() -> bool: return _jeu.arcade.installe and _jeu.arcade.ecran is EcranVitrine, 14.0), "il va au comptoir")
	await _attendre(1.0)
	Vitrine.gagner(400)
	var tickets := Vitrine.tickets
	_jeu.arcade.echanger(9)
	_verifier(Vitrine.tickets == tickets - Lots.PRIX[1] and Vitrine.lots[9] > 0, "échanger des tickets contre un lot")
	(_jeu.arcade.ecran as EcranVitrine)._choisi = 9
	_jeu.arcade.porter(9)
	await _attendre(0.4)
	await _photo("arcade_comptoir")
	_verifier(Vitrine.porte == 9 and is_instance_valid(_jeu.joueur.perso._peluche), "la peluche est sur son épaule")
	await _quitter_la_borne()
	_jeu.joueur.position = Vector3(1.4, 0, 9.0)
	await _attendre(1.0)
	await _photo("arcade_peluche")
	# Rangé, puis relu.
	var f := ConfigFile.new()
	Vitrine.garder(f)
	var tout := [Vitrine.tickets, Vitrine.porte, Vitrine.combien_de_lots()]
	Vitrine.tickets = 0
	Vitrine.porte = -1
	Vitrine.lots[9] = 0
	Vitrine.lire(f)
	_verifier([Vitrine.tickets, Vitrine.porte, Vitrine.combien_de_lots()] == tout, "tout est gardé d'une fois sur l'autre")
	for q: String in ["yuston", "niham", "seigneur", "miss_tea"]:
		_jeu.joueur.incarner(q)
		await _attendre(0.6)
		await _photo("arcade_peluche_" + q)


func _touche_longue(quelle: Key, duree: float) -> void:
	for appui in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = quelle
		e.keycode = quelle
		e.pressed = appui
		Input.parse_input_event(e)
		await _attendre(duree if appui else 0.05)


## Le hockey : attendre un ami, jouer avec l'habitant, jusqu'à la victoire.
## Où un joueur correct pose son doigt sur l'écran : derrière le palet, puis il pousse. `travers` : de combien il frappe de biais ;
## `vu` : où il croit que le palet se trouve (une personne réagit avec un cinquième de seconde de retard).
func _bon_joueur(h: TableDeHockey, camera: Camera3D, travers := 0.0, vu := Vector2.INF) -> Vector2:
	var c := 1.0 if h.camp == 0 else -1.0
	var p := h.palet if vu == Vector2.INF else vu
	var ou := Vector2(p.x, p.y + 0.02 * c) if p.y * c > 0.05 and h.maillets[h.camp].y * c > p.y * c + 0.05 else Vector2(p.x * 0.5, 0.98 * c)
	return camera.unproject_position(h.global_transform * Vector3(ou.x + travers, TableDeHockey.GLACE + 0.05, ou.y))


func _hockey() -> void:
	await _lancer(true)
	await _a_la_borne("hockey")
	var e := _ecran_arcade()
	await _photo("arcade_hockey_accueil")
	e.action_principale()
	_verifier(e.phase == EcranArcade.Phase.ATTENTE, "seul, il faut attendre quelqu'un")
	await _attendre(0.4)
	await _photo("arcade_hockey_attente")
	_jeu.salle.jouer_avec_un_habitant()
	_verifier(await _jusqua(func() -> bool: return e.phase == EcranArcade.Phase.JEU and _jeu.salle.match_en_cours(), 2.0), "l'habitant veut bien jouer")
	var h := _jeu.arcade.hockey
	await _attendre(1.5)
	var m := _jeu.joueur.camera.unproject_position(h.global_transform * Vector3(0.3, TableDeHockey.GLACE, 0.8))
	await _glisser(m, m + Vector2(-160, 0), 0.5)
	_verifier(h.maillets[0].x < 0.2, "le maillet suit le doigt")
	await _photo("arcade_hockey")
	var fin := Time.get_ticks_msec() + 45000
	var vus := {}
	var doigt := InputEventScreenTouch.new()               # un vrai doigt, posé tout le match : l'écran décide seul d'où va le maillet
	doigt.position = root.get_final_transform() * m
	doigt.pressed = true
	Input.parse_input_event(doigt)
	var trajet := 0.0
	while Time.get_ticks_msec() < fin and _jeu.salle.match_en_cours() and _jeu.salle.hockey["buts"][0] < 2:
		# Un joueur correct : se placer derrière le palet, puis pousser.
		var glisse := InputEventScreenDrag.new()
		glisse.position = root.get_final_transform() * _bon_joueur(h, _jeu.joueur.camera)
		Input.parse_input_event(glisse)
		vus[str(_jeu.salle.hockey["buts"])] = true
		var avant := h.maillets[0]
		await process_frame
		trajet += avant.distance_to(h.maillets[0])
	doigt = doigt.duplicate()
	doigt.pressed = false
	Input.parse_input_event(doigt)
	vus[str(_jeu.salle.hockey["buts"])] = true
	print("        buts : ", vus.keys(), ", le maillet a parcouru %.1f m" % trajet)
	_verifier(trajet > 3.0, "le maillet joue vraiment")
	_verifier(_jeu.salle.hockey["buts"][0] > 0, "le joueur marque")
	_verifier(_jeu.arcade._hockeyeur != null and _jeu.foule.hockeyeur.position.distance_to(JeuxArcade.place(PlanArcade.ou_est("hockey"), 1)) < 0.3, "l'habitant est à son bout de la glace")
	if _jeu.salle.match_en_cours():
		while _jeu.salle.match_en_cours():
			_jeu.salle.dire_but(0)
			await _images(3)
	_verifier(await _jusqua(func() -> bool: return e.phase == EcranArcade.Phase.FIN, 2.0), "le match finit")
	await _attendre(0.5)
	await _photo("arcade_hockey_fin")
	e._commencer()
	_verifier(await _jusqua(func() -> bool: return _jeu.salle.match_en_cours() and _jeu.salle.hockey["buts"] == [0, 0], 2.0), "la revanche repart à zéro")
	await _quitter_la_borne()
	_verifier(await _jusqua(func() -> bool: return not _jeu.salle.match_en_cours(), 2.0), "le match s'arrête quand on s'en va")


## Chaque jeu tourne-t-il rond ? Durée des images pendant une vraie partie (sans attendre l'écran) : moyenne, une sur vingt, la pire.
func _fluide() -> void:
	await _lancer(true)
	var vue := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vue, true)
	await _attendre(1.0)
	print("  %-10s %s" % ["la salle", await _cadence(2.0, func() -> void: pass)])
	for quoi: String in _demandes(["flipper", "cristaux", "meteores", "glouton", "danse", "panier", "quilles", "boites", "taupes", "pince", "hockey"]):
		await _a_la_borne(quoi)
		var e := _ecran_arcade()
		if e.phase != EcranArcade.Phase.JEU:
			e.action_principale()
		if quoi == "hockey":
			_jeu.salle.jouer_avec_un_habitant()
		await _attendre(1.2)
		var n := [0]
		var occuper := func() -> void:
			n[0] += 1
			if e.image is Flipper:
				var f := e.image as Flipper
				f.vies = 3
				if n[0] % 60 == 1 and (f.bille.y > 560.0 or not f.lancee):
					f.bille = Vector2(200, 300)
					f.lancee = true
					f.vitesse = Vector2(420, -800)
			elif e.image is Cristaux:
				var c := e.image as Cristaux
				c.feu_neuf = true
				c.vies = 3
			elif e.image is Meteores:
				(e.image as Meteores).vies = 3
			elif _jeu.arcade.epreuve() and n[0] % 40 == 1 and quoi != "taupes":
				_jeu.arcade.epreuve().essais = maxi(_jeu.arcade.epreuve().essais, 5)
				_jeu.arcade.lancer(0.0, _jeu.arcade.epreuve().ideale())
		print("  %-10s %s" % [quoi, await _cadence(3.0, occuper)])
		await _quitter_la_borne()


## Ce que coûte chaque chose de la salle, vue d'une borne : on la cache, et on regarde ce que l'image y gagne.
func _pese() -> void:
	await _lancer(true)
	for quoi: String in _demandes(["panier", "quilles", "pince", "salle"]):
		if quoi != "salle":
			await _a_la_borne(quoi)
			_ecran_arcade().action_principale()
			await _attendre(1.5)
		var base := await _duree(40)
		print("== ", quoi, " : ", base, " ms")
		var gains: Array = []
		var choses: Array[Node] = [_jeu.foule, _jeu.interface, _jeu.joueur]
		choses.append_array(_jeu.interface.get_children())
		if quoi != "salle":
			for n in _ecran_arcade().get_children():
				choses.append(n)
				choses.append_array(n.get_children())
		for n in choses:
			if not ("visible" in n) or not n.get("visible"):
				continue
			n.set("visible", false)
			await _images(2)
			gains.append([base - await _duree(16), str(n.get_path()).right(60), n.get_class() + (" " + (n.get_script() as Script).get_global_name() if n.get_script() else "")])
			n.set("visible", true)
		gains.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for g in gains.slice(0, 26):
			print("  %5.1f ms  %s (%s)" % [g[0], g[1], g[2]])
		_jeu.lieu.fige = true
		await _images(3)
		print("  sans reflet : ", await _duree(30))
		root.disable_3d = true
		await _images(3)
		print("  sans 3D : ", await _duree(30))
		root.disable_3d = false
		_jeu.lieu.fige = false
		if quoi != "salle":
			await _quitter_la_borne()


func _duree(n: int) -> float:
	var l: Array[float] = []
	var avant := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var la := Time.get_ticks_usec()
		l.append((la - avant) / 1000.0)
		avant = la
	l.sort()
	return l[n / 2]


func _cadence(duree: float, a_chaque: Callable) -> String:
	var l: Array[float] = []
	var scripts := 0.0
	var dessin := 0.0
	var carte := 0.0
	var fin := Time.get_ticks_usec() + int(duree * 1e6)
	var avant := Time.get_ticks_usec()
	while avant < fin:
		a_chaque.call()
		await process_frame
		var la := Time.get_ticks_usec()
		l.append((la - avant) / 1000.0)
		avant = la
		scripts += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		dessin += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
		carte += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	var somme := l.reduce(func(a: float, b: float) -> float: return a + b, 0.0) as float
	var n := l.size()
	l.sort()
	return "%5.1f ms (%2d images/s), 1 sur 20 à %5.1f, pire %5.1f   scripts %4.1f, dessin %4.1f, carte graphique %4.1f, %d appels" % [somme / n, roundi(1000.0 * n / somme), l[int(n * 0.95)], l[-1], scripts / n, dessin / n, carte / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]


## L'arcade sur un iPhone : rien sous l'encoche, rien qui recouvre l'image du jeu, et de vrais appuis du doigt.
func _telephone_arcade() -> void:
	const M := 116.0
	Telephone.essai = Vector3(M, M, 0)
	await _lancer(true)
	var large := root.get_visible_rect().size.x
	for quoi: String in _demandes(["glouton", "flipper", "danse", "meteores", "panier", "pince", "hockey"]):
		await _a_la_borne(quoi)
		var e := _ecran_arcade()
		_verifier(_hors_marges(e, M, large - M).is_empty(), "les boutons sont hors de l'encoche : %s" % [_hors_marges(e, M, large - M)])
		if quoi == "glouton":
			await _photo("tel_arcade_accueil")
			await _doigt(e._carte.find_children("*", "Button", true, false).back())
			_verifier(e.phase == EcranArcade.Phase.JEU, "toucher « Jouer » commence la partie")
		elif e.phase == EcranArcade.Phase.ACCUEIL:
			await _doigt(e._a)
			_verifier(e.phase != EcranArcade.Phase.ACCUEIL, "toucher A commence la partie")
		if quoi == "hockey":
			_jeu.salle.jouer_avec_un_habitant()
		await _attendre(1.0)
		if e._ecran:
			var r := e._ecran.get_global_rect()
			for c: Control in [e._score, e._plaque, e._manche, e._a if e._a.visible else null] + e._fleches:
				if c and c.is_visible_in_tree():
					_verifier(not c.get_global_rect().grow(-6.0).intersects(r), "%s ne recouvre pas l'image (%s, %s)" % [c.get_class() if c.name == "" else str(c.name), c.get_global_rect(), r])
		if quoi == "danse":
			var avant := (e.image as DanseNeons).reussies
			for f in (e.image as DanseNeons).fleches:
				if (e.image as DanseNeons).reussies > avant:
					break
				while f["quand"] - (e.image as DanseNeons).temps > 0.03 and f["etat"] == 0:
					await process_frame
				await _doigt(e._fleches[f["couloir"]])
			_verifier((e.image as DanseNeons).reussies > avant, "toucher les flèches marque")
		if quoi == "panier":
			await _glisser(Vector2(large * 0.45, 600), Vector2(large * 0.45 + 2, 400), 0.13)
			_verifier(_jeu.arcade.epreuve()._lances == 1, "un geste, un seul lancer")
			await _attendre(1.6)
			_verifier(_jeu.arcade.epreuve()._lances == 1, "et pas un de plus")
		await _photo("tel_arcade_" + quoi)
		await _quitter_la_borne()
	_jeu.joueur.position = Vector3(2.2, 0, 5.8)
	_jeu._interagir("comptoir")
	_verifier(await _jusqua(func() -> bool: return _jeu.arcade.installe, 10.0), "au comptoir")
	await _attendre(0.8)
	_verifier(_hors_marges(_jeu.arcade.ecran, M, large - M).is_empty(), "le comptoir aussi")
	await _photo("tel_arcade_comptoir")
	Telephone.essai = Vector3.ZERO


## Deux amis à l'arcade : l'un regarde l'autre jouer, la même pince, puis un match.
func _arcade_a_deux() -> void:
	var jeux := await _deux_jeux()
	var a := jeux[0]
	var b := jeux[1]
	a.reseau.ouvrir(false)
	await _jusqua(func() -> bool: return a.reseau.en_salon())
	b.reseau.rejoindre("127.0.0.1")
	_verifier(await _jusqua(func() -> bool: return b.reseau.en_salon() and a.amis.size() == 1), "deux amis dans le même salon")
	await _attendre(0.8)
	var memes := true
	for i: int in a.arcade.pinces:
		for k in 14:
			var x: Dictionary = a.arcade.pinces[i].lots[k]
			var y: Dictionary = b.arcade.pinces[i].lots[k]
			memes = memes and x["lot"] == y["lot"] and (x["m"] == null) == (y["m"] == null)
	_verifier(memes, "les pinces ont les mêmes lots chez les deux")
	# L'hôte joue au panier, l'invité regarde.
	var panier := PlanArcade.ou_est("panier")
	b.joueur.position = JeuxArcade.place(panier, 0) + Vector3(-1.3, 0, 1.2)
	b.joueur.lacet = PI
	a.joueur.position = JeuxArcade.place(panier, 0) + Vector3(0.1, 0, 0.8)
	await _attendre(0.4)
	a.arcade.aller_a(panier, 0)
	_verifier(await _jusqua(func() -> bool: return a.arcade.installe, 6.0), "l'hôte s'installe au panier")
	_verifier(await _jusqua(func() -> bool: return b.salle.occupant(panier, 0) == a.reseau.moi() and b.arcade._libre(panier) < 0, 2.0), "l'invité voit la place prise")
	(a.arcade.ecran as EcranArcade)._commencer()
	await _attendre(0.4)
	a.arcade.lancer(0.0, a.arcade.epreuve().ideale())
	await _attendre(0.35)
	_verifier(b.arcade.epreuves[panier].en_vol(), "l'invité voit partir le ballon")
	await _photo("arcade2_panier_hote", _vues[0])
	await _photo("arcade2_panier_invite", _vues[1])
	await _attendre(1.4)
	_verifier(a.arcade.epreuve().score > 0, "panier marqué : %d" % a.arcade.epreuve().score)
	a.arcade.finir("panier", 24)
	_verifier(await _jusqua(func() -> bool: return b.arcade.meilleurs("panier").size() == 1 and b.arcade.meilleurs("panier")[0][1] == 24, 2.0), "son score est au tableau du salon")
	a.arcade.quitter()
	# L'invité vide la pince ; l'hôte le voit.
	b.joueur.position = JeuxArcade.place(0, 0) + Vector3(0.3, 0, 0.7)
	await _attendre(0.3)
	b.arcade.aller_a(0, 0)
	await _jusqua(func() -> bool: return b.arcade.installe, 6.0)
	var pb: Pince = b.arcade.pinces[0]
	var pa: Pince = a.arcade.pinces[0]
	Vitrine.gagner(300)
	var parti := -1
	for n in 7:
		for k in 14:
			if pb.lots[k]["m"] != null and (pb.lots[k]["p"] as Vector3).x > -0.1:
				pb.place = Vector2((pb.lots[k]["p"] as Vector3).x, (pb.lots[k]["p"] as Vector3).z)
				break
		b.arcade.plonger()
		if n == 0:
			_verifier(await _jusqua(func() -> bool: return not pa.libre(), 1.5), "l'hôte voit descendre la pince de l'invité")
		await _jusqua(func() -> bool: return pb.libre(), 9.0)
		for k in 14:
			if pb.lots[k]["m"] == null:
				parti = k
		if parti >= 0:
			break
	_verifier(parti >= 0 and await _jusqua(func() -> bool: return pa.libre() and pa.lots[parti]["m"] == null, 4.0), "le lot est parti chez les deux")
	b.arcade.quitter()
	b.arcade.porter(3)
	_verifier(await _jusqua(func() -> bool: return is_instance_valid((a.amis.values()[0] as JoueurDistant).perso._peluche), 3.0), "l'hôte voit la peluche sur l'épaule de l'invité")


func _hockey_a_deux() -> void:
	var jeux := await _deux_jeux()
	var a := jeux[0]
	var b := jeux[1]
	a.reseau.ouvrir(false)
	await _jusqua(func() -> bool: return a.reseau.en_salon())
	b.reseau.rejoindre("127.0.0.1")
	_verifier(await _jusqua(func() -> bool: return b.reseau.en_salon() and a.amis.size() == 1), "deux amis dans le même salon")
	await _attendre(0.8)
	var g := PlanArcade.ou_est("hockey")
	a.joueur.position = JeuxArcade.place(g, 0) + Vector3(0.2, 0, 0.6)
	b.joueur.position = JeuxArcade.place(g, 1) + Vector3(-1.4, 0, -0.2)
	await _attendre(0.4)
	a.arcade.aller_a(g, 0)
	await _jusqua(func() -> bool: return a.arcade.installe, 6.0)
	(a.arcade.ecran as EcranArcade)._commencer()
	b.arcade.aller_a(g, b.arcade._libre(g))
	_verifier(await _jusqua(func() -> bool: return b.arcade.installe and b.arcade.place != a.arcade.place, 6.0), "chacun son bout de la glace")
	_verifier(await _jusqua(func() -> bool: return a.salle.match_en_cours() and b.salle.match_en_cours(), 3.0), "à deux, le match commence")
	(b.arcade.ecran as EcranArcade)._commencer()
	for j in jeux:                                    # les caméras arrivent
		_verifier(await _jusqua(func() -> bool: return j.arcade.hockey.to_local(j.joueur.camera.global_position).length() < 4.2, 6.0), "la caméra est au-dessus de la glace")
	await _attendre(0.6)
	for k in 2:                                       # chacun son doigt, sur son écran
		var pose := InputEventScreenTouch.new()
		pose.position = _bon_joueur(jeux[k].arcade.hockey, jeux[k].joueur.camera)
		pose.pressed = true
		_vues[k].push_input(pose, true)
	await _images(3)
	_verifier(jeux.all(func(j: Jeu) -> bool: return (j.arcade.ecran as EcranArcade)._doigts.size() == 1), "chacun a le doigt sur sa glace")
	var fin := Time.get_ticks_msec() + 40000
	var ecarts: Array[float] = []
	var trajets := [0.0, 0.0]
	var travers := [0.0, 0.0]
	var vus := [[], []]
	var mains := 0
	var a_lui := a.arcade.hockey.a_moi
	var perdu := 0.0
	var perdu_max := 0.0
	var deux := 0
	var avant := Time.get_ticks_msec()
	while Time.get_ticks_msec() < fin and a.salle.match_en_cours():
		var places: Array[Vector2] = []
		for k in 2:
			var t := jeux[k].arcade.hockey
			var g2 := InputEventScreenDrag.new()
			if randf() < 0.05:                        # personne ne vise parfaitement
				travers[k] = randf_range(-0.09, 0.09)
			vus[k].append([Time.get_ticks_msec(), t.palet])
			while vus[k].size() > 1 and vus[k][1][0] < Time.get_ticks_msec() - 200:
				vus[k].pop_front()
			g2.position = _bon_joueur(t, jeux[k].joueur.camera, travers[k], vus[k][0][1])
			_vues[k].push_input(g2, true)
			places.append(t.maillets[t.camp])
		await process_frame
		for k in 2:
			trajets[k] += places[k].distance_to(jeux[k].arcade.hockey.maillets[jeux[k].arcade.hockey.camp])
		var ha := a.arcade.hockey
		var hb := b.arcade.hockey
		var d := (Time.get_ticks_msec() - avant) / 1000.0
		avant = Time.get_ticks_msec()
		perdu = perdu + d if not ha.a_moi and not hb.a_moi else 0.0
		perdu_max = maxf(perdu_max, perdu)
		deux += int(ha.a_moi and hb.a_moi)
		if ha.a_moi != a_lui:
			a_lui = ha.a_moi
			mains += 1
		if ha.n == hb.n and ha._chute <= 0.0 and hb._chute <= 0.0:
			ecarts.append(ha.palet.distance_to(hb.palet))
	ecarts.sort()
	var pire := ecarts[int(ecarts.size() * 0.9)]
	print("        buts %s, maillets %.0f et %.0f m, %d changements de mains, sans personne %.2f s au plus, tenu par les deux %d images sur %d, écart médian %.2f m" % [a.salle.hockey["buts"], trajets[0], trajets[1], mains, perdu_max, deux, ecarts.size(), ecarts[ecarts.size() >> 1]])
	_verifier(trajets[0] > 3.0 and trajets[1] > 3.0, "les deux maillets jouent vraiment")
	_verifier(mains >= 6, "le palet passe d'un camp à l'autre")
	_verifier(perdu_max < 1.0, "le palet n'est jamais perdu")
	_verifier(pire < 0.30, "le palet est au même endroit chez les deux (9 fois sur 10 : %.2f m)" % pire)
	_verifier(a.salle.hockey["buts"].max() > 0, "des buts sont marqués")
	await _attendre(0.4)
	_verifier(a.salle.hockey["buts"] == b.salle.hockey["buts"], "même score : %s" % str(a.salle.hockey["buts"]))
	await _photo("arcade2_hockey_hote", _vues[0])
	await _photo("arcade2_hockey_invite", _vues[1])
	for n in 12:                                      # la fin, sans attendre : c'est le camp qui encaisse qui l'annonce
		if a.salle.match_en_cours():
			b.salle.dire_but(0)
			await _attendre(0.2)
	_verifier(await _jusqua(func() -> bool: return (a.arcade.ecran as EcranArcade).phase == EcranArcade.Phase.FIN and (b.arcade.ecran as EcranArcade).phase == EcranArcade.Phase.FIN, 3.0), "le match finit chez les deux")
	await _attendre(0.5)
	await _photo("arcade2_hockey_fin", _vues[1])
	b.reseau.quitter()
	_verifier(await _jusqua(func() -> bool: return (a.arcade.ecran as EcranArcade).phase == EcranArcade.Phase.ATTENTE, 5.0), "l'ami s'en va : on attend quelqu'un d'autre")


## Le son le plus fort sorti de la scène pendant `duree` secondes, en décibels.
func _ecouter(duree: float) -> float:
	var bus := AudioServer.get_bus_index(Voix.BUS)
	var fort := -200.0
	var fin := Time.get_ticks_msec() + duree * 1000.0
	while Time.get_ticks_msec() < fin:
		await process_frame
		fort = maxf(fort, maxf(AudioServer.get_bus_peak_volume_left_db(bus, 0), AudioServer.get_bus_peak_volume_right_db(bus, 0)))
	return fort


func _theatre() -> void:
	await _lancer(true)
	await _attendre(1.3)
	_jeu.interface.visible = false
	await _photo("theatre_ouverture")
	_jeu.interface.visible = true
	await _poids("théâtre, vue du visuel")
	_verifier(_jeu.foule.musiciens.size() == 8 and _jeu.foule.musiciens.values().all(func(h: Habitant) -> bool: return h.geste.mene()), "huit musiciens jouent")
	_verifier(await _ecouter(2.5) > -40.0, "on entend l'orchestre")
	await _attendre(1.6)
	await _photo("theatre_joueur")
	var j := _jeu.joueur
	_verifier(j.ecart_de_dos() < 0.1 and j.camera.global_position.distance_to(j.position) < 3.2, "la caméra vient se placer derrière le joueur")
	_jeu.interface._ouvrir_carte()
	await _images(9)
	await _photo("theatre_carte")
	_jeu.interface.fermer()
	var ici := _jeu.lieu as Theatre
	var pire := 0.0
	for nom: String in ici.promenades:
		var de := ici.depart
		for p: Vector3 in ici.promenades[nom]:
			var r := ici.itineraire(de, p)
			var bout := r[r.size() - 1]
			_verifier(r.size() > 0 and Vector2(bout.x - p.x, bout.z - p.z).length() < 1.5, "%s : un chemin existe (%d points)" % [nom, r.size()])
			for i in r.size() - 1:
				for k in 5:
					var q := r[i].lerp(r[i + 1], k / 5.0)
					pire = maxf(pire, ici.borner(Vector2(q.x, q.z)).distance_to(Vector2(q.x, q.z)))
			de = p
	_verifier(pire < 0.9, "les chemins restent sur le sol (écart le plus grand : %.2f m)" % pire)
	j.promener(PackedVector3Array(ici.promenades["Monter sur la scène"]), "")
	var ecart := await _pire_ecart(5.0)
	_verifier(ecart < deg_to_rad(66.0), "toujours de dos en montant sur scène (%d°)" % rad_to_deg(ecart))
	await _jusqua(func() -> bool: return not j.en_promenade(), 9.0)
	_verifier(absf(j.position.y - PlanTheatre.SCENE_H) < 0.05, "on arrive sur la scène")
	await _photo("theatre_scene")
	await _poids("sur la scène")
	# S'asseoir dans les gradins, applaudir.
	var s := ici.bancs[_jeu.foule._siege(1, -60.0)]
	j.position = Vector3(s.x, s.w, s.y) + Basis(Vector3.UP, deg_to_rad(s.z)) * Vector3(0, 0, 0.5)
	await _images(3)
	_verifier(j.s_asseoir() and await _jusqua(func() -> bool: return j.assis, 8.0), "on s'assoit dans les gradins")
	_jeu.scene.orchestre.applaudir(4.0)
	await _attendre(1.8)
	await _photo("theatre_assis")
	j.set_process(false)
	_jeu.interface.visible = false
	for k: Array in [["public", Vector3(-4.0, 1.9, 2.0), Vector3(-6.6, 0.8, 5.6)], ["orchestre", PlanTheatre.en_scene(Vector3(-1.0, 2.3, 5.2)), PlanTheatre.en_scene(Vector3(0.0, 1.9, -0.8))]]:
		j.camera.look_at_from_position(k[1], k[2])
		await _attendre(0.7)
		await _photo("theatre_" + k[0])


## Un musicien parfait : appuie dans le bon couloir à l'heure, pendant `duree` secondes.
func _jouer_juste(jeux: Array, duree: float) -> void:
	var fin := Time.get_ticks_msec() + duree * 1000.0
	while Time.get_ticks_msec() < fin:
		for g: Jeu in jeux:
			var o := g.scene.orchestre
			var p := o.partition
			if p == null or not is_instance_valid(g.scene.ecran):
				continue
			for k in p.cibles.size():
				if p.etats[k] == JeuDeNotes.ATTEND and absf(p.heure(k) - o.heure()) < 0.03:
					g.scene.ecran._clavier._enfoncer("essai", p.partie[p.cibles[k]]["l"])
					g.scene.ecran._clavier._relever("essai")
		await process_frame


func _prendre(g: Jeu, i: int) -> bool:
	g.joueur.position = Instruments.sur_scene(Vector3((Instruments.TOUS[i]["chemin"][0] as Vector2).x, (Instruments.TOUS[i]["chemin"][0] as Vector2).y, 0)).origin
	await _images(2)
	g.scene.aller_a(i)
	return await _jusqua(func() -> bool: return g.scene.installe, 9.0)


func _concert() -> void:
	await _lancer(true)
	var j := _jeu.joueur
	var c := _jeu.concert
	var t := Instruments.pose(Instruments.PIANO)
	j.position = t.origin + t.basis * Vector3(0.9, 0, -0.6)
	await _attendre(0.5)
	_verifier(_jeu.interface._texte_propose.begins_with("Jouer du piano"), "près du piano, on propose d'en jouer : « %s »" % _jeu.interface._texte_propose)
	var h: Habitant = _jeu.foule.musiciens[Instruments.PIANO]
	_verifier(await _prendre(_jeu, Instruments.PIANO), "on s'installe au piano")
	_verifier(c.mon_instrument() == Instruments.PIANO and c.etat["mode"] == Concert.IMPROVISATION, "le piano est à nous, l'improvisation commence")
	_verifier(await _jusqua(func() -> bool: return h.chez_lui(), 6.0), "le pianiste s'écarte")
	_verifier(await _jusqua(func() -> bool: return j.position.distance_to(t.origin) < 0.12, 2.0) and j.perso.geste.mene(), "le joueur est au clavier (%.2f m)" % j.position.distance_to(t.origin))
	var e: EcranConcert = _jeu.scene.ecran
	await _attendre(1.0)
	await _photo("concert_impro")
	await _poids("improvisation")
	e._clavier._enfoncer("essai", 0)
	e._clavier._enfoncer("essai2", 7)
	_verifier(await _ecouter(0.4) > -34.0, "le piano sonne")
	await _photo("concert_touches")
	e._clavier.tout_lacher()
	c.demander("accomp", [0])
	await _attendre(1.6)
	_verifier(await _ecouter(0.8) < -30.0, "sans accompagnement, la scène se tait")
	e._montrer_aide()
	await _images(4)
	await _photo("concert_regles")
	e._montrer_aide()
	# Un morceau.
	var avant := _jeu.pieces - _jeu.attrapes * 50
	c.demander("lancer", [0])
	await _attendre(1.2)
	await _photo("concert_depart")
	_verifier(_jeu.scene.orchestre.partition != null and _jeu.scene.orchestre.partition.total > 30, "la partie de piano est prête (%d notes)" % _jeu.scene.orchestre.partition.total)
	await _jouer_juste([_jeu], 11.0)
	var p := _jeu.scene.orchestre.partition
	_verifier(p.parfaits >= 3 and p.rates == 0, "toutes les notes sont justes : %d parfaites, %d bien, %d manquées, %d points" % [p.parfaits, p.biens, p.rates, p.points])
	await _photo("concert_morceau")
	await _poids("pendant un morceau")
	# On saute vers la fin : il ne reste que dix secondes.
	c.etat["depart"] = Concert.en_mesure(_jeu.reseau.heure() - Morceaux.longueur(0) * Ambiance.TEMPS + 10.0)
	c.change.emit()
	await _jouer_juste([_jeu], 11.6)
	_verifier(is_instance_valid(e._resultat), "les résultats s'affichent")
	_verifier(_jeu.pieces - _jeu.attrapes * 50 > avant, "des pièces sont gagnées : + %d" % (_jeu.pieces - _jeu.attrapes * 50 - avant))
	await _attendre(0.3)
	await _photo("concert_resultat")
	_verifier(await _jusqua(func() -> bool: return c.etat["mode"] == Concert.IMPROVISATION, 6.0), "après le morceau, on improvise de nouveau")
	e._fermer_resultat()
	_jeu.scene.changer_de_vue()
	await _attendre(1.7)
	await _photo("concert_vue_public")
	_jeu.scene.quitter()
	_verifier(c.etat["mode"] == Concert.PROGRAMME and c.mon_instrument() < 0, "l'instrument est rendu")
	_verifier(await _jusqua(func() -> bool: return h.chez_lui() and h.geste.mene(), 9.0), "le pianiste reprend sa place")
	_verifier(await _jusqua(func() -> bool: return not c.en_cours(_jeu.reseau.heure()).is_empty(), 9.0), "l'orchestre reprend son programme")
	var m := _jeu.interface.manche
	m.valeur = Vector2(0, -1)
	var la := j.position
	await _attendre(0.9)
	m.valeur = Vector2.ZERO
	_verifier(j.position.distance_to(la) > 0.4, "on peut repartir (%.2f m)" % j.position.distance_to(la))


func _concert_a_deux() -> void:
	var jeux := await _deux_jeux()
	var a := jeux[0]
	var b := jeux[1]
	a.reseau.ouvrir(false)
	await _jusqua(func() -> bool: return a.reseau.en_salon())
	b.reseau.rejoindre("127.0.0.1")
	_verifier(await _jusqua(func() -> bool: return b.reseau.en_salon() and a.amis.size() == 1), "deux amis dans le même salon")
	await _attendre(1.2)
	_verifier(b.concert.etat == a.concert.etat, "ils entendent le même programme")
	var recu := [0, 0.0]
	a.concert.notes.connect(func(_de: int, i: int, liste: Array) -> void:
		recu[0] += liste.size() / 3
		recu[1] = a.reseau.heure() - float(liste[0]) if i == Instruments.VIOLON else 99.0)
	a.joueur.position = Instruments.sur_scene(Vector3(-1.5, 0.35, 0)).origin
	b.joueur.position = Instruments.sur_scene(Vector3(-0.3, 0.6, 0)).origin
	await _attendre(0.4)
	a.scene.aller_a(Instruments.PIANO)
	b.scene.aller_a(Instruments.VIOLON)
	_verifier(await _jusqua(func() -> bool: return a.scene.installe and b.scene.installe, 9.0), "l'un s'installe au piano, l'autre prend le violon")
	_verifier(a.concert.etat["places"] == b.concert.etat["places"] and a.concert.musiciens() == 2, "chacun a son instrument : %s" % [b.concert.etat["places"]])
	b.concert.demander("prendre", [Instruments.PIANO])
	await _attendre(0.5)
	_verifier(a.concert.etat["places"][Instruments.PIANO] == 1, "le piano reste à celui qui l'a")
	if not b.scene.installe:                                     # refusé : il a reposé son violon, il le reprend
		await _attendre(0.6)
		b.scene.aller_a(Instruments.VIOLON)
		await _jusqua(func() -> bool: return b.scene.installe, 9.0)
	await _attendre(1.0)
	for k in 6:
		b.scene.ecran._clavier._enfoncer("essai", 4 + k)
		await _attendre(0.16)
	b.scene.ecran._clavier.tout_lacher()
	await _photo("concert2_impro", _vues[0])
	await _attendre(0.6)
	_verifier(recu[0] >= 11, "l'hôte entend les notes du violon : %d reçues, en %d ms" % [recu[0], roundi(recu[1] * 1000.0)])
	_verifier(recu[1] < Ambiance.TEMPS - 0.1, "elles arrivent à temps pour tomber en mesure")
	_verifier((a.amis.values()[0] as JoueurDistant).perso.geste.mene(), "l'hôte voit son ami tenir le violon")
	b.concert.demander("lancer", [1])
	_verifier(await _jusqua(func() -> bool: return a.scene.orchestre.partition != null and b.scene.orchestre.partition != null, 3.0), "le morceau de l'invité commence chez les deux")
	# Chaque jeu ne lit son courrier qu'une fois par image. Ici les deux partagent la même : tout le trajet est à l'aller, et l'horloge
	# de l'invité se trompe de la moitié de la réponse la plus rapide. C'est le pire cas ; par le relais (voir « relais »), 1 ms environ.
	var trajet: float = b.reseau._mesures.reduce(func(m: float, v: Vector2) -> float: return minf(m, v.x), 9.0)
	var ecart := absf(a.reseau.heure() - b.reseau.heure())
	_verifier(absf(a.scene.orchestre.partition.depart - b.scene.orchestre.partition.depart) < 0.001 and ecart < minf(trajet * 0.5 + 0.003, 0.03),
		"au même moment (horloges : %.1f ms d'écart, réponse la plus rapide en %.1f ms)" % [ecart * 1000.0, trajet * 1000.0])
	await _jouer_juste([a, b], 12.0)
	await _photo("concert2_hote", _vues[0])
	await _photo("concert2_invite", _vues[1])
	_verifier(a.concert.bilans.size() == 2 and b.concert.bilans.size() == 2, "chacun voit les points de l'autre : %s" % [a.concert.bilans])
	a.scene.quitter()
	_verifier(await _jusqua(func() -> bool: return b.concert.musiciens() == 1, 2.0) and b.concert.etat["mode"] == Concert.MORCEAU and b.scene.installe, "l'hôte pose le piano, le morceau continue pour l'autre")
	var pianiste: Habitant = b.foule.musiciens[Instruments.PIANO]
	_verifier(await _jusqua(func() -> bool: return pianiste.geste.mene(), 9.0), "le pianiste reprend la suite chez l'invité aussi")
	b.voyager("place", false)
	_verifier(await _jusqua(func() -> bool: return b.lieu != null and b.lieu.id == "place" and not b._voyage, 20.0), "l'invité repart vers la place")
	await _attendre(0.6)
	_verifier(a.concert.musiciens() == 0 and a.concert.etat["mode"] == Concert.PROGRAMME, "son violon est rendu, l'orchestre reprend")


func _porte() -> void:
	await _lancer(true)
	var j := _jeu.joueur
	var p := Plan.THEATRE
	j.position = Vector3(p.x, 0, p.y) + Basis(Vector3.UP, deg_to_rad(p.z)) * Vector3(0.3, 0, 4.2)
	j.lacet = deg_to_rad(p.z)
	j.perso.rotation.y = j.lacet + PI
	await _attendre(0.8)
	await _photo("porte_place")
	_jeu.interface.manche.valeur = Vector2(0, 0.8)
	_verifier(await _jusqua(func() -> bool: return _jeu._voyage, 5.0), "on entre par la porte aux ailes de vitrail")
	_jeu.interface.manche.valeur = Vector2.ZERO
	_verifier(await _jusqua(func() -> bool: return _jeu.lieu != null and _jeu.lieu.id == "theatre" and not _jeu._voyage, 20.0), "on arrive au théâtre")
	await _attendre(4.6)
	_verifier(j.ecart_de_dos() < 0.1, "de dos, dans l'allée")
	_jeu.interface._ouvrir_interactions()
	await _images(9)
	await _photo("porte_interactions")
	_jeu.interface.fermer()
	await _images(2)
	_jeu.interface._ouvrir_instruments()
	await _images(9)
	await _photo("porte_instruments")
	_jeu.interface.fermer()
	# Danser avec quelqu'un du cercle, en mesure avec l'orchestre.
	var h: Habitant = null
	for q in _jeu.foule.habitants:
		if q.position.distance_to(Vector3(-4.75, 0, 22.9)) < 1.2 and q.vie == Habitant.Vie.DEBOUT:
			h = q
	j.position = h.position + Vector3(1.0, 0, -1.0)
	await _images(3)
	_jeu._inviter_habitant(h)
	_verifier(await _jusqua(func() -> bool: return j.danse != null and j.danse.temps > 0.5, 12.0), "on danse dans l'allée")
	if j.danse:
		var ecart := absf(wrapf(_jeu.reseau.heure() - j.danse.temps, -Ambiance.TEMPS * 0.5, Ambiance.TEMPS * 0.5))
		_verifier(ecart < 0.07, "les pas tombent sur les temps de l'orchestre (%d ms)" % roundi(ecart * 1000.0))
		await _attendre(1.0)
		await _photo("porte_danse")
		_jeu._arreter_danse()
		await _jusqua(func() -> bool: return j.danse == null, 6.0)
	await _attendre(0.5)
	_jeu._interagir("instrument %d" % Instruments.FLUTE)
	_verifier(await _jusqua(func() -> bool: return _jeu.scene.installe, 30.0), "de l'allée, on va jouer de la flûte")
	_jeu.voyager("place")
	_verifier(await _jusqua(func() -> bool: return _jeu.lieu != null and _jeu.lieu.id == "place" and not _jeu._voyage, 20.0), "et l'on repart vers la place")
	_verifier(_jeu.concert.musiciens() == 0 and _jeu.scene == null and _jeu.ambiance.valse, "la flûte est rendue, la valse revient")


# --- Le Château LIFE --------------------------------------------------------------------------------------------------------------------

func _palais() -> void:
	await _lancer(true)
	var j := _jeu.joueur
	j.position = Vector3(Plan.AXE_PALAIS + 0.4, 0, -11.0)
	j.lacet = 0.0
	j.perso.rotation.y = PI
	await _attendre(0.8)
	await _photo("palais_place")
	await _poids("devant le palais")
	# On ne traverse ni la balustrade, ni l'eau, ni les murs du porche.
	var pire := 0.0
	for x in 40:
		var q := _jeu.lieu.borner(Vector2(lerpf(-8.0, 14.0, x / 39.0), -20.0))
		if q.y < -17.4:
			pire = maxf(pire, absf(q.x - Plan.AXE_PALAIS))
	_verifier(pire > 0.8 and pire < Plan.PONT_DEMI, "sur le pont, on reste entre les balustrades (%.2f m)" % pire)
	_jeu.interface.manche.valeur = Vector2(0, 0.8)
	_verifier(await _jusqua(func() -> bool: return j.position.z < -18.6, 7.0) and j.position.y > 0.12, "on monte sur le pont à pied")
	await _photo("palais_pont")
	_verifier(await _jusqua(func() -> bool: return j.position.z < -21.2 or _jeu._voyage, 4.0), "on passe sous le portail")
	await _photo("palais_porte")
	_verifier(await _jusqua(func() -> bool: return _jeu._voyage, 4.0), "on entre au château par la porte")
	_jeu.interface.manche.valeur = Vector2.ZERO
	_verifier(await _jusqua(func() -> bool: return _jeu.lieu != null and _jeu.lieu.id == "chateau" and not _jeu._voyage, 25.0), "on arrive au château")
	await _attendre(1.0)
	await _photo("palais_ouverture")
	await _attendre(4.2)
	_verifier(j.ecart_de_dos() < 0.1 and j.camera.global_position.distance_to(j.position) < 3.4, "de dos, dans le grand hall")
	await _photo("palais_hall")
	# Et l'on ressort par où l'on est entré.
	j.lacet = PI
	j.perso.rotation.y = 0.0
	_jeu.interface.manche.valeur = Vector2(0, 0.9)
	_verifier(await _jusqua(func() -> bool: return _jeu._voyage, 6.0), "on ressort par la grande porte")
	_jeu.interface.manche.valeur = Vector2.ZERO
	_verifier(await _jusqua(func() -> bool: return _jeu.lieu != null and _jeu.lieu.id == "place" and not _jeu._voyage, 25.0), "on revient sur la place")
	_verifier(j.position.distance_to(Vector3(Plan.AXE_PALAIS, 0, -15.6)) < 1.0 and _jeu.cour == null, "devant le palais, dos à sa porte")
	await _attendre(1.2)
	await _photo("palais_retour")


func _chateau() -> void:
	await _lancer(true)
	await _attendre(1.2)
	_jeu.interface.visible = false
	await _photo("chateau_ouverture")
	_jeu.interface.visible = true
	await _poids("château, vue du trône")
	await _attendre(3.4)
	var j := _jeu.joueur
	_verifier(j.ecart_de_dos() < 0.1 and j.camera.global_position.distance_to(j.position) < 3.4, "la caméra vient se placer derrière le joueur")
	await _poids("dans le hall")
	_jeu.interface._ouvrir_carte()
	await _images(9)
	await _photo("chateau_carte")
	_jeu.interface.fermer()
	await _images(2)
	_jeu.interface._ouvrir_promenades()
	await _images(9)
	await _photo("chateau_promenades")
	_jeu.interface.fermer()
	var ici := _jeu.lieu as Chateau
	var pire := 0.0
	for nom: String in ici.promenades:
		var de := ici.depart
		for p: Vector3 in ici.promenades[nom]:
			var r := ici.itineraire(de, p)
			var bout := r[r.size() - 1]
			_verifier(Vector2(bout.x - p.x, bout.z - p.z).length() < 0.9, "%s : un chemin existe (%d points)" % [nom, r.size()])
			for i in r.size() - 1:
				for k in 5:
					var q := r[i].lerp(r[i + 1], k / 5.0)
					pire = maxf(pire, ici.borner(Vector2(q.x, q.z)).distance_to(Vector2(q.x, q.z)))
			de = p
	_verifier(pire < 0.6, "les chemins restent sur le sol (écart le plus grand : %.2f m)" % pire)
	# À pied jusqu'au jardin d'hiver, tout au fond.
	j.position = Vector3(6.6, 0, -20.0)
	j.lacet = 0.0
	j.perso.rotation.y = PI
	await _images(3)
	j.promener(PackedVector3Array(ici.promenades["Le jardin d'hiver"]), "")
	var ecart := await _pire_ecart(6.0)
	_verifier(ecart < deg_to_rad(66.0), "toujours de dos en passant une porte (%d°)" % rad_to_deg(ecart))
	_verifier(await _jusqua(func() -> bool: return not j.en_promenade(), 12.0) and PlanChateau.piece(Vector2(j.position.x, j.position.z)) == "jardin", "on arrive au jardin d'hiver")
	await _photo("chateau_jardin")
	# Une danse sur le tapis rouge.
	var h: Habitant = null
	for q in _jeu.foule.habitants:
		if q.femme and q.vie == Habitant.Vie.DEBOUT and q.position.distance_to(Vector3(-3.5, 0, -13.4)) < 0.6:
			h = q
	j.position = h.position + Vector3(0.3, 0, 1.5)
	j.lacet = 0.0
	await _images(3)
	_jeu._inviter_habitant(h)
	_verifier(await _jusqua(func() -> bool: return j.danse != null and j.danse.temps > 2.0, 14.0), "on danse dans la salle du trône")
	await _attendre(1.5)
	_verifier(PlanChateau.piece(Vector2(j.camera.global_position.x, j.camera.global_position.z)) == "trone", "la caméra de la danse reste dans la salle")
	await _photo("chateau_danse")


## Une pièce après l'autre : ce qu'on y voit, et leurs sièges.
func _visite() -> void:
	await _lancer(true)
	await _attendre(0.5)
	var j := _jeu.joueur
	var ici := _jeu.lieu as Chateau
	j._raccord = 1.0
	# Les habitants tiennent debout au sol, hors des murs, et chacun chez soi.
	var perdus := 0
	for h in _jeu.foule.habitants:
		var q := Vector2(h.position.x, h.position.z)
		if PlanChateau.piece(q) == "" or absf(h.position.y - ici.sol(q)) > 0.3:
			perdus += 1
			print("  perdu : ", h.nom, " ", h.position)
	_verifier(_jeu.foule.habitants.size() > 24 and perdus == 0, "%d habitants, tous à leur place" % _jeu.foule.habitants.size())
	var pire := 0.0
	for a: Array in [["banquet", Vector3(-10.9, 0, 12.0), 90.0], ["biblio", Vector3(11.2, 0, 13.4), -80.0], ["chambre", Vector3(-12.0, 0, -22.4), 62.0], ["tresor", Vector3(12.2, 0, -21.6), -55.0], ["jardin", Vector3(5.4, 0, -31.6), 40.0], ["nef", Vector3(0, 0, 1.6), 0.0], ["bas_cote", Vector3(-6.7, 0, -8.0), 0.0]]:
		j.position = a[1]
		j.lacet = deg_to_rad(a[2])
		j.tangage = -0.06
		j.perso.rotation.y = j.lacet + PI
		await _attendre(1.1)
		var piece := PlanChateau.piece(Vector2(j.position.x, j.position.z))
		var ms := await _mesurer(20)
		pire = maxf(pire, ms)
		print("  ", a[0], " : ", ms, " ms/image, pièces en vue : ", ici.pieces_vues.keys())
		_verifier(ici.pieces_vues.has(piece) and j.position.distance_to(a[1]) < 0.4 and not ici.gene(j.camera.global_position), "%s : la pièce est montrée, la caméra n'est pas dans un mur" % a[0])
		await _photo("piece_" + str(a[0]))
	_verifier(pire < 40.0, "l'image reste fluide partout (au pire %.1f ms)" % pire)
	# S'asseoir : à table, et au jardin.
	for a: Array in [["table", Vector3(-22.4, 0, 14.0)], ["fauteuil", Vector3(19.2, 0, 14.6)], ["lit", Vector3(-18.4, 0, -18.3)], ["banc", Vector3(4.4, 0, -36.0)]]:
		j.position = a[1]
		await _images(3)
		_verifier(j.s_asseoir() and await _jusqua(func() -> bool: return j.assis, 9.0), "on s'assoit : " + str(a[0]))
		await _attendre(1.3)
		await _photo("assis_" + str(a[0]))
		j.se_lever()
		_verifier(ici.borner(Vector2(j.position.x, j.position.z)).distance_to(Vector2(j.position.x, j.position.z)) < 0.05, "et l'on se relève sur le sol")


func _trone() -> void:
	await _lancer(true)
	await _attendre(0.3)
	var j := _jeu.joueur
	var ici := _jeu.lieu as Chateau
	j._raccord = 1.0
	j.position = Vector3(0.3, 0, -16.8)
	j.lacet = 0.0
	j.perso.rotation.y = PI
	await _attendre(1.6)
	await _photo("trone_devant")
	var haut := ici._couronne.position.y
	_jeu._interagir("trone")
	var ecart := await _pire_ecart(3.0)
	_verifier(ecart < deg_to_rad(66.0), "toujours de dos en montant les marches (%d°)" % rad_to_deg(ecart))
	_verifier(await _jusqua(func() -> bool: return j.assis, 12.0), "on s'assoit sur le trône")
	_verifier(await _jusqua(func() -> bool: return _jeu.cour.qui == AuChateau.MOI, 3.0), "le château le sait")
	await _attendre(1.3)
	await _photo("trone_sacre")
	await _attendre(1.2)
	var salue := _jeu.foule.habitants.filter(func(h: Habitant) -> bool: return h.geste.geste == "reverence").size()
	_verifier(salue >= 6, "la cour s'incline (%d personnes)" % salue)
	await _photo("trone_reverence")
	_verifier(ici._couronne.position.y < haut - 0.4 and ici._couronne.position.distance_to(j.perso.haut_de_la_tete().origin) < 0.12, "la couronne est sur la tête")
	_verifier(j.camera.global_position.z < j.position.z and j.ecart_de_dos() < 0.4, "vu de dos, face à la nef")
	await _attendre(2.8)
	await _photo("trone_applaudi")
	# Chaque personnage, de près, avec la couronne.
	j.set_process(false)
	_jeu.interface.visible = false
	for qui: String in ["yuston", "niham", "seigneur", "miss_tea"]:
		if j.perso.id != qui:
			j.incarner(qui)
			j.perso.rotation.y = 0.0
			j.perso.geste.jouer("assis")
		j.camera.look_at_from_position(Vector3(0.9, 2.75, -21.7), Vector3(0, 2.15, -24.0))
		await _attendre(1.4)
		await _photo("couronne_" + qui)
	j.set_process(true)
	_jeu.interface.visible = true
	await _attendre(1.2)
	_jeu.interface.manche.valeur = Vector2(0, 0.8)
	await _attendre(1.0)
	_jeu.interface.manche.valeur = Vector2.ZERO
	_verifier(not j.assis and _jeu.cour.qui == AuChateau.PERSONNE, "on se lève en marchant")
	_verifier(await _jusqua(func() -> bool: return ici._couronne.position.y > haut - 0.15, 5.0), "la couronne remonte au-dessus du trône")
	await _attendre(3.0)
	_verifier(j.ecart_de_dos() < deg_to_rad(66.0), "de dos, à nouveau")
	await _photo("trone_leve")


func _trone_a_deux() -> void:
	var jeux := await _deux_jeux()
	var a := jeux[0]
	var b := jeux[1]
	a.reseau.ouvrir(false)
	await _jusqua(func() -> bool: return a.reseau.en_salon())
	b.reseau.rejoindre("127.0.0.1")
	_verifier(await _jusqua(func() -> bool: return b.reseau.en_salon() and a.amis.size() == 1), "les deux joueurs sont au château")
	if a.amis.is_empty():
		return
	a.joueur._raccord = 1.0
	b.joueur._raccord = 1.0
	a.joueur.position = Vector3(1.0, 0, -15.6)
	a.joueur.lacet = 0.0
	b.joueur.position = Vector3(0.0, 0.9, -21.6)
	await _attendre(0.8)
	b._interagir("trone")
	_verifier(await _jusqua(func() -> bool: return b.cour.qui == AuChateau.MOI, 12.0), "Niham monte sur le trône")
	var elle: int = a.amis.keys()[0]
	_verifier(await _jusqua(func() -> bool: return a.cour.qui == elle, 4.0), "Yuston la voit sur le trône")
	await _attendre(2.6)
	_verifier((a.lieu as Chateau)._couronne.position.distance_to((a.amis[elle] as JoueurDistant).perso.haut_de_la_tete().origin) < 0.15, "la couronne est sur sa tête, chez lui aussi")
	_verifier(a.foule.habitants.any(func(h: Habitant) -> bool: return h.geste.geste == "reverence"), "la cour s'incline chez lui aussi")
	await _photo("trone2_yuston", _vues[0])
	await _photo("trone2_niham", _vues[1])
	a._interagir("trone")
	await _attendre(0.6)
	_verifier(not a.joueur.en_route() and not a.joueur.assis, "le trône est pris : il ne peut pas s'y asseoir")
	b.reseau.quitter()
	_verifier(await _jusqua(func() -> bool: return a.amis.is_empty() and a.cour.qui == AuChateau.PERSONNE, 8.0), "elle s'en va, le trône est libre")


# --- La Forêt de Vipéria, le chaudron, Psykoria -----------------------------------------------------------------------------------------

## Va partout où les promenades mènent, et vérifie que l'on reste sur les chemins.
func _faire_le_tour(limite: float) -> void:
	var j := _jeu.joueur
	for nom: String in _jeu.lieu.promenades:
		var chemin := PackedVector3Array(_jeu.lieu.promenades[nom])
		var but := chemin[chemin.size() - 1]
		var de := _jeu.lieu.depart
		var pas := 0.0
		var complet := PackedVector3Array()
		for etape in chemin:
			complet.append_array(_jeu.lieu.itineraire(de, etape))
			de = etape
		var avant := _jeu.lieu.depart
		var pires := 0.0
		for q in complet:
			pas += avant.distance_to(q)
			for k in 5:
				var m := avant.lerp(q, k / 4.0)
				pires = maxf(pires, _jeu.lieu.borner(Vector2(m.x, m.z), 0.0).distance_to(Vector2(m.x, m.z)))
			avant = q
		_verifier(Vector2(avant.x, avant.z).distance_to(Vector2(but.x, but.z)) < 1.6 and pires < 0.7, "chemin vers « %s » : %.0f m, au pire à %.2f m du sentier" % [nom, pas, pires])
	var premier: String = _jeu.lieu.promenades.keys()[-1]
	j.promener(PackedVector3Array(_jeu.lieu.promenades[premier]), "")
	var ecart := await _pire_ecart(2.0)
	_verifier(ecart < deg_to_rad(66.0), "toujours de dos en chemin (%d°)" % rad_to_deg(ecart))
	_verifier(await _jusqua(func() -> bool: return not j.en_promenade(), limite), "on arrive à « %s »" % premier)


func _viperia() -> void:
	await _lancer(true)
	var j := _jeu.joueur
	j._raccord = 1.0
	await _attendre(1.2)
	await _photo("viperia_arrivee")
	await _poids("à l'arrivée")
	_verifier(j.ecart_de_dos() < 0.1, "de dos, face au chaudron")
	_verifier(_jeu.foule.gardiens.size() == 3 and _jeu.foule.gardiens.all(func(h: Habitant) -> bool: return h.modele.has_node("Cape")), "les trois gardiens portent leur cape")
	_jeu.interface._ouvrir_carte()
	await _images(9)
	await _photo("viperia_carte")
	_jeu.interface.fermer()
	await _images(3)
	_jeu.interface._ouvrir_interactions()
	await _images(9)
	await _photo("viperia_menu")
	_jeu.interface.fermer()
	await _faire_le_tour(40.0)
	await _attendre(0.5)
	await _photo("viperia_promenade")
	var banc := _jeu.lieu.bancs[0]
	j.position = Vector3(banc.x, banc.w, banc.y) + Basis(Vector3.UP, deg_to_rad(banc.z)) * Vector3(0, 0, 0.8)
	await _images(4)
	_verifier(j.s_asseoir(), "il y a un banc tout près")
	_verifier(await _jusqua(func() -> bool: return j.assis, 6.0), "on s'y assoit")
	await _attendre(1.4)
	await _photo("viperia_banc")
	j.se_lever()
	var a_voir := PlanViperia.PORTAIL + Vector2(sin(deg_to_rad(PlanViperia.PORTAIL_LACET)), cos(deg_to_rad(PlanViperia.PORTAIL_LACET))) * 3.6
	j.position = Vector3(a_voir.x, _jeu.lieu.sol(a_voir), a_voir.y)
	j.lacet = deg_to_rad(PlanViperia.PORTAIL_LACET)
	j.perso.rotation.y = j.lacet + PI
	await _attendre(1.2)
	await _photo("viperia_portail")


func _chaudron() -> void:
	await _lancer(true)
	Recettes.grimoire = 0
	var j := _jeu.joueur
	j._raccord = 1.0
	j.position = Vector3(-0.42, 0.0, 3.1)
	j.lacet = 0.0
	await _attendre(0.6)
	_verifier(_jeu.interface._texte_propose.begins_with("Rejoindre le chaudron"), "près du chaudron, on propose de le rejoindre")
	_jeu.sur_place().jouer()
	_verifier(await _jusqua(func() -> bool: return _jeu.chaudron.installe, 8.0), "on prend place autour")
	var e: EcranChaudron = _jeu.chaudron.ecran
	await _attendre(1.2)
	_verifier(j.ecart_de_dos() < 1.0, "vu de dos (%d°)" % rad_to_deg(j.ecart_de_dos()))
	await _photo("chaudron_ecran")
	await _poids("au chaudron")
	e._montrer_aide()
	await _images(5)
	await _photo("chaudron_regles")
	e._montrer_aide()
	e._ouvrir_grimoire()
	await _images(5)
	await _photo("chaudron_grimoire")
	e._ouvrir_grimoire()
	await _touche(KEY_4)
	_verifier(_jeu.marmite.etat["dans"] == [3], "la touche 4 jette de la bave de crapaud")
	await _attendre(0.45)
	await _photo("chaudron_jet")
	_jeu.marmite.demander("vider")
	_verifier(_jeu.marmite.etat["dans"].is_empty(), "on peut vider le chaudron")
	var pieces := _jeu.pieces
	for i: int in [7, 0, 6]:
		e._jeter(i)
		await _attendre(0.5)
	_verifier(_jeu.marmite.bout(), "au troisième ingrédient, ça bout")
	_jeu.marmite.demander("verser", [1])
	_verifier(_jeu.marmite.etat["dans"].size() == 3, "on ne peut plus rien ajouter")
	await _attendre(1.2)
	await _photo("chaudron_bout")
	_verifier(await _jusqua(func() -> bool: return not _jeu.marmite.sort_de(_jeu.reseau.moi()).is_empty(), 5.0), "pouf !")
	await _attendre(0.35)
	await _photo("chaudron_pouf")
	_verifier(Recettes.connue(0) and _jeu.pieces == pieces + 100, "la potion de géant est notée dans le grimoire, + 100 pièces")
	await _attendre(1.3)
	_verifier(j.perso.taille > 2.2, "on est devenu géant (%.2f)" % j.perso.taille)
	await _photo("chaudron_geant")
	_jeu.sur_place().jouer(true)
	_verifier(await _jusqua(func() -> bool: return _jeu.chaudron.installe, 8.0), "un géant peut y revenir")
	await _attendre(1.0)
	await _photo("chaudron_geant_ecran")
	_jeu.chaudron.quitter()
	await _attendre(0.4)
	_jeu.interface.manche.valeur = Vector2(0, -1)
	var la := j.position
	await _attendre(1.0)
	_jeu.interface.manche.valeur = Vector2.ZERO
	_verifier(j.position.distance_to(la) > 0.4, "et repartir (%.2f m)" % j.position.distance_to(la))
	var rien := []
	for a in 8:
		for b in range(a, 8):
			for c in range(b, 8):
				if Recettes.melanger([a, b, c])["effet"] == Recettes.RECETTES.size():
					rien.append([a, b, c])
	var bonnes := 0
	for f in Recettes.RECETTES:
		if Recettes.melanger([f["avec"][2], f["avec"][0], f["avec"][1]])["effet"] == Recettes.RECETTES.find(f):
			bonnes += 1
	_verifier(bonnes == 12, "les douze recettes marchent dans tous les sens")
	print("  mélanges ratés : ", rien.size(), " sur 120")
	_verifier(rien.size() > 4 and rien.size() < 60, "la plupart des mélanges font quelque chose")


## Tous les effets, un par un, sans attendre le chaudron.
func _sorts() -> void:
	await _lancer(true)
	var j := _jeu.joueur
	j._raccord = 1.0
	j.position = Vector3(-0.75, 0.05, 8.3)
	var m := _jeu.marmite
	for i in Recettes.RECETTES.size() + 1:
		var quoi: String = Recettes.fiche(i)["effet"]
		m._ensorceler(1, i, _jeu.reseau.heure() + 25.0)
		_jeu.interface.manche.valeur = Vector2(0.25 if quoi != "danse" else 0.0, 0.8 if quoi not in ["danse", "champignon"] else 0.0)
		await _attendre(1.35)
		if quoi in ["papillon", "lune"]:
			j.sauter()
			await _attendre(0.7)
		await _photo("sort_%02d" % i)
		_jeu.interface.manche.valeur = Vector2.ZERO
		var ecart := j.ecart_de_dos()
		_verifier(ecart < deg_to_rad(75.0) or quoi == "danse", "%s : de dos (%d°)" % [quoi, rad_to_deg(ecart)])
		if quoi == "papillon":
			_verifier(j.hauteur() > 0.8, "un papillon vole (%.1f m)" % j.hauteur())
		j.position = Vector3(-0.75, 0.05, 8.3)
		j.lacet = 0.0
	m._ensorceler(1, 0, _jeu.reseau.heure() + 1.0)
	await _attendre(2.4)
	_verifier(j.perso.taille == 1.0 and j.grandeur == 1.0 and not j.has_node("Envoutement"), "le sort fini, on redevient soi-même")
	_verifier((j.perso.get_child(0) as Node3D).visible, "et l'on se voit")
	await _photo("sort_fini")


func _psykoria() -> void:
	await _lancer(true)
	var j := _jeu.joueur
	j._raccord = 1.0
	await _attendre(1.2)
	await _photo("psykoria_arrivee")
	await _poids("à l'arrivée")
	_verifier(j.ecart_de_dos() < 0.1, "de dos, face au village")
	var noms := _jeu.foule.habitants.map(func(h: Habitant) -> String: return h.nom)
	_verifier("Ajjumma" in noms and "Nia" in noms and noms.count("Psk") == 2, "ceux du village sont là : %s" % [noms])
	_jeu.interface._ouvrir_carte()
	await _images(9)
	await _photo("psykoria_carte")
	_jeu.interface.fermer()
	await _images(3)
	var liste: Array = _jeu.interface.get("_promenades") if "_promenades" in _jeu.interface else []
	print("  promenades : ", liste)
	await _faire_le_tour(40.0)
	await _attendre(1.0)
	await _photo("psykoria_arbres")
	# Chez Ajjumma : le bouillon qui lève les sorts.
	var c := PlanPsykoria._de_la_cantine(Vector2(0.3, 1.6))
	j.position = Vector3(c.x, 0.05, c.y)
	j.lacet = deg_to_rad(PlanPsykoria.CANTINE_LACET)
	j.perso.rotation.y = j.lacet + PI
	_jeu.marmite._ensorceler(1, 2, _jeu.reseau.heure() + 25.0)
	await _attendre(1.3)
	_verifier(_jeu.interface._texte_propose.begins_with("Prendre un bol"), "devant la cantine, on propose un bol")
	await _photo("psykoria_cantine")
	_jeu.sur_place().jouer()
	await _attendre(0.6)
	await _photo("psykoria_bol")
	_verifier(await _jusqua(func() -> bool: return not j.has_node("Envoutement"), 3.0), "le bouillon lève le sort")
	for i in range(PlanPsykoria.BANCS.size(), _jeu.lieu.bancs.size()):
		if i == PlanPsykoria.BANCS.size() + 1:
			_verifier(j.s_asseoir(), "il y a un tabouret libre")
			_verifier(await _jusqua(func() -> bool: return j.assis, 6.0), "on s'y assoit")
			await _attendre(1.4)
			await _photo("psykoria_tabouret")
			j.se_lever()
	await _attendre(0.6)
	for qui: String in ["Nia", "Psk"]:
		for h in _jeu.foule.habitants:
			if h.nom == qui:
				j.position = h.position + Basis(Vector3.UP, h.rotation.y) * Vector3(0.5, 0, 1.5)
				j.lacet = h.rotation.y
				j.perso.rotation.y = j.lacet + PI
				await _attendre(0.8)
				_jeu._faire_dire(h, _jeu.foule.phrase(h))
				await _attendre(1.0)
				await _photo("psykoria_" + qui.to_lower())
				break


## De la place à la forêt, de la forêt au village caché, et retour : toujours à pied.
func _passages() -> void:
	await _lancer(true)
	var j := _jeu.joueur
	for etape: Array in [["place", "viperia"], ["viperia", "psykoria"], ["psykoria", "viperia"], ["viperia", "place"]]:
		if _jeu.lieu.id != etape[0]:
			_verifier(false, "on est bien dans « %s »" % etape[0])
			return
		j._raccord = 1.0
		var p: Vector4 = _jeu.lieu.passages[etape[1]]
		var but := Vector2(p.x, p.z)
		# On part d'à trois mètres environ, sur le chemin qui y mène.
		var chemin := _jeu.lieu.itineraire(_jeu.lieu.depart, Vector3(p.x, p.y, p.z))
		var de := but
		for k in range(chemin.size() - 1, -1, -1):
			de = Vector2(chemin[k].x, chemin[k].z)
			if de.distance_to(but) > 2.8:
				break
		if de.distance_to(but) < 2.0:                           # la place n'a pas de chemin tracé : on part de là où l'on en ressort
			de = Vector2(_jeu.lieu.arrivees[etape[1]].x, _jeu.lieu.arrivees[etape[1]].y)
		de = _jeu.lieu.borner(de)
		j.position = Vector3(de.x, _jeu.lieu.sol(de), de.y)
		j.lacet = atan2(-(but - de).x, -(but - de).y)
		j.perso.rotation.y = j.lacet + PI
		await _attendre(0.9)
		await _photo("passage_%s_%s" % etape)
		_jeu.interface.manche.valeur = Vector2(0, 0.9)
		_verifier(await _jusqua(func() -> bool: return _jeu._voyage, 7.0), "de « %s », on passe l'arche" % etape[0])
		_jeu.interface.manche.valeur = Vector2.ZERO
		_verifier(await _jusqua(func() -> bool: return _jeu.lieu != null and _jeu.lieu.id == etape[1] and not _jeu._voyage, 25.0), "on arrive dans « %s »" % etape[1])
		await _attendre(5.4 if etape[1] != "place" else 1.0)
		_verifier(j.ecart_de_dos() < 0.1, "de dos")
		await _photo("arrivee_%s_%s" % etape)
		_verifier(not _jeu._voyage, "on n'est pas renvoyé aussitôt")


func _chaudron_a_deux() -> void:
	var jeux := await _deux_jeux()
	var a := jeux[0]
	var b := jeux[1]
	a.reseau.ouvrir(false)
	await _jusqua(func() -> bool: return a.reseau.en_salon())
	b.reseau.rejoindre("127.0.0.1")
	_verifier(await _jusqua(func() -> bool: return b.reseau.en_salon() and a.amis.size() == 1), "les deux joueurs sont dans la forêt")
	if a.amis.is_empty():
		return
	Recettes.grimoire = 0
	a.joueur._raccord = 1.0
	b.joueur._raccord = 1.0
	a.joueur.position = Vector3(-0.42, 0, 3.1)
	b.joueur.position = Vector3(0.2, 0, 2.6)
	await _attendre(0.5)
	a.sur_place().jouer()
	await _attendre(0.5)
	b.sur_place().jouer()
	_verifier(await _jusqua(func() -> bool: return a.chaudron.installe and b.chaudron.installe, 9.0), "chacun prend une place : %d et %d" % [a.chaudron.place, b.chaudron.place])
	_verifier(await _jusqua(func() -> bool: return a.chaudron.place != b.chaudron.place, 3.0), "pas la même : %d et %d" % [a.chaudron.place, b.chaudron.place])
	await _attendre(1.0)
	_verifier(a.joueur.position.distance_to(b.joueur.position) > 0.5, "côte à côte")
	var moi_b := b.reseau.moi()
	a.chaudron.verser(0)
	_verifier(await _jusqua(func() -> bool: return b.marmite.etat["dans"] == [0], 3.0), "l'hôte jette un champignon, l'invitée le voit")
	b.chaudron.verser(4)
	_verifier(await _jusqua(func() -> bool: return a.marmite.etat["dans"] == [0, 4] and a.marmite.etat["par"][1] == moi_b, 3.0), "elle ajoute de la rosée, il sait que c'est elle")
	await _attendre(0.5)
	await _photo("chaudron2_hote", _vues[0])
	await _photo("chaudron2_invitee", _vues[1])
	b.chaudron.verser(2)
	_verifier(await _jusqua(func() -> bool: return b.marmite.bout(), 3.0), "au troisième, ça bout chez les deux")
	_verifier(await _jusqua(func() -> bool: return b.joueur.has_node("Envoutement") and a.joueur.has_node("Envoutement"), 6.0), "les deux sont ensorcelés")
	await _attendre(1.4)
	var elle := a.amis.values()[0] as JoueurDistant
	_verifier(a.joueur.perso.taille < 0.4 and b.joueur.perso.taille < 0.4 and elle.perso.taille < 0.4, "minuscules, chacun le voit chez l'autre (%.2f, %.2f, %.2f)" % [a.joueur.perso.taille, b.joueur.perso.taille, elle.perso.taille])
	_verifier(absf(a.marmite.sort_de(moi_b)[1] - b.marmite.sort_de(moi_b)[1]) < 0.2, "pour la même durée")
	await _photo("chaudron2_petits", _vues[0])
	# Un message abîmé ne fait rien.
	for faux: Dictionary in [{"jeu": "marmite", "dans": [99], "par": [1], "bout": 0.0}, {"jeu": "melange", "dans": "x"}, {"jeu": "sorts", "liste": [[1, 3, NAN]]}, {"jeu": "sorts", "liste": [[1, 77, 5.0]]}]:
		b.marmite._ranger(faux)
	_verifier(b.marmite.etat["dans"].is_empty(), "les messages abîmés sont ignorés")
	# Elle va se faire soigner à Psykoria.
	b.voyager("psykoria", false)
	_verifier(await _jusqua(func() -> bool: return b.lieu != null and b.lieu.id == "psykoria" and not b._voyage, 25.0), "l'invitée part à Psykoria")
	_verifier(b.joueur.has_node("Envoutement"), "encore minuscule")
	b.marmite.demander("guerir")
	_verifier(await _jusqua(func() -> bool: return not b.joueur.has_node("Envoutement"), 4.0), "le bouillon la guérit")
	_verifier(await _jusqua(func() -> bool: return elle.get_node_or_null("Envoutement") == null, 3.0), "l'hôte le sait")
	_verifier(a.joueur.has_node("Envoutement"), "lui est toujours ensorcelé")
	b.reseau.quitter()
	await _attendre(0.6)
	_verifier(b.marmite.etat["dans"].is_empty() and b.marmite.fait_foi(), "partie, elle a son propre chaudron")


# --- La pêche -----------------------------------------------------------------------------------------------------------------------------

## Tire dans le vert (ou en plein milieu) dès que le poisson y passe, jusqu'à la fin du combat.
func _se_battre(bord: AuBord, pres := 0.03, limite := 40.0) -> bool:
	var l := bord.lutte
	var fin := Time.get_ticks_msec() + limite * 1000.0
	while l.etape == Lutte.Etape.COMBAT and Time.get_ticks_msec() < fin:
		if l.a_portee() and absf(l.position - l.centre) < maxf(pres, l.vite * 0.03):
			bord.agir()
		await process_frame
	return l.etape == Lutte.Etape.PRISE


func _peche() -> void:
	await _lancer(true)
	CarnetDePeche.effacer()
	var j := _jeu.joueur
	var bord := _jeu.bord
	j._raccord = 1.0
	_verifier(bord != null and _jeu.foule.pecheur != null, "le lac a ses pontons et son pêcheur")
	for i in PlanLac.PECHE.size():
		var p := AuBord.ou(i, 0)
		_verifier(absf(_jeu.lieu.sol(Vector2(p.x, p.z)) - PlanLac.PECHE_H) < 0.02, "on tient debout sur le ponton %d (%.2f)" % [i, _jeu.lieu.sol(Vector2(p.x, p.z))])
	j.position = PlanLac.peche(0) * Vector3(0.4, PlanLac.PECHE_H, -0.9)
	j.lacet = AuBord._angle(0) - PI
	await _attendre(0.8)
	_verifier(_jeu.interface._texte_propose.begins_with("Pêcher ici"), "sur le ponton, on propose de pêcher")
	await _photo("peche_ponton")
	await _touche(KEY_G)
	_verifier(await _jusqua(func() -> bool: return bord.installe, 8.0), "on s'installe")
	var l := bord.lutte
	l.alea.seed = 3
	bord._alea.seed = 11
	await _attendre(1.4)
	_verifier(j.ecart_de_dos() < 1.0, "vu de dos (%d°)" % rad_to_deg(j.ecart_de_dos()))
	await _photo("peche_ecran")
	await _poids("au ponton")
	var e := bord.ecran
	for v: String in ["cannes", "appats", "comptoir", "carnet", "regles"]:
		e.ouvrir(v)
		await _attendre(0.3)
		await _photo("peche_" + v)
	e.fermer_volet()
	# Un poisson, du lancer à la prise.
	var appats := CarnetDePeche.reste_appat()
	await _touche(KEY_SPACE)
	_verifier(l.etape == Lutte.Etape.LANCER, "Espace lance la ligne")
	l.espece = 4
	l.taille = 52.0
	await _attendre(0.4)
	await _photo("peche_lancer")
	_verifier(await _jusqua(func() -> bool: return l.etape == Lutte.Etape.ATTENTE, 3.0), "le flotteur touche l'eau")
	await _attendre(1.2)
	await _photo("peche_attente")
	_verifier(await _jusqua(func() -> bool: return l.etape == Lutte.Etape.TOUCHE, 7.0), "ça mord")
	await _attendre(0.35)
	await _photo("peche_touche")
	var coups: Array = []
	l.tirage.connect(func(resultat: int, _d: int) -> void: coups.append(resultat))
	await _doigt(e._action)
	_verifier(l.etape == Lutte.Etape.COMBAT, "on ferre, du doigt")
	await _doigt(e._action)
	_verifier(coups.is_empty() and l.fuite == maxf(float(Poissons.TOUS[4]["fuite"]) - l.maitrise * 0.01, 0.5), "l'appui qui ferre ne compte pas pour un coup, même doublé")
	await _attendre(0.7)
	await _photo("peche_combat")
	await _doigt(e._action)
	_verifier(coups.size() == 1, "un appui du doigt, un seul coup (%s)" % [coups])
	await _attendre(0.12)
	await _photo("peche_coup")
	l.fuite = 0.0
	var pris := await _se_battre(bord)
	if not pris:                                           # la chance s'en mêle : on recommence, sans fuite possible
		print("  il s'est échappé, on recommence")
	_verifier(pris, "le poisson est sorti de l'eau (%d hameçons)" % l.hamecons)
	# Des appuis de trop, dans l'élan du combat, ne relancent pas la ligne : la prise reste affichée.
	for n in 9:
		bord.agir()
		await _attendre(0.2)
		if n == 1:
			await _photo("peche_sortie")
	_verifier(l.etape == Lutte.Etape.PRISE, "des appuis pressés ne relancent pas la ligne")
	await _photo("peche_prise")
	_verifier(CarnetDePeche.prises.has(4) and CarnetDePeche.panier == [0, 1, 0] and CarnetDePeche.reste_appat() == appats, "il est dans le carnet et dans le panier, l'appât est gardé")
	_verifier(CarnetDePeche.experience == 13, "13 points d'expérience")
	# Qui tire toujours dans le vert prend même le plus gros, avec son appât.
	var gardes := 0
	for n in 60:
		var c := Lutte.new()
		c.lancer([5, 1, 5], {"espece": 5, "taille": 110.0})
		c.etape = Lutte.Etape.TOUCHE
		c.agir()
		while c.etape == Lutte.Etape.COMBAT:
			c._resoudre(Lutte.Tir.BIEN)
			c._apres_le_coup()
		gardes += int(c.etape == Lutte.Etape.PRISE and c.hamecons == Lutte.HAMECONS)
	_verifier(gardes == 60, "soixante brochets tirés dans le vert, aucun ne s'échappe (%d)" % gardes)
	# Un appui posé la relance. Puis laisser filer : l'appât est perdu.
	await _attendre(0.7)
	bord.agir()
	_verifier(l.etape == Lutte.Etape.LANCER, "on relance aussitôt")
	await _jusqua(func() -> bool: return l.etape == Lutte.Etape.TOUCHE, 9.0)
	_verifier(await _jusqua(func() -> bool: return l.etape == Lutte.Etape.PERDU, 4.0) and l.trop_tard, "sans ferrer, il s'en va")
	await _attendre(0.4)
	await _photo("peche_perdu")
	_verifier(CarnetDePeche.reste_appat() == appats - 1, "avec un appât")
	_verifier(await _jusqua(func() -> bool: return l.etape == Lutte.Etape.REPOS, 4.0), "puis on peut recommencer")
	# Le comptoir.
	_jeu.pieces = 2000
	bord.acheter_appats(1)
	_verifier(_jeu.pieces == 1900 and CarnetDePeche.appats[1] == 5, "cinq mouches de soie pour 100 pièces")
	bord.prendre_canne(1)
	_verifier(_jeu.pieces == 900 and CarnetDePeche.canne == 1, "la canne de roseau est à nous")
	bord.prendre_canne(2)
	_verifier(CarnetDePeche.canne == 1, "le Colosse de saule attend le niveau 5")
	CarnetDePeche.niveau = 5
	CarnetDePeche.panier = [8, 4, 1]
	bord.troquer_appats(2)
	_verifier(CarnetDePeche.panier == [6, 3, 1] and CarnetDePeche.appats[5] == 3, "trois vairons de choix contre trois poissons")
	bord.prendre_canne(2)
	_verifier(CarnetDePeche.canne == 2 and CarnetDePeche.panier == [0, 1, 1] and _jeu.pieces == 600, "le Colosse de saule contre des poissons et 300 pièces")
	bord.vendre(2, 1)
	_verifier(_jeu.pieces == 820 and CarnetDePeche.panier == [0, 1, 0], "un grand poisson vendu 220 pièces")
	for k in 27:
		CarnetDePeche.inscrire(k, Poissons.TOUS[k]["taille"][1] * 0.8 if k < 24 else Poissons.TOUS[k]["taille"][0])
	e.ouvrir("carnet")
	e._volet._regarder(23)
	await _attendre(0.3)
	await _photo("peche_carnet_plein")
	e.ouvrir("cannes")
	await _attendre(0.3)
	await _photo("peche_cannes2")
	e.fermer_volet()
	# Un trésor.
	l.lancer(CarnetDePeche.qualites(), {"espece": Poissons.PAPILLON, "taille": 16.0})
	await _jusqua(func() -> bool: return l.etape == Lutte.Etape.TOUCHE, 9.0)
	await _attendre(0.3)
	await _photo("peche_tresor_touche")
	bord.agir()
	l.fuite = 0.0
	_verifier(await _se_battre(bord), "un trésor sort de l'eau")
	_verifier(_jeu.pieces == 1620, "+ 800 pièces")
	await _attendre(1.5)
	await _photo("peche_tresor")
	# Le profil : ce qu'on écrit se relit, ce qui est abîmé est ignoré.
	var f := ConfigFile.new()
	CarnetDePeche.garder(f)
	var avant := [CarnetDePeche.niveau, CarnetDePeche.canne, CarnetDePeche.appats.duplicate(), CarnetDePeche.panier.duplicate(), CarnetDePeche.prises.size()]
	CarnetDePeche.effacer()
	CarnetDePeche.lire(f)
	_verifier([CarnetDePeche.niveau, CarnetDePeche.canne, CarnetDePeche.appats, CarnetDePeche.panier, CarnetDePeche.prises.size()] == avant, "le carnet se relit tel quel")
	CarnetDePeche.lire(ConfigFile.new())
	_verifier(CarnetDePeche.niveau == 1 and CarnetDePeche.reste_appat() == 10 and not CarnetDePeche.accueilli, "un profil d'avant la pêche démarre à zéro")
	f.set_value("peche", "niveau", "x")
	f.set_value("peche", "appats", [1, 2])
	f.set_value("peche", "prises", {"koi_papillon": [3, 9999.0]})
	CarnetDePeche.lire(f)
	_verifier(CarnetDePeche.niveau == 1 and CarnetDePeche.reste_appat() == 10 and CarnetDePeche.prises.is_empty(), "un carnet abîmé ne casse rien")
	bord.arreter()
	_verifier(not bord.occupe(), "on range sa canne")
	await _attendre(0.5)
	_jeu.interface.manche.valeur = Vector2(0, -1)
	var la := j.position
	await _attendre(1.0)
	_jeu.interface.manche.valeur = Vector2.ZERO
	_verifier(j.position.distance_to(la) > 0.4, "et on repart (%.2f m)" % j.position.distance_to(la))
	# Depuis le menu, de loin.
	j.position = Vector3(PlanLac.PISTE.x, PlanLac.PISTE_H, PlanLac.PISTE.y)
	_jeu._interagir("pecher")
	_verifier(await _jusqua(func() -> bool: return bord.installe, 25.0), "le menu Interactions y conduit à pied (ponton %d)" % bord.coin)
	bord.quitter()


func _peche_a_deux() -> void:
	var jeux := await _deux_jeux()
	var a := jeux[0]
	var b := jeux[1]
	CarnetDePeche.effacer()
	CarnetDePeche.accueilli = true
	a.reseau.ouvrir(false)
	await _jusqua(func() -> bool: return a.reseau.en_salon())
	b.reseau.rejoindre("127.0.0.1")
	_verifier(await _jusqua(func() -> bool: return b.reseau.en_salon() and a.amis.size() == 1), "les deux joueurs sont au lac")
	if a.amis.is_empty():
		return
	for q: Jeu in jeux:
		q.joueur._raccord = 1.0
		q.joueur.position = PlanLac.peche(0) * Vector3(0.2 if q == a else -0.5, PlanLac.PECHE_H, -0.8)
	await _attendre(0.5)
	a.bord.jouer()
	b.bord.jouer()
	_verifier(await _jusqua(func() -> bool: return a.bord.installe and b.bord.installe, 9.0), "chacun s'installe : %d et %d" % [a.bord.place, b.bord.place])
	_verifier(await _jusqua(func() -> bool: return a.bord.place != b.bord.place, 3.0), "à des places différentes : %d et %d" % [a.bord.place, b.bord.place])
	await _attendre(0.8)
	var moi_b := b.reseau.moi()
	_verifier(a.bord._amis.has(moi_b) and b.bord._amis.has(1), "chacun voit la canne de l'autre")
	b.bord.lancer()
	b.bord.lutte.espece = 5
	b.bord.lutte.taille = 98.0
	var la_bas: Pecheur = a.bord._amis[moi_b]
	_verifier(await _jusqua(func() -> bool: return la_bas.etape == Lutte.Etape.LANCER, 3.0), "l'hôte la voit lancer")
	_verifier(await _jusqua(func() -> bool: return b.bord.lutte.etape == Lutte.Etape.TOUCHE, 9.0), "ça mord chez elle")
	b.bord.agir()
	_verifier(await _jusqua(func() -> bool: return la_bas.etape == Lutte.Etape.COMBAT and la_bas.espece == 5, 3.0), "il voit le combat, et que c'est un brochet")
	await _attendre(0.8)
	await _photo("peche2_hote", _vues[0])
	await _photo("peche2_invitee", _vues[1])
	var l := b.bord.lutte
	l.puissance = 30
	l.fuite = 0.0
	var pris := await _se_battre(b.bord, 0.02)
	_verifier(pris, "elle sort le brochet")
	_verifier(await _jusqua(func() -> bool: return la_bas.etape == Lutte.Etape.PRISE and la_bas._prise != null, 3.0), "il voit le poisson au bout de sa ligne")
	_verifier(await _jusqua(func() -> bool: return a.rivage.concours.size() == 1 and b.rivage.concours.size() == 1, 3.0), "le concours a une première")
	_verifier(b.rivage.concours == [["Niham", 5, 98.0]], "avec son nom et sa prise")
	await _attendre(1.0)
	await _photo("peche2_prise_hote", _vues[0])
	a.bord.ecran.ouvrir("carnet")
	a.bord.ecran._volet._aller("concours")
	await _attendre(0.3)
	await _photo("peche2_concours", _vues[0])
	# On ne sort pas un poisson qu'on n'avait pas au bout de sa ligne, et un message abîmé ne fait rien.
	b.rivage.dire(0, 0, Lutte.Etape.REPOS, -1, 0.0, 0)
	b.rivage.dire(0, 0, Lutte.Etape.PRISE, 23, 170.0, 0)
	await _attendre(0.5)
	_verifier(a.rivage.concours == [["Niham", 5, 98.0]], "une prise inventée est refusée")
	var avant: Dictionary = b.rivage.gens.duplicate(true)
	for faux: Dictionary in [{"jeu": "peche", "qui": 1, "v": [9, 0, 0, -1, 0.0, 0], "quand": 0.0}, {"jeu": "peche", "qui": 1, "v": [0, 0, 5, 3, NAN, 0], "quand": 0.0}, {"jeu": "peche", "qui": "x", "v": []}, {"jeu": "coup", "qui": 1, "r": 12}, {"jeu": "concours", "liste": [["x", 99, 3.0]]}]:
		b.rivage._ranger(faux)
	_verifier(b.rivage.gens == avant and b.rivage.concours.is_empty(), "les messages abîmés sont ignorés")
	# Elle s'en va : sa canne disparaît.
	b.bord.quitter()
	_verifier(await _jusqua(func() -> bool: return not a.bord._amis.has(moi_b), 3.0), "elle range sa canne, il le voit")
	b.bord.jouer(true)
	await _jusqua(func() -> bool: return a.bord._amis.has(moi_b), 9.0)
	b.voyager("place", false)
	_verifier(await _jusqua(func() -> bool: return b.lieu != null and b.lieu.id == "place" and not b._voyage, 25.0), "elle quitte le lac")
	_verifier(await _jusqua(func() -> bool: return a.rivage.gens.size() == 1, 3.0), "il ne reste que lui au bord de l'eau")
	b.reseau.quitter()
	await _attendre(0.5)
	_verifier(b.rivage.gens.is_empty() and b.rivage.fait_foi(), "hors du salon, elle a son propre rivage")
	# Elle pêche seule, puis entre dans le salon sans poser sa canne.
	b.voyager("lac", false)
	await _jusqua(func() -> bool: return b.bord != null and not b._voyage, 25.0)
	b.joueur._raccord = 1.0
	b.joueur.position = PlanLac.peche(0) * Vector3(-1.0, PlanLac.PECHE_H, -0.8)
	b.bord.jouer(true)
	await _jusqua(func() -> bool: return b.bord.installe, 9.0)
	b.reseau.rejoindre("127.0.0.1")
	await _jusqua(func() -> bool: return b.reseau.en_salon() and a.amis.size() == 1)
	moi_b = b.reseau.moi()
	_verifier(await _jusqua(func() -> bool: return a.bord._amis.has(moi_b) and b.bord._amis.has(1), 4.0), "entrée en pêchant, chacun voit la canne de l'autre")
	_verifier(await _jusqua(func() -> bool: return a.bord.place != b.bord.place, 4.0), "et ils ne sont pas à la même place")
