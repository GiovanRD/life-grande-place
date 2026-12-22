class_name PlanTheatre
## Le plan du Théâtre des Ailes : où se trouve chaque chose. Relevé sur reference/theatre.webp (1280 x 720), dont on a
## déduit la caméra : 1,70 m au-dessus de l'allée, champ vertical 50°, l'horizon à 320 pixels du haut.
##
## Repère : le milieu du rond de pierre, devant la scène, est à l'origine ; on arrive de +Z par l'allée. Le sol de l'allée
## est à y = 0. La scène a son propre repère (voir en_scene) : +Z vers le public, y = 0 au niveau de l'allée.

const CAMERA_DEPART := Vector3(-2.6, 1.7, 16.8)
const CAMERA_TANGAGE := -2.97        # degrés
const CAMERA_CHAMP := 50.0
const JOUEUR_DEPART := Vector3(-3.1, 0.0, 18.4)       # derrière la caméra du visuel : elle ne le voit pas

# --- La scène ----------------------------------------------------------------------------------------------------------------------
const SCENE := Vector2(2.35, -4.42)
const SCENE_LACET := -28.0           # degrés : elle regarde un peu vers les gradins
const SCENE_H := 0.90
const SCENE_ARC := 9.67              # rayon du bord avant
const SCENE_AVANT := 3.0             # jusqu'où il avance, au milieu
const SCENE_DEMI := 7.0              # demi-largeur de l'estrade
const SCENE_ARRIERE := -4.7
const AVANT := Vector2(0.0, 5.0)     # l'avant-scène ronde, dans le repère de la scène
const AVANT_R := 3.0
const AVANT_H := 0.20
const MARCHES := 5
const MARCHES_FIN := 4.3             # z de la dernière contremarche (repère de la scène)
const MARCHES_DEMI := 1.75
const COLONNES_X := 6.25
const RIDEAU_Z := -3.3

## Contour de l'aile gauche et axe de l'arche gauche, en pixels du visuel ; la droite est leur miroir.
const AILE: Array[Vector2] = [
	Vector2(576, 71), Vector2(596, 60), Vector2(632, 57), Vector2(668, 61), Vector2(700, 72), Vector2(732, 90), Vector2(760, 114), Vector2(780, 138), Vector2(793, 160), Vector2(795, 171),
	Vector2(776, 169), Vector2(752, 171), Vector2(728, 177), Vector2(700, 189), Vector2(677, 206), Vector2(666, 218), Vector2(662, 206), Vector2(661, 190), Vector2(658, 174), Vector2(652, 158), Vector2(638, 146), Vector2(619, 132), Vector2(604, 112), Vector2(594, 90),
]
const ARCHE: Array[Vector2] = [
	Vector2(800, 170), Vector2(776, 170), Vector2(752, 172), Vector2(728, 178), Vector2(700, 190), Vector2(677, 207), Vector2(661, 228), Vector2(651, 254), Vector2(646, 285), Vector2(645, 344),
]

# --- Les gradins -------------------------------------------------------------------------------------------------------------------
const RANGS := 6
const RANG_R := 6.0                  # bord avant du premier siège
const RANG_PAS := 1.2                # marche (0,36) + siège (0,42) + dossier (0,42)
const SIEGE := 0.42
const DOSSIER := 0.42
const SIEGE_H := 0.43
const DOSSIER_H := 0.76
const RANG_MONTE := 0.20             # chaque rang est plus haut que le précédent, loin de l'allée
const RANG_FIN := -121.0             # degrés : bout des gradins côté cascades
const RANG_DEBUT: Array[float] = [-3.5, -7.0, -10.0, -12.6, -15.0, -17.2]     # côté allée, du premier rang au dernier
const ESCALIER := -74.0              # l'allée qui coupe les gradins
const ESCALIER_DEMI := 0.62
const TERRASSE_R := 13.75
const TERRASSE_DEMI := 0.62

