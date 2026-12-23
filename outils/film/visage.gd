extends SceneTree
## Atelier du film : donne à Niham un visage qui vit (paupières, sourire, lèvres) et nettoie sa joue.
##   tester.ps1 -Script res://outils/film/visage.gd
## Lit niham.res et niham.png, écrit niham_film.res et niham_peau.png (outils/film/modeles/).
## Mesures prises sur une photo de face : 0,20 m de haut, centrée à 1,735 m.

const D := "res://outils/film/modeles/"
## Chaque œil : milieu x, y ; demi-largeur ; hauteur du bord des cils et du bord du bas au milieu ; pente du coin vers l'extérieur.
const YEUX: Array[Array] = [[-0.0366, 1.7600, 0.0166], [0.0352, 1.7600, 0.0176]]
const BOUCHE := Vector3(0.0004, 1.6944, 0.0275)              # milieu, demi-largeur
const TACHE := [Vector2(-0.0505, 1.7185), Vector2(0.0085, 0.0165)]


## Bord des cils (haut) et bord du bas de l'œil, à `u` (-1 : coin du nez, 1 : coin de la tempe).
static func _bords(u: float) -> Vector2:
	var c := clampf(u, -1.0, 1.0)
	var coin := lerpf(-0.0016, 0.0040, (c + 1.0) * 0.5)      # le coin de la tempe est plus haut
	var arc := 1.0 - c * c
	return Vector2(coin + 0.0062 * pow(arc, 0.75), coin - 0.0085 * pow(arc, 0.8))


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var a := (load(D + "niham.res") as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var formes := []
	for f in 3:
		var p := PackedVector3Array()
		p.resize(v.size())
		formes.append(p)
	var masque := PackedColorArray()
	masque.resize(v.size())
	masque.fill(Color(0, 0, 0))
	var comptes := [0, 0]
	for i in v.size():
		var p := v[i]
		if p.y < 1.62 or p.y > 1.80 or absf(p.x) > 0.075 or p.z < 0.10 or n[i].z < 0.05:
			continue
		# --- Paupières : la peau entre le pli et les cils s'étire vers le bas, l'œil se tasse dessous.
		for e: Array in YEUX:
			var s := signf(e[0])
			var u: float = (p.x - e[0]) * s / e[2]
			if absf(u) > 1.12:
				continue
			var bord := smoothstep(1.12, 0.92, absf(u))
			var b := _bords(u)
			var y: float = p.y - e[1]
			var pli := b.x + 0.0085
			var ferme := lerpf(b.x, b.y, 0.86)
			if y < pli and y > b.y - 0.001:
				var but := y
				if y >= b.x:
					but = lerpf(ferme, pli, (y - b.x) / (pli - b.x))
				elif y > b.y:
					but = lerpf(b.y, ferme, (y - b.y) / (b.x - b.y))
				formes[0][i] = Vector3(0, (but - y) * bord, 0.0009 * bord * smoothstep(b.y, b.x, y) * smoothstep(pli, b.x, y))
				comptes[0] += 1
			if absf(u) < 0.98 and y < b.x and y > b.y:
				masque[i].r = 1.0
				comptes[1] += 1
		# --- Sourire : les coins montent et s'écartent, les joues suivent, le bas des yeux se plisse à peine.
		var q := Vector2(p.x - BOUCHE.x, p.y - BOUCHE.y)
		var s2 := signf(q.x)
		var coin := exp(-(pow((absf(q.x) - BOUCHE.z) / 0.0135, 2.0) + pow(q.y / 0.0125, 2.0)))
		var joue := exp(-(pow((absf(q.x) - 0.040) / 0.017, 2.0) + pow((q.y - 0.026) / 0.015, 2.0)))
		var levre := exp(-(pow(q.x / 0.020, 2.0) + pow(q.y / 0.010, 2.0)))
		formes[1][i] = Vector3(s2 * 0.0031 * coin, 0.0040 * coin + 0.0017 * joue - 0.0006 * levre, -0.0014 * coin + 0.0016 * joue - 0.0006 * levre)
		# --- Lèvres qui s'ouvrent : la mâchoire descend, la lèvre du haut se relève à peine.
		var large := smoothstep(1.0, 0.35, absf(q.x) / 0.027)
		var ligne := -0.0006
		if q.y < ligne:
			var bas := smoothstep(-0.050, -0.018, q.y)
			var pres := smoothstep(0.060, 0.030, absf(q.x))
			formes[2][i] = Vector3(0, -0.0042 * bas * lerpf(0.55 * pres, 1.0, large), -0.0010 * bas * large)
		else:
			formes[2][i] = Vector3(0, 0.0008 * large * exp(-q.y / 0.008), 0)
	print("paupières : ", comptes[0], " sommets ; yeux : ", comptes[1])
	# La dentelle des manches a laissé des éclats blancs sur la jupe noire, là où les bras la touchaient (vert).
	var os: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var poids: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var im := Image.load_from_file(D + "niham.png")
	var t := Vector2(im.get_size() - Vector2i.ONE)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var eclats := {}                                          # les endroits touchés, par petites cases
	for i in v.size():
		var mieux := 0
		for k in 4:
			if poids[i * 4 + k] > poids[i * 4 + mieux]:
				mieux = k
		var jupe := os[i * 4 + mieux] in [0, 80, 81, 82, 122, 123, 124]
		if jupe and v[i].y > 0.60 and v[i].y < 1.07 and absf(v[i].x) > 0.24 and v[i].z > 0.04:
			var c := im.get_pixelv(Vector2i((uv[i].clamp(Vector2.ZERO, Vector2.ONE) * t).round()))
			if c.v > 0.50 and c.s < 0.30:
				eclats[Vector3i((v[i] / 0.008).round())] = true
	for i in v.size():
		if v[i].y < 0.55 or v[i].y > 1.10 or absf(v[i].x) < 0.22:
			continue
		var mieux := 0
		for k in 4:
			if poids[i * 4 + k] > poids[i * 4 + mieux]:
				mieux = k
		if os[i * 4 + mieux] in [29, 50] and poids[i * 4 + mieux] > 0.85:
			continue
		var q := Vector3i((v[i] / 0.008).round())
		for d in 27:
			if eclats.has(q + Vector3i(d % 3 - 1, (d / 3) % 3 - 1, d / 9 - 1)):
				masque[i].g = 1.0
				break
	print("éclats de dentelle : ", eclats.size())
	a[Mesh.ARRAY_COLOR] = masque
	var m := ArrayMesh.new()
	# Des visages entiers, et non des écarts : une direction nulle ne sait pas s'enregistrer, elle fausserait la lumière.
	m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var blocs: Array[Array] = []
	for f in 3:
		m.add_blend_shape(["cligne", "sourire", "parle"][f])
		var s := []
		s.resize(Mesh.ARRAY_MAX)
		var entier := v.duplicate()
		for i in v.size():
			entier[i] += formes[f][i]
		s[Mesh.ARRAY_VERTEX] = entier
		s[Mesh.ARRAY_NORMAL] = n
		if a[Mesh.ARRAY_TANGENT] != null:
			s[Mesh.ARRAY_TANGENT] = a[Mesh.ARRAY_TANGENT]
		blocs.append(s)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, blocs)
	print("formes : ", m.get_blend_shape_count(), " ; tangentes ", a[Mesh.ARRAY_TANGENT] != null)
	ResourceSaver.save(m, D + "niham_film.res")
	_nettoyer(a)
	print("fini en ", Time.get_ticks_msec() - t0, " ms")
	quit(0)


