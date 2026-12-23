extends SceneTree
## Atelier du film : le bras droit du nouvel arrivant, avec un squelette pour ses doigts.
##   tester.ps1 -Script res://outils/film/main.gd
## Écrit outils/film/modeles/bras.res. Le modèle est bras écartés, paumes vers le bas : le bras droit va vers -X, le
## pouce est devant (+Z). Mesures prises sur des photos à plat de la main.

const D := "res://outils/film/modeles/"
const COUPE := -0.36                                          # tout ce qui est plus près du corps reste hors champ
## Os : nom, parent, place.
const POIGNET := Vector3(-0.742, 1.4885, 0.012)
const DOIGTS: Array[Array] = [      # articulations : base, milieu, bout, extrémité
	[Vector3(-0.757, 1.480, 0.040), Vector3(-0.782, 1.474, 0.070), Vector3(-0.808, 1.470, 0.083), Vector3(-0.838, 1.469, 0.094)],
	[Vector3(-0.816, 1.504, 0.054), Vector3(-0.861, 1.503, 0.055), Vector3(-0.887, 1.500, 0.055), Vector3(-0.912, 1.496, 0.055)],
	[Vector3(-0.821, 1.505, 0.031), Vector3(-0.869, 1.505, 0.031), Vector3(-0.897, 1.501, 0.031), Vector3(-0.923, 1.496, 0.031)],
	[Vector3(-0.818, 1.502, 0.009), Vector3(-0.863, 1.502, 0.007), Vector3(-0.890, 1.498, 0.006), Vector3(-0.915, 1.494, 0.006)],
	[Vector3(-0.812, 1.497, -0.011), Vector3(-0.848, 1.496, -0.014), Vector3(-0.872, 1.493, -0.016), Vector3(-0.896, 1.489, -0.017)],
]


## Les os, dans l'ordre : l'avant-bras, la main, puis trois par doigt.
static func squelette() -> Skeleton3D:
	var s := Skeleton3D.new()
	s.add_bone("avant")
	s.set_bone_rest(0, Transform3D(Basis.IDENTITY, Vector3(-0.42, 1.49, 0.0)))
	s.add_bone("main")
	s.set_bone_parent(1, 0)
	s.set_bone_rest(1, Transform3D(Basis.IDENTITY, POIGNET - Vector3(-0.42, 1.49, 0.0)))
	for d in 5:
		for k in 3:
			var i := s.add_bone("doigt_%d_%d" % [d, k])
			s.set_bone_parent(i, 1 if k == 0 else i - 1)
			s.set_bone_rest(i, Transform3D(Basis.IDENTITY, (DOIGTS[d][k] as Vector3) - (POIGNET if k == 0 else DOIGTS[d][k - 1] as Vector3)))
	s.reset_bone_poses()
	return s


