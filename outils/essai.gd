extends SceneTree
## Essai du jeu complet, sans joueur : lance jeu.tscn, passe par chaque écran et chaque bouton, photographie, et compte
## les défauts.   outils\tester.ps1 -Script res://outils/essai.gd -Fenetre -Suite "C:/images --neuf [vite]"

var _jeu: Jeu
var _dossier := ""
var _fautes := 0
var _n := 0


func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	_dossier = OS.get_cmdline_user_args()[0]
	var debut := Time.get_ticks_msec()
	_jeu = (load("res://jeu.tscn") as PackedScene).instantiate()
	root.add_child(_jeu)
	await _jeu.pret
	print("chargement ", Time.get_ticks_msec() - debut, " ms/image")
	await _images(14)
	_verifier(_jeu.accueil != null, "l'écran de choix s'ouvre")
	await _photo("choix")
	for q: String in ["niham", "seigneur", "miss_tea"]:
		_jeu.accueil._prendre(q)
		await _images(10)
		_verifier(_jeu.joueur.perso.id == q, "le personnage " + q + " s'affiche")
		await _photo("choix_" + q)
	_jeu.accueil._prendre("yuston")
	await _images(3)
	_jeu.accueil._valider()
	await _images(12)
	_verifier(_jeu.interface.visible and _jeu.accueil == null, "on entre sur la place")
	_jeu.interface._annonce.queue_free()
	await _images(2)
	await _photo("jeu")
	print("jeu : ", await _mesurer(40), " ms/image, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " appels")
	_jeu.interface.visible = false
	await _images(3)
	print("sans interface : ", await _mesurer(40), " ms/image")
	_jeu.foule.visible = false
	_jeu.foule.process_mode = Node.PROCESS_MODE_DISABLED
	await _images(3)
	print("sans interface ni foule : ", await _mesurer(40), " ms/image")
	_jeu.joueur.perso.visible = false
	await _images(3)
	print("sans personnage non plus : ", await _mesurer(40), " ms/image")
	_jeu.joueur.perso.visible = true
	_jeu.foule.visible = true
	_jeu.foule.process_mode = Node.PROCESS_MODE_INHERIT
	_jeu.interface.visible = true
	# Les quatre personnages vus de dos, comme en jeu.
	var dos := Image.create(4 * 384, 768, false, Image.FORMAT_RGB8)
	for k in 4:
		_jeu.joueur.incarner(["yuston", "niham", "seigneur", "miss_tea"][k])
		await _attendre(0.4)
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		dos.blit_rect(im, Rect2i(440, 0, 384, 768), Vector2i(k * 384, 0))
	dos.save_jpg(_dossier + "/e_dos.jpg", 0.9)
	_jeu.joueur.incarner("yuston")
	# Marche, bord de la place, fontaine.
	var depart := _jeu.joueur.position
	_jeu.interface.manche.valeur = Vector2(0, 0.8)
	await _attendre(1.2)
	_verifier(_jeu.joueur.position.z < depart.z - 1.0, "le manche fait avancer vers le palais")
	await _photo("marche")
	_jeu.interface.manche.valeur = Vector2.ZERO
	_jeu.joueur.position = Vector3(0, 0, 7.6)
	_jeu.joueur.lacet = 0.0
	_jeu.interface.manche.valeur = Vector2(0, 1)
	await _attendre(0.8)
	_verifier(Vector2(_jeu.joueur.position.x, _jeu.joueur.position.z).length() > 6.6, "la fontaine arrête le joueur")
	_jeu.interface.manche.valeur = Vector2.ZERO
	_verifier(_jeu.joueur._pousser(Vector3(90, 0, 0)).x < Plan.BORD_X, "on ne sort pas de la place")
	# Chaque panneau.
	var i := _jeu.interface
	for p: Array in [["emotions", i._ouvrir_gestes.bind("Émotions", Geste.EMOTIONS)], ["interactions", i._ouvrir_interactions], ["promenades", i._ouvrir_promenades], ["menu", i._ouvrir_menu], ["nouvelles", i._ouvrir_nouvelles], ["groupe", i._ouvrir_groupe], ["carte", i._ouvrir_carte]]:
		(p[1] as Callable).call()
		await _images(9)
		_verifier(i.est_ouverte(), "le panneau " + p[0] + " s'ouvre")
		if p[0] in ["emotions", "carte", "groupe", "menu"]:
			await _photo("panneau_" + p[0])
		i.fermer()
	# Gestes et danses.
	_jeu.joueur.replacer()
	_jeu.joueur.perso.rotation.y = 0.0
	i.visible = false
	var planche := Image.create(6 * 260, 2 * 380, false, Image.FORMAT_RGB8)
	var n := 0
	for g: String in Geste.EMOTIONS.keys() + Geste.DANSES.keys():
		_jeu.joueur.recul = 3.4
		_jeu.joueur.tangage = -0.05
		_jeu.joueur.perso.rotation.y = 0.0
		_jeu.joueur.faire(g, 0.0)
		await _attendre(0.75)
		await process_frame
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		planche.blit_rect(im, Rect2i(im.get_width() / 2 - 200, im.get_height() / 2 - 190, 260, 380), Vector2i(n % 6 * 260, n / 6 * 380))
		n += 1
	planche.save_jpg(_dossier + "/e_gestes.jpg", 0.9)
	i.visible = true
	_jeu.joueur.perso.geste.arreter()
	# S'asseoir, saluer, écrire, danser à deux.
	_jeu.joueur.position = Vector3(-12.6, 0, 1.0)
	_verifier(_jeu.joueur.s_asseoir(3.5), "on s'assoit sur un banc")
	await _attendre(0.5)
	# Une touche tapée au clavier pendant l'essai fait se lever le joueur : on le dit au lieu de compter une faute au hasard.
	print("clavier : ", _jeu.joueur._touches(), ", manche : ", _jeu.joueur.manche)
	_verifier(_jeu.joueur.assis and _jeu.joueur.perso.geste.geste == "assis", "le joueur reste assis")
	await _photo("assis")
	_jeu.joueur.se_lever()
	_jeu.joueur.position = Vector3(3.9, 0, 8.3)
	_jeu.joueur.lacet = -0.5
	_jeu._interagir("saluer")
	await _attendre(1.0)
	await _photo("saluer")
	_jeu._parler("Bonjour tout le monde !")
	await _attendre(1.3)
	_verifier(i._lignes.size() >= 3, "un habitant répond au message")
	_jeu._interagir("danser")
	await _attendre(0.8)
	await _photo("danser")
	# Papillon, promenade, photo, saut.
	var avant := _jeu.pieces
	_jeu.joueur.position = Vector3(_jeu.envol._coins[0].x, 0, _jeu.envol._coins[0].z)
	await _attendre(3.0)
	_verifier(_jeu.pieces > avant, "attraper un papillon rapporte des pièces")
	_jeu.joueur.promener(PackedVector3Array(Jeu.PROMENADES["Tour de la fontaine"]), "Tour de la fontaine")
	var ici := _jeu.joueur.position
	await _attendre(2.0)
	_verifier(_jeu.joueur.position.distance_to(ici) > 1.5 and _jeu.joueur.en_promenade(), "la promenade avance seule")
	await _photo("promenade")
	_jeu.joueur.sauter()
	await _images(4)
	_verifier(_jeu.joueur._hauteur > 0.05, "le saut décolle")
	await _jeu._photographier()
	_verifier(DirAccess.get_files_at("user://photos").size() > 0, "la photo est gardée")
	_jeu.queue_free()
	await _images(3)
	print("fautes : ", _fautes)
	quit(0 if _fautes == 0 else 1)


func _verifier(ok: bool, quoi: String) -> void:
	print("ok    " if ok else "FAUTE ", quoi)
	if not ok:
		_fautes += 1


func _images(n: int) -> void:
	for k in n:
		await process_frame


func _attendre(s: float) -> void:
	await create_timer(s).timeout


func _mesurer(n: int) -> float:
	var t := Time.get_ticks_usec()
	await _images(n)
	return (Time.get_ticks_usec() - t) / 1000.0 / n


func _photo(nom: String) -> void:
	await process_frame
	root.get_texture().get_image().save_jpg("%s/e_%s.jpg" % [_dossier, nom], 0.88)