# --- L'allée, les bassins, le jardin -------------------------------------------------------------------------------------------------
const ALLEE: Array[Vector3] = [      # x, z, demi-largeur
	Vector3(-3.9, 25.6, 1.35), Vector3(-3.4, 20.0, 1.45), Vector3(-2.5, 15.0, 1.45), Vector3(-1.1, 11.0, 1.45), Vector3(0.8, 7.6, 1.6), Vector3(0.6, 4.6, 2.0),
]
const ROND := 5.75                   # rayon du dallage rond
const PORTAIL := Vector2(-3.9, 25.0)
const BASSINS: Array[Vector4] = [    # x, z, rayon en x, rayon en z
	Vector4(7.3, 2.2, 2.9, 2.35), Vector4(-6.6, -10.6, 3.1, 2.7),
]
const EAU := 0.05
## Jets : x, z, hauteur, grosseur.
const JETS: Array[Vector4] = [
	Vector4(5.35, 2.95, 0.95, 0.6), Vector4(5.90, 2.65, 1.62, 1.0), Vector4(6.50, 2.45, 2.0, 1.0), Vector4(7.05, 2.35, 1.15, 0.6),
	Vector4(-4.72, -9.3, 2.35, 1.1), Vector4(-5.35, -9.2, 1.2, 0.6), Vector4(-4.1, -9.5, 1.2, 0.6),
]
## Cascades : x, z, haut, bas, largeur, orientation (degrés).
const CASCADES: Array[Array] = [
	[-14.9, -7.0, 2.85, 1.55, 1.35, 62.0], [-15.9, -6.0, 2.75, 1.60, 0.55, 62.0], [-10.1, -9.2, 2.30, 0.12, 1.75, 42.0], [-5.6, -13.2, 1.95, 0.08, 1.5, 20.0],
	[9.45, 1.35, 1.95, 0.08, 1.15, -62.0], [10.25, 1.05, 2.60, 1.95, 0.9, -62.0],
]
## Colonnes du jardin : x, z, pied, hauteur.
const COLONNES: Array[Vector4] = [Vector4(-12.98, -8.4, 2.25, 8.2), Vector4(11.6, -5.4, 0.7, 6.4)]
## Bannières : x, z, bas des mâts, haut de l'étoffe, largeur, longueur, orientation.
const BANNIERES: Array[Array] = [
	[-13.2, 0.6, 1.2, 7.80, 1.30, 4.2, 32.0], [-5.1, -10.6, 0.1, 7.1, 1.2, 4.0, 8.0], [9.75, -0.6, 0.5, 7.35, 1.25, 3.9, -14.0],
]
## Voiles tendues : trois coins et le creux du bord bas.
const VOILES: Array[Array] = [
	[Vector3(-12.4, 9.35, -7.0), Vector3(-26.0, 8.7, -5.2), Vector3(-14.9, 3.9, 3.8), 0.5], [Vector3(-12.4, 7.3, -8.3), Vector3(-7.55, 7.3, -11.2), Vector3(-12.6, 4.9, -4.2), 1.5],
]
## Grandes lanternes mauresques : x, z, taille. Les trois premières sont celles du visuel.
const LANTERNES: Array[Vector3] = [
	Vector3(-5.33, 12.75, 1.38), Vector3(0.42, 10.4, 0.80), Vector3(4.15, 7.5, 0.72), Vector3(3.75, 4.55, 0.42), Vector3(2.75, 3.75, 0.40), Vector3(-5.6, 16.9, 0.9), Vector3(-0.9, 17.4, 0.8), Vector3(-5.6, 21.6, 0.8), Vector3(-1.6, 21.8, 0.8),
	Vector3(-3.1, -5.6, 0.45), Vector3(-6.4, -7.5, 0.45), Vector3(-7.9, -8.4, 0.45), Vector3(-2.3, 24.4, 0.8), Vector3(-5.5, 24.4, 0.8),
]
## Papillons d'or : position, envergure, lacet et tangage (degrés). Le premier est au sommet de la scène.
const PAPILLON_SCENE := 1.9

