class_name Plan
## Le plan de la Grande Place : où se trouve chaque chose. Relevé sur reference/visuel.webp (1536 x 768), dont on
## a déduit la caméra : 1,42 m de haut, champ vertical 50°, 2,1 m derrière le personnage, un peu à sa droite.
##
## Repère : la fontaine est à l'origine, le palais est vers -Z, le joueur arrive de +Z. Le sol est à y = 0.

## Vue d'ouverture, celle du visuel.
const CAMERA_DEPART := Vector3(-3.8, 1.42, 21.7)
const CAMERA_LACET := 5.0            # degrés
const CAMERA_TANGAGE := 5.07
const CAMERA_CHAMP := 50.0
const JOUEUR_DEPART := Vector3(-4.29, 0, 19.66)

const AXE_PALAIS := 3.3              # x de la flèche
const Z_TERRASSE := -22.4            # mur de la terrasse, au bord du canal
const Z_FACADE := -25.4
const H_PONT := 6.3                  # tablier des viaducs et terrasse du palais

const FONTAINE_MARCHE := 6.15
const FONTAINE_BASSIN := 5.45
const FONTAINE_ANGLE := -8.0         # le panneau LIFE regarde l'arrivée

## Bord de la place (demi-axes) : côté palais, côté jardin.
const BORD_X := 17.6
const BORD_Z_PALAIS := 18.2
const BORD_Z_JARDIN := 31.0

## Face intérieure des viaducs (courbe de Bézier, du jardin au palais), en (x, z).
const VIADUC_GAUCHE: Array[Vector2] = [Vector2(-25.0, 13.5), Vector2(-25.6, -9.0), Vector2(-18.4, -23.4)]
const VIADUC_DROIT: Array[Vector2] = [Vector2(23.6, 13.5), Vector2(23.4, -9.0), Vector2(17.4, -24.0)]

## Lampadaires : x, z, hauteur, bannière (-1 à gauche, 1 à droite, 0 sans).
const LAMPES: Array[Vector4] = [
	Vector4(-15.2, 8.7, 7.0, -1), Vector4(-16.1, 9.9, 4.2, 0),
	Vector4(14.6, 8.4, 7.0, 1), Vector4(16.6, 1.6, 5.0, 0),
	Vector4(-12.6, 18.6, 5.0, 0), Vector4(12.4, 18.2, 5.0, 0), Vector4(-7.6, 26.0, 7.0, -1), Vector4(7.6, 26.0, 7.0, 0),
]

## Bancs : x, z, orientation (degrés, 0 = regarde vers +Z).
const BANCS: Array[Vector3] = [
	Vector3(-16.0, 6.4, 62), Vector3(-15.6, 0.6, 82), Vector3(-13.6, -7.2, 112), Vector3(-13.2, 12.2, 66),
	Vector3(15.4, 5.0, -78), Vector3(14.4, -7.6, -116), Vector3(13.4, 12.4, -66), Vector3(-5.7, 27.4, 166), Vector3(12.3, 20.2, -118),
]

## Grands arbres mauves : x, z, taille.
const ARBRES: Array[Vector3] = [
	Vector3(-14.8, 19.4, 1.0), Vector3(-20.6, 7.4, 1.0), Vector3(-17.0, 7.0, 0.45),Vector3(-19.4, 13.6, 1.0),
	Vector3(18.4, 8.0, 1.05), Vector3(18.4, -2.4, 0.75), Vector3(16.6, 14.6, 1.0), Vector3(-12.4, 25.4, 1.0), Vector3(14.7, 21.6, 1.0),
	Vector3(-4.6, 31.2, 0.9), Vector3(4.8, 31.4, 0.95),
]

## Massifs fleuris : x, z, demi-longueur, demi-largeur, angle (degrés), hauteur des fleurs.
const MASSIFS: Array[Array] = [
	[-14.4, 3.6, 2.6, 0.8, 84.0, 0.75], [-14.6, -2.6, 2.4, 0.8, 96.0, 0.7], [-12.4, -9.8, 2.2, 0.8, 126.0, 0.7], [-10.4, 12.7, 0.9, 0.7, 70.0, 0.8],
	[14.4, 1.8, 2.6, 0.8, 96.0, 0.75], [12.8, -9.8, 2.2, 0.8, 54.0, 0.7], [11.4, 9.4, 1.4, 0.9, 110.0, 0.95], [-7.2, 18.6, 1.0, 0.75, 30.0, 0.6],
	[-10.6, 25.0, 1.8, 0.8, 60.0, 0.9], [11.6, 15.2, 1.8, 0.8, 120.0, 0.9], [-3.3, 28.6, 1.0, 0.7, 20.0, 0.9], [3.3, 28.6, 1.0, 0.7, -20.0, 0.9],
]

## L'arche fleurie qui mène au Lac au papillon, au bout du jardin (derrière l'arrivée : elle n'est pas sur le visuel).
const PORTAIL := Vector2(0.0, 28.3)

## L'entrée de l'Arcade LIFE, de l'autre côté du jardin : x, z, orientation.
const ARCADE := Vector3(9.55, 23.2, -144.8)

