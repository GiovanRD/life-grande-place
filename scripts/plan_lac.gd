class_name PlanLac
## Le plan du Lac au papillon : où se trouve chaque chose. Relevé sur reference/lac.webp (1280 x 720), dont on a déduit
## la caméra : 2,42 m au-dessus de l'eau, champ vertical 50°, l'horizon à 330 pixels du haut.
##
## Repère : la statue est à l'origine, on arrive de +Z sur le ponton. L'eau est à y = 0.

const CAMERA_DEPART := Vector3(-7.1, 2.42, 41.0)
const CAMERA_TANGAGE := -2.2         # degrés
const CAMERA_CHAMP := 50.0
const PONTON_H := 0.30
const ALLEE_H := 0.34
const JOUEUR_DEPART := Vector3(-5.5, ALLEE_H, 41.75)       # derrière la caméra du visuel : elle ne le voit pas

## Rive : angle (degrés, 0 = +Z, 90 = +X) et rayon.
const RIVE: Array[Vector2] = [
	Vector2(-180, 40.0), Vector2(-150, 37.5), Vector2(-120, 33.5), Vector2(-90, 31.0), Vector2(-60, 29.8), Vector2(-35, 31.6), Vector2(-18, 37.6),
	Vector2(-8, 38.2), Vector2(4, 38.4), Vector2(22, 40.0), Vector2(45, 42.0), Vector2(70, 41.0), Vector2(90, 35.6), Vector2(102, 33.2), Vector2(113, 37.6), Vector2(130, 39.0), Vector2(155, 39.4),
]
const ALLEE_RECUL := 3.1             # l'allée fait le tour du lac, à cette distance de l'eau
const ALLEE_DEMI := 1.25

const PONTON: Array[Vector2] = [Vector2(-4.68, 40.91), Vector2(-11.88, 32.91), Vector2(-14.2, 29.2)]
const PONTON_DEMI := 0.95

## Pavillons : x, z, rayon du plancher, côté de l'entrée (degrés). Le premier est celui du visuel.
const PAVILLONS: Array[Vector4] = [Vector4(-16.8, 25.0, 4.2, 28.0), Vector4(-19.4, -30.6, 4.9, 32.0), Vector4(34.4, -14.2, 4.6, 112.0)]
## Hauteur des colonnes et de la coupole de chacun.
const PAVILLONS_HAUT: Array[Vector2] = [Vector2(3.5, 2.15), Vector2(4.4, 2.6), Vector2(4.4, 2.4)]
const PAVILLON_H := 0.50
const PAVILLON_COLONNES := 0.80      # part du rayon où sont les colonnes

const ILE := 9.2                     # rayon de l'île
const ILE_ALLEE := 7.0
const ILE_H := 0.9
const STATUE_H := 6.6                # hauteur du cœur du papillon
const STATUE_AILE := 9.7             # longueur d'une aile

## Contour des ailes droites, relevé sur le visuel (unité : une aile ; y vers le bas), et cadre de leur image.
const AILE_HAUTE: Array[Vector2] = [
	Vector2(0.050, -0.070), Vector2(0.145, -0.222), Vector2(0.228, -0.322), Vector2(0.328, -0.422), Vector2(0.445, -0.513), Vector2(0.578, -0.588), Vector2(0.712, -0.633), Vector2(0.845, -0.660), Vector2(0.953, -0.660), Vector2(1.006, -0.625),
	Vector2(0.996, -0.578), Vector2(0.945, -0.550), Vector2(0.878, -0.510), Vector2(0.812, -0.438), Vector2(0.753, -0.322), Vector2(0.712, -0.213), Vector2(0.653, -0.113), Vector2(0.578, -0.040), Vector2(0.495, -0.004), Vector2(0.378, 0.005), Vector2(0.228, 0.0), Vector2(0.055, -0.006),
]
const AILE_BASSE: Array[Vector2] = [
	Vector2(0.050, 0.016), Vector2(0.228, 0.008), Vector2(0.378, 0.022), Vector2(0.462, 0.055), Vector2(0.528, 0.120), Vector2(0.557, 0.203), Vector2(0.537, 0.287), Vector2(0.492, 0.337), Vector2(0.480, 0.378), Vector2(0.507, 0.445),
	Vector2(0.572, 0.520), Vector2(0.498, 0.480), Vector2(0.437, 0.415), Vector2(0.353, 0.407), Vector2(0.278, 0.378), Vector2(0.195, 0.312), Vector2(0.128, 0.220), Vector2(0.080, 0.125), Vector2(0.050, 0.050),
]
const CADRE_HAUTE := Rect2(0.0, -0.70, 1.04, 0.74)
const CADRE_BASSE := Rect2(0.0, -0.03, 0.62, 0.58)

