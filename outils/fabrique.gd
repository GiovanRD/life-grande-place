class_name Fabrique
extends RefCounted
## Atelier de construction : fabrique les maillages du décor (murs percés d'arcs, moulures, colonnes, voiles…),
## note les lumières qu'on y accroche, puis calcule l'éclairage de chaque sommet une fois pour toutes.
## Le jeu ne fait que relire le résultat (decor/*.res) : c'est ce qui le rend léger.

class Surface:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()      # réglage libre selon la matière (x : lueur propre, y : hasard)
	var clarte := PackedFloat32Array()   # multiplie la lumière calculée (ombre au cœur des arbres)
	var idx := PackedInt32Array()

var surfaces := {}                       # "section/matiere" -> Surface
var section := "divers"
var pose := Transform3D.IDENTITY
var courbure := Callable()               # plie ce qu'on construit (viaducs) : Vector3 -> Vector3, après la pose
var lueur_propre := 1.0
var lueurs: Array[Dictionary] = []       # petites ampoules visibles : p, t (taille), c (couleur)
var lampes: Array[Dictionary] = []       # lumières comptées dans l'éclairage : p, c, r (portée), ombre


func surface(matiere: String) -> Surface:
	var cle := section + "/" + matiere
	if not surfaces.has(cle):
		surfaces[cle] = Surface.new()
	return surfaces[cle]


func place(p: Vector3) -> Vector3:
	var q := pose * p
	return courbure.call(q) if courbure.is_valid() else q


func _normale(p: Vector3, n: Vector3) -> Vector3:
	return (place(p + n * 0.02) - place(p)).normalized()


func sommet(s: Surface, p: Vector3, n: Vector3, uv: Vector2) -> int:
	s.v.append(place(p))
	s.n.append(_normale(p, n))
	s.uv.append(uv)
	s.uv2.append(Vector2(lueur_propre, 0))
	s.clarte.append(1.0)
	return s.v.size() - 1


## Quatre sommets déjà posés ; le sens est choisi d'après leur normale.
func carre(s: Surface, a: int, b: int, c: int, d: int) -> void:
	var face := (s.v[c] - s.v[a]).cross(s.v[d] - s.v[b])
	if face.dot(s.n[a] + s.n[b] + s.n[c] + s.n[d]) > 0.0:       # Godot : la face visible tourne dans le sens horaire
		s.idx.append_array([a, c, b, a, d, c])
	else:
		s.idx.append_array([a, b, c, a, c, d])


## Panneau plat a-b-c-d, découpé tous les `pas` mètres (l'éclairage se calcule aux sommets).
func pan(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, pas := 1.0) -> void:
	var s := surface(m)
	var nu := clampi(ceili(maxf(a.distance_to(b), d.distance_to(c)) / pas), 1, 60)
	var nv := clampi(ceili(maxf(a.distance_to(d), b.distance_to(c)) / pas), 1, 60)
	var debut := s.v.size()
	var eu := (b - a).normalized()
	var ev := n.cross(eu).normalized()
	for j in nv + 1:
		for i in nu + 1:
			var p := a.lerp(b, float(i) / nu).lerp(d.lerp(c, float(i) / nu), float(j) / nv)
			sommet(s, p, n, Vector2(p.dot(eu), -p.dot(ev)))
	for j in nv:
		for i in nu:
			var k := debut + j * (nu + 1) + i
			carre(s, k, k + 1, k + nu + 2, k + nu + 1)


func boite(m: String, c: Vector3, t: Vector3, pas := 1.2, dessous := false) -> void:
	var h := t * 0.5
	for axe in 3:
		for cote: float in [-1.0, 1.0]:
			if axe == 1 and cote < 0.0 and not dessous:
				continue
			var n := Vector3.ZERO
			n[axe] = cote
			var u := Vector3.ZERO
			u[(axe + 1) % 3 if axe != 0 else 2] = 1.0
			if axe == 1:
				u = Vector3(1, 0, 0)
			elif axe == 2:
				u = Vector3(1, 0, 0)
			var w := n.cross(u).abs()
			var o := c + n * h
			var du := u * h
			var dw := w * h
			pan(m, o - du - dw, o + du - dw, o + du + dw, o - du + dw, n, pas)


