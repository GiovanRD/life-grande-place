class_name PlanViperia
## Le plan de la Forêt de Vipéria : où se trouve chaque chose. Relevé sur reference/viperia.webp (1280 x 720), dont on a
## déduit la caméra : 1,30 m au-dessus du pavé, champ vertical 50°, l'horizon à 395 pixels du haut.
##
## Repère : le chaudron est à l'origine, on arrive de +Z par les pierres du gué. Le pavé est à y = 0.

const CAMERA_DEPART := Vector3(-0.66, 1.30, 6.2)
const CAMERA_TANGAGE := 2.6          # degrés : elle regarde un peu vers le haut
const CAMERA_CHAMP := 50.0
const JOUEUR_DEPART := Vector3(-0.75, 0.05, 8.3)       # derrière la caméra du visuel : elle ne le voit pas

const EAU := -0.20                   # la mare
const EAU_HAUTE := 0.24              # le bassin du dessus, derrière le petit ressaut

const ESTRADE_R := 1.40
const ESTRADE_H := 0.27
const CHAUDRON_R := 0.66             # la panse
const CHAUDRON_H := 1.13             # hauteur du bord au-dessus du pavé
const POTION_H := 1.03               # celle du liquide

## Bord du pavé : angle (degrés, 0 = +Z, 90 = +X) et rayon.
const PAVE: Array[Vector2] = [Vector2(-180, 3.3), Vector2(-154, 4.0), Vector2(-125, 3.5), Vector2(-95, 3.0), Vector2(-62, 2.6), Vector2(-30, 2.05), Vector2(0, 1.85), Vector2(35, 1.80), Vector2(70, 1.90), Vector2(105, 2.20), Vector2(145, 2.6)]

## Les trois arches : milieu de chacune, à l'endroit où l'on passe ; elles se suivent en s'éloignant.
const ARCHE := Vector2(-3.40, -4.60)            # celle de l'escalier
const ARCADE_PAS := Vector2(1.35, -1.85)        # d'une arche à la suivante
const TERRASSE_H := 0.95

const ARBRE := Vector2(-5.15, 0.25)             # le grand arbre
const ARBRE_H := 1.05                           # la butte où il pousse

## Passages : la vieille arche qui revient vers la Grande Place, et le portail de Psykoria, contre le mur oublié.
const PORTE_PLACE := Vector2(-3.2, 14.6)
const PORTE_PLACE_LACET := 168.0
const PORTAIL := Vector2(-15.25, -2.30)
const PORTAIL_H := 1.30
const PORTAIL_LACET := 128.0                    # le mur regarde de ce côté (degrés)

## Chutes d'eau : x, z, hauteur du haut, hauteur du bas, largeur, orientation (degrés).
const CASCADES: Array[Array] = [
	[9.1, -15.9, 7.1, 2.75, 2.9, -14.0], [6.75, -12.9, 2.55, 0.24, 2.3, -10.0], [9.5, -9.0, 3.2, -0.20, 1.5, -40.0], [5.3, -8.0, 0.28, -0.20, 2.0, -8.0], [3.3, -7.7, 0.26, -0.20, 0.7, 6.0],
]