const PONT_A := Vector2(14.6, -7.0)
const PONT_B := Vector2(32.6, -7.0)
const PONT_FLECHE := 2.4
const PONT_DEMI := 1.25

## Barques : x, z, orientation de la proue (degrés), échelle.
const BARQUES: Array[Vector4] = [Vector4(-8.65, 32.2, 63.0, 0.76), Vector4(9.6, 18.3, 82.0, 0.78), Vector4(-24.0, 2.0, 160.0, 0.8)]

const PISTE := Vector2(3.4, 43.6)    # rond de danse au bord de l'eau, derrière l'arrivée
const PISTE_R := 4.2
const PISTE_H := 0.46
const PORTAIL := Vector2(-9.6, 45.6)
## L'arche à la lune, à l'écart entre les arbres : elle mène à la Forêt de Vipéria. Le lacet : vers où elle regarde (degrés).
const VIPERIA := Vector2(-24.8, 29.3)
const VIPERIA_LACET := 140.0

## Les coins de pêche, des pontons larges posés sur la rive : direction (degrés), et de combien le ponton s'élargit à gauche
## pour le pêcheur du lac. Tous regardent la statue. Leurs noms et leurs poissons sont dans Poissons.
const PECHE: Array[Vector2] = [Vector2(17.0, 1.5), Vector2(78.0, 0.0), Vector2(160.0, 0.0), Vector2(-52.0, 0.0)]
const PECHE_H := 0.36
const PECHE_DEMI := 2.2              # demi-largeur
const PECHE_AVANCE := 2.0            # sur l'eau
const PECHE_ARRIERE := 1.75          # sur la rive, jusqu'à l'allée
const PECHE_PLACES: Array[float] = [0.0, 1.5, -1.5]                  # de côté : la gauche du pêcheur est positive
const PECHE_GARDIEN := 3.0           # la place du pêcheur du lac, au premier coin

## Nénuphars : x, z, taille, fleur ou non.
const LOTUS: Array[Vector4] = [
	Vector4(-6.0, 35.70, 0.24, 1), Vector4(-6.42, 35.92, 0.22, 0), Vector4(-5.55, 35.80, 0.22, 0), Vector4(-5.85, 36.15, 0.20, 0), Vector4(-6.3, 35.45, 0.20, 0), Vector4(-5.65, 35.45, 0.20, 0),
	Vector4(-3.98, 33.95, 0.25, 1), Vector4(-3.35, 33.55, 0.27, 1), Vector4(-2.82, 34.1, 0.22, 1), Vector4(-1.9, 33.9, 0.21, 1), Vector4(-4.45, 34.05, 0.26, 0), Vector4(-3.95, 34.35, 0.28, 0), Vector4(-3.05, 33.95, 0.25, 0), Vector4(-2.35, 33.55, 0.26, 0),
	Vector4(-1.6, 34.35, 0.24, 0), Vector4(-2.95, 33.15, 0.26, 0), Vector4(-2.25, 34.2, 0.24, 0), Vector4(-3.6, 34.75, 0.24, 0), Vector4(-22.6, 14.6, 0.34, 1), Vector4(-23.4, 13.6, 0.32, 0), Vector4(-22.0, 13.5, 0.3, 0), Vector4(-23.6, 15.0, 0.3, 1),
	Vector4(18.0, 28.0, 0.36, 1), Vector4(17.0, 28.8, 0.32, 0), Vector4(18.8, 27.0, 0.34, 1), Vector4(19.2, 28.3, 0.3, 0), Vector4(5.0, 35.6, 0.34, 1), Vector4(5.8, 35.0, 0.3, 0), Vector4(4.3, 35.0, 0.3, 1),
	Vector4(-10.5, -27.0, 0.36, 1), Vector4(-9.6, -27.8, 0.32, 0), Vector4(27.0, -15.6, 0.34, 1), Vector4(26.2, -16.6, 0.3, 0),
]