func _initialize() -> void:
	var a := (load(D + "heritier_leger.res") as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var nouveau := {}
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var os := PackedInt32Array()
	var poids := PackedFloat32Array()
	var i2 := PackedInt32Array()
	for k in range(0, idx.size(), 3):
		if v[idx[k]].x > COUPE or v[idx[k + 1]].x > COUPE or v[idx[k + 2]].x > COUPE or v[idx[k]].y + 0.95 < 1.30:
			continue
		for q in 3:
			var i := idx[k + q]
			if not nouveau.has(i):
				nouveau[i] = v2.size()
				var p := v[i] + Vector3(0, 0.95, 0)
				v2.append(p)
				n2.append(n[i])
				uv2.append(uv[i])
				_peser(p, os, poids)
			i2.append(nouveau[i])
	_lisser(v2, i2, os, poids)
	var s := []
	s.resize(Mesh.ARRAY_MAX)
	s[Mesh.ARRAY_VERTEX] = v2
	s[Mesh.ARRAY_NORMAL] = n2
	s[Mesh.ARRAY_TEX_UV] = uv2
	s[Mesh.ARRAY_INDEX] = i2
	s[Mesh.ARRAY_BONES] = os
	s[Mesh.ARRAY_WEIGHTS] = poids
	var st := SurfaceTool.new()
	st.create_from_arrays(s)
	st.generate_tangents()
	ResourceSaver.save(st.commit(), D + "bras.res")
	print("bras : ", v2.size(), " sommets, ", i2.size() / 3, " triangles")
	quit(0)


## Les os d'un sommet : d'abord quel doigt, puis où il est le long de ce doigt.
func _peser(p: Vector3, os: PackedInt32Array, poids: PackedFloat32Array) -> void:
	var main_ := smoothstep(-0.728, -0.756, p.x)              # le brassard reste avec l'avant-bras
	var o := [0, 1, 0, 0]
	var w := [1.0 - main_, main_, 0.0, 0.0]
	if main_ > 0.0:
		var mieux := -1
		var d0 := INF
		var le_long := 0.0
		for d in 5:
			var pts: Array = DOIGTS[d]
			for k in 3:
				var g := Geometry3D.get_closest_point_to_segment(p, pts[k], pts[k + 1])
				var e := g.distance_to(p)
				if e < d0:
					d0 = e
					mieux = d
					le_long = k + (g - (pts[k] as Vector3)).length() / ((pts[k + 1] as Vector3) - (pts[k] as Vector3)).length()
		var pts: Array = DOIGTS[mieux]
		var axe := ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
		var avance := (p - (pts[0] as Vector3)).dot(axe)       # derrière la première articulation : c'est la paume
		var pris := smoothstep(-0.010, 0.012, avance)
		if mieux == 0:
			pris = smoothstep(-0.016, 0.016, avance) * smoothstep(0.034, 0.020, d0)
		if pris > 0.0:
			var b := 2 + mieux * 3
			var f1 := smoothstep(0.86, 1.14, le_long)
			var f2 := smoothstep(1.84, 2.16, le_long)
			o = [b, b + 1, b + 2, 1]
			w = [pris * (1.0 - f1), pris * f1 * (1.0 - f2), pris * f2, 1.0 - pris]
	for k in 4:
		os.append(o[k])
		poids.append(w[k])


## Adoucit le passage d'un os à l'autre, de proche en proche sur la peau : les plis restent souples.
func _lisser(v: PackedVector3Array, idx: PackedInt32Array, os: PackedInt32Array, poids: PackedFloat32Array) -> void:
	const N := 17
	var vus := {}
	var soude := PackedInt32Array()
	soude.resize(v.size())
	for i in v.size():
		var c := Vector3i((v[i] * 20000.0).round())
		if not vus.has(c):
			vus[c] = i
		soude[i] = vus[c]
	var voisins := {}
	for k in range(0, idx.size(), 3):
		for q in 3:
			var a := soude[idx[k + q]]
			if not voisins.has(a):
				voisins[a] = {}
			voisins[a][soude[idx[k + (q + 1) % 3]]] = true
			voisins[a][soude[idx[k + (q + 2) % 3]]] = true
	var p := PackedFloat32Array()
	p.resize(v.size() * N)
	for i in v.size():
		for k in 4:
			p[i * N + os[i * 4 + k]] += poids[i * 4 + k]
	for tour in 5:
		var q := p.duplicate()
		for i: int in voisins:
			if v[i].x > -0.735:
				continue
			var l: Array = voisins[i].keys()
			for b in N:
				var s := 0.0
				for j: int in l:
					s += p[j * N + b]
				q[i * N + b] = 0.4 * p[i * N + b] + 0.6 * s / l.size()
		p = q
	for i in v.size():
		var j := soude[i] * N
		var total := 0.0
		for k in 4:
			var mieux := 0
			for b in N:
				if p[j + b] > p[j + mieux]:
					mieux = b
			os[i * 4 + k] = mieux
			poids[i * 4 + k] = p[j + mieux]
			total += p[j + mieux]
			p[j + mieux] = -1.0 - p[j + mieux]                 # déjà pris
		for k in 4:
			poids[i * 4 + k] /= total
			p[j + os[i * 4 + k]] = -1.0 - p[j + os[i * 4 + k]]    # rendu, pour les sommets jumeaux
