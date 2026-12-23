extends SceneTree
## Atelier : construit tout le décor, calcule son éclairage et l'enregistre dans decor/ (ou decor_lac/).
##   outils\tester.ps1 -Script res://outils/batir.gd [-Suite "palais fontaine sol …"]       # la Grande Place
##   outils\tester.ps1 -Script res://outils/batir.gd -Suite "lac [statue barque0 …]"        # le Lac au papillon
##   outils\tester.ps1 -Script res://outils/batir.gd -Suite "casino [bar salle …]"          # le Casino LIFE
##   outils\tester.ps1 -Script res://outils/batir.gd -Suite "theatre [scene jardin …]"    # le Théâtre des Ailes
##   outils\tester.ps1 -Script res://outils/batir.gd -Suite "chateau [trone_murs sol …]"  # le Château LIFE
##   outils\tester.ps1 -Script res://outils/batir.gd -Suite "viperia [chaudron sol …]"  # la Forêt de Vipéria
##   outils\tester.ps1 -Script res://outils/batir.gd -Suite "psykoria [maisons sol …]"  # Psykoria
##   (ses instruments sont des sections à part, enregistrées dans instruments/ : « theatre i_piano i_objet_violon … »)
## À relancer après un changement dans un plan, fabrique.gd ou un des chantiers. Avec des noms de sections, seules
## celles-ci sont recalculées (essais rapides) ; sans rien, tout est refait.

const INSTRUMENTS := "res://instruments/"

var dossier := "res://decor/"


func _initialize() -> void:
	_batir.call_deferred()


func _batir() -> void:
	var t := Time.get_ticks_msec()
	var choix := Array(OS.get_cmdline_user_args())
	var place := true
	for ou: String in ["lac", "casino", "theatre", "chateau", "viperia", "psykoria"]:
		if choix.has(ou):
			choix.erase(ou)
			dossier = "res://decor_%s/" % ou
			place = false
	var dossiers: Array[String] = [dossier]
	if dossier == "res://decor_theatre/":
		dossiers.append(INSTRUMENTS)
	for d in dossiers:
		DirAccess.make_dir_recursive_absolute(d)
		for ancien in DirAccess.get_files_at(d):
			if ancien.ends_with(".res") and (choix.is_empty() or choix.has(ancien.get_slice("-", 0))):
				DirAccess.remove_absolute(d + ancien)
	var reperes := {}
	var f := Fabrique.new()
	if dossier == "res://decor_casino/":
		ChantierCasino.new().batir(f)
	elif dossier == "res://decor_theatre/":
		ChantierTheatre.new().batir(f)
		var luthier := ChantierInstruments.new()
		luthier.batir(f)
		reperes = luthier.poses
	elif dossier == "res://decor_chateau/":
		ChantierChateau.new().batir(f)
	elif dossier == "res://decor_viperia/":
		ChantierViperia.new().batir(f)
	elif dossier == "res://decor_psykoria/":
		ChantierPsykoria.new().batir(f)
	elif not place:
		ChantierLac.new().batir(f)
	else:
		ChantierPalais.new().batir(f)
		ChantierPlace.new().batir(f)
		ChantierNature.new().batir(f)
	print("construit en ", Time.get_ticks_msec() - t, " ms, ", f.lampes.size(), " lumieres, ", f.lueurs.size(), " ampoules")
	t = Time.get_ticks_msec()
	root.add_child(f.corps())
	f.preparer_lampes()
	for i in 3:
		await physics_frame
	var espace := root.world_3d.direct_space_state
	var total := 0
	var triangles := 0
	for cle: String in f.surfaces:
		if not choix.is_empty() and not choix.has(cle.get_slice("/", 0)):
			continue
		var debut := Time.get_ticks_msec()
		var repere: Variant = reperes.get(cle.get_slice("/", 0))
		var m := f.maillage(cle, espace, repere if repere != null else Transform3D.IDENTITY)
		ResourceSaver.save(m, (INSTRUMENTS if repere != null else dossier) + cle.replace("/", "-") + ".res", ResourceSaver.FLAG_COMPRESS)
		var s: Fabrique.Surface = f.surfaces[cle]
		total += s.v.size()
		triangles += s.idx.size() / 3
		print("  %-24s %7d sommets %7d triangles %6d ms" % [cle, s.v.size(), s.idx.size() / 3, Time.get_ticks_msec() - debut])
	if place and (choix.is_empty() or choix.has("sol")):
		_sol(f, espace)
	if dossier == "res://decor_chateau/" and (choix.is_empty() or choix.has("sol")):
		_sol_chateau(f, espace)
	_lueurs(f)
	print("eclaire en ", Time.get_ticks_msec() - t, " ms : ", total, " sommets, ", triangles, " triangles")
	quit(0)