## Champignons de lune : x, z, hauteur, largeur du chapeau. Les premiers sont ceux du visuel.
const CHAMPIGNONS: Array[Vector4] = [
	Vector4(-3.55, 1.95, 0.60, 0.44), Vector4(-3.92, 1.98, 0.40, 0.24), Vector4(-3.26, 2.10, 0.32, 0.25), Vector4(-3.42, 2.28, 0.20, 0.15), Vector4(-3.18, 1.86, 0.18, 0.12),
	Vector4(-3.70, -0.70, 0.36, 0.26), Vector4(-3.90, -0.55, 0.20, 0.15), Vector4(-3.46, -0.62, 0.18, 0.14), Vector4(-1.92, 2.66, 0.19, 0.15), Vector4(-1.83, 2.78, 0.22, 0.13), Vector4(-1.76, 2.62, 0.12, 0.10),
	Vector4(10.4, -7.0, 0.62, 0.50), Vector4(10.9, -7.3, 0.44, 0.34), Vector4(9.95, -6.8, 0.34, 0.26), Vector4(11.3, -6.9, 0.50, 0.36), Vector4(3.9, -8.9, 0.50, 0.42), Vector4(4.2, -8.7, 0.30, 0.24), Vector4(1.0, -8.5, 0.36, 0.26), Vector4(5.3, -4.4, 0.24, 0.17), Vector4(5.5, -4.2, 0.17, 0.13),
	Vector4(-2.7, 7.0, 0.42, 0.32), Vector4(-3.0, 7.3, 0.26, 0.20), Vector4(2.3, 9.2, 0.50, 0.38), Vector4(2.6, 8.9, 0.30, 0.22), Vector4(-4.4, 11.0, 0.55, 0.42), Vector4(-4.7, 10.7, 0.30, 0.22), Vector4(-1.5, 13.4, 0.36, 0.28),
	Vector4(-7.0, -8.6, 0.55, 0.42), Vector4(-7.4, -8.9, 0.34, 0.26), Vector4(-9.7, -5.5, 0.62, 0.48), Vector4(-10.1, -5.3, 0.36, 0.26), Vector4(-12.4, -7.3, 0.46, 0.36), Vector4(-12.8, -7.2, 0.28, 0.20), Vector4(-11.6, -2.7, 0.62, 0.48), Vector4(-11.3, -2.4, 0.34, 0.26), Vector4(-15.4, -5.6, 0.50, 0.38),
	Vector4(-3.9, -12.3, 0.48, 0.36), Vector4(-4.2, -12.0, 0.28, 0.20), Vector4(0.9, -14.3, 0.54, 0.42), Vector4(1.2, -14.5, 0.32, 0.24), Vector4(4.6, -14.4, 0.40, 0.30),
]

## Les quatre piliers : x, z, hauteur du chapiteau au-dessus de la terrasse. Le premier est plus près du deuxième (visuel).
const PILIERS: Array[Vector3] = [Vector3(-5.05, -2.35, 2.42), Vector3(-4.075, -3.675, 2.42), Vector3(-2.725, -5.525, 2.42), Vector3(-1.375, -7.375, 1.90)]

## Bougies : x, hauteur du pied, z, hauteur de la cire, rayon.
const BOUGIES: Array[Array] = [
	[-0.95, 0.27, 0.42, 0.34, 0.052], [-0.80, 0.27, 0.62, 0.23, 0.060], [-0.93, 0.27, 0.18, 0.42, 0.045], [-1.10, 0.27, 0.58, 0.13, 0.050], [0.95, 0.42, 0.22, 0.34, 0.050], [0.80, 0.42, 0.34, 0.24, 0.046],
	[0.58, 0.27, 0.86, 0.26, 0.056], [0.40, 0.27, 0.98, 0.12, 0.054], [0.74, 0.27, 0.74, 0.14, 0.048], [-0.55, 0.27, -0.98, 0.26, 0.05], [0.62, 0.27, -0.92, 0.32, 0.05], [0.80, 0.27, -0.78, 0.16, 0.05],
]

## Cristaux d'améthyste : x, hauteur du pied, z, taille.
const CRISTAUX: Array[Vector4] = [
	Vector4(-1.16, 0.24, 0.10, 0.40), Vector4(1.34, 0.10, 0.10, 0.38), Vector4(-6.6, 0.95, -8.0, 0.55), Vector4(-13.4, 1.22, -6.6, 0.85), Vector4(-16.2, 1.25, -4.4, 0.95), Vector4(-13.0, 1.25, -0.9, 0.90), Vector4(4.9, 1.05, -13.9, 0.60), Vector4(3.1, 0.05, 6.4, 0.50), Vector4(-4.5, 0.05, 8.2, 0.55),
]

## Lanternes pendues : point d'accroche, hauteur de la lanterne, longueur de la chaîne.
const LANTERNES: Array[Array] = [
	[Vector3(-3.79, 3.30, 0.60), 0.70, 0.34], [Vector3(-4.76, 3.18, -2.14), 0.46, 0.18], [Vector3(-2.50, 3.10, -5.12), 0.46, 0.18], [Vector3(-1.04, 2.62, -7.14), 0.42, 0.16],
	[Vector3(-3.2, 3.18, 14.6), 0.44, 0.20],
]

## Bancs de pierre moussue : x, z, orientation (degrés), hauteur du sol.
const BANCS: Array[Vector4] = [Vector4(-3.35, 8.7, 78.0, 0.05), Vector4(1.55, 8.1, -112.0, 0.05), Vector4(1.45, -11.35, 118.0, 2.30), Vector4(-11.7, -7.55, 24.0, 1.20)]

