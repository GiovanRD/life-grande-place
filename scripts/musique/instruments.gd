class_name Instruments
## Les huit instruments du Théâtre des Ailes : où ils sont sur la scène, qui les joue quand ils sont libres, leurs notes et
## la caméra de celui qui joue.
##
## Repère d'un instrument : celui de son musicien. L'origine est à ses pieds, il regarde vers +Z, sa gauche est vers +X.
## Le chantier (outils/chantier_instruments.gd) et les gestes (Musicien) partagent les mesures données ici.

const PIANO := 0
const BATTERIE := 1
const CONTREBASSE := 2
const HARPE := 3
const GUITARE := 4
const VIOLON := 5
const FLUTE := 6
const MARIMBA := 7

## `place` : le musicien sur la scène (x, z, orientation en degrés) ; `attend` : où l'habitant se retire quand on prend sa
## place ; `chemin` : par où l'on passe depuis le milieu de la scène ; `genes` : ce qui arrête les pas (x, z, rayon).
## `notes` : les huit touches de l'improvisation ; `accords` : la mineur, fa, do, sol. `tenu` : la note dure tant qu'on
## appuie. `son` : ce que l'atelier du son a fabriqué pour lui.
const TOUS: Array[Dictionary] = [
	{"id": "piano", "nom": "Piano à queue", "du": "du piano", "au": "au piano", "place": Vector3(-4.02, -0.95, 90.0), "attend": Vector3(-4.35, 0.95, 30.0), "assis": true, "tenu": false,
		"chemin": [Vector2(-1.5, 0.35), Vector2(-3.6, 0.35), Vector2(-4.15, -0.15)], "genes": [Vector3(-0.45, 0.72, 0.36), Vector3(0.0, 0.72, 0.36), Vector3(0.45, 0.72, 0.36), Vector3(0.40, 1.35, 0.45)],
		"notes": [57, 60, 62, 64, 67, 69, 72, 74], "accords": [[45, 57, 60, 64], [41, 57, 60, 65], [48, 55, 60, 64], [43, 55, 59, 62]],
		"oeil": Vector3(-1.55, 2.05, -1.05), "cible": Vector3(-0.62, 0.82, 0.55), "femme": false, "graine": 9, "volume": 0.0},
	{"id": "batterie", "nom": "Batterie", "du": "de la batterie", "au": "à la batterie", "place": Vector3(0.42, -2.22, 0.0), "attend": Vector3(-1.10, -2.35, 10.0), "assis": true, "tenu": false,
		"chemin": [Vector2(-0.95, -0.55), Vector2(-1.0, -2.0), Vector2(-0.35, -2.45)], "genes": [Vector3(-0.05, 0.95, 0.42), Vector3(0.45, 0.55, 0.30), Vector3(-0.52, 0.55, 0.32)],
		"notes": [0, 1, 2, 3, 4, 5, 6, 7], "accords": [[0, 6], [0, 7], [1, 3], [1, 4, 5]],
		"oeil": Vector3(-1.35, 2.30, -0.80), "cible": Vector3(-0.72, 0.85, 0.75), "femme": false, "graine": 14, "volume": -1.0},
	{"id": "contrebasse", "nom": "Contrebasse", "du": "de la contrebasse", "au": "à la contrebasse", "place": Vector3(2.15, -1.95, -6.0), "attend": Vector3(1.38, -2.80, 4.0), "assis": false, "tenu": false,
		"chemin": [Vector2(1.55, -0.55), Vector2(1.60, -1.75)], "genes": [Vector3(0.10, 0.42, 0.30)],
		"notes": [33, 36, 38, 40, 43, 45, 48, 50], "accords": [[33, 45], [29, 41], [36, 48], [31, 43]],
		"oeil": Vector3(1.50, 2.00, -1.00), "cible": Vector3(0.03, 1.60, -0.70), "femme": false, "graine": 25, "volume": 2.0},
	{"id": "harpe", "nom": "Harpe", "du": "de la harpe", "au": "à la harpe", "place": Vector3(3.95, -1.72, -24.0), "attend": Vector3(4.10, -0.30, -26.0), "assis": true, "tenu": false,
		"chemin": [Vector2(1.7, -0.50), Vector2(2.95, -0.62), Vector2(3.05, -1.6)], "genes": [Vector3(-0.06, 0.78, 0.34)],
		"notes": [57, 60, 62, 64, 67, 69, 72, 76], "accords": [[45, 52, 57, 60, 64], [41, 48, 53, 57, 60], [48, 52, 55, 60, 64], [43, 50, 55, 59, 62]],
		"oeil": Vector3(-1.35, 1.80, -0.75), "cible": Vector3(-0.72, 0.98, 0.6), "femme": false, "graine": 31, "volume": 1.0},
	{"id": "guitare", "nom": "Guitare", "du": "de la guitare", "au": "à la guitare", "place": Vector3(-2.35, 1.05, 14.0), "attend": Vector3(-3.55, 1.45, 24.0), "assis": false, "tenu": false,
		"chemin": [Vector2(-1.2, 0.35)], "genes": [Vector3(0.62, 0.10, 0.20)],
		"notes": [52, 55, 57, 60, 62, 64, 67, 69], "accords": [[45, 52, 57, 60, 64], [41, 48, 53, 57, 60, 65], [48, 52, 55, 60, 64], [43, 47, 50, 55, 59, 67]],
		"oeil": Vector3(1.70, 1.95, -1.35), "cible": Vector3(0.26, 1.50, -0.93), "femme": true, "graine": 4, "volume": 1.0},
	{"id": "violon", "nom": "Violon", "du": "du violon", "au": "au violon", "place": Vector3(-0.95, 1.55, 6.0), "attend": Vector3(-1.75, -0.15, 6.0), "assis": false, "tenu": true,
		"chemin": [Vector2(-0.5, 0.7)], "genes": [Vector3(0.60, 0.05, 0.18)],
		"notes": [69, 72, 74, 76, 79, 81, 84, 86], "accords": [[69, 76], [65, 72], [67, 76], [67, 74]],
		"oeil": Vector3(1.70, 1.95, -1.35), "cible": Vector3(0.26, 1.60, -0.93), "femme": true, "graine": 2, "volume": -2.0},
	{"id": "flute", "nom": "Flûte", "du": "de la flûte", "au": "à la flûte", "place": Vector3(1.15, 1.55, -6.0), "attend": Vector3(0.95, -0.55, -4.0), "assis": false, "tenu": true,
		"chemin": [Vector2(0.6, 0.7)], "genes": [Vector3(0.52, 0.08, 0.18)],
		"notes": [72, 74, 76, 79, 81, 84, 86, 88], "accords": [[76], [77], [79], [74]],
		"oeil": Vector3(-1.75, 1.95, -1.30), "cible": Vector3(-0.97, 1.60, -0.02), "femme": true, "graine": 11, "volume": -1.0},
	{"id": "marimba", "nom": "Marimba", "du": "du marimba", "au": "au marimba", "place": Vector3(3.30, 0.42, -12.0), "attend": Vector3(4.55, 0.55, -24.0), "assis": false, "tenu": false,
		"chemin": [Vector2(1.6, -0.15), Vector2(2.4, -0.20)], "genes": [Vector3(0.60, 0.58, 0.30), Vector3(0.0, 0.55, 0.28), Vector3(-0.60, 0.52, 0.26)],
		"notes": [57, 60, 62, 64, 67, 69, 72, 76], "accords": [[57, 64], [53, 60], [55, 64], [55, 62]],
		"oeil": Vector3(-1.35, 2.25, -1.50), "cible": Vector3(-0.78, 1.25, 0.70), "femme": true, "graine": 5, "volume": 2.0},
]