## La lumière reçue par le sol, dans une petite image : 64 m x 64 m autour de la fontaine.
func _sol(f: Fabrique, espace: PhysicsDirectSpaceState3D) -> void:
	var n := 128
	var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var p := Vector3((x + 0.5) / n * 64.0 - 32.0, 0.02, (y + 0.5) / n * 64.0 - 28.0)
			var c := f.lumiere(espace, p, Vector3.UP) if Plan.dans_la_place(Vector2(p.x, p.z), -1.5) else Color(0.4, 0.3, 0.5)
			im.set_pixel(x, y, Color(sqrt(minf(c.r, 4.0) / 4.0), sqrt(minf(c.g, 4.0) / 4.0), sqrt(minf(c.b, 4.0) / 4.0)))
	ResourceSaver.save(ImageTexture.create_from_image(im), dossier + "lumiere_sol.res", ResourceSaver.FLAG_COMPRESS)


## La même chose pour le château : 50 m x 66 m. Dans l'épaisseur des murs, on prend la lumière du bord de la pièce.
func _sol_chateau(f: Fabrique, espace: PhysicsDirectSpaceState3D) -> void:
	var im := Image.create(125, 165, false, Image.FORMAT_RGB8)
	for y in 165:
		for x in 125:
			var p := Vector2(-26.0 + (x + 0.5) * 0.4, -47.0 + (y + 0.5) * 0.4)
			var mieux := p
			var d := INF
			for r: Rect2 in PlanChateau.PIECES.values() + PlanChateau.PORTES.map(func(q: Array) -> Rect2: return PlanChateau.passage(q)):
				var q := p.clamp(r.position + Vector2.ONE * 0.08, r.end - Vector2.ONE * 0.08)
				if q.distance_to(p) < d:
					d = q.distance_to(p)
					mieux = q
			if d > 1.6:
				continue
			var c := f.lumiere(espace, Vector3(mieux.x, 0.02, mieux.y), Vector3.UP)
			im.set_pixel(x, y, Color(sqrt(minf(c.r, 4.0) / 4.0), sqrt(minf(c.g, 4.0) / 4.0), sqrt(minf(c.b, 4.0) / 4.0)))
	ResourceSaver.save(ImageTexture.create_from_image(im), dossier + "lumiere_sol.res", ResourceSaver.FLAG_COMPRESS)


## Toutes les ampoules dans un seul maillage : quatre sommets au même point, le shader les écarte face à la caméra.
func _lueurs(f: Fabrique) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for i in f.lueurs.size():
		var l: Dictionary = f.lueurs[i]
		var o := v.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(l["p"])
			uv.append(q)
			uv2.append(Vector2(l["t"], fmod(i * 0.618, 1.0)))
			c.append(l["c"])
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = v
	t[Mesh.ARRAY_TEX_UV] = uv
	t[Mesh.ARRAY_TEX_UV2] = uv2
	t[Mesh.ARRAY_COLOR] = c
	t[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	ResourceSaver.save(m, dossier + "lueurs.res", ResourceSaver.FLAG_COMPRESS)
