class_name PlanCasino
## Le plan du Casino LIFE : où se trouve chaque chose. Relevé sur reference/casino.webp (1280 x 720), dont on a déduit la
## caméra : 1,62 m de haut, champ vertical 50°, un peu plongeante, droit devant les portes d'or.
##
## Repère : le tapis rouge est sur l'axe x = 0, les portes d'or vers -Z, l'arrivée (portail de la Grande Place) vers +Z.

const CAMERA_DEPART := Vector3(-0.2, 1.62, 13.5)
const CAMERA_TANGAGE := -5.6
const CAMERA_CHAMP := 50.0
const JOUEUR_DEPART := Vector3(0.35, 0, 11.3)

## La grande salle : un ovale un peu carré, coupé au fond par le mur de l'arche.
const SALLE := Vector2(0.0, 4.5)
const SALLE_A := 9.8
const SALLE_B := 15.4
const FORME := 2.6
const MUR_FOND := -8.6
const SOFFITE := 5.7
const COUPOLE_A := 7.2
const COUPOLE_B := 11.0
const COUPOLE_H := 9.2
const ARCHE_R := 5.15

## Les portes d'or, le couloir et le salon de poker.
const PORTE_Z := -12.0
const PORTE_DEMI := 2.1
const PORTE_H := 3.65
const COULOIR_Z := -17.2
const COULOIR_DEMI := 2.35
const SALON := Vector2(0.0, -21.8)
const SALON_R := 5.7
const SALON_H := 4.6

const PORTAIL := Vector2(0.0, 18.6)

const COLONNES: Array[Vector2] = [
	Vector2(-6.5, -6.4), Vector2(6.5, -6.4), Vector2(-7.7, 4.0), Vector2(8.2, 11.6),
	Vector2(-7.4, 11.6), Vector2(-4.6, 17.2), Vector2(4.6, 17.2),
]

const TAPIS_DEMI := 1.32
const TAPIS_BOUT := 8.1

const ENSEIGNE := Vector3(0.0, 4.95, -6.3)
const ENSEIGNE_TAILLE := Vector2(7.3, 3.1)
const LUSTRE := Vector3(0.1, 5.1, 0.0)

## Tables : centre, demi-axes, places (degrés autour de la table, 0 vers +Z, 90 vers +X), place du croupier. `debout` : on
## joue sans chaise.
const TABLES: Array[Dictionary] = [
	{"jeu": "blackjack", "nom": "Blackjack", "x": -1.9, "z": 10.95, "a": 1.2, "b": 0.95, "places": [35, 82, 128, 166, 206], "croupier": 270},
	{"jeu": "roulette", "nom": "Roulette", "x": -3.4, "z": 6.2, "a": 1.5, "b": 1.02, "forme": 3.6, "places": [322, 0, 38, 90, 142, 180], "croupier": 225},
	{"jeu": "baccara", "nom": "Baccara", "x": 4.6, "z": 13.4, "a": 1.5, "b": 0.92, "places": [285, 315, 342, 18, 45, 75], "croupier": 180},
	{"jeu": "des", "nom": "Les trois dés", "x": -4.9, "z": 14.7, "a": 1.55, "b": 0.85, "places": [290, 322, 345, 15, 38, 70], "croupier": 180, "debout": true},
	{"jeu": "poker", "nom": "Poker Texas", "x": 0.0, "z": -21.8, "a": 1.5, "b": 0.95, "places": [40, 85, 128, 232, 275, 320], "croupier": 180},
	{"jeu": "roue", "nom": "Roue de la fortune", "x": 4.3, "z": -7.0, "a": 0.95, "b": 0.45, "places": [300, 330, 0, 30, 60], "croupier": 285, "debout": true, "lacet": -26.0, "recul": 1.5},
]
const TABLE_H := 0.80

const ROUE_H := 1.68
const ROUE_R := 1.0
## Le cylindre de la roulette, dans le repère de la table.
const CYLINDRE := Vector2(-0.86, 0.0)
const CYLINDRE_R := 0.44

## Machines à sous : x, z, orientation.
const MACHINES: Array[Vector3] = [
	Vector3(4.35, -1.45, -28), Vector3(5.25, -0.85, -32), Vector3(4.78, -2.26, 152), Vector3(5.70, -1.62, 148),
	Vector3(8.55, -2.7, -84), Vector3(8.4, -3.8, -76),
]
const MACHINE_H := 2.35

