extends SceneTree
## Atelier : photographie les musiciens du théâtre en train de jouer, pour régler leurs gestes.
##   outils\tester.ps1 -Script res://outils/musiciens.gd -Fenetre -Suite "C:/chemin/base habitants 0 1 2 [t=12.4] [dos]"
## Le premier mot après le chemin dit qui joue : « habitants », ou un membre (yuston, niham, seigneur, miss_tea).

func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var base: String = a[0]
	var qui: String = a[1]
	var t0 := 12.4
	var angles := [Vector3(0.95, 1.55, 2.0), Vector3(-1.3, 1.7, 0.9)]
	var lesquels: Array[int] = []
	for x: String in a.slice(2):
		if x.begins_with("t="):
			t0 = float(x.substr(2))
		elif x == "dos":
			angles = [Vector3(-1.25, 2.0, -1.1)]
		else:
			lesquels.append(int(x))
	var lieu := Lieu.creer("theatre") as Theatre
	root.add_child(lieu)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 420.0
	cam.fov = 42.0
	root.add_child(cam)
	cam.make_current()
	var joueurs := {}
	for i in lesquels:
		var corps: Node3D
		var geste: Geste
		if qui == "habitants":
			var h := Habitant.creer(Instruments.TOUS[i]["femme"], Instruments.TOUS[i]["graine"])
			h.lieu = lieu
			corps = h
		else:
			corps = Personnage.creer(qui)
		root.add_child(corps)
		geste = corps.get("geste")
		corps.transform = Instruments.pose(i)
		var m := Musicien.creer(i)
		for e in Morceaux.partie(5, Instruments.TOUS[i]["id"]):
			var t: float = e["t"] * Ambiance.TEMPS
			if t > t0 - 2.0 and t < t0 + 3.0:
				m.prevoir(t, e["n"], e["v"], float(e["d"]) * Ambiance.TEMPS)
		joueurs[i] = [m, geste, corps]
	var n := 0
	for i in lesquels:
		for angle: Vector3 in angles:
			var ici := Instruments.pose(i)
			cam.look_at_from_position(ici * angle, ici * Vector3(0, 0.98, 0.25))
			for k in 26:
				for j: int in joueurs:
					var m: Musicien = joueurs[j][0]
					m.jouer(t0 - 0.2 + minf(k, 24) * 0.0083, 0.0083 if k < 25 else 0.0, joueurs[j][1])
					lieu.orchestre[j].tenir(m.objets)
				await process_frame
			root.get_texture().get_image().save_jpg("%s_%d.jpg" % [base, n], 0.92)
			n += 1
	quit(0)
