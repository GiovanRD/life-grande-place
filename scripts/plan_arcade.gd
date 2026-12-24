class_name PlanArcade
## Le plan de l'Arcade LIFE : où se trouve chaque chose. Une grande salle de jeux aux angles coupés : au milieu, une allée de marbre
## noir sous une voûte étoilée traversée d'arches de néon ; de chaque côté, des rangées de bornes sur une moquette fluo ; tout au fond,
## les pistes de danse et le mur des records. Les jeux eux-mêmes : JeuxArcade.
##
## Repère : l'allée suit l'axe x = 0, le mur des records est vers -Z, l'arrivée (portail de la Grande Place) vers +Z.

const CAMERA_DEPART := Vector3(-0.1, 1.62, 13.5)
const CAMERA_TANGAGE := -3.4
const CAMERA_CHAMP := 50.0
const JOUEUR_DEPART := Vector3(0.35, 0, 11.3)

## Les murs : un rectangle aux quatre angles coupés.
const DEMI := 10.0
const FOND := -14.0
const ENTREE := 19.9
const ANGLE_COUPE := 1.8
## Le plafond des côtés ; au milieu, la nef et sa voûte.
const PLAFOND := 4.6
const NEF := 3.8
const NEF_H := 5.35
const VOUTE_H := 6.9
## Les arches de néon, le long de la nef.
const ARCHES: Array[float] = [13.6, 10.2, 6.8, 3.4, 0.0, -3.4, -6.8, -10.2, -13.2]

## Le marbre miroir : l'allée, et l'entrée d'un mur à l'autre. Le reste est en moquette.
const ALLEE := 2.25
const SEUIL := 11.5

const PORTAIL := Vector2(0.0, 18.6)

const PILIERS: Array[Vector2] = [
	Vector2(-4.0, 5.55), Vector2(-4.0, -0.62), Vector2(-4.0, -6.55), Vector2(4.05, 1.75), Vector2(4.05, -5.62),
	Vector2(-4.2, 13.2), Vector2(4.2, 13.2), Vector2(-4.2, -11.2), Vector2(4.2, -11.2),
]

const ENSEIGNE := Vector3(0.0, 4.72, 0.35)
const ENSEIGNE_TAILLE := Vector2(6.4, 2.72)

## Le mur des records : le milieu de ses trois écrans, et leur taille (un panneau fait cinq sur quatre).
const RECORDS := Vector3(0.0, 4.55, -13.86)
const RECORDS_LARGE := 2.25
const RECORDS_PAS := 2.42

## Les jeux de la salle : lequel, x, z, et de quel côté il regarde (degrés, 0 vers +Z, 90 vers +X). Le même jeu peut s'y trouver
## plusieurs fois : on y joue alors à plusieurs, côte à côte.
const BORNES: Array[Array] = [
	# Le long de l'allée, à gauche : les pinces, puis deux îlots de bornes, en biais vers l'arrivée.
	["pince", -3.55, 10.35, 56.0], ["pince", -3.55, 8.91, 56.0], ["pince", -3.55, 7.47, 56.0],
	["glouton", -3.40, 4.55, 62.0], ["meteores", -3.40, 3.53, 62.0], ["cristaux", -3.40, 2.51, 62.0], ["chenille", -3.40, 1.49, 62.0], ["memoire", -3.40, 0.47, 62.0],
	["memoire", -4.60, 4.55, -62.0], ["chenille", -4.60, 3.53, -62.0], ["glouton", -4.60, 2.51, -62.0], ["meteores", -4.60, 1.49, -62.0], ["cristaux", -4.60, 0.47, -62.0],
	["cristaux", -3.40, -1.80, 62.0], ["glouton", -3.40, -2.82, 62.0], ["memoire", -3.40, -3.84, 62.0], ["meteores", -3.40, -4.86, 62.0],
	# À droite : les flippers, puis deux bornes.
	["flipper", 3.70, 0.62, -62.0], ["flipper", 3.70, -0.44, -62.0], ["flipper", 3.70, -1.50, -62.0], ["flipper", 3.70, -2.56, -62.0],
	["meteores", 3.40, -3.66, -62.0], ["glouton", 3.40, -4.68, -62.0],
	# Le fond : la glace au milieu, les deux pistes de danse sous le mur des records, des bornes dans les angles.
	["hockey", 0.0, -5.9, 0.0], ["danse", -2.35, -12.85, 0.0], ["danse", 2.35, -12.85, 0.0],
	["chenille", -9.52, -8.70, 84.0], ["cristaux", -9.40, -9.78, 74.0], ["glouton", -9.08, -10.90, 60.0], ["memoire", -8.10, -12.62, 30.0], ["chenille", -7.02, -13.18, 16.0],
	["cristaux", 8.75, -11.95, -50.0], ["meteores", 7.55, -12.98, -26.0],
	# Le long des murs : le bowling et les stands d'adresse.
	["quilles", -9.12, 4.2, 0.0], ["quilles", -7.58, 4.2, 0.0], ["flechettes", -8.50, -2.15, 90.0], ["flechettes", -8.50, -3.70, 90.0], ["taupes", -9.33, -5.75, 90.0],
	["boites", 8.80, -0.72, -90.0], ["panier", 8.55, -2.95, -90.0], ["panier", 8.55, -4.66, -90.0], ["panier", 8.55, -6.37, -90.0], ["rampe", 8.33, -8.05, -90.0], ["rampe", 8.33, -9.30, -90.0],
	["taupes", 6.6, 13.1, -110.0],
]