## Les noms des huit pièces de la batterie, dans l'ordre des touches.
const PIECES: Array[String] = ["Grosse caisse", "Caisse claire", "Charley", "Tom aigu", "Tom grave", "Charley ouvert", "Cymbale", "Crash"]
const NOMS_DES_NOTES: Array[String] = ["Do", "Do#", "Ré", "Mi♭", "Mi", "Fa", "Fa#", "Sol", "La♭", "La", "Si♭", "Si"]
const NOMS_DES_ACCORDS: Array[String] = ["La mineur", "Fa", "Do", "Sol"]

# --- Mesures partagées par le chantier et les gestes (repère du musicien) -----------------------------------------------------------------

const SIEGE := 0.49                        # hauteur des tabourets
## Batterie : centre de la peau (ou de la cymbale) de chaque pièce.
const FRAPPES: Array[Vector3] = [Vector3(-0.05, 0.30, 0.74), Vector3(0.10, 0.615, 0.46), Vector3(0.50, 0.875, 0.42), Vector3(0.15, 0.845, 0.73), Vector3(-0.52, 0.60, 0.46), Vector3(0.50, 0.875, 0.42), Vector3(-0.60, 0.985, 0.78), Vector3(0.52, 1.17, 0.82)]
## Contrebasse : bas de la pique et haut du manche ; la table regarde vers `CONTREBASSE_FACE`.
const CONTREBASSE_BAS := Vector3(0.06, 0.0, 0.50)
const CONTREBASSE_HAUT := Vector3(0.21, 1.90, 0.13)
const CONTREBASSE_FACE := Vector3(-0.10, 0.18, 1.0)
## Harpe : tout est dans un plan vertical, à x = HARPE_X ; les autres points sont (z, y).
const HARPE_X := -0.10
const HARPE_BAS := Vector2(0.74, 0.16)
const HARPE_EPAULE := Vector2(0.27, 1.20)
const HARPE_COLONNE := Vector2(1.04, 1.66)
const MARIMBA_H := 0.88
const MARIMBA_NOTE := 0.0735               # largeur d'une lame blanche


static func numero(id: String) -> int:
	for i in TOUS.size():
		if TOUS[i]["id"] == id:
			return i
	return -1


## Où est le musicien `i`, dans le monde : le repère de son instrument.
static func pose(i: int) -> Transform3D:
	var p: Vector3 = TOUS[i]["place"]
	return PlanTheatre.pose_scene() * Transform3D(Basis(Vector3.UP, deg_to_rad(p.z)), Vector3(p.x, PlanTheatre.SCENE_H, p.y))