## Grandes lanternes au papillon : x, z, hauteur du sol, taille. Les premières sont celles du visuel.
const LANTERNES: Array[Vector4] = [
	Vector4(-7.94, 36.26, PONTON_H, 0.90), Vector4(-10.70, 35.30, PONTON_H, 0.82), Vector4(-12.0, 31.6, PONTON_H, 0.74), Vector4(-12.35, 33.35, PONTON_H, 0.66), Vector4(-13.8, 31.75, PONTON_H, 0.74), Vector4(-8.98, 34.7, PONTON_H, 0.32), Vector4(-10.14, 33.2, PONTON_H, 0.35),
	Vector4(-13.75, 27.5, PAVILLON_H, 0.70), Vector4(-15.7, 28.5, PAVILLON_H, 0.60),
	Vector4(-3.4, 40.1, ALLEE_H, 0.6), Vector4(7.9, 41.4, ALLEE_H, 0.7), Vector4(-0.8, 45.4, ALLEE_H, 0.7), Vector4(-11.6, 44.2, ALLEE_H, 0.7), Vector4(-7.4, 45.6, ALLEE_H, 0.7),
]

## Papillons d'or : position, envergure, lacet et tangage (degrés). Pavillon, pont, proues, îlot.
const PAPILLONS: Array[Array] = [
	[Vector3(-16.75, 7.25, 25.0), 1.75, 28.0, -6.0], [Vector3(-14.0, 5.02, 28.45), 1.4, 28.0, -10.0], [Vector3(23.6, 4.35, -5.55), 2.3, 0.0, 0.0],
	[Vector3(-7.18, 0.44, 33.50), 0.60, -10.0, 16.0], [Vector3(11.25, 0.44, 18.86), 0.60, 10.0, 16.0], [Vector3(-9.6, 3.55, 45.6), 1.5, 158.0, 0.0],
]

## Arbres proches : x, z, taille, glycine (1) ou grand feuillage (0).
const ARBRES: Array[Vector4] = [
	Vector4(-15.6, 37.6, 1.05, 1), Vector4(1.3, 39.7, 0.9, 0), Vector4(-22.6, 32.4, 1.0, 1), Vector4(-26.6, 25.6, 1.35, 0), Vector4(-31.4, 17.0, 1.5, 0), Vector4(-37.4, 5.0, 1.5, 0), Vector4(-37.4, -8.0, 1.3, 1), Vector4(-34.4, -21.6, 2.5, 0),
	Vector4(-29.6, -38.8, 2.1, 0), Vector4(-13.0, -47.4, 2.1, 0), Vector4(3.0, -48.8, 1.7, 0), Vector4(17.0, -47.0, 1.8, 0), Vector4(33.0, -39.0, 1.8, 0), Vector4(44.6, -27.4, 2.2, 0), Vector4(46.6, -9.6, 1.8, 0), Vector4(42.6, 1.4, 1.35, 0),
	Vector4(48.4, 14.0, 1.4, 1), Vector4(43.6, 29.0, 1.4, 0), Vector4(32.0, 41.0, 1.3, 1), Vector4(18.2, 47.4, 1.35, 0), Vector4(9.6, 50.0, 1.0, 1), Vector4(-3.0, 51.4, 1.3, 0), Vector4(-17.6, 46.6, 1.2, 0),
]

