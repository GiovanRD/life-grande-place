extends SceneTree
## Essai du jeu complet, sans joueur : lance jeu.tscn, passe par ses écrans et ses boutons, photographie, et compte les
## défauts. En plusieurs parties, d'une minute environ chacune :
##   outils\tester.ps1 -Script res://outils/essai.gd -Fenetre -Suite "C:/images ecrans --neuf"
##   … place : marcher, toujours de dos, gestes, sièges        … lac : le voyage, les chemins, l'eau
##   … danse : inviter un habitant, la valse, s'arrêter         … salon : deux jeux qui se rejoignent et dansent
##   … relais : la même chose, par le vrai relais d'Internet
##   … amis : danser avec un habitant devant un ami, partir en pleine danse, passer sous l'arche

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
	_verifier(j.ecart_de_dos() < 0.2, "on retrouve le joueur de dos")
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
		var z := a.lieu.passage
		var d := Vector3(a.lieu.depart.x - z.x, 0, a.lieu.depart.z - z.z).normalized()
		a.joueur.position = Vector3(z.x, z.y, z.z) + d * (z.w + 0.8)
		a.joueur.promener(PackedVector3Array([Vector3(z.x, z.y, z.z)]), "")
		_verifier(await _jusqua(func() -> bool: return a.lieu != null and a.lieu.id == ou and not a._voyage, 14.0), "passer sous l'arche mène : " + ou)
		await _attendre(0.8)