const PIERRE_RUNIQUE := Vector4(-3.55, -1.75, 62.0, 1.25)      # x, z, orientation, hauteur
const GRIMOIRES := Vector3(1.75, 0.0, -2.55)                   # le rocher aux livres et aux fioles

const PROMENADES := {
	"Autour du chaudron": [Vector3(-0.35, 0, 2.2), Vector3(-1.9, 0, 0.2), Vector3(-0.4, 0, -2.0), Vector3(1.75, 0, -0.6)],
	"Les ruines et la cascade": [Vector3(-1.6, 0, -3.2), Vector3(-5.0, 0, -5.9), Vector3(-3.4, 0, -10.6), Vector3(2.3, 0, -10.2)],
	"Le mur oublié": [Vector3(-1.6, 0, -3.2), Vector3(-5.0, 0, -5.9), Vector3(-12.4, 0, -4.9)],
}


## Les lucioles : quelques-unes là où le visuel les montre, les autres semées dans la forêt.
static func lucioles() -> Array[Vector3]:
	var r: Array[Vector3] = [devant(76, 188, 4.4), devant(1160, 562, 3.4), devant(1240, 57, 4.4), devant(1161, 75, 5.0), devant(1240, 399, 5.0), devant(438, 683, 3.4), devant(780, 300, 9.0), devant(650, 255, 12.0), devant(708, 246, 12.0), devant(1035, 366, 9.0), devant(905, 240, 12.0), devant(815, 352, 9.0)]
	var alea := RandomNumberGenerator.new()
	alea.seed = 8
	for k in 130:
		var a := alea.randf() * TAU
		var d := 2.5 + 17.0 * alea.randf()
		var p := Vector2(-2.0, -1.0) + Vector2(sin(a), cos(a)) * d
		r.append(Vector3(p.x, terrain(p) + alea.randf_range(0.5, 3.2), p.y))
	return r


## Les bougies posées hors de l'estrade : x, sol, z, hauteur.
static func autres_bougies() -> Array[Vector4]:
	var r: Array[Vector4] = []
	var face := arcade_face()
	var axe := arcade_axe()
	for q: Array in [[0.55, -0.98, 0.95, 0.30], [0.72, -0.92, 0.95, 0.17], [0.60, 0.98, 0.95, 0.24], [1.75, 1.00, 0.30, 0.20], [1.62, -1.04, 0.30, 0.16]]:
		var p := ARCHE + face * float(q[0]) + axe * float(q[1])
		r.append(Vector4(p.x, q[2], p.y, q[3]))
	for q: Vector4 in [Vector4(-14.75, 1.30, -4.05, 0.34), Vector4(-14.62, 1.30, -4.22, 0.20), Vector4(-13.65, 1.28, -1.55, 0.30), Vector4(-13.50, 1.28, -1.72, 0.16), Vector4(-1.55, 0.10, 14.25, 0.26), Vector4(-4.72, 0.10, 14.1, 0.30)]:
		r.append(q)
	return r


## Direction de l'arcade, et celle vers laquelle elle regarde (le chaudron).
static func arcade_axe() -> Vector2:
	return ARCADE_PAS.normalized()


static func arcade_face() -> Vector2:
	var a := arcade_axe()
	return Vector2(-a.y, a.x)


## Rayon du pavé dans une direction (radians).
static func pave(a: float) -> float:
	var d := fposmod(rad_to_deg(a) + 180.0, 360.0) - 180.0
	var n := PAVE.size()
	for i in n:
		var b := PAVE[i]
		var c := PAVE[(i + 1) % n]
		var fin := c.x if i < n - 1 else 180.0
		if d >= b.x and d <= fin:
			var av := PAVE[(i - 1 + n) % n]
			var ap := PAVE[(i + 2) % n]
			return cubic_interpolate(b.y, c.y, av.y, ap.y, (d - b.x) / (fin - b.x))
	return 3.0


## Distance au bord de la mare : négative dans l'eau.
static func mare(p: Vector2) -> float:
	var d := _ovale(p, Vector2(6.4, -2.2), Vector2(5.0, 5.8))
	d = _union(d, _ovale(p, Vector2(0.35, 2.65), Vector2(2.35, 1.75)), 0.9)
	d = _union(d, _ovale(p, Vector2(2.9, 1.2), Vector2(2.2, 1.8)), 0.7)
	return maxf(d, pave(atan2(p.x, p.y)) + 0.10 - p.length())


