extends SceneTree
## Atelier : vérifie la danse à deux avec des nombres. Pour chaque couple et chaque figure : l'écart entre les poignets
## des mains qui se tiennent (0,17 m au plus quand les paumes se touchent), et la vitesse du pied d'appui (le plus lent
## des deux), qui doit rester presque nulle.
##   outils\tester.ps1 -Script res://outils/mains.gd -Suite "yuston:f0 m0:f1"

const PAS := 1.0 / 20.0
const DUREE := 24.0
var _heure := -1.0
var _ou := {}                    # danseur -> [main gauche, main droite, pied gauche, pied droit]


func _initialize() -> void:
	_t.call_deferred()


func _danseur(qui: String, k: int) -> Node3D:
	var d: Node3D
	if qui.length() == 2:
		d = Habitant.creer(qui[0] == "f", int(qui[1]))
	else:
		d = JoueurDistant.creer(k + 1, {"pseudo": qui, "perso": qui, "lieu": "place"})
	d.position = Vector3(0, 0, 0.6 * (2 * k - 1))
	root.add_child(d)
	if d is JoueurDistant:
		d.visible = true
		(d as JoueurDistant).perso.process_mode = Node.PROCESS_MODE_INHERIT
	var g: Geste = d.call("geste_danse")
	g.modification_processed.connect(func() -> void:            # la pose n'est lisible qu'à cet instant
		var s := g.os.s
		_ou[d] = [9, 13, 17, 21].map(func(r: int) -> Vector3: return s.global_transform * s.get_bone_global_pose(g.os._i[r]).origin))
	return d


func _t() -> void:
	Engine.max_fps = 0
	for c in OS.get_cmdline_user_args():
		var m := _danseur(c.get_slice(":", 0), 0)
		var f := _danseur(c.get_slice(":", 1), 1)
		var duo := Duo.creer(null, m, f, Vector3.ZERO, 0.0, 77, 2.6)
		_heure = -0.05
		duo.horloge = func() -> float: return _heure
		root.add_child(duo)
		for d in [m, f]:
			if d is JoueurDistant:
				(d as JoueurDistant).danse = duo
		var par := {}
		var avant := []
		for i in int(DUREE / PAS):
			var n := duo.choreo.figure(duo.battement())
			_heure += PAS
			await process_frame
			if _heure < 1.2:
				continue
			if not par.has(n):
				par[n] = [0.0, 0.0, 0, 0.0, 0.0]
			var p: Array = par[n]
			var ga := (_ou[m][0] as Vector3).distance_to(_ou[f][1])
			p[0] = maxf(p[0], ga)
			p[1] += ga
			p[2] += 1
			var ici: Array = _ou[m].slice(2) + _ou[f].slice(2)
			if not avant.is_empty():
				p[3] += minf((ici[0] - avant[0]).length(), (ici[1] - avant[1]).length()) / PAS
				p[4] += minf((ici[2] - avant[2]).length(), (ici[3] - avant[3]).length()) / PAS
			avant = ici
		print("== ", c)
		for n: String in par:
			var p: Array = par[n]
			print("   %-12s poignets : moyenne %.2f, pire %.2f m ; pied d'appui : %.3f et %.3f m/s" % [n, p[1] / p[2], p[0], p[3] / p[2], p[4] / p[2]])
		duo.free()
		m.free()
		f.free()
	quit(0)