## Grille libre : f(u, v) avec u et v de 0 à 1. La face visible est celle qui regarde vers `vers`.
## `d_un_bloc` : toutes les mailles regardent du même côté, même sur un relief très bosselé (sinon il s'y fait des trous).
func nappe(m: String, f: Callable, nu: int, nv: int, echelle: Vector2, vers: Vector3, d_un_bloc := false) -> void:
	var s := surface(m)
	var debut := s.v.size()
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			var du: Vector3 = f.call(minf(u + 0.004, 1.0), v) - f.call(maxf(u - 0.004, 0.0), v)
			var dv: Vector3 = f.call(u, minf(v + 0.004, 1.0)) - f.call(u, maxf(v - 0.004, 0.0))
			var n := du.cross(dv).normalized()
			if n == Vector3.ZERO:
				n = vers.normalized()
			elif n.dot(vers) < 0.0:
				n = -n
			sommet(s, f.call(u, v), n, Vector2(u, v) * echelle)
	if d_un_bloc:
		var voix := 0
		for passe in 2:                  # on vote, puis on oriente tout de la même façon
			for j in nv:
				for i in nu:
					var k := debut + j * (nu + 1) + i
					if passe == 0:
						var face := (s.v[k + nu + 2] - s.v[k]).cross(s.v[k + nu + 1] - s.v[k + 1])
						voix += 1 if face.dot(vers) > 0.0 else -1
					elif voix > 0:
						s.idx.append_array([k, k + nu + 2, k + 1, k, k + nu + 1, k + nu + 2])
					else:
						s.idx.append_array([k, k + 1, k + nu + 2, k, k + nu + 2, k + nu + 1])
		return
	for j in nv:
		for i in nu:
			var k := debut + j * (nu + 1) + i
			carre(s, k, k + 1, k + nu + 2, k + nu + 1)


## Pièce tournée autour de l'axe Y : profil = (rayon, hauteur) de bas en haut. `lisse` adoucit le profil.
func tour(m: String, centre: Vector3, profil: PackedVector2Array, cotes := 24, lisse := false, a0 := 0.0, a1 := TAU) -> void:
	var s := surface(m)
	var normales := PackedVector2Array()
	for i in profil.size() - 1:
		var d := profil[i + 1] - profil[i]
		normales.append(Vector2(d.y, -d.x).normalized())
	var long := 0.0
	for i in profil.size() - 1:
		var p := profil[i]
		var q := profil[i + 1]
		var np := normales[i]
		var nq := normales[i]
		if lisse:
			np = (normales[maxi(i - 1, 0)] + normales[i]).normalized()
			nq = (normales[i] + normales[mini(i + 1, normales.size() - 1)]).normalized()
		var rmax := maxf(p.x, q.x)
		var debut := s.v.size()
		for k in cotes + 1:
			var a := lerpf(a0, a1, float(k) / cotes)
			var dir := Vector3(sin(a), 0, cos(a))
			sommet(s, centre + dir * p.x + Vector3.UP * p.y, dir * np.x + Vector3.UP * np.y, Vector2(a * rmax, -long))
			sommet(s, centre + dir * q.x + Vector3.UP * q.y, dir * nq.x + Vector3.UP * nq.y, Vector2(a * rmax, -long - p.distance_to(q)))
		for k in cotes:
			var o := debut + k * 2
			carre(s, o, o + 2, o + 3, o + 1)
		long += p.distance_to(q)


