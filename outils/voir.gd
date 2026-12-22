extends SceneTree
## Atelier : photographie le décor sans le jeu.
##   outils\tester.ps1 -Script res://outils/voir.gd -Fenetre -Suite "C:/chemin/base [x,y,z,cx,cy,cz ...]"
## Sans position : la vue du visuel. Écrit base_0.jpg, base_1.jpg…

func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	var a := OS.get_cmdline_user_args()
	var place := Place.new()
	root.add_child(place)
	var debut := Time.get_ticks_msec()
	var foule := Foule.new()
	root.add_child(foule)
	print("foule prête en ", Time.get_ticks_msec() - debut, " ms/image")
	var perso := Personnage.creer("yuston")
	perso.position = Plan.JOUEUR_DEPART
	perso.rotation.y = PI + deg_to_rad(Plan.CAMERA_LACET)
	root.add_child(perso)
	var autres: Array[Personnage] = []
	for autre: String in ["niham", "seigneur", "miss_tea"]:      # les autres membres, vus avec 4.4,1.4,27,4.4,1,23
		var p := Personnage.creer(autre)
		p.position = Vector3(3.0 + 1.4 * autres.size(), 0, 23.0)
		root.add_child(p)
		autres.append(p)
	var cam := Camera3D.new()
	cam.near = 0.08
	cam.far = 400.0
	cam.fov = Plan.CAMERA_CHAMP
	root.add_child(cam)
	cam.make_current()
	var vues := Array(a.slice(1)) if a.size() > 1 else ["visuel"]
	for i in vues.size():
		if vues[i] == "visuel":
			cam.position = Plan.CAMERA_DEPART
			cam.rotation_degrees = Vector3(Plan.CAMERA_TANGAGE, Plan.CAMERA_LACET, 0)
		else:
			var n: PackedFloat64Array = (vues[i] as String).split_floats(",")
			cam.look_at_from_position(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]))
		for k in 12:
			await process_frame
		var t := Time.get_ticks_usec()
		for k in 15:
			await process_frame
		print(vues[i], " : ", (Time.get_ticks_usec() - t) / 15000.0, " ms/image, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " appels")
		root.get_texture().get_image().save_jpg("%s_%d.jpg" % [a[0], i], 0.92)
	# Ce que coûte chaque chose, sur la dernière vue.
	for p in autres:
		p.free()
	await _cout("sans les trois autres membres")
	foule.free()
	await _cout("sans la foule")
	quit(0)


func _cout(quoi: String) -> void:
	for k in 5:
		await process_frame
	var t := Time.get_ticks_usec()
	for k in 15:
		await process_frame
	print(quoi, " : ", (Time.get_ticks_usec() - t) / 15000.0, " ms/image")