## Le mur qui ferme les pistes de bowling, derrière les quilles : z, et de quel x à quel x.
const CLOISON := Vector3(-0.78, -10.0, -6.80)
const CLOISON_H := 4.6

## Bord avant du comptoir des lots, du fond vers l'arrivée ; les étagères de peluches derrière.
const COMPTOIR: Array[Vector2] = [Vector2(7.0, 2.3), Vector2(5.7, 2.55), Vector2(4.55, 3.4), Vector2(3.95, 5.0), Vector2(3.65, 6.8), Vector2(4.0, 8.3), Vector2(5.2, 9.3), Vector2(6.6, 9.6)]
const COMPTOIR_H := 1.22
const COMPTOIR_FOND := 0.62
const ETAGERES: Array[Vector2] = [Vector2(6.7, 0.7), Vector2(8.0, 1.9), Vector2(8.85, 4.0), Vector2(9.1, 6.4), Vector2(8.8, 8.8)]
## Le milieu du comptoir et des étagères, côté marchand.
const COMPTOIR_CENTRE := Vector2(7.6, 6.0)

## Le canapé, face aux pistes de bowling.
const CANAPE := Vector3(-7.7, 14.6, 180.0)

## Plantes : x, z, hauteur, genre (0 bananier, 1 palmier, 2 fleurs), rayon du pot.
const PLANTES: Array[Array] = [
	[-2.4, 18.4, 2.0, 2, 0.36], [2.4, 18.4, 2.0, 2, 0.36], [-3.3, 18.0, 2.9, 1, 0.38], [3.3, 18.0, 2.9, 1, 0.38],
	[-9.1, 16.6, 2.8, 0, 0.42], [-5.4, 16.9, 2.6, 1, 0.40], [9.0, 16.4, 2.9, 0, 0.42], [6.2, 17.2, 2.4, 1, 0.38], [9.1, 10.9, 2.6, 1, 0.40],
	[-5.55, -13.35, 2.6, 1, 0.38], [5.5, -13.35, 2.6, 1, 0.38], [0.0, -13.45, 1.7, 2, 0.34], [9.45, 0.95, 2.3, 1, 0.34], [-9.45, -7.2, 2.2, 1, 0.34],
]
## Lanternes posées au sol : x, z, hauteur.
const LANTERNES: Array[Vector3] = [
	Vector3(-1.9, 18.2, 0.6), Vector3(1.9, 18.2, 0.6),
]

## Les néons de la salle : lequel (un mot, un dessin ou un papillon), où, de quel côté il regarde, sa largeur, et la couleur de sa lueur ;
## avant la couleur, « pendu » : accroché au plafond sur une plaque.
const NEONS: Array[Array] = [
	["Rétro", Vector3(-4.0, 3.62, 5.95), 0.0, 1.35, "pendu", Color(0.45, 1.0, 0.65)], ["Flippers", Vector3(4.05, 3.55, 2.06), 0.0, 1.45, "pendu", Color(1.0, 0.65, 0.25)],
	["Bowling", Vector3(-8.35, 3.60, -0.62), 0.0, 2.1, Color(0.40, 0.75, 1.0)], ["Records", Vector3(0.0, 5.98, -13.90), 0.0, 1.9, Color(1.0, 0.70, 0.30)],
	["Basket", Vector3(6.75, 3.80, -1.95), 0.0, 1.6, "pendu", Color(1.0, 0.50, 0.22)], ["Adresse", Vector3(-9.93, 4.02, -2.92), 90.0, 1.5, Color(0.72, 0.50, 1.0)],
	["papillon", Vector3(0.0, 4.55, -5.9), 0.0, 2.1, Color(1.0, 0.55, 0.22)], ["papillon", Vector3(-9.93, 2.7, 13.4), 90.0, 1.7, Color(1.0, 0.55, 0.22)], ["papillon", Vector3(9.93, 2.7, 14.6), -90.0, 1.7, Color(1.0, 0.55, 0.22)],
	["etoile", Vector3(-9.93, 3.3, 11.3), 90.0, 1.2, Color(1.0, 0.70, 0.30)], ["lune", Vector3(-9.93, 3.3, 15.9), 90.0, 1.2, Color(0.40, 0.75, 1.0)], ["manche", Vector3(9.93, 3.0, 12.4), -90.0, 1.3, Color(0.70, 0.45, 1.0)],
	["couronne", Vector3(9.93, 3.1, 16.8), -90.0, 1.1, Color(1.0, 0.70, 0.30)], ["note", Vector3(-6.2, 3.4, -13.93), 0.0, 1.2, Color(1.0, 0.35, 0.65)], ["eclair", Vector3(6.2, 3.4, -13.93), 0.0, 1.2, Color(1.0, 0.85, 0.35)],
	["fusee", Vector3(9.93, 3.7, -10.9), -90.0, 1.2, Color(0.40, 0.75, 1.0)], ["coeur", Vector3(-9.93, 3.5, -7.2), 90.0, 1.1, Color(1.0, 0.35, 0.65)],
]
## Les affiches : laquelle, où, de quel côté, et sa largeur.
const AFFICHES: Array[Array] = [
	["flipper", Vector3(-9.95, 2.35, 7.2), 90.0, 1.5], ["meteores", Vector3(-9.95, 2.35, 5.2), 90.0, 1.4], ["pince", Vector3(-9.95, 2.35, 3.2), 90.0, 1.4], ["cristaux", Vector3(-9.95, 2.35, 1.2), 90.0, 1.4],
	["rampe", Vector3(-8.35, 2.0, -0.94), 180.0, 1.4], ["glouton", Vector3(5.6, 2.3, 19.86), 180.0, 1.4], ["papillon", Vector3(-5.6, 2.3, 19.86), 180.0, 1.4],
]