## Moulure : pousse un profil fermé (x : côté, y : vers `haut`) le long d'un chemin.
func moulure(m: String, chemin: PackedVector3Array, profil: PackedVector2Array, haut: Vector3, boucle := false, echelles := PackedFloat32Array()) -> void:
	var s := surface(m)
	var n := chemin.size()
	var cote := PackedVector3Array()
	var dessus := PackedVector3Array()
	var long := PackedFloat32Array([0.0])
	for i in n:
		var av := chemin[(i - 1 + n) % n] if boucle or i > 0 else chemin[0]
		var ap := chemin[(i + 1) % n] if boucle or i < n - 1 else chemin[n - 1]
		var t := (ap - av).normalized()
		var c := t.cross(haut).normalized()
		cote.append(c)
		dessus.append(c.cross(t).normalized())
		if i > 0:
			long.append(long[i - 1] + chemin[i].distance_to(chemin[i - 1]))
	var np := profil.size()
	var v := 0.0
	var centre := Vector2.ZERO
	for q in profil:
		centre += q / np
	for k in np:
		var a := profil[k]
		var b := profil[(k + 1) % np]
		var nn := (b - a).orthogonal().normalized()
		if nn.dot((a + b) * 0.5 - centre) < 0.0:
			nn = -nn
		var debut := s.v.size()
		for i in n:
			var e := echelles[i] if echelles.size() == n else 1.0
			var nor := cote[i] * nn.x + dessus[i] * nn.y
			sommet(s, chemin[i] + (cote[i] * a.x + dessus[i] * a.y) * e, nor, Vector2(long[i], v))
			sommet(s, chemin[i] + (cote[i] * b.x + dessus[i] * b.y) * e, nor, Vector2(long[i], v + a.distance_to(b)))
		for i in (n if boucle else n - 1):
			var o := debut + i * 2
			var o2 := debut + ((i + 1) % n) * 2
			carre(s, o, o2, o2 + 1, o + 1)
		v += a.distance_to(b)


static func rond(r: float, cotes := 6) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in cotes:
		p.append(Vector2.from_angle(TAU * k / cotes) * r)
	return p


static func rect(l: float, h: float, dx := 0.0, dy := 0.0) -> PackedVector2Array:
	return PackedVector2Array([Vector2(dx - l / 2, dy - h / 2), Vector2(dx + l / 2, dy - h / 2), Vector2(dx + l / 2, dy + h / 2), Vector2(dx - l / 2, dy + h / 2)])


# --- Murs percés --------------------------------------------------------------------------------------------------

## Une ouverture : x (centre), l (demi-largeur), b (bas), n (naissance de l'arc), t (flèche de l'arc), ogive.
static func ouverture(x: float, l: float, b: float, n: float, t: float, ogive := false) -> Dictionary:
	return {"x": x, "l": l, "b": b, "n": n, "t": t, "ogive": ogive}


static func arc(o: Dictionary, x: float) -> float:
	var s := clampf(absf(x - o["x"]) / o["l"], 0.0, 1.0)
	var forme := sqrt(maxf(4.0 - (1.0 + s) * (1.0 + s), 0.0)) / sqrt(3.0) if o["ogive"] else sqrt(1.0 - s * s)
	return o["n"] + o["t"] * forme


## Contour de l'ouverture, agrandi de `marge`, du pied gauche au pied droit, dans le plan z.
static func contour(o: Dictionary, marge: float, z: float, pas := 0.6) -> PackedVector3Array:
	var g := o.duplicate()
	g["l"] += marge
	g["t"] += marge
	var p := PackedVector3Array()
	var h: float = o["n"] - o["b"]
	var k := maxi(ceili(h / pas), 1)
	for i in k:
		p.append(Vector3(g["x"] - g["l"], o["b"] + h * i / k, z))
	var na := 16
	for i in na + 1:
		var a := PI * i / na
		var x: float = g["x"] - cos(a) * g["l"]
		p.append(Vector3(x, arc(g, x), z))
	for i in k:
		p.append(Vector3(g["x"] + g["l"], o["n"] - h * (i + 1) / k, z))
	return p