## Arbres proches : x, z, taille, houppier (0 : grand tronc nu dont le feuillage reste en haut, 1 : arbre rond).
const ARBRES: Array[Vector4] = [
	Vector4(-12.55, 4.9, 1.25, 0.3), Vector4(-15.6, -12.4, 1.7, 0), Vector4(-8.2, -16.2, 1.6, 0), Vector4(-18.6, -8.4, 1.5, 0), Vector4(-12.6, -16.6, 1.6, 0), Vector4(-20.4, -0.6, 1.5, 0), Vector4(-17.6, 9.4, 1.4, 0),
	Vector4(1.6, -14.0, 2.0, 1), Vector4(7.0, -13.0, 2.2, 1), Vector4(12.4, -10.6, 1.9, 1), Vector4(15.0, -4.4, 1.7, 0), Vector4(13.4, 3.4, 1.6, 0), Vector4(-1.6, -16.4, 1.7, 1),
	Vector4(1.68, 11.75, 1.5, 0), Vector4(9.6, 8.4, 1.5, 0), Vector4(5.6, 14.4, 1.4, 0), Vector4(2.6, 21.0, 1.5, 0), Vector4(-9.2, 17.0, 1.4, 0), Vector4(-8.8, 23.4, 1.5, 0), Vector4(-13.4, 14.4, 1.5, 0),
]

const PROMENADES := {
	"Monter sur la scène": [Vector3(0.0, 0.2, 0.0), Vector3(1.9, 0.9, -3.6)],
	"Le haut des gradins": [Vector3(-5.6, 0, 1.6), Vector3(-13.2, 0, 3.8), Vector3(-13.2, 0, -3.8)],
	"Les cascades": [Vector3(-3.6, 0, -4.4), Vector3(-7.9, 0, -7.0)],
	"L'allée fleurie": [Vector3(0.0, 0, 7.0), Vector3(-2.5, 0, 15.0), Vector3(-3.6, 0, 22.0)],
}


# --- Repères ----------------------------------------------------------------------------------------------------------------------------

static func pose_scene() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(SCENE_LACET)), Vector3(SCENE.x, 0, SCENE.y))


static func en_scene(p: Vector3) -> Vector3:
	return pose_scene() * p


## Un point du monde (x, z) dans le repère de la scène.
static func vers_scene(p: Vector2) -> Vector2:
	var q := pose_scene().affine_inverse() * Vector3(p.x, 0, p.y)
	return Vector2(q.x, q.z)


## Le point du monde vu au pixel (px, py) du visuel, à `d` mètres devant la caméra.
static func devant(px: float, py: float, d: float) -> Vector3:
	return CAMERA_DEPART + _rayon(px, py) * d


static func _rayon(px: float, py: float) -> Vector3:
	var focale := 360.0 / tan(deg_to_rad(CAMERA_CHAMP * 0.5))
	return Basis.from_euler(Vector3(deg_to_rad(CAMERA_TANGAGE), 0, 0)) * Vector3((px - 640.0) / focale, (360.0 - py) / focale, -1.0)


## Le point du plan z de la scène vu à ce pixel : x en travers, y la hauteur.
static func sur_scene(px: float, py: float, z := 0.0) -> Vector2:
	var t := pose_scene().affine_inverse()
	var o := t * CAMERA_DEPART
	var r := t.basis * _rayon(px, py)
	var q := o + r * ((z - o.z) / r.z)
	return Vector2(q.x, q.y)


## Le contour de l'aile droite, en mètres : x depuis l'axe de la scène, y la hauteur.
static func aile() -> PackedVector2Array:
	var r := PackedVector2Array()
	for p in AILE:
		var q := sur_scene(p.x, p.y)
		r.append(Vector2(-q.x, q.y))
	return r


