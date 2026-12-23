class_name PlanPsykoria
## Le plan de Psykoria, le village caché derrière le portail de Vipéria : cinq maisons-champignons autour d'une spirale de
## lumière, la cantine d'Ajjumma, une petite source et, au fond, les deux arbres enlacés d'Ajju et de Nia.
##
## Repère : la spirale est à l'origine ; on arrive de +Z par le portail et l'on regarde vers -Z, vers les deux arbres.

const JOUEUR_DEPART := Vector3(0.0, 0.05, 11.9)
const VUE_DEPART := Vector3(-1.5, 2.15, 13.0)
const VUE_TANGAGE := 1.5             # degrés
const VUE_LACET := -5.0

const SPIRALE_R := 4.15
const PORTAIL := Vector2(0.0, 15.4)
const PORTAIL_H := 0.10

## Les maisons : place, taille, matière du chapeau, couleur de sa lueur, hauteur des murs.
const MAISONS: Array[Dictionary] = [
	{"ou": Vector2(-9.7, -2.9), "t": 1.00, "chapeau": "chapeau_rose", "lueur": Color(1.0, 0.34, 0.80), "murs": 2.10},
	{"ou": Vector2(-7.2, -11.0), "t": 1.18, "chapeau": "chapeau_bleu", "lueur": Color(0.20, 0.90, 1.0), "murs": 2.45},
	{"ou": Vector2(7.5, -11.2), "t": 1.06, "chapeau": "chapeau_or", "lueur": Color(1.0, 0.58, 0.22), "murs": 2.00},
	{"ou": Vector2(10.0, -2.6), "t": 1.22, "chapeau": "chapeau_violet", "lueur": Color(0.66, 0.36, 1.0), "murs": 2.60},
	{"ou": Vector2(8.8, 6.6), "t": 0.88, "chapeau": "chapeau_bleu", "lueur": Color(0.20, 0.90, 1.0), "murs": 1.80},
]
const MUR_R := 1.42                  # rayon des murs d'une maison de taille 1

const CANTINE := Vector2(-7.7, 5.4)
const CANTINE_LACET := 125.0         # elle regarde la spirale (degrés)

const ETANG := Vector2(0.0, -8.9)
const ETANG_R := Vector2(2.35, 1.45)
const EAU := -0.12
const SOURCE := Vector3(0.0, 0.5, -10.0)

const ARBRES_ENLACES := Vector2(0.0, -14.3)

## Bancs : x, z, orientation (degrés), hauteur du sol. Les trois derniers sont les tabourets de la cantine.
const BANCS: Array[Vector4] = [Vector4(-3.0, -12.7, 16.0, 0.05), Vector4(3.0, -12.7, -16.0, 0.05), Vector4(-4.9, -4.2, 49.0, 0.05), Vector4(5.0, 2.9, -120.0, 0.05)]

## Champignons géants, tout autour : x, z, hauteur, largeur, 0 : turquoise, 1 : rose.
const GEANTS: Array[Array] = [
	[-13.6, 3.0, 5.6, 4.2, 0], [-12.4, 8.6, 3.4, 2.6, 1], [-13.9, -7.6, 6.8, 5.0, 1], [-3.6, -18.2, 7.6, 5.6, 0], [4.8, -18.6, 6.2, 4.6, 1], [13.2, -8.4, 7.2, 5.4, 0], [14.2, 2.6, 5.4, 4.0, 1], [12.4, 11.0, 4.2, 3.2, 0], [-5.4, 15.2, 3.6, 2.7, 0], [5.2, 14.6, 4.6, 3.4, 1],
	[-19.5, -2.0, 9.0, 6.4, 0], [19.8, -4.0, 9.6, 6.6, 1], [-16.0, -16.5, 9.4, 6.8, 0], [15.5, -17.5, 9.0, 6.4, 0], [0.8, -24.0, 10.5, 7.2, 1], [-18.5, 13.0, 7.6, 5.4, 1], [18.5, 12.5, 7.8, 5.6, 0],
]

## Ceux du village. « nom » : ils ont leurs propres phrases (voir Foule.PAROLES).
static var GENS: Array[Dictionary] = [
	{"nom": "Ajjumma", "ou": _de_la_cantine(Vector2(0.70, -0.66)), "femme": true, "graine": 5, "lacet": CANTINE_LACET},
	{"nom": "Nia", "ou": Vector2(-1.25, -12.75), "femme": true, "graine": 2, "lacet": 12.0},
	{"nom": "Psk", "ou": Vector2(1.75, 12.4), "femme": false, "graine": 1, "lacet": -118.0},
	{"nom": "Psk", "ou": Vector2(3.35, -3.55), "femme": false, "graine": 3, "lacet": -42.0},
]

const PROMENADES := {
	"La spirale": [Vector3(0, 0, 2.6)],
	"Chez Ajjumma": [Vector3(-5.7, 0, 3.95)],
	"Les arbres enlacés": [Vector3(3.6, 0, -7.4), Vector3(0.0, 0, -11.7)],
}


## Un point de la cantine (x : le long du comptoir, y : vers les clients) dans le village.
static func _de_la_cantine(p: Vector2) -> Vector2:
	var a := deg_to_rad(CANTINE_LACET)
	return CANTINE + Vector2(cos(a), -sin(a)) * p.x + Vector2(sin(a), cos(a)) * p.y