## Une place sur la scène (x, z, orientation), dans le monde.
static func sur_scene(p: Vector3) -> Transform3D:
	return PlanTheatre.pose_scene() * Transform3D(Basis(Vector3.UP, deg_to_rad(p.z)), Vector3(p.x, PlanTheatre.SCENE_H, p.y))


static func lacet(t: Transform3D) -> float:
	return atan2(t.basis.z.x, t.basis.z.z)


# --- Où tombe chaque note, sur l'instrument ---------------------------------------------------------------------------------------------------

## Rang d'une note parmi les touches blanches (do 4 : 0) ; les noires tombent entre deux.
static func rang_blanc(midi: int) -> float:
	return 7.0 * floorf((midi - 60) / 12.0) + [0.0, 0.5, 1.0, 1.5, 2.0, 3.0, 3.5, 4.0, 4.5, 5.0, 5.5, 6.0][posmod(midi, 12)]


static func est_noire(midi: int) -> bool:
	return posmod(midi, 12) in [1, 3, 6, 8, 10]


## Le bout du doigt sur le clavier.
static func touche(midi: int) -> Vector3:
	return Vector3(-0.0235 * (rang_blanc(midi) - 2.0), 0.735 + (0.012 if est_noire(midi) else 0.0), 0.46 if est_noire(midi) else 0.41)


## Le milieu d'une lame du marimba.
static func lame(midi: int) -> Vector3:
	var r := clampf(rang_blanc(midi) - 1.0, -10.5, 10.5)
	return Vector3(-MARIMBA_NOTE * r, MARIMBA_H + (0.02 if est_noire(midi) else 0.0), 0.72 if est_noire(midi) else 0.45)


## Une corde de harpe : son pied sur la table et son haut sur la console, en (z, y). `u` : 0 la plus grave, 1 la plus aiguë.
static func corde_de_harpe(u: float) -> Array[Vector2]:
	var bas := HARPE_BAS.lerp(HARPE_EPAULE, 0.05 + 0.90 * u)
	var z := bas.x + 0.17 * (1.0 - u) + 0.015
	return [bas, Vector2(z, console_de_harpe(z) - 0.02)]


## Hauteur de la console de la harpe au-dessus de z.
static func console_de_harpe(z: float) -> float:
	var t := clampf((z - HARPE_EPAULE.x) / (HARPE_COLONNE.x - HARPE_EPAULE.x), 0.0, 1.0)
	return lerpf(1.34, HARPE_COLONNE.y, smoothstep(0.0, 1.0, t)) - 0.13 * sin(PI * minf(t * 1.25, 1.0))


static func nom_de_note(midi: int) -> String:
	return NOMS_DES_NOTES[posmod(midi, 12)]


# --- Ce qui se prend en main ----------------------------------------------------------------------------------------------------------------------------

## Les objets que le musicien prend : nom -> instrument. Chacun a son repère : l'origine là où on le tient (rosace de la
## guitare, chevalet du violon, bout de la baguette…), +Y vers la tête du manche ou la pointe, +Z vers les cordes.
const OBJETS := {"guitare": GUITARE, "violon": VIOLON, "archet": VIOLON, "flute": FLUTE, "baguette_g": BATTERIE, "baguette_d": BATTERIE, "mailloche_g": MARIMBA, "mailloche_d": MARIMBA}


## Où l'objet attend, dans le repère du musicien.
static func repos(objet: String) -> Transform3D:
	match objet:
		"guitare": return dresser(Vector3(0.62, 0.50, 0.10), Vector3(0.0, 1.0, -0.20), Vector3(0, 0.2, 1))
		"violon": return dresser(Vector3(0.62, 0.862, 0.02), Vector3(-0.35, 0.02, 0.9), Vector3.UP)
		"archet": return dresser(Vector3(0.82, 0.842, -0.22), Vector3(-0.38, 0.0, 0.9), Vector3.UP)
		"flute": return dresser(Vector3(0.78, 0.838, -0.06), Vector3(-0.92, 0.0, 0.40), Vector3.UP)
		"baguette_g": return dresser(Vector3(0.18, 0.632, 0.34), Vector3(-0.35, 0.0, 0.9), Vector3.UP)
		"baguette_d": return dresser(Vector3(0.08, 0.632, 0.33), Vector3(-0.10, 0.0, 0.9), Vector3.UP)
		"mailloche_g": return dresser(Vector3(0.30, MARIMBA_H + 0.022, 0.36), Vector3(-0.9, 0.0, 0.25), Vector3.UP)
		"mailloche_d": return dresser(Vector3(0.24, MARIMBA_H + 0.022, 0.46), Vector3(-0.9, 0.0, 0.12), Vector3.UP)
	return Transform3D.IDENTITY


## Un repère posé en `o` dont l'axe Y suit `y` et l'axe Z s'approche de `z`.
static func dresser(o: Vector3, y: Vector3, z: Vector3) -> Transform3D:
	y = y.normalized()
	var x := y.cross(z).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), o)