const PROMENADES := {
	"Tour du lac": [Vector3(-33.0, 0, 6.0), Vector3(-24.0, 0, -34.0), Vector3(20.0, 0, -38.0), Vector3(43.0, 0, 10.0), Vector3(20.0, 0, 38.0), Vector3(-4.0, 0, 41.0)],
	"Jusqu'à la statue": [Vector3(32.0, 0, -7.0), Vector3(15.0, 0, -7.0), Vector3(0.0, 0, 7.0)],
	"Le pavillon fleuri": [Vector3(-11.88, 0, 32.91), Vector3(-15.6, 0, 26.6)],
	"La piste de danse": [Vector3(3.4, 0, 43.6)],
	"L'arche de Vipéria": [Vector3(-23.4, 0, 27.6)],
}


## Rayon de la rive dans une direction (radians).
static func rive(a: float) -> float:
	var d := fposmod(rad_to_deg(a) + 180.0, 360.0) - 180.0
	var n := RIVE.size()
	for i in n:
		var b := RIVE[i]
		var c := RIVE[(i + 1) % n]
		var fin := c.x if i < n - 1 else 180.0
		if d >= b.x and d <= fin:
			var av := RIVE[(i - 1 + n) % n]
			var ap := RIVE[(i + 2) % n]
			return cubic_interpolate(b.y, c.y, av.y, ap.y, (d - b.x) / (fin - b.x))
	return 38.0


static func sur_la_rive(a: float, plus := 0.0) -> Vector2:
	return Vector2(sin(a), cos(a)) * (rive(a) + plus)


## Hauteur du terrain (hors ponton, pont et pavillons) dans la direction `a`, à une distance `e` de l'eau.
static func terrain(a: float, e: float) -> float:
	if e < 0.0:
		return maxf(e * 0.45, -1.4)
	var plat := ALLEE_H * smoothstep(0.0, 1.5, e)
	# Au loin, le sol monte : doucement côté arrivée, en collines derrière la statue et vers le château.
	var chateau := pow(maxf(cos(a - deg_to_rad(140.0)), 0.0), 3.0)
	var fond := smoothstep(-0.35, -0.95, cos(a))
	return plat + smoothstep(6.0, 34.0, e) * (1.2 + 2.4 * fond) + smoothstep(26.0, 100.0, e) * (3.0 + 3.0 * fond + 15.0 * chateau)


## Le repère d'un coin de pêche : l'origine est au bord de l'eau (y = 0), +Z va vers le large, +X est la gauche du pêcheur.
static func peche(i: int) -> Transform3D:
	var a := deg_to_rad(PECHE[i].x)
	var p := sur_la_rive(a)
	return Transform3D(Basis(Vector3.UP, a + PI), Vector3(p.x, 0, p.y))


## Où se tient un pêcheur, face au large.
static func place_de_peche(i: int, cote: float) -> Vector3:
	return peche(i) * Vector3(cote, PECHE_H, PECHE_AVANCE - 0.55)


## D'où part, sur l'allée, le sentier de l'arche à la lune.
static func vers_viperia() -> Vector2:
	return sur_la_rive(atan2(VIPERIA.x, VIPERIA.y) + 0.012, ALLEE_RECUL)


## Le tablier du pont : hauteur à la fraction t (0 côté île, 1 côté rive).
static func pont(t: float) -> float:
	return lerpf(ILE_H, ALLEE_H, t) + PONT_FLECHE * sin(PI * t)


## Le point du monde vu au pixel (px, py) du visuel, à `d` mètres devant la caméra.
static func devant(px: float, py: float, d: float) -> Vector3:
	var focale := 360.0 / tan(deg_to_rad(CAMERA_CHAMP * 0.5))
	var b := Basis.from_euler(Vector3(deg_to_rad(CAMERA_TANGAGE), 0, 0))
	return CAMERA_DEPART + b * Vector3((px - 640.0) / focale, (360.0 - py) / focale, -1.0) * d


