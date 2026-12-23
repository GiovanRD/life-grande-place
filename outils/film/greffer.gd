extends SceneTree
## Atelier du film : donne à la Niham très détaillée le squelette de celle du jeu. Chaque sommet prend les os des trois
## sommets les plus proches qui regardent du même côté. Résultat : outils/film/modeles/niham.res

const CASE := 0.014
const PARTS := 48

var v: PackedVector3Array                   # la Niham du jeu
var n: PackedVector3Array
var os: PackedInt32Array
var poids: PackedFloat32Array
var w: PackedVector3Array                   # la Niham du film
var m: PackedVector3Array
var autour := {}                            # case -> les sommets du jeu dans les 27 cases autour
var sorties := []


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var modele: Node3D = (load("res://personnages/niham.glb") as PackedScene).instantiate()
	var a := ((modele.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
	v = a[Mesh.ARRAY_VERTEX]
	n = a[Mesh.ARRAY_NORMAL]
	os = a[Mesh.ARRAY_BONES]
	poids = a[Mesh.ARRAY_WEIGHTS]
	for i in v.size():
		var c := Vector3i((v[i] / CASE).floor())
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					var q := c + Vector3i(x, y, z)
					if not autour.has(q):
						autour[q] = []
					(autour[q] as Array).append(i)
	for q: Vector3i in autour:
		autour[q] = PackedInt32Array(autour[q])
	var s := (load("res://outils/film/modeles/niham_leger.res") as ArrayMesh).surface_get_arrays(0)
	w = s[Mesh.ARRAY_VERTEX]
	m = s[Mesh.ARRAY_NORMAL]
	for i in w.size():
		w[i].y += 0.95
	print("prêt en ", Time.get_ticks_msec() - t0, " ms")
	sorties.resize(PARTS)
	var g := WorkerThreadPool.add_group_task(_part, PARTS, 4, true)
	WorkerThreadPool.wait_for_group_task_completion(g)
	var os2 := PackedInt32Array()
	var poids2 := PackedFloat32Array()
	var loin := 0.0
	var perdus := 0
	for r: Array in sorties:
		os2.append_array(r[0])
		poids2.append_array(r[1])
		loin = maxf(loin, r[2])
		perdus += r[3]
	print("greffé en ", Time.get_ticks_msec() - t0, " ms ; le plus loin ", sqrt(loin), " m ; hors de portée ", perdus)
	for tour in 6:
		if _lisser(s[Mesh.ARRAY_INDEX], os2, poids2) == 0:
			break
	print("lissé en ", Time.get_ticks_msec() - t0, " ms")
	s[Mesh.ARRAY_VERTEX] = w
	s[Mesh.ARRAY_BONES] = os2
	s[Mesh.ARRAY_WEIGHTS] = poids2
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s)
	ResourceSaver.save(r, "res://outils/film/modeles/niham.res")
	print("enregistré en ", Time.get_ticks_msec() - t0, " ms")
	modele.free()
	quit(0)


func _part(numero: int) -> void:
	var de := w.size() * numero / PARTS
	var a := w.size() * (numero + 1) / PARTS
	var o4 := PackedInt32Array()
	var p4 := PackedFloat32Array()
	o4.resize((a - de) * 4)
	p4.resize((a - de) * 4)
	var loin := 0.0
	var perdus := 0
	for i in range(de, a):
		var p := w[i]
		var q := m[i]
		var b0 := -1
		var b1 := -1
		var b2 := -1
		var d0 := INF
		var d1 := INF
		var d2 := INF
		var c := Vector3i((p / CASE).floor())
		var pres: PackedInt32Array = autour.get(c, PackedInt32Array())
		if pres.is_empty():
			perdus += 1
			pres = PackedInt32Array(range(0, v.size()))
		for j in pres:
			var d := p.distance_squared_to(v[j]) + 0.0003 * (1.0 - q.dot(n[j]))
			if d < d0:
				d2 = d1
				b2 = b1
				d1 = d0
				b1 = b0
				d0 = d
				b0 = j
			elif d < d1:
				d2 = d1
				b2 = b1
				d1 = d
				b1 = j
			elif d < d2:
				d2 = d
				b2 = j
		loin = maxf(loin, d0)
		var somme := {}
		for e in 3:
			var b := b0 if e == 0 else (b1 if e == 1 else b2)
			if b < 0:
				break
			var f := 1.0 / ((d0 if e == 0 else (d1 if e == 1 else d2)) + 0.000004)
			for k in 4:
				var f2 := poids[b * 4 + k] * f
				if f2 > 0.0:
					somme[os[b * 4 + k]] = float(somme.get(os[b * 4 + k], 0.0)) + f2
		var total := 0.0
		for k in 4:                                          # les quatre plus forts
			var fort := -1
			var x := 0.0
			for z: int in somme:
				if somme[z] > x:
					x = somme[z]
					fort = z
			if fort < 0:
				break
			o4[(i - de) * 4 + k] = fort
			p4[(i - de) * 4 + k] = x
			total += x
			somme.erase(fort)
		for k in 4:
			p4[(i - de) * 4 + k] /= total
	sorties[numero] = [o4, p4, loin, perdus]


var _soude := PackedInt32Array()            # sommet -> le premier sommet posé au même endroit
var _de := PackedInt32Array()               # où commencent les voisins de chacun
var _voisins := PackedInt32Array()
var _faux := []


## Un sommet qui ne suit pas les mêmes os que ses voisins ferait une pointe : il prend leur moyenne.
func _lisser(idx: PackedInt32Array, os2: PackedInt32Array, poids2: PackedFloat32Array) -> int:
	if _soude.is_empty():
		var vus := {}
		_soude.resize(w.size())
		for i in w.size():
			var c := Vector3i((w[i] * 20000.0).round())
			if not vus.has(c):
				vus[c] = i
			_soude[i] = vus[c]
		_de.resize(w.size() + 1)
		_de.fill(0)
		for k in idx.size():
			_de[_soude[idx[k]] + 1] += 2
		for i in w.size():
			_de[i + 1] += _de[i]
		_voisins.resize(_de[w.size()])
		var ou := _de.duplicate()
		for k in range(0, idx.size(), 3):
			for q in 3:
				var i := _soude[idx[k + q]]
				_voisins[ou[i]] = _soude[idx[k + (q + 1) % 3]]
				_voisins[ou[i] + 1] = _soude[idx[k + (q + 2) % 3]]
				ou[i] += 2
	_faux.resize(PARTS)
	var g := WorkerThreadPool.add_group_task(_chercher.bind(os2, poids2), PARTS, 4, true)
	WorkerThreadPool.wait_for_group_task_completion(g)
	var combien := 0
	for r: Dictionary in _faux:
		for i: int in r:
			combien += 1
			for k in 4:
				os2[i * 4 + k] = r[i][0][k]
				poids2[i * 4 + k] = r[i][1][k]
	for i in w.size():
		if _soude[i] != i:
			for k in 4:
				os2[i * 4 + k] = os2[_soude[i] * 4 + k]
				poids2[i * 4 + k] = poids2[_soude[i] * 4 + k]
	print("  sommets rattrapés : ", combien)
	return combien


func _chercher(numero: int, os2: PackedInt32Array, poids2: PackedFloat32Array) -> void:
	var r := {}
	for i in range(w.size() * numero / PARTS, w.size() * (numero + 1) / PARTS):
		var a := _de[i]
		var z := _de[i + 1]
		if a == z:
			continue
		var somme := {}
		for q in range(a, z):
			var j := _voisins[q]
			for k in 4:
				var x := poids2[j * 4 + k]
				if x > 0.0:
					somme[os2[j * 4 + k]] = float(somme.get(os2[j * 4 + k], 0.0)) + x / (z - a)
		var commun := 0.0
		for k in 4:
			commun += minf(poids2[i * 4 + k], somme.get(os2[i * 4 + k], 0.0)) if poids2[i * 4 + k] > 0.0 else 0.0
		if commun > 0.72:
			continue
		var o := [0, 0, 0, 0]
		var p := [0.0, 0.0, 0.0, 0.0]
		var total := 0.0
		for k in 4:
			var fort := -1
			var x := 0.0
			for b: int in somme:
				if somme[b] > x:
					x = somme[b]
					fort = b
			if fort < 0:
				break
			o[k] = fort
			p[k] = x
			total += x
			somme.erase(fort)
		for k in 4:
			p[k] /= total
		r[i] = [o, p]
	_faux[numero] = r