## Mur dans le plan z (face vers +Z), de x0 à x1, du bas à haut(x), percé d'arcs profonds de `ep`.
func mur(m: String, x0: float, x1: float, bas: float, haut: Callable, trous: Array, z: float, ep: float, pas := 1.0) -> void:
	var xs := PackedFloat32Array([x0, x1])
	var nb := ceili((x1 - x0) / pas)
	for i in range(1, nb):
		xs.append(lerpf(x0, x1, float(i) / nb))
	for o: Dictionary in trous:
		for i in 13:
			xs.append(o["x"] - cos(PI * i / 12.0) * o["l"])
	xs.sort()
	var s := surface(m)
	for i in xs.size() - 1:
		var a := xs[i]
		var b := xs[i + 1]
		if b - a < 0.004:
			continue
		var milieu := (a + b) * 0.5
		var bandes: Array[Vector4] = []       # bas gauche, bas droit, haut gauche, haut droit
		var trou := {}
		for o: Dictionary in trous:
			if absf(milieu - o["x"]) < o["l"]:
				trou = o
		if trou.is_empty():
			bandes.append(Vector4(bas, bas, haut.call(a), haut.call(b)))
		else:
			bandes.append(Vector4(arc(trou, a), arc(trou, b), haut.call(a), haut.call(b)))
			if trou["b"] > bas + 0.01:
				bandes.append(Vector4(bas, bas, trou["b"], trou["b"]))
		for q in bandes:
			var nv := maxi(ceili(maxf(q.z - q.x, q.w - q.y) / pas), 1)
			if q.z <= q.x and q.w <= q.y:
				continue
			var debut := s.v.size()
			for j in nv + 1:
				var t := float(j) / nv
				for e in 2:
					var p := Vector3([a, b][e], lerpf([q.x, q.y][e], [q.z, q.w][e], t), z)
					sommet(s, p, Vector3(0, 0, 1), Vector2(p.x, -p.y))
			for j in nv:
				var k := debut + j * 2
				carre(s, k, k + 1, k + 3, k + 2)
	for o: Dictionary in trous:
		var c := contour(o, 0.0, z)
		var debut := s.v.size()
		var long := 0.0
		var np := maxi(ceili(ep / 1.2), 1)
		for i in c.size():
			var t := (c[mini(i + 1, c.size() - 1)] - c[maxi(i - 1, 0)]).normalized()
			var n := Vector3(t.y, -t.x, 0)
			if i > 0:
				long += c[i].distance_to(c[i - 1])
			for j in np + 1:
				sommet(s, c[i] - Vector3(0, 0, ep * j / np), n, Vector2(ep * j / np, long))
		for i in c.size() - 1:
			for j in np:
				var k := debut + i * (np + 1) + j
				carre(s, k, k + 1, k + np + 2, k + np + 1)


## Vitrail derrière une ouverture : l'image couvre tout l'arc. `depuis` : n'en garder que le haut (une porte est dessous).
func vitrail(m: String, o: Dictionary, z: float, lueur := 1.0, depuis := -INF) -> void:
	var s := surface(m)
	var h: float = o["n"] + o["t"] - o["b"]
	var debut := s.v.size()
	var n := 14
	for i in n + 1:
		var x: float = o["x"] + lerpf(-o["l"], o["l"], float(i) / n)
		for j in 2:
			var y: float = maxf(o["b"], depuis) if j == 0 else arc(o, x)
			sommet(s, Vector3(x, y, z), Vector3(0, 0, 1), Vector2(float(i) / n, 1.0 - (y - o["b"]) / h))
			s.uv2[s.uv2.size() - 1] = Vector2(lueur, o["x"])
	for i in n:
		var k := debut + i * 2
		carre(s, k, k + 2, k + 3, k + 1)


# --- Garnitures ------------------------------------------------------------------------------------------------------

## Garde-corps le long d'un chemin : socle, balustres, main courante, dés tous les `trave` mètres.
func balustrade(chemin: PackedVector3Array, haut := 1.05, trave := 2.4, ampoules := true) -> void:
	moulure("marbre", chemin, rect(0.34, 0.16, 0, 0.08), Vector3.UP)
	moulure("marbre", chemin, rect(0.36, 0.14, 0, haut - 0.07), Vector3.UP)
	var long := longueurs(chemin)
	var total := long[long.size() - 1]
	var nd := maxi(roundi(total / trave), 1)
	for i in nd + 1:
		var p := le_long(chemin, long, total * i / nd)
		boite("marbre", p + Vector3(0, haut * 0.55, 0), Vector3(0.42, haut * 1.1, 0.42), 1.2)
		tour("marbre", p + Vector3(0, haut * 1.1, 0), PackedVector2Array([Vector2(0.26, 0), Vector2(0.26, 0.06), Vector2(0.1, 0.12), Vector2(0.17, 0.26), Vector2(0.0, 0.42)]), 6)
		if ampoules:
			ampoule(p + Vector3(0, haut * 1.1 + 0.46, 0), 0.16)
	var nb := int(total / 0.3)
	var profil := PackedVector2Array([Vector2(0.045, 0.16), Vector2(0.095, haut * 0.36), Vector2(0.04, haut * 0.66), Vector2(0.07, haut - 0.14)])
	for i in nb:
		tour("marbre", le_long(chemin, long, total * (i + 0.5) / nb), profil, 5, true)