## Le bassin du haut, au pied de la grande cascade.
static func bassin(p: Vector2) -> float:
	return _ovale(p, Vector2(5.7, -10.4), Vector2(3.4, 2.35))


static func _ovale(p: Vector2, c: Vector2, r: Vector2) -> float:
	return (((p - c) / r).length() - 1.0) * minf(r.x, r.y)


static func _union(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


static func _butte(p: Vector2, a: Vector2, b: Vector2, dedans: float, dehors: float) -> float:
	return smoothstep(dehors, dedans, Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p))


## Hauteur du terrain, hors chemins : buttes, crête entre les ruines et les cascades, gradins de roche, et la forêt qui monte.
static func terrain(p: Vector2) -> float:
	var r := p.distance_to(Vector2(-2.0, -1.0))
	var h := 0.10 + 4.5 * smoothstep(15.0, 46.0, r)
	h += ARBRE_H * smoothstep(3.0, 0.9, p.distance_to(ARBRE)) + 0.35 * _butte(p, Vector2(-4.4, 2.6), Vector2(-3.2, 4.6), 0.3, 2.0)
	# La terrasse des ruines, puis le talus qui la suit vers la droite.
	var derriere := -(p - ARCHE).dot(arcade_face())
	h = maxf(h, TERRASSE_H * smoothstep(-0.75, 0.10, derriere) * smoothstep(3.4, 1.2, p.y))
	h = maxf(h, 2.35 * _butte(p, Vector2(0.7, -9.2), Vector2(2.6, -10.0), 0.9, 3.0))
	# Les gradins de la cascade.
	var c := p - Vector2(7.6, -12.9)
	var recul := -c.y - 0.16 * absf(c.x)
	h = maxf(h, 2.45 * smoothstep(-0.30, 0.55, recul) * smoothstep(-3.6, -2.2, c.x))
	var c2 := p - Vector2(9.1, -15.9)
	h = maxf(h, 7.0 * smoothstep(-0.30, 0.70, -c2.y - 0.12 * absf(c2.x)) * smoothstep(-6.8, -3.4, c2.x))
	var c3 := (p - Vector2(9.5, -9.0)).rotated(deg_to_rad(-40.0))
	h = maxf(h, 3.1 * smoothstep(-0.30, 0.65, -c3.y - 0.10 * absf(c3.x)) * smoothstep(8.0, 2.0, absf(c3.x)))
	h = maxf(h, 1.5 * smoothstep(10.6, 13.0, p.x) * smoothstep(7.0, 0.0, p.y))
	return h


## Le terrain, avec les chemins posés dessus et l'eau creusée dedans.
static func sol(p: Vector2, bandes_: Array[Dictionary]) -> float:
	var h := terrain(p)
	var b := bassin(p)
	if b < 0.9:
		h = lerpf(minf(h, EAU_HAUTE + 0.25), EAU_HAUTE - 0.6, smoothstep(0.35, -0.6, b)) if b < 0.35 else lerpf(minf(h, EAU_HAUTE + 0.25), h, smoothstep(0.35, 0.9, b))
	var m := mare(p)
	h = lerpf(h, EAU - 0.75, smoothstep(0.30, -0.8, m)) if m < 0.30 else lerpf(minf(h, 0.12), h, smoothstep(0.30, 1.3, m))
	var mieux := INF
	var y := 0.0
	for q in bandes_:
		if q["nom"] in ["estrade", "gue"]:
			continue
		var s := LieuEnBandes._sur(q, p)
		var d := Vector2(s.x, s.z).distance_to(p) - float(q["demi"])
		if d < mieux or (d < 0.0 and s.y > y):
			mieux = d
			y = s.y
	if mieux < 1.1:
		h = lerpf(y - 0.03, h, smoothstep(0.05, 1.1, mieux))
	return h


## Le point du monde vu au pixel (px, py) du visuel, à `d` mètres devant la caméra.
static func devant(px: float, py: float, d: float) -> Vector3:
	var focale := 360.0 / tan(deg_to_rad(CAMERA_CHAMP * 0.5))
	var b := Basis.from_euler(Vector3(deg_to_rad(CAMERA_TANGAGE), 0, 0))
	return CAMERA_DEPART + b * Vector3((px - 640.0) / focale, (360.0 - py) / focale, -1.0) * d