static func arche() -> PackedVector2Array:
	var r := PackedVector2Array()
	for p in ARCHE:
		var q := sur_scene(p.x, p.y)
		r.append(Vector2(maxf(-q.x, 0.0), q.y))
	r[0].x = 0.0
	r[r.size() - 1].y = SCENE_H
	return r


## Le cadre de l'image de l'aile (mètres).
static func cadre_aile() -> Rect2:
	var r := Rect2(aile()[0], Vector2.ZERO)
	for p in aile():
		r = r.expand(p)
	return r.grow(0.12)


## Jusqu'où avance le plancher de la scène à cette largeur : son bord est un arc de cercle.
static func bord_avant(x: float) -> float:
	return SCENE_AVANT - SCENE_ARC + sqrt(maxf(SCENE_ARC * SCENE_ARC - x * x, 0.0))


## Les places des projecteurs, dans le repère de la scène : le chantier les pose, le jeu y accroche leurs faisceaux.
static func projecteurs_haut() -> Array[Vector3]:
	var r: Array[Vector3] = []
	for x: float in [-3.45, -2.25, -1.15, -0.1, 1.15, 2.2, 3.3]:
		r.append(Vector3(x, 4.92, -0.42))
	return r


static func projecteur_bas(i: int) -> Vector3:
	return Vector3(lerpf(-4.1, 4.1, i / 7.0), SCENE_H, RIDEAU_Z + 0.55)


static func retours() -> Array[Vector3]:
	return [Vector3(-2.55, SCENE_H, 2.35), Vector3(2.35, SCENE_H, 2.40)]


# --- Relief -----------------------------------------------------------------------------------------------------------------------------------

## Où va un angle (degrés) et une distance, sur le sol.
static func polaire(degres: float, r: float) -> Vector2:
	return Vector2(sin(deg_to_rad(degres)), cos(deg_to_rad(degres))) * r


## De 0 près de l'allée à 1 loin d'elle : les gradins montent peu à peu.
static func montee(degres: float) -> float:
	return smoothstep(-38.0, -84.0, degres)


## Hauteur du sol des gradins (et de la terrasse) à un rayon donné ; `degres` entre RANG_FIN et l'allée.
static func gradin(degres: float, r: float) -> float:
	return RANG_MONTE * clampf((r - RANG_R) / RANG_PAS + 0.3, 0.0, float(RANGS)) * montee(degres)


static func rang_r(k: int) -> float:
	return RANG_R + RANG_PAS * k


## Distance au milieu de l'allée, moins sa demi-largeur : négative sur les dalles.
static func hors_allee(p: Vector2) -> float:
	var mieux := INF
	for i in ALLEE.size() - 1:
		var a := Vector2(ALLEE[i].x, ALLEE[i].y)
		var b := Vector2(ALLEE[i + 1].x, ALLEE[i + 1].y)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		mieux = minf(mieux, a.lerp(b, t).distance_to(p) - lerpf(ALLEE[i].z, ALLEE[i + 1].z, t))
	return mieux


## Plus petit que 1 : dans un bassin.
static func part_bassin(p: Vector2) -> float:
	var mieux := INF
	for b in BASSINS:
		mieux = minf(mieux, ((p - Vector2(b.x, b.y)) / Vector2(b.z, b.w)).length())
	return mieux


## Jusqu'où va le dallage rond dans une direction (degrés) : à droite, un massif et un bassin le bordent.
static func rond(degres: float) -> float:
	var s := sin(deg_to_rad(degres))
	return minf(ROND, 2.5 / s) if s > 0.1 and degres < 120.0 else ROND


