extends SceneTree
## Studio photo : aligne des personnages, chacun dans une attitude, pour vérifier modèles et gestes de près.
##   outils\tester.ps1 -Script res://outils/studio.gd -Fenetre -Taille 1600x800 -Suite "C:/image.jpg [face|dos|cote|gauche|haut] [zoom=1.4] [mire=1.0] qui:geste:temps …"
## qui : yuston, niham, seigneur, miss_tea, ou f<graine>, m<graine> pour un habitant ; geste : un mouvement filmé
## (repos, marche…), une émotion, une danse, « duo » (les deux personnages suivants dansent ensemble), ou rien.

var _musique := 0.0


func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	var o := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("6d5a78")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.80, 0.70, 0.84)
	env.environment.ambient_light_energy = 0.8
	root.add_child(env)
	for l: Array in [[Vector3(1.6, 2.0, 2.6), Color(1.0, 0.88, 0.76), 0.9], [Vector3(-2.0, 1.6, -2.4), Color(1.0, 0.62, 0.36), 0.8]]:
		var d := DirectionalLight3D.new()
		d.look_at_from_position(l[0], Vector3.ZERO)
		d.light_color = l[1]
		d.light_energy = l[2]
		root.add_child(d)
	var sol := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(40, 40)
	sol.mesh = p
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color("4a3a56")
	sol.material_override = ms
	root.add_child(sol)
	var vue := "face"
	var zoom := 1.0
	var mire := 0.95
	var gens: Array[PackedStringArray] = []
	for a in o.slice(1):
		if a in ["face", "dos", "cote", "gauche", "haut"]:
			vue = a
		elif a.begins_with("zoom="):
			zoom = float(a.substr(5))
		elif a.begins_with("mire="):
			mire = float(a.substr(5))
		else:
			gens.append(a.split(":"))
	var ecart := 1.15
	if gens.size() == 1 and gens[0][0] == "duo":                         # duo:meneur:partenaire:temps,temps,…[:fin]
		var g := gens[0]
		var moments := g[3].split(",")
		ecart = 1.75
		for i in moments.size():
			_couple(g[1], g[2], float(moments[i]), g.size() > 4, Vector3((i - (moments.size() - 1) * 0.5) * ecart, 0, 0), {"face": 0.0, "dos": PI, "cote": PI * 0.5, "gauche": -PI * 0.5, "haut": 0.0}[vue])
		gens.resize(moments.size())
	var n := gens.size()
	for i in n:
		var g := gens[i]
		if g.is_empty() or g[0] == "duo":
			continue
		var place := Vector3((i - (n - 1) * 0.5) * ecart, 0, 0)
		var tour: float = {"face": 0.0, "dos": PI, "cote": PI * 0.5, "gauche": -PI * 0.5, "haut": 0.0}[vue]
		var geste := g[1] if g.size() > 1 else ""
		var t := float(g[2]) if g.size() > 2 else 0.0
		_placer(g[0], geste, t, place, tour)
	var cam := Camera3D.new()
	cam.fov = 26.0
	root.add_child(cam)
	var large := maxf((n * ecart + 0.2) * root.size.y / float(root.size.x), 2.15) / zoom
	var loin := large * 0.5 / tan(deg_to_rad(13.0))
	cam.look_at_from_position(Vector3(0, mire + (loin * 0.12 if vue != "haut" else loin * 0.9), loin), Vector3(0, mire, 0))
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(o[0], 0.92)
	quit(0)


## Un couple saisi au temps `b` d'une danse où toutes les figures passent dans l'ordre (ou `b` secondes après la fin).
func _couple(a: String, z: String, b: float, fin: bool, place: Vector3, tour: float) -> void:
	var d: Array[Node3D] = []
	for qui: String in [a, z]:
		if Personnage.FICHES.has(qui):
			var p := Personnage.creer(qui)
			root.add_child(p)
			p.anime.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			d.append(p)
		else:
			var h := Habitant.creer(qui.begins_with("f"), int(qui.substr(1)))
			root.add_child(h)
			h.set_process(false)
			d.append(h)
	var c := Choregraphie.new(1)
	c.noms.clear()
	for f: String in Choregraphie.FIGURES:
		c._ajouter(f)
	var pm := Pose.new()
	var ps := Pose.new()
	if fin:
		c.attitudes_fin(9.0, b, d[0].geste.os, d[1].geste.os, pm, ps)
	else:
		c.attitudes(b, d[0].geste.os, d[1].geste.os, pm, ps)
	var m := c.milieu(b if not fin else 9.0)
	for k in 2:
		var p := pm if k == 0 else ps
		var l := atan2(p.b_bassin.z.x, p.b_bassin.z.z)
		var ici := Vector3(p.bassin.x, 0, p.bassin.z)
		var t := Transform3D(Basis(Vector3.UP, tour), place)
		d[k].position = t * (ici - Vector3(m.x, 0, m.y))
		d[k].rotation.y = tour + l
		p.deplacer(Transform3D(Basis(Vector3.UP, l), ici).affine_inverse())
		if d[k] is Habitant:
			for mat: ShaderMaterial in (d[k] as Habitant)._matieres:
				mat.set_shader_parameter("serre", 0.0 if fin else 1.0)
		var g: Geste = d[k].geste
		g.os.appliquer(p)


func _placer(qui: String, geste: String, t: float, place: Vector3, tour: float) -> void:
	var noeud: Node3D
	var g: Geste
	if Personnage.FICHES.has(qui):
		var p := Personnage.creer(qui)
		root.add_child(p)
		noeud = p
		g = p.geste
		p.anime.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if geste in ["marche", "course"]:
			p.anime.play(Personnage.MARCHE if geste == "marche" else Personnage.COURSE, 0.0)
		elif g.anime.has_animation("vie/" + geste):
			p.anime.play("vie/" + geste, 0.0)
		p.anime.advance(t)
		p.anime.advance(0.0)
	else:
		var h := Habitant.creer(qui.begins_with("f"), int(qui.substr(1)))
		if geste == "assis":
			h.vie = Habitant.Vie.ASSIS
		root.add_child(h)
		noeud = h
		g = h.geste
		h.set_process(false)
		if g.anime.has_animation("vie/" + geste):
			h._anime.play("vie/" + geste, 0.0)
			h._anime.seek(t, true)
		if geste == "cligne":
			h._cligne = 0.0
			h._cligner(0.0)
	noeud.position = place
	noeud.rotation.y = tour
	if geste in Attitudes.CONNUES:
		var pose := Pose.new()
		Attitudes.remplir(geste, t, t / Ambiance.TEMPS, g.os.epaules / 1.40, g.dame, pose)
		g.os.appliquer(pose)