## Bord avant du comptoir, du fond vers l'arrivée ; mur des bouteilles derrière.
const COMPTOIR: Array[Vector2] = [Vector2(7.0, 2.3), Vector2(5.7, 2.55), Vector2(4.55, 3.4), Vector2(3.95, 5.0), Vector2(3.65, 6.8), Vector2(4.0, 8.3), Vector2(5.2, 9.3), Vector2(6.6, 9.6)]
const COMPTOIR_H := 1.22
const COMPTOIR_FOND := 0.62
const ETAGERES: Array[Vector2] = [Vector2(6.7, 0.7), Vector2(8.0, 1.9), Vector2(8.85, 4.0), Vector2(9.1, 6.4), Vector2(8.8, 8.8)]
const TABOURETS: Array[Vector2] = [Vector2(3.72, 3.75), Vector2(3.18, 4.85), Vector2(3.0, 5.85), Vector2(2.92, 6.85), Vector2(3.18, 8.05)]

const CANAPE := Vector3(-7.0, 0.3, 24.0)
const CASCADE := Vector2(-8.25, -3.2)

## Plantes : x, z, hauteur, genre (0 bananier, 1 palmier, 2 fleurs), rayon du pot (0 : en pleine terre).
const PLANTES: Array[Array] = [
	[-5.85, 6.35, 3.1, 0, 0.40], [-6.7, -3.9, 4.4, 1, 0.44], [-5.0, -5.6, 2.2, 1, 0.34], [-4.6, -7.3, 1.7, 2, 0.34], [-5.4, -7.0, 2.1, 2, 0.36], [-8.6, 1.9, 2.8, 0, 0.0],
	[5.4, -5.6, 1.9, 2, 0.32], [6.9, -1.0, 2.6, 1, 0.38], [6.0, 1.3, 2.0, 1, 0.30], [-8.3, 8.6, 2.8, 0, 0.42], [-7.9, 12.9, 2.6, 1, 0.42], [8.0, 13.8, 2.9, 0, 0.42], [6.9, 10.6, 2.2, 1, 0.36],
	[-2.4, 18.4, 2.0, 2, 0.36], [2.4, 18.4, 2.0, 2, 0.36], [-3.2, 18.0, 2.8, 1, 0.38], [3.2, 18.0, 2.8, 1, 0.38], [-9.0, -1.2, 3.0, 0, 0.0], [-7.0, -5.4, 2.6, 0, 0.0], [-9.0, 4.6, 2.4, 1, 0.38],
]
## Le premier plan du visuel, de part et d'autre de la caméra.
const DEVANT: Array[Array] = [
	[1.98, 10.2, 0.74, 2, 0.17], [2.92, 9.75, 1.95, 2, 0.26], [-1.16, 12.36, 0.92, 2, 0.17], [-1.62, 12.25, 1.02, 2, 0.17],
]
## Lanternes posées au sol : x, z, hauteur.
const LANTERNES: Array[Vector3] = [
	Vector3(-5.0, 7.25, 0.62), Vector3(-4.2, -6.9, 0.56), Vector3(-3.9, -7.5, 0.40), Vector3(3.5, -8.0, 0.44), Vector3(-5.1, 3.0, 0.5), Vector3(6.4, 11.2, 0.6), Vector3(-6.6, 10.4, 0.6), Vector3(-1.9, 18.2, 0.6), Vector3(1.9, 18.2, 0.6),
]

## Papillons de néon : position, envergure, lacet, tangage.
const NEONS: Array[Array] = [
	[Vector3(-7.9, 4.05, -3.5), 1.25, 34.0, 0.0], [Vector3(-8.35, 2.0, -0.6), 1.05, 52.0, 0.0], [Vector3(-6.1, 3.2, -8.30), 0.55, 0.0, 0.0],
	[Vector3(5.95, 3.2, -8.30), 0.55, 0.0, 0.0], [Vector3(7.55, 4.0, -6.0), 1.25, -36.0, 0.0], [Vector3(8.75, 2.75, -1.4), 0.7, -75.0, 0.0],
	[Vector3(-9.1, 2.6, 8.0), 1.0, 90.0, 0.0], [Vector3(9.0, 2.6, 12.9), 1.0, -98.0, 0.0], [Vector3(-7.3, 2.8, 16.2), 0.9, 135.0, 0.0], [Vector3(7.3, 2.8, 16.2), 0.9, -135.0, 0.0],
]
## Papillons d'or incrustés dans le sol : x, z, envergure, angle.
const INCRUSTES: Array[Vector4] = [
	Vector4(0.5, 9.55, 0.78, 0.0), Vector4(1.75, 7.25, 0.72, -12.0), Vector4(2.1, 1.2, 0.8, -8.0), Vector4(-2.2, 2.4, 0.8, 10.0), Vector4(1.9, 12.6, 0.8, 0.0), Vector4(-1.6, 15.6, 0.8, 0.0), Vector4(1.6, -4.6, 0.8, 0.0), Vector4(-2.4, -4.2, 0.8, 0.0),
]

