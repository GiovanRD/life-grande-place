class_name Modeleur
extends RefCounted
## Modèle de petits objets directement dans le jeu : boules, tubes, formes tournées, étoffes. Chaque morceau a sa couleur ;
## « lueur » le fait briller de lui-même, « souple » le laisse onduler (voir shaders/creature.gdshader).
## Sert aux métamorphoses du chaudron et aux capes des habitants de la nuit.

var couleur := Color.WHITE
var lueur := 0.0
var souple := 0.0
var teinter := Callable()                  # Vector3 -> Color : une couleur selon l'endroit

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv2 := PackedVector2Array()
var _idx := PackedInt32Array()


func peindre(c: Color, lueur_ := 0.0, souple_ := 0.0) -> Modeleur:
	couleur = c
	lueur = lueur_
	souple = souple_
	teinter = Callable()
	return self


## Des rangées de points. `ferme` : chaque rangée fait le tour. `plein` : le volume a un dedans, ses faces regardent dehors.
func grille(rangs: Array[PackedVector3Array], ferme := true, plein := true) -> void:
	var debut := _v.size()
	var n := rangs[0].size()
	var milieu := Vector3.ZERO
	for r in rangs:
		for p in r:
			milieu += p
	milieu /= float(rangs.size() * n)
	var normales := PackedVector3Array()
	normales.resize(rangs.size() * n)
	var idx := PackedInt32Array()
	for j in rangs.size() - 1:
		for i in (n if ferme else n - 1):
			var k := (i + 1) % n
			for t: Array in [[j * n + i, j * n + k, (j + 1) * n + k], [j * n + i, (j + 1) * n + k, (j + 1) * n + i]]:
				var a := rangs[t[0] / n][t[0] % n]
				var b := rangs[t[1] / n][t[1] % n]
				var c := rangs[t[2] / n][t[2] % n]
				var face := (c - a).cross(b - a)
				for q: int in t:
					normales[q] += face
				idx.append_array(t)
	var sens := 0.0
	if plein:
		for j in rangs.size():
			for i in n:
				sens += normales[j * n + i].dot(rangs[j][i] - milieu)
	if sens < 0.0:
		for i in range(0, idx.size(), 3):
			var x := idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = x
	for j in rangs.size():
		for i in n:
			var p := rangs[j][i]
			_v.append(p)
			var m := normales[j * n + i] * (-1.0 if sens < 0.0 else 1.0)
			_n.append(m.normalized() if m.length_squared() > 0.0 else (p - milieu).normalized())
			_c.append(teinter.call(p) if teinter.is_valid() else couleur)
			_uv2.append(Vector2(lueur, souple))
	for i in idx:
		_idx.append(debut + i)


func boule(centre: Vector3, r: Vector3, b := Basis.IDENTITY, nu := 16, nv := 10, forme := Callable()) -> void:
	var rangs: Array[PackedVector3Array] = []
	for j in nv + 1:
		var v := lerpf(-PI * 0.5, PI * 0.5, float(j) / nv)
		var l := PackedVector3Array()
		for i in nu:
			var u := TAU * i / nu
			var d := Vector3(cos(v) * sin(u), sin(v), cos(v) * cos(u))
			var e: float = forme.call(u, v) if forme.is_valid() else 1.0
			l.append(centre + b * (d * r * e))
		rangs.append(l)
	grille(rangs)


## Une forme tournée autour de l'axe Y ; `profil` : rayon, hauteur.
func tour(centre: Vector3, profil: PackedVector2Array, cotes := 20, b := Basis.IDENTITY) -> void:
	var rangs: Array[PackedVector3Array] = []
	for q in profil:
		var l := PackedVector3Array()
		for i in cotes:
			var a := TAU * i / cotes
			l.append(centre + b * Vector3(sin(a) * q.x, q.y, cos(a) * q.x))
		rangs.append(l)
	grille(rangs)


func tube(chemin: PackedVector3Array, rayons: PackedFloat32Array, cotes := 10) -> void:
	var rangs: Array[PackedVector3Array] = []
	var cote := Vector3.ZERO
	for j in chemin.size():
		var axe := (chemin[mini(j + 1, chemin.size() - 1)] - chemin[maxi(j - 1, 0)]).normalized()
		if cote == Vector3.ZERO:
			cote = axe.cross(Vector3.UP if absf(axe.y) < 0.9 else Vector3.RIGHT)
		cote = (cote - axe * cote.dot(axe)).normalized()
		var autre := axe.cross(cote)
		var l := PackedVector3Array()
		for i in cotes:
			var a := TAU * i / cotes
			l.append(chemin[j] + (cote * cos(a) + autre * sin(a)) * rayons[mini(j, rayons.size() - 1)])
		rangs.append(l)
	grille(rangs)


## Une étoffe : f(u, v), u et v de 0 à 1.
func etoffe(f: Callable, nu: int, nv: int) -> void:
	var rangs: Array[PackedVector3Array] = []
	for j in nv + 1:
		var l := PackedVector3Array()
		for i in nu + 1:
			l.append(f.call(float(i) / nu, float(j) / nv))
		rangs.append(l)
	grille(rangs, false, false)


static func lisse(points: PackedVector3Array, pas := 6) -> PackedVector3Array:
	var r := PackedVector3Array()
	var n := points.size()
	for k in n - 1:
		for i in pas:
			r.append(points[k].cubic_interpolate(points[k + 1], points[maxi(k - 1, 0)], points[mini(k + 2, n - 1)], float(i) / pas))
	r.append(points[n - 1])
	return r


func maillage() -> ArrayMesh:
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = _v
	t[Mesh.ARRAY_NORMAL] = _n
	t[Mesh.ARRAY_COLOR] = _c
	t[Mesh.ARRAY_TEX_UV2] = _uv2
	t[Mesh.ARRAY_INDEX] = _idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return m


## Prêt à poser dans le monde.
func objet(balance := 0.0) -> MeshInstance3D:
	var e := MeshInstance3D.new()
	e.mesh = maillage()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/creature.gdshader")
	m.set_shader_parameter("balance", balance)
	e.material_override = m
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.extra_cull_margin = 0.6
	return e
