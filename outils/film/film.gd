extends SceneTree
## Atelier : tourne un plan du film d'ouverture, image par image, en haute qualité.
##   tester.ps1 -Script res://outils/film/film.gd -Fenetre -Taille 960x480 -Suite "eveil C:/dossier [pas=15] [prises=1] [taille=640x320] [de=0] [a=90]"
## Écrit C:/dossier/eveil/0000.jpg… `pas=15` : une image sur quinze seulement (aperçu). Il faut lancer Godot avec
## --fixed-fps 30 (tester.ps1 -Cadence 30) : le temps du film ne dépend pas de la vitesse du PC.

const Scenario := preload("res://outils/film/scenario.gd")
const Objectif := preload("res://outils/film/objectif.gd")
const Plans := preload("res://outils/film/plans.gd")
const AMORCE := 1.2                         # secondes jouées avant la première image : tout le monde est déjà en vie


func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	var a := OS.get_cmdline_user_args()
	var nom := a[0]
	var regle := {"pas": "1", "prises": "0", "taille": "1920x960", "de": "0", "a": "100000", "mise": "1", "suite": ""}
	for m in a.slice(2):
		regle[m.get_slice("=", 0)] = m.get_slice("=", 1)
	var dossier := "%s/%s" % [a[1], nom]
	DirAccess.make_dir_recursive_absolute(dossier)
	var scene: Plans.Scene = Plans.creer(nom)
	scene.nom = nom
	var duree: float = Scenario.PLANS[nom]
	var n := int(regle["prises"]) if int(regle["prises"]) > 0 else scene.prises
	var objectif := Objectif.new()
	root.add_child(objectif)
	objectif.preparer(root, n, Vector2i(int(regle["taille"].get_slice("x", 0)), int(regle["taille"].get_slice("x", 1))))
	scene.objectif = objectif
	objectif.essai = float(regle["mise"])
	root.add_child(scene)
	scene.preparer()
	scene.installer()
	scene.lieu.taille_reflet(mini(objectif.taille.y / 2, 480))
	var ips := float(Scenario.IMAGES)
	# La mise en route : un pas par image, sans rien dessiner.
	var t := -AMORCE
	while t < -0.0001:
		_pas(scene, t, 1.0 / ips)
		await process_frame
		t += 1.0 / ips
	var debut := Time.get_ticks_msec()
	var total := roundi(duree * ips)
	var faites := 0
	var dt := 1.0 / ips
	for i in total:
		var garder := i >= int(regle["de"]) and i <= int(regle["a"]) and (i - int(regle["de"])) % int(regle["pas"]) == 0
		if not garder:
			_pas(scene, i / ips, dt)
			dt = 1.0 / ips
			Engine.time_scale = 1.0
			await process_frame
			continue
		var pose := Objectif.OBTURATEUR / ips / n
		for s in n:
			_pas(scene, i / ips + pose * s, dt)
			scene.balancer_les_lampes(s, n)
			objectif.tirer(s)

			dt = pose if s < n - 1 else 1.0 / ips - pose * (n - 1)
			Engine.time_scale = dt * ips
			await process_frame
			if objectif.rassembler(s):
				Engine.time_scale = 0.0005             # cette image vide a pris le temps du pas suivant : lui n'en prend plus
				if s == n - 1:
					await RenderingServer.frame_post_draw
					var im := objectif.image()
					if "dire=1" in a:
						objectif.get("_profonde").get_texture().get_image().save_png(dossier + "/flou.png")
					var fichier := "%s/%04d%s.jpg" % [dossier, i, regle["suite"]]
					WorkerThreadPool.add_task(func() -> void: im.save_jpg(fichier, 0.93))
				await process_frame
		faites += 1
	var ms := (Time.get_ticks_msec() - debut) / maxf(faites, 1)
	print("%s : %d images, %d prises, %.0f ms chacune" % [nom, faites, n, ms])
	for k in 30:                                               # les dernières images s'écrivent
		await process_frame
	quit(0)


func _pas(scene: Plans.Scene, t: float, dt: float) -> void:
	scene.jouer(t, dt)
	scene.objectif.viser()
