extends SceneTree
## Atelier : photographie le décor sans le jeu.
##   outils\tester.ps1 -Script res://outils/voir.gd -Fenetre -Suite "[lac] [foule] C:/chemin/base [x,y,z,cx,cy,cz ...]"
## Sans position : la vue du visuel. Écrit base_0.jpg, base_1.jpg… « foule » ajoute les habitants et les membres.

func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var ou := "place"
	for autre: String in ["lac", "arcade", "theatre", "chateau", "viperia", "psykoria"]:
		if a.has(autre):
			ou = autre
			a.erase(autre)
	var peuple := a.has("foule")
	a.erase("foule")
	var debut := Time.get_ticks_msec()
	var lieu := Lieu.creer(ou)
	root.add_child(lieu)
	print("lieu prêt en ", Time.get_ticks_msec() - debut, " ms")
	if peuple:
		debut = Time.get_ticks_msec()
		var foule: Node = (load("res://scripts/foule.gd") as GDScript).new()
		foule.set("lieu", lieu)
		root.add_child(foule)
		print("foule prête en ", Time.get_ticks_msec() - debut, " ms")
		var qui := ["yuston", "niham", "seigneur", "miss_tea"]
		for i in 4:
			var p := Personnage.creer(qui[i])
			var o := lieu.depart + (Vector3.ZERO if i == 0 else Vector3(5.8 + 1.4 * i, 0, 3.3))
			p.position = Vector3(o.x, lieu.sol(Vector2(o.x, o.z)), o.z)
			p.rotation.y = PI + lieu.lacet if i == 0 else 0.0
			root.add_child(p)
	lieu.taille_reflet(256)
	var cam := Camera3D.new()
	cam.near = 0.08
	cam.far = 420.0
	cam.fov = lieu.champ
	root.add_child(cam)
	cam.make_current()
	for m: String in a.duplicate():                          # « champ=80 » : un autre angle de vue
		if m.begins_with("champ="):
			cam.fov = m.trim_prefix("champ=").to_float()
			a.erase(m)
	var vues := a.slice(1) if a.size() > 1 else ["visuel"]
	for i in vues.size():
		if vues[i] == "visuel":
			if ou != "place":
				cam.global_transform = lieu.ouverture
			else:
				cam.position = Plan.CAMERA_DEPART
				cam.rotation_degrees = Vector3(Plan.CAMERA_TANGAGE, Plan.CAMERA_LACET, 0)
		else:
			var n: PackedFloat64Array = (vues[i] as String).split_floats(",")
			cam.look_at_from_position(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]))
		for k in 10:
			await process_frame
		var t := Time.get_ticks_usec()
		for k in 12:
			await process_frame
		print(vues[i], " : ", (Time.get_ticks_usec() - t) / 12000.0, " ms/image, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " appels, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " triangles")
		root.get_texture().get_image().save_jpg("%s_%d.jpg" % [a[0], i], 0.92)
	quit(0)