# --- Où l'on marche -----------------------------------------------------------------------------------------------------------

## Les endroits où l'on marche : des bandes le long d'un chemin (points, demi-largeur) et des ronds (un seul point).
static func bandes() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var tour := PackedVector3Array()
	for i in 97:
		var p := sur_la_rive(TAU * i / 96.0, ALLEE_RECUL)
		tour.append(Vector3(p.x, ALLEE_H, p.y))
	r.append({"nom": "allee", "points": tour, "demi": ALLEE_DEMI})
	r.append({"nom": "ponton", "points": PackedVector3Array([_h(PONTON[0], PONTON_H), _h(PONTON[1], PONTON_H), _h(PONTON[2], PONTON_H)]), "demi": PONTON_DEMI - 0.1})
	r.append({"nom": "acces", "points": PackedVector3Array([_h(PONTON[0], PONTON_H), _h(sur_la_rive(deg_to_rad(-6.0), ALLEE_RECUL), ALLEE_H)]), "demi": 0.95})
	for p in PAVILLONS:
		var c := Vector2(p.x, p.y)
		r.append({"nom": "pavillon", "points": PackedVector3Array([_h(c, PAVILLON_H)]), "demi": p.z})
		var gradin := PackedVector3Array()          # la marche basse fait tout le tour ; elle touche l'allée
		for i in 25:
			gradin.append(_h(c + Vector2(sin(TAU * i / 24.0), cos(TAU * i / 24.0)) * (p.z + 0.52), PONTON_H))
		r.append({"nom": "gradin", "points": gradin, "demi": 0.55})
	var tablier := PackedVector3Array()
	for i in 25:
		tablier.append(_h(PONT_A.lerp(PONT_B, i / 24.0), pont(i / 24.0)))
	tablier.append(_h(sur_la_rive(deg_to_rad(101.5), ALLEE_RECUL), ALLEE_H))
	r.append({"nom": "pont", "points": tablier, "demi": PONT_DEMI - 0.25})
	r.append({"nom": "digue", "points": PackedVector3Array([_h(Vector2(5.8, -3.9), ILE_H), _h(Vector2(10.2, -5.9), ILE_H), _h(PONT_A, ILE_H)]), "demi": 0.95})
	var ile := PackedVector3Array()
	for i in 41:
		var a := TAU * i / 40.0
		ile.append(Vector3(sin(a) * ILE_ALLEE, ILE_H, cos(a) * ILE_ALLEE))
	r.append({"nom": "ile", "points": ile, "demi": 0.8})
	r.append({"nom": "piste", "points": PackedVector3Array([_h(PISTE, PISTE_H)]), "demi": PISTE_R - 0.3})
	r.append({"nom": "acces", "points": PackedVector3Array([_h(PORTAIL, ALLEE_H), _h(sur_la_rive(deg_to_rad(-11.0), ALLEE_RECUL), ALLEE_H)]), "demi": 1.1})
	r.append({"nom": "acces", "points": PackedVector3Array([_h(VIPERIA, ALLEE_H), _h(vers_viperia(), ALLEE_H)]), "demi": 0.95})
	for i in PECHE.size():                      # des planches côte à côte : le bout du ponton est droit
		var repere := peche(i)
		var large := PECHE_DEMI + PECHE[i].y
		for k in 5 + int(PECHE[i].y / 0.75):
			var x := large - 0.70 - 0.75 * k
			r.append({"nom": "peche", "points": PackedVector3Array([repere * Vector3(x, ALLEE_H, -2.7), repere * Vector3(x, PECHE_H, -PECHE_ARRIERE), repere * Vector3(x, PECHE_H, PECHE_AVANCE - 0.95)]), "demi": 0.5})
	return r


static func _h(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)
