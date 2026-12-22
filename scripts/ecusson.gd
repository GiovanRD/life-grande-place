class_name Ecusson
## Le papillon d'or brodé dans le dos, comme sur le visuel. Le modèle n'est pas touché : on recopie les triangles du
## dos, posés un cheveu au-dessus du tissu et attachés aux mêmes os, avec l'image du papillon projetée à plat.

const DECALAGE := 0.006

static var _matiere: ShaderMaterial


## `y` : hauteur du centre ; `largeur` : envergure, en mètres. Tout est mesuré sur le modèle au repos.
static func broder(source: MeshInstance3D, y: float, largeur: float) -> MeshInstance3D:
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var os := PackedInt32Array()
	var poids := PackedFloat32Array()
	var parties := []
	var fond := 0.0                    # le point le plus en arrière : on ne garde que la première épaisseur
	for s in source.mesh.get_surface_count():
		var t := source.mesh.surface_get_arrays(s)
		parties.append(t)
	for t: Array in parties:
		for p: Vector3 in t[Mesh.ARRAY_VERTEX]:
			if absf(p.x) < largeur * 0.3 and absf(p.y - y) < largeur * 0.3:
				fond = minf(fond, p.z)
	for t: Array in parties:
		var tv: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
		var tn: PackedVector3Array = t[Mesh.ARRAY_NORMAL]
		var ti: PackedInt32Array = t[Mesh.ARRAY_INDEX]
		var to: PackedInt32Array = t[Mesh.ARRAY_BONES]
		var tp: PackedFloat32Array = t[Mesh.ARRAY_WEIGHTS]
		var par := to.size() / tv.size()
		for i in range(0, ti.size(), 3):
			var c := (tv[ti[i]] + tv[ti[i + 1]] + tv[ti[i + 2]]) / 3.0
			if absf(c.x) > largeur * 0.62 or absf(c.y - y) > largeur * 0.62 or c.z > fond + 0.16:
				continue
			if (tn[ti[i]] + tn[ti[i + 1]] + tn[ti[i + 2]]).z > -0.9:
				continue
			for k in 3:
				var j := ti[i + k]
				v.append(tv[j] + tn[j] * DECALAGE)
				nor.append(tn[j])
				uv.append(Vector2(0.5 - tv[j].x / largeur, 0.5 - (tv[j].y - y) / largeur))
				for q in 4:
					os.append(to[j * par + q])
					poids.append(tp[j * par + q])
	if v.is_empty():
		return null
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = v
	tab[Mesh.ARRAY_NORMAL] = nor
	tab[Mesh.ARRAY_TEX_UV] = uv
	tab[Mesh.ARRAY_BONES] = os
	tab[Mesh.ARRAY_WEIGHTS] = poids
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	var e := MeshInstance3D.new()
	e.name = "Ecusson"
	e.mesh = m
	e.skin = source.skin
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.custom_aabb = source.custom_aabb
	if _matiere == null:
		_matiere = ShaderMaterial.new()
		_matiere.shader = load("res://shaders/broderie.gdshader")
		_matiere.set_shader_parameter("image", load("res://textures/papillon.png"))
	e.material_override = _matiere
	source.add_sibling(e)
	e.transform = source.transform
	e.skeleton = source.skeleton
	return e