## Vers où regarde la porte d'une maison (radians) : la spirale.
static func porte(m: Dictionary) -> float:
	var ou: Vector2 = m["ou"]
	return atan2(-ou.x, -ou.y)


## Le pas de la porte d'une maison.
static func seuil(m: Dictionary) -> Vector2:
	var a := porte(m)
	return (m["ou"] as Vector2) + Vector2(sin(a), cos(a)) * (MUR_R * float(m["t"]) + 0.75)


## Vers la lune : à droite des arbres enlacés.
static func vers_lune() -> Vector3:
	return Vector3(0.24, 0.285, -0.93).normalized()


## Distance au bord de la source : négative dans l'eau.
static func etang(p: Vector2) -> float:
	var d := p - ETANG
	var a := atan2(d.x, d.y)
	var r := 1.0 / sqrt(pow(sin(a) / ETANG_R.x, 2.0) + pow(cos(a) / ETANG_R.y, 2.0))
	return d.length() - r * (1.0 + 0.07 * sin(a * 3.0 + 0.8))


static func terrain(p: Vector2) -> float:
	var r := p.length()
	return 0.05 + 0.10 * sin(p.x * 0.6) * cos(p.y * 0.5) * smoothstep(4.0, 9.0, r) + smoothstep(11.5, 26.0, r) * (3.2 + 1.2 * sin(atan2(p.x, p.y) * 5.0)) + smoothstep(26.0, 55.0, r) * 6.0


static func sol(p: Vector2, bandes_: Array[Dictionary]) -> float:
	var h := terrain(p)
	var e := etang(p)
	h = lerpf(h, EAU - 0.55, smoothstep(0.25, -0.7, e)) if e < 0.25 else h
	var mieux := INF
	var y := 0.0
	for b in bandes_:
		var s := LieuEnBandes._sur(b, p)
		var d := Vector2(s.x, s.z).distance_to(p) - float(b["demi"])
		if d < mieux or (d < 0.0 and s.y > y):
			mieux = d
			y = s.y
	return lerpf(y - 0.03, h, smoothstep(0.05, 1.3, mieux)) if mieux < 1.3 else h


static func bandes() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var tour := PackedVector3Array()
	for i in 17:
		tour.append(Vector3(sin(TAU * i / 16.0) * 2.6, 0.06, cos(TAU * i / 16.0) * 2.6))
	r.append({"nom": "spirale", "points": PackedVector3Array([Vector3(0, 0.06, 0)]), "demi": SPIRALE_R + 0.15, "route": tour})
	r.append({"nom": "allee", "points": PackedVector3Array([Vector3(0, 0.06, 3.6), Vector3(0.25, 0.05, 7.0), Vector3(0.0, 0.05, 11.0), Vector3(PORTAIL.x, PORTAIL_H, PORTAIL.y)]), "demi": 1.10})
	r.append({"nom": "clairiere", "points": PackedVector3Array([Vector3(0, 0.05, 11.9)]), "demi": 2.1})
	for m in MAISONS:
		var q := seuil(m)
		var de := q.normalized() * 3.7
		var c := (de + q) * 0.5 + (q - de).orthogonal().normalized() * 0.35
		r.append({"nom": "sentier", "points": PackedVector3Array([Vector3(de.x, 0.06, de.y), Vector3(c.x, 0.05, c.y), Vector3(q.x, 0.06, q.y)]), "demi": 0.80})
	var devant_ := _de_la_cantine(Vector2(0.0, 1.55))
	var de_ := devant_.normalized() * 3.7
	r.append({"nom": "sentier", "points": PackedVector3Array([Vector3(de_.x, 0.06, de_.y), Vector3(devant_.x, 0.05, devant_.y)]), "demi": 0.90})
	r.append({"nom": "cantine", "points": PackedVector3Array([Vector3(devant_.x, 0.05, devant_.y)]), "demi": 1.25})
	var rive := PackedVector3Array()
	for i in 25:
		var a := TAU * i / 24.0
		rive.append(Vector3(ETANG.x + sin(a) * (ETANG_R.x + 1.25), 0.05, ETANG.y + cos(a) * (ETANG_R.y + 1.20)))
	r.append({"nom": "rive", "points": rive, "demi": 0.75})
	r.append({"nom": "sentier", "points": PackedVector3Array([Vector3(0, 0.06, -3.6), Vector3(0, 0.05, -6.4)]), "demi": 0.95})
	r.append({"nom": "arbres", "points": PackedVector3Array([Vector3(-2.6, 0.05, -12.1), Vector3(2.6, 0.05, -12.1)]), "demi": 0.75})
	return r


static func lucioles() -> Array[Vector3]:
	var r: Array[Vector3] = []
	var alea := RandomNumberGenerator.new()
	alea.seed = 21
	for k in 150:
		var a := alea.randf() * TAU
		var d := 2.0 + 16.0 * alea.randf()
		var p := Vector2(sin(a), cos(a)) * d
		r.append(Vector3(p.x, terrain(p) + alea.randf_range(0.5, 4.2), p.y))
	return r
