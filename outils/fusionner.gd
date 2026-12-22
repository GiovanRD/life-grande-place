extends SceneTree
## Atelier : réunit le corps, la tête et les cheveux de chaque habitant en une seule pièce, que la carte graphique anime
## et dessine d'un coup (trois fois moins de travail pour une foule). Le bleu de la couleur dit d'où vient chaque sommet :
## 0 le corps, 0.5 la tête, 1 les cheveux ; le shader lit alors la bonne image. À lancer après convertir.gd.
##   outils\tester.ps1 -Script res://outils/fusionner.gd

const PIECES := {"body": 0.0, "head": 0.5, "opacity": 1.0}


func _initialize() -> void:
	for f in DirAccess.get_files_at("res://habitants"):
		if not f.ends_with(".scn"):
			continue
		var chemin := "res://habitants/" + f
		var s: Skeleton3D = (ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
		var corps: MeshInstance3D = s.get_child(0)
		if corps.mesh.get_surface_count() == 1:
			print(f, " : déjà fait")
			s.free()
			continue
		corps.mesh = _fusionner(corps.mesh)
		var scene := PackedScene.new()
		scene.pack(s)
		print(f, " : ", ResourceSaver.save(scene, chemin, ResourceSaver.FLAG_COMPRESS), ", ", (corps.mesh as ArrayMesh).surface_get_array_len(0), " sommets")
		s.free()
	quit(0)


func _fusionner(m: ArrayMesh) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var o := PackedInt32Array()
	var w := PackedFloat32Array()
	var idx := PackedInt32Array()
	for i in m.get_surface_count():
		var t := m.surface_get_arrays(i)
		var de := v.size()
		var bleu: float = PIECES[m.surface_get_name(i)]
		v.append_array(t[Mesh.ARRAY_VERTEX])
		n.append_array(t[Mesh.ARRAY_NORMAL])
		uv.append_array(t[Mesh.ARRAY_TEX_UV])
		o.append_array(t[Mesh.ARRAY_BONES])
		w.append_array(t[Mesh.ARRAY_WEIGHTS])
		for k: Color in t[Mesh.ARRAY_COLOR]:
			c.append(Color(k.r, k.g, bleu, 1.0))
		for k: int in t[Mesh.ARRAY_INDEX]:
			idx.append(de + k)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_BONES] = o
	a[Mesh.ARRAY_WEIGHTS] = w
	a[Mesh.ARRAY_INDEX] = idx
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	r.surface_set_name(0, "tout")
	r.custom_aabb = m.custom_aabb
	return r