## Vers la lune (visuel : 922, 79).
static func vers_lune() -> Vector3:
	return (devant(922.0, 79.0, 1.0) - CAMERA_DEPART).normalized()


# --- Où l'on marche -----------------------------------------------------------------------------------------------------------

## Voir LieuEnBandes. « route » : par où passer sur cette bande, si ce n'est pas par ses points.
static func bandes() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var tour := PackedVector3Array()                       # autour du chaudron, sur l'estrade et le pavé
	for i in 25:
		tour.append(Vector3(sin(TAU * i / 24.0), 0, cos(TAU * i / 24.0)) * 1.52)
	r.append({"nom": "pave", "points": PackedVector3Array([Vector3.ZERO]), "demi": 1.66, "route": tour})
	r.append({"nom": "pave", "points": PackedVector3Array([Vector3(-0.95, 0, -0.70)]), "demi": 2.10, "route": PackedVector3Array([Vector3(-2.3, 0, -0.9)])})
	r.append({"nom": "pave", "points": PackedVector3Array([Vector3(0.30, 0, -0.70)]), "demi": 1.80, "route": PackedVector3Array()})
	r.append({"nom": "pave", "points": PackedVector3Array([Vector3(-1.55, 0, -2.35)]), "demi": 1.35})
	r.append({"nom": "estrade", "points": PackedVector3Array([Vector3(0, ESTRADE_H, 0)]), "demi": ESTRADE_R - 0.03, "route": PackedVector3Array()})
	r.append({"nom": "gue", "points": PackedVector3Array([Vector3(-0.60, 0.05, 5.6), Vector3(-0.50, 0.0, 4.4), Vector3(-0.42, 0.0, 3.4), Vector3(-0.38, 0.0, 2.5), Vector3(-0.35, 0.0, 1.6)]), "demi": 0.55})
	r.append({"nom": "clairiere", "points": PackedVector3Array([Vector3(-0.85, 0.05, 8.3)]), "demi": 3.1})
	r.append({"nom": "sentier", "points": PackedVector3Array([Vector3(-0.60, 0.05, 5.6), Vector3(-0.8, 0.05, 7.0)]), "demi": 0.95})
	r.append({"nom": "sentier", "points": PackedVector3Array([Vector3(-0.9, 0.05, 9.4), Vector3(-1.9, 0.08, 12.0), Vector3(PORTE_PLACE.x, 0.10, PORTE_PLACE.y)]), "demi": 0.95})
	var f := arcade_face()
	var pied := ARCHE + f * 2.05
	var haut := ARCHE + f * 0.40
	r.append({"nom": "escalier", "points": PackedVector3Array([Vector3(pied.x, 0.0, pied.y), Vector3(haut.x, TERRASSE_H, haut.y)]), "demi": 0.72})
	r.append({"nom": "ruines", "points": PackedVector3Array([Vector3(haut.x, TERRASSE_H, haut.y), Vector3(-5.0, TERRASSE_H, -5.9)]), "demi": 0.62})
	r.append({"nom": "ruines", "points": PackedVector3Array([Vector3(-5.0, TERRASSE_H, -5.9)]), "demi": 1.25})
	r.append({"nom": "sentier", "points": PackedVector3Array([Vector3(-5.0, TERRASSE_H, -5.9), Vector3(-6.8, 1.0, -7.1), Vector3(-8.8, 1.08, -7.4), Vector3(-10.8, 1.18, -6.5), Vector3(-12.4, 1.24, -4.9)]), "demi": 0.95})
	r.append({"nom": "mur", "points": PackedVector3Array([Vector3(-12.6, 1.24, -4.7)]), "demi": 2.0})
	r.append({"nom": "portail", "points": PackedVector3Array([Vector3(-12.6, 1.24, -4.7), Vector3(PORTAIL.x, PORTAIL_H, PORTAIL.y)]), "demi": 0.75})
	r.append({"nom": "sentier", "points": PackedVector3Array([Vector3(-5.0, TERRASSE_H, -5.9), Vector3(-5.0, 1.0, -8.5), Vector3(-3.4, 1.15, -10.6), Vector3(-1.2, 1.60, -11.6), Vector3(0.9, 2.20, -11.2), Vector3(2.2, 2.35, -10.3)]), "demi": 0.90})
	r.append({"nom": "belvedere", "points": PackedVector3Array([Vector3(2.2, 2.35, -10.3)]), "demi": 1.35})
	return r