## Remplace la tache sombre de la joue par la peau qui l'entoure.
func _nettoyer(a: Array) -> void:
	var im := Image.load_from_file(D + "niham.png")
	im.convert(Image.FORMAT_RGB8)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var c: Vector2 = TACHE[0]
	var r: Vector2 = TACHE[1]
	var t := float(im.get_width())
	# La couleur de la peau tout autour, tous les trente degrés.
	var tour := []
	for i in v.size():
		var p := v[i]
		if p.z < 0.10 or n[i].z < 0.1:
			continue
		var d := (Vector2(p.x, p.y) - c) / r
		if d.length() > 1.25 and d.length() < 1.75:
			var coul := im.get_pixelv(Vector2i((uv[i] * t).clamp(Vector2.ZERO, Vector2.ONE * (t - 1))))
			if coul.get_luminance() > 0.55:
				tour.append([Vector2(p.x, p.y), coul])
	print("peau autour : ", tour.size(), " points")
	if tour.size() < 12:
		return
	var points := 0
	for k in range(0, idx.size(), 3):
		var p0 := v[idx[k]]
		if p0.z < 0.10 or absf(p0.x - c.x) > r.x * 1.4 or absf(p0.y - c.y) > r.y * 1.4 or n[idx[k]].z < 0.1:
			continue
		var u0 := uv[idx[k]] * t
		var u1 := uv[idx[k + 1]] * t
		var u2 := uv[idx[k + 2]] * t
		var bas := u0.min(u1).min(u2).floor()
		var haut := u0.max(u1).max(u2).ceil()
		if (haut - bas).length() > 80.0:
			continue
		for y in range(int(bas.y) - 1, int(haut.y) + 2):
			for x in range(int(bas.x) - 1, int(haut.x) + 2):
				if x < 0 or y < 0 or x >= t or y >= t:
					continue
				var b := Geometry2D.get_closest_point_to_segment(Vector2(x, y), u0, u1)
				if not Geometry2D.point_is_inside_triangle(Vector2(x, y), u0, u1, u2) and b.distance_to(Vector2(x, y)) > 1.5:
					continue
				var d := (Vector2(p0.x, p0.y) - c) / r
				var f := smoothstep(1.25, 0.9, d.length())
				if f <= 0.0:
					continue
				var somme := Color(0, 0, 0)
				var poids := 0.0
				for q: Array in tour:
					var w := 1.0 / (pow((q[0] as Vector2).distance_to(Vector2(p0.x, p0.y)) * 100.0, 3.0) + 0.02)
					somme += (q[1] as Color) * w
					poids += w
				var peau := somme / poids
				var ici := im.get_pixel(x, y)
				im.set_pixel(x, y, ici.lerp(Color(peau.r, peau.g, peau.b), f))
				points += 1
	print("joue nettoyée : ", points, " points d'image")
	im.save_png(D + "niham_peau.png")
