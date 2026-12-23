extends SceneTree
## Atelier du film : allège un modèle très détaillé et le garde dans outils/film/modeles/.
##   tester.ps1 -Script res://outils/film/alleger.gd -Suite "C:/modele.res niham 700000"
## Le nombre : combien de triangles garder, à peu près. « visage » en plus : la face garde toute sa finesse.

func _initialize() -> void:
	var o := OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	var m: ArrayMesh = load(o[0])
	var a := m.surface_get_arrays(0)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	print("lu : ", (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), " sommets, ", idx.size() / 3, " triangles, boîte ", m.get_aabb(), " ; ", Time.get_ticks_msec() - t0, " ms")
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 25.0, [])
	var mieux := idx
	for l in im.get_surface_lod_count(0):
		var q := im.get_surface_lod_indices(0, l)
		print("  niveau ", l, " : ", q.size() / 3, " triangles, écart ", im.get_surface_lod_size(0, l))
		if absi(q.size() / 3 - int(o[2])) < absi(mieux.size() / 3 - int(o[2])):
			mieux = q
	print("simplifié en ", Time.get_ticks_msec() - t0, " ms")
	# On ne garde que les sommets qui servent encore.
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if o.size() > 3 and o[3] == "visage":
		mieux = _garder_la_face(v, idx, mieux)
		print("avec la face entière : ", mieux.size() / 3, " triangles")
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var nouveau := PackedInt32Array()
	nouveau.resize(v.size())
	nouveau.fill(-1)
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var i2 := PackedInt32Array()
	i2.resize(mieux.size())
	var h := m.get_aabb().size[m.get_aabb().get_longest_axis_index()]
	for k in mieux.size():
		var i := mieux[k]
		if nouveau[i] < 0:
			nouveau[i] = v2.size()
			v2.append(v[i])
			n2.append(n[i])
			uv2.append(uv[i])
		i2[k] = nouveau[i]
	print("gardé : ", v2.size(), " sommets, ", i2.size() / 3, " triangles ; ", Time.get_ticks_msec() - t0, " ms")
	# Le modèle est couché dans son fichier : debout, en mètres (x, z, -y).
	for i in v2.size():
		var p := v2[i]
		v2[i] = Vector3(p.x, p.z, -p.y) * 100.0
		p = n2[i]
		n2[i] = Vector3(p.x, p.z, -p.y)
	var s := []
	s.resize(Mesh.ARRAY_MAX)
	s[Mesh.ARRAY_VERTEX] = v2
	s[Mesh.ARRAY_NORMAL] = n2
	s[Mesh.ARRAY_TEX_UV] = uv2
	s[Mesh.ARRAY_INDEX] = i2
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s)
	DirAccess.make_dir_recursive_absolute("res://outils/film/modeles")
	ResourceSaver.save(r, "res://outils/film/modeles/%s_leger.res" % o[1])
	print("boîte ", r.get_aabb(), " ; ", Time.get_ticks_msec() - t0, " ms ", h)
	quit(0)


## La face vient du modèle entier, le reste du modèle allégé ; ils se recouvrent un peu, pour qu'aucune fente ne se voie.
## (Dans le fichier, le modèle est couché : x, profondeur, hauteur, en centimètres.)
func _garder_la_face(v: PackedVector3Array, tout: PackedInt32Array, leger: PackedInt32Array) -> PackedInt32Array:
	var zone := func(p: Vector3, marge: float) -> bool:
		return absf(p.x) < 0.00070 + marge and -p.y > 0.00100 - marge and p.z > 0.00670 - marge and p.z < 0.00850 + marge
	var r := PackedInt32Array()
	for k in range(0, leger.size(), 3):
		if not (zone.call(v[leger[k]], 0.0) and zone.call(v[leger[k + 1]], 0.0) and zone.call(v[leger[k + 2]], 0.0)):
			r.append_array([leger[k], leger[k + 1], leger[k + 2]])
	for k in range(0, tout.size(), 3):
		if v[tout[k]].z > 0.0065 and zone.call(v[tout[k]], 0.00004):
			r.append_array([tout[k], tout[k + 1], tout[k + 2]])
	return r