## Celle du Théâtre des Ailes, en face.
const THEATRE := Vector3(-9.10, 22.4, 146.0)

## L'arche à la lune, entre l'arche fleurie et l'arcade : elle mène à la Forêt de Vipéria.
const VIPERIA := Vector3(5.61, 27.20, -148.8)

## Le pont de marbre qui mène au Château LIFE, sous le grand arc du palais : hauteur, demi-largeur, et ses deux bouts (z).
const PONT_H := 0.17
const PONT_DEMI := 1.62
const PONT_Z := Vector2(-22.6, -17.4)

## Motif d'or dans le sol, face au joueur : centre et demi-tailles.
const ROSACE := Vector2(-2.05, 12.7)
const ROSACE_TAILLE := Vector2(1.45, 1.35)

## Papillons géants : position, envergure, lacet et tangage (degrés). Les premiers sont ceux de la fontaine.
const PAPILLONS: Array[Array] = [
	[Vector3(0, 5.0, 0), 2.5, -6.0, 0.0], [Vector3(0.1, 1.95, 5.1), 1.5, -6.0, -12.0],
	[Vector3(-4.95, 2.35, 2.2), 1.75, -30.0, -10.0], [Vector3(4.6, 2.35, 2.7), 1.75, 26.0, -10.0],
	[Vector3(-3.2, 0.82, 4.75), 1.2, -34.0, 0.0], [Vector3(2.35, 0.82, 5.1), 1.2, 22.0, 0.0],
	[Vector3(-3.9, 6.4, -20.6), 1.8, 0.0, 0.0], [Vector3(9.4, 6.4, -20.6), 1.8, 0.0, 0.0],
	[Vector3(0, 3.75, 28.25), 1.5, 180.0, 0.0],
]

const PROMENADES := {
	"Tour de la fontaine": [Vector3(-8.6, 0, 3.0), Vector3(-6.4, 0, -6.4), Vector3(3.2, 0, -8.6), Vector3(8.8, 0, -2.0), Vector3(6.6, 0, 6.6), Vector3(-1.2, 0, 10.6)],
	"Devant le palais": [Vector3(9.8, 0, 3.0), Vector3(8.6, 0, -9.0), Vector3(3.3, 0, -14.6), Vector3(-5.0, 0, -13.2)],
	"Les bancs fleuris": [Vector3(-11.6, 0, 9.0), Vector3(-12.2, 0, 0.8), Vector3(-10.6, 0, -6.0)],
	"L'allée du jardin": [Vector3(3.6, 0, 16.0), Vector3(8.4, 0, 19.6), Vector3(3.0, 0, 25.0), Vector3(-4.4, 0, 24.6), Vector3(-4.29, 0, 19.66)],
}


## Le point du monde vu au pixel (px, py) du visuel, sur le plan vertical z = `z`.
static func ecran(px: float, py: float, z: float) -> Vector3:
	var r := _rayon(px, py)
	return CAMERA_DEPART + r * ((z - CAMERA_DEPART.z) / r.z)


## Le point du monde vu au pixel (px, py) du visuel, à `d` mètres devant la caméra.
static func devant(px: float, py: float, d: float) -> Vector3:
	return CAMERA_DEPART + _rayon(px, py) * d


static func _rayon(px: float, py: float) -> Vector3:
	var focale := 384.0 / tan(deg_to_rad(CAMERA_CHAMP * 0.5))
	var b := Basis.from_euler(Vector3(deg_to_rad(CAMERA_TANGAGE), deg_to_rad(CAMERA_LACET), 0))
	return b * Vector3((px - 768.0) / focale, (384.0 - py) / focale, -1.0)


## Position et direction (vers l'extérieur de la place) sur la face d'un viaduc ; t de 0 (jardin) à 1 (palais).
static func viaduc(points: Array[Vector2], t: float) -> Array[Vector2]:
	var p := points[0].lerp(points[1], t).lerp(points[1].lerp(points[2], t), t)
	var d := (points[1] - points[0]).lerp(points[2] - points[1], t).normalized()
	var dehors := d.orthogonal()
	if dehors.x * p.x < 0.0:
		dehors = -dehors
	return [p, dehors, d]


## Le repère de l'arche à la lune ; +Z regarde le jardin.
static func porte_viperia() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(VIPERIA.z)), Vector3(VIPERIA.x, 0, VIPERIA.y))


## Rayon du bord de la place dans la direction (x, z).
static func dans_la_place(p: Vector2, marge := 0.0) -> bool:
	var rz := (BORD_Z_PALAIS if p.y < 0.0 else BORD_Z_JARDIN) - marge
	return Vector2(p.x / (BORD_X - marge), p.y / rz).length_squared() < 1.0


## Sur le pont du château, ou sous sa porte.
static func sur_le_pont(p: Vector2, marge := 0.0) -> bool:
	return p.y < PONT_Z.y + 0.9 and p.y > PONT_Z.x - 1.7 and absf(p.x - AXE_PALAIS) < PONT_DEMI - marge