static func longueurs(c: PackedVector3Array) -> PackedFloat32Array:
	var l := PackedFloat32Array([0.0])
	for i in range(1, c.size()):
		l.append(l[i - 1] + c[i].distance_to(c[i - 1]))
	return l


static func le_long(c: PackedVector3Array, l: PackedFloat32Array, d: float) -> Vector3:
	var i := clampi(l.bsearch(d) - 1, 0, c.size() - 2)
	return c[i].lerp(c[i + 1], clampf((d - l[i]) / maxf(l[i + 1] - l[i], 0.0001), 0.0, 1.0))


func ampoule(p: Vector3, taille := 0.12, couleur := Color(1.0, 0.72, 0.32)) -> void:
	lueurs.append({"p": place(p), "t": taille, "c": couleur})


func lampe(p: Vector3, couleur: Color, portee: float, ombre := false) -> void:
	lampes.append({"p": place(p), "c": couleur, "r": portee, "ombre": ombre})


## Guirlande : des ampoules tous les `pas` mètres ; une sur quatre éclaire la pierre autour.
func guirlande(chemin: PackedVector3Array, pas := 0.45, taille := 0.11, force := 1.0) -> void:
	var l := longueurs(chemin)
	var total := l[l.size() - 1]
	var n := maxi(int(total / pas), 1)
	for i in n + 1:
		var p := le_long(chemin, l, total * i / n)
		ampoule(p, taille * (0.75 + 0.5 * fmod(i * 0.618, 1.0)))
		if i % 4 == 2:
			lampe(p, Color(1.0, 0.52, 0.2) * 0.62 * force, 3.6)


## Étoffe pendue : l'image entière sur un rectangle (le jeu la fait onduler).
func etoffe(haut_gauche: Vector3, haut_droit: Vector3, hauteur: float, n: Vector3) -> void:
	var s := surface("banniere")
	var debut := s.v.size()
	for j in 9:
		for i in 3:
			var p := haut_gauche.lerp(haut_droit, i / 2.0) + Vector3.DOWN * hauteur * j / 8.0
			sommet(s, p, n, Vector2(i / 2.0, j / 8.0))
	for j in 8:
		for i in 2:
			var k := debut + j * 3 + i
			carre(s, k, k + 1, k + 4, k + 3)


# --- Éclairage ---------------------------------------------------------------------------------------------------------

const FORCE_LAMPES := 0.27

## Le couchant du lieu ; ceux-ci sont ceux de la Grande Place.
var vers_soleil := Vector3(0.52, 0.42, 0.74)
var soleil_ := Color(1.05, 0.66, 0.50)
var ciel_haut := Color(0.26, 0.21, 0.50)
var ciel_bas := Color(0.52, 0.27, 0.42)
var rebond := Color(0.24, 0.10, 0.15)          # ce que renvoie le sol
var penombre := Color(0.08, 0.028, 0.055)      # ce qui reste là où le ciel est caché
## Matières qui font de l'ombre, et celles qui laissent passer la lumière.
var ombrantes: Array[String] = ["marbre", "or", "roche", "bois", "toit"]
var feuilles: Array[String] = ["feuillage"]

var _grille := {}


## Un corps physique avec toutes les faces, pour lancer les rayons d'ombre.
func corps() -> StaticBody3D:
	var faces := PackedVector3Array()
	for cle: String in surfaces:
		if cle.get_slice("/", 1) in ombrantes:
			var s: Surface = surfaces[cle]
			for i in s.idx:
				faces.append(s.v[i])
	var forme := ConcavePolygonShape3D.new()
	forme.backface_collision = true
	forme.set_faces(faces)
	var c := CollisionShape3D.new()
	c.shape = forme
	var b := StaticBody3D.new()
	b.add_child(c)
	return b