## Papillons d'or incrustés dans le marbre de l'allée : x, z, envergure, angle.
const INCRUSTES: Array[Vector4] = [
	Vector4(0.0, 9.0, 1.7, 0.0), Vector4(0.0, 5.0, 1.7, 0.0), Vector4(0.0, 1.0, 1.7, 0.0), Vector4(0.0, -2.6, 1.5, 0.0), Vector4(0.0, -9.4, 1.9, 0.0), Vector4(-4.6, 14.6, 1.4, 25.0), Vector4(4.6, 15.4, 1.4, -25.0), Vector4(0.0, 15.2, 1.9, 0.0),
]

const PROMENADES := {
	"Le comptoir des lots": [Vector3(2.4, 0, 5.8)],
	"Les pinces": [Vector3(-1.8, 0, 10.4)],
	"Les flippers": [Vector3(1.9, 0, 0.6)],
	"Le bowling": [Vector3(-6.1, 0, 9.6)],
	"Les paniers de basket": [Vector3(5.9, 0, -3.8)],
	"La table de hockey": [Vector3(1.8, 0, -4.2)],
	"La danse et le mur des records": [Vector3(0.0, 0, -10.4)],
}


## Les huit coins de la salle, dans le sens où l'on tourne en partant du fond à gauche.
static func contour() -> PackedVector2Array:
	var c := ANGLE_COUPE
	return PackedVector2Array([Vector2(-DEMI + c, FOND), Vector2(DEMI - c, FOND), Vector2(DEMI, FOND + c), Vector2(DEMI, ENTREE - c), Vector2(DEMI - c, ENTREE), Vector2(-DEMI + c, ENTREE), Vector2(-DEMI, ENTREE - c), Vector2(-DEMI, FOND + c)])


## À quelle distance des murs, à l'intérieur (négatif : dehors).
static func au_mur(p: Vector2) -> float:
	var d := minf(DEMI - absf(p.x), minf(p.y - FOND, ENTREE - p.y))
	var coin := minf(DEMI - absf(p.x) + p.y - FOND, DEMI - absf(p.x) + ENTREE - p.y) - ANGLE_COUPE
	return minf(d, coin * 0.7071)


## La hauteur du plafond au-dessus de ce point.
static func plafond(p: Vector2) -> float:
	if absf(p.x) >= NEF:
		return PLAFOND
	return NEF_H + (VOUTE_H - NEF_H) * sqrt(1.0 - pow(p.x / NEF, 2.0))


## Où est posée une borne : son avant regarde vers +Z.
static func borne(i: int) -> Transform3D:
	var b := BORNES[i]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(b[3])), Vector3(b[1], 0, b[2]))


## La première borne de ce jeu, ou -1.
static func ou_est(jeu: String) -> int:
	for i in BORNES.size():
		if BORNES[i][0] == jeu:
			return i
	return -1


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


## Contour de l'enseigne « Arcade LIFE », au centre d'un rectangle de 1 sur 1 (y vers le haut) : un cartouche à festons.
static func enseigne() -> PackedVector2Array:
	var demi: Array[Vector2] = [Vector2(0.0, 0.44), Vector2(0.10, 0.42), Vector2(0.21, 0.36), Vector2(0.285, 0.25), Vector2(0.30, 0.20), Vector2(0.37, 0.24), Vector2(0.44, 0.19), Vector2(0.49, 0.08),
		Vector2(0.495, -0.06), Vector2(0.45, -0.20), Vector2(0.37, -0.26), Vector2(0.30, -0.24), Vector2(0.27, -0.33), Vector2(0.18, -0.385), Vector2(0.08, -0.40), Vector2(0.0, -0.42)]
	var p := PackedVector2Array()
	for q in demi:
		p.append(q)
	for i in range(demi.size() - 2, 0, -1):
		p.append(Vector2(-demi[i].x, demi[i].y))
	return p