const PROMENADES := {
	"Le bar": [Vector3(2.2, 0, 5.8)],
	"La roue de la fortune": [Vector3(3.3, 0, -4.9)],
	"Les machines à sous": [Vector3(4.3, 0, 0.4)],
	"Le salon de poker": [Vector3(0, 0, -11.0), Vector3(0, 0, -18.4)],
	"La cascade": [Vector3(-5.2, 0, -1.8)],
}


## Un point du contour d'un ovale un peu carré ; `t` en radians, 0 vers +Z.
static func ovale(t: float, a: float, b: float, centre := SALLE) -> Vector2:
	var s := sin(t)
	var c := cos(t)
	return centre + Vector2(a * signf(s) * pow(absf(s), 2.0 / FORME), b * signf(c) * pow(absf(c), 2.0 / FORME))


## Moins de 1 : à l'intérieur de la grande salle, rétrécie de `marge`.
static func part_salle(p: Vector2, marge := 0.0) -> float:
	return pow(pow(absf(p.x - SALLE.x) / (SALLE_A - marge), FORME) + pow(absf(p.y - SALLE.y) / (SALLE_B - marge), FORME), 1.0 / FORME)


static func table(jeu: String) -> Dictionary:
	for t in TABLES:
		if t["jeu"] == jeu:
			return t
	return {}


static func lacet_table(t: Dictionary) -> float:
	return deg_to_rad(t.get("lacet", 0.0))


## Un point du repère d'une table, dans le monde.
static func sur_table(t: Dictionary, p: Vector2) -> Vector2:
	return Vector2(t["x"], t["z"]) + p.rotated(-lacet_table(t))


## Le bord d'une table à l'angle `a` (radians), dans son repère ; `part` : 1 au bord, 0 au milieu.
static func bord_table(t: Dictionary, a: float, part := 1.0) -> Vector2:
	var e := 2.0 / float(t.get("forme", 2.0))
	return Vector2(float(t["a"]) * signf(sin(a)) * pow(absf(sin(a)), e), float(t["b"]) * signf(cos(a)) * pow(absf(cos(a)), e)) * part


## Où se tient celui qui est à l'angle `degres` d'une table : x, z, et l'orientation (degrés) pour la regarder.
static func autour(t: Dictionary, degres: float, recul := -1.0) -> Vector3:
	if recul < 0.0:
		recul = t.get("recul", 0.42 if t.get("debout", false) else 0.46)
	var bord := bord_table(t, deg_to_rad(degres))
	var n := (bord_table(t, deg_to_rad(degres - 1.0)) - bord_table(t, deg_to_rad(degres + 1.0))).orthogonal().normalized()
	if n.dot(bord) < 0.0:
		n = -n
	var p := sur_table(t, bord + n * recul)
	var vers := n.rotated(-lacet_table(t))
	return Vector3(p.x, p.y, rad_to_deg(atan2(-vers.x, -vers.y)))


## Courbe douce du comptoir (ou des étagères) : n points.
static func courbe(points: Array[Vector2], n: int) -> PackedVector2Array:
	var brut := PackedVector2Array()
	for i in points.size() - 1:
		var a := points[maxi(i - 1, 0)]
		var d := points[mini(i + 2, points.size() - 1)]
		for k in 12:
			brut.append(points[i].cubic_interpolate(points[i + 1], a, d, k / 12.0))
	brut.append(points[points.size() - 1])
	var long := PackedFloat32Array([0.0])
	for i in range(1, brut.size()):
		long.append(long[i - 1] + brut[i].distance_to(brut[i - 1]))
	var r := PackedVector2Array()
	for i in n:
		var but := long[long.size() - 1] * i / (n - 1.0)
		var j := clampi(long.bsearch(but) - 1, 0, brut.size() - 2)
		r.append(brut[j].lerp(brut[j + 1], clampf((but - long[j]) / maxf(long[j + 1] - long[j], 0.0001), 0.0, 1.0)))
	return r


## Contour de l'enseigne « Casino LIFE », au centre d'un rectangle de 1 sur 1 (y vers le haut) : un cartouche à festons.
static func enseigne() -> PackedVector2Array:
	var demi: Array[Vector2] = [Vector2(0.0, 0.44), Vector2(0.10, 0.42), Vector2(0.21, 0.36), Vector2(0.285, 0.25), Vector2(0.30, 0.20), Vector2(0.37, 0.24), Vector2(0.44, 0.19), Vector2(0.49, 0.08),
		Vector2(0.495, -0.06), Vector2(0.45, -0.20), Vector2(0.37, -0.26), Vector2(0.30, -0.24), Vector2(0.27, -0.33), Vector2(0.18, -0.385), Vector2(0.08, -0.40), Vector2(0.0, -0.42)]
	var p := PackedVector2Array()
	for q in demi:
		p.append(q)
	for i in range(demi.size() - 2, 0, -1):
		p.append(Vector2(-demi[i].x, demi[i].y))
	return p