func preparer_lampes() -> void:
	_grille.clear()
	for l in lampes:
		var r: float = l["r"]
		var p: Vector3 = l["p"]
		var a := ((p - Vector3.ONE * r) / 4.0).floor()
		var b := ((p + Vector3.ONE * r) / 4.0).floor()
		for x in range(int(a.x), int(b.x) + 1):
			for y in range(int(a.y), int(b.y) + 1):
				for z in range(int(a.z), int(b.z) + 1):
					var c := Vector3i(x, y, z)
					if not _grille.has(c):
						_grille[c] = []
					_grille[c].append(l)


func ciel(d: Vector3) -> Color:
	if d.y < 0.0:
		return rebond
	return ciel_bas.lerp(ciel_haut, smoothstep(0.0, 0.65, d.y))


## Lumière reçue par un point : ciel visible, rebonds, soleil couchant, lampes. En lumière linéaire.
func lumiere(espace: PhysicsDirectSpaceState3D, p: Vector3, n: Vector3, feuille := false) -> Color:
	var t := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var b := n.cross(t)
	var o := p + n * 0.05
	var rayon := PhysicsRayQueryParameters3D.new()
	rayon.from = o
	var somme := Color(0, 0, 0)
	var nb := 7 if feuille else 14
	for i in nb:
		var u := (i + 0.5) / nb
		var a := i * 2.399963
		var d := (t * cos(a) * sqrt(u) + b * sin(a) * sqrt(u) + n * sqrt(1.0 - u)).normalized()
		if d.y < -0.02:
			somme += rebond * 0.8
			continue
		rayon.to = o + d * 9.0
		var choc := espace.intersect_ray(rayon)
		if choc.is_empty():
			somme += ciel(d)
		else:
			var dist: float = o.distance_to(choc["position"])
			somme += penombre.lerp(ciel(d), 0.45 * smoothstep(0.8, 9.0, dist))
	somme /= nb
	var soleil := maxf(n.dot(vers_soleil.normalized()), 0.35 if feuille else 0.0)
	if soleil > 0.0:
		rayon.to = o + vers_soleil.normalized() * 60.0
		if espace.intersect_ray(rayon).is_empty():
			somme += soleil_ * soleil * 0.85
	for l: Dictionary in _grille.get(Vector3i((p / 4.0).floor()), []):
		var v: Vector3 = l["p"] - p
		var r: float = l["r"]
		var dist := v.length()
		if dist > r or dist < 0.001:
			continue
		var face := (n.dot(v / dist) + 0.35) / 1.35
		if face <= 0.0:
			continue
		if l["ombre"]:
			rayon.to = l["p"]
			if not espace.intersect_ray(rayon).is_empty():
				continue
		var x := 1.0 - dist / r
		somme += (l["c"] as Color) * Color(1.0, 1.0, 1.45) * FORCE_LAMPES * face * x * x / (0.25 + dist * dist * 0.18)
	return somme


## Le maillage prêt à enregistrer. La couleur des sommets contient la racine de (lumière / 4).
## `repere` : ramène l'objet dans son propre repère, une fois éclairé à sa place dans le monde.
func maillage(cle: String, espace: PhysicsDirectSpaceState3D, repere := Transform3D.IDENTITY) -> ArrayMesh:
	var s: Surface = surfaces[cle]
	var couleurs := PackedColorArray()
	couleurs.resize(s.v.size())
	var vus := {}
	var feuille := cle.get_slice("/", 1) in feuilles
	for i in s.v.size():
		var k := [s.v[i].snapped(Vector3.ONE * 0.02), s.n[i].snapped(Vector3.ONE * 0.1)]
		if not vus.has(k):
			var c := lumiere(espace, s.v[i], s.n[i], feuille)
			vus[k] = Color(sqrt(minf(c.r, 4.0) / 4.0), sqrt(minf(c.g, 4.0) / 4.0), sqrt(minf(c.b, 4.0) / 4.0), 1.0)
		couleurs[i] = (vus[k] as Color) * sqrt(s.clarte[i])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	var chez := repere.affine_inverse()
	t[Mesh.ARRAY_VERTEX] = chez * s.v
	t[Mesh.ARRAY_NORMAL] = Transform3D(chez.basis) * s.n
	t[Mesh.ARRAY_TEX_UV] = s.uv
	t[Mesh.ARRAY_TEX_UV2] = s.uv2
	t[Mesh.ARRAY_COLOR] = couleurs
	t[Mesh.ARRAY_INDEX] = s.idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return m