## Hauteur du terrain (herbe, massifs), hors dalles et pierres taillées.
static func terrain(p: Vector2) -> float:
	var r := p.length()
	var d := rad_to_deg(atan2(p.x, p.y))
	var h := 0.0
	var gauche := montee(d) if d < 0.0 and d > RANG_FIN - 7.0 else 0.0
	if gauche > 0.0 and r > RANG_R - 0.5:
		h = gradin(d, minf(r, 14.6)) - 0.06 + 1.05 * gauche * smoothstep(14.6, 16.4, r)
	elif d <= RANG_FIN - 7.0:                          # le talus des cascades, derrière le bassin
		var b := BASSINS[1]
		var part := ((p - Vector2(b.x, b.y)) / Vector2(b.z, b.w)).length()
		h = 2.1 * smoothstep(1.12, 1.55, part) * smoothstep(12.6, 14.4, r) * smoothstep(0.5, -4.0, p.x)
	var loin := hors_allee(p)
	h += 0.50 * (1.0 - gauche) * smoothstep(0.4, 5.0, loin) * smoothstep(9.0, 12.5, r) * (1.0 if p.y > -2.0 else 0.4)
	h += smoothstep(18.0, 60.0, r) * 5.0
	var bas := vers_scene(p)
	if absf(bas.x) < SCENE_DEMI + 1.0 and bas.y > SCENE_ARRIERE - 1.0 and bas.y < 4.6:
		h = minf(h, 0.0)
	h -= 0.8 * smoothstep(1.12, 0.85, part_bassin(p))
	return h - 0.04 if r < 12.0 or loin < 0.3 else h


# --- Où l'on marche --------------------------------------------------------------------------------------------------------------------------------

## Les endroits où l'on marche : des bandes le long d'un chemin (points, demi-largeur) et des ronds (un seul point).
static func bandes() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	r.append({"nom": "rond", "points": PackedVector3Array([Vector3.ZERO]), "demi": ROND - 0.15})
	for i in ALLEE.size() - 1:
		r.append({"nom": "allee", "points": PackedVector3Array([Vector3(ALLEE[i].x, 0, ALLEE[i].y), Vector3(ALLEE[i + 1].x, 0, ALLEE[i + 1].y)]), "demi": minf(ALLEE[i].z, ALLEE[i + 1].z) - 0.12})
	var avant := en_scene(Vector3(AVANT.x, AVANT_H, AVANT.y))
	r.append({"nom": "avant", "points": PackedVector3Array([avant]), "demi": AVANT_R})
	r.append({"nom": "marches", "points": PackedVector3Array([en_scene(Vector3(0, AVANT_H, MARCHES_FIN + 0.1)), en_scene(Vector3(0, SCENE_H, SCENE_AVANT - 0.1))]), "demi": MARCHES_DEMI - 0.25})
	r.append({"nom": "scene", "points": PackedVector3Array([en_scene(Vector3(-2.9, SCENE_H, 0.0)), en_scene(Vector3(2.9, SCENE_H, 0.0))]), "demi": 2.45})
	for k in RANGS:
		var pied := rang_r(k) - 0.17
		for moitie in 2:
			var a0 := RANG_DEBUT[k] + 1.0 if moitie == 0 else ESCALIER
			var a1 := ESCALIER if moitie == 0 else RANG_FIN - 3.0
			var pts := PackedVector3Array()
			for i in 13:
				var a := lerpf(a0, a1, i / 12.0)
				var q := polaire(a, pied)
				pts.append(Vector3(q.x, gradin(a, rang_r(k) - 0.2), q.y))
			r.append({"nom": "rang", "points": pts, "demi": 0.17})
	for degres: float in [ESCALIER, RANG_FIN - 4.5]:
		var pts := PackedVector3Array()
		for i in 13:
			var d := lerpf(RANG_R - 0.9, TERRASSE_R, i / 12.0)
			var q := polaire(degres, d)
			pts.append(Vector3(q.x, gradin(degres, d), q.y))
		r.append({"nom": "escalier", "points": pts, "demi": 0.48})
	var haut := PackedVector3Array()
	for i in 17:
		var a := lerpf(ESCALIER, RANG_FIN - 4.5, i / 16.0)
		var q := polaire(a, TERRASSE_R)
		haut.append(Vector3(q.x, gradin(a, TERRASSE_R), q.y))
	r.append({"nom": "terrasse", "points": haut, "demi": TERRASSE_DEMI})
	return r
