class_name PlanChateau
## Le plan du Château LIFE : ses pièces, ses portes et ce qui s'y trouve. On y entre par le grand arc du palais, sur la
## Grande Place.
##
## Repère : l'axe du château est x = 0, le trône est vers -Z, l'entrée vers +Z. Tous les sols sont à y = 0, sauf
## l'estrade du trône.
##
##            jardin d'hiver
##   chambre |  salle du  | salle du
##   royale  |   trône    |  trésor
##   salle de| grand hall | biblio-
##   banquet |  (entrée)  |  thèque

const CAMERA_CHAMP := 50.0
const JOUEUR_DEPART := Vector3(0.0, 0.0, 14.4)
const PORTAIL := Vector2(0.0, 17.75)               # retour vers la Grande Place
## Vue d'ouverture : la salle du trône, depuis son seuil.
const OUVERTURE := Vector3(0.0, 2.15, 2.6)
const OUVERTURE_TANGAGE := 5.0

## Les pièces : rectangle au sol (x, z, largeur, longueur) et hauteur. Les murs entre deux pièces ont 2 m d'épaisseur.
const PIECES := {
	"hall": Rect2(-7, 6, 14, 12), "trone": Rect2(-8, -26, 16, 30), "banquet": Rect2(-25, 5, 16, 14), "biblio": Rect2(9, 5, 14, 14),
	"chambre": Rect2(-23, -25, 13, 13), "tresor": Rect2(10, -25, 12, 12), "jardin": Rect2(-10, -46, 20, 18),
}
const HAUTEURS := {"hall": 8.4, "trone": 12.0, "banquet": 6.4, "biblio": 7.2, "chambre": 5.8, "tresor": 5.4, "jardin": 9.0}
const NOMS := {"hall": "Le grand hall", "trone": "La salle du trône", "banquet": "La salle de banquet", "biblio": "La bibliothèque", "chambre": "La chambre royale", "tresor": "La salle du trésor", "jardin": "Le jardin d'hiver"}

## Les portes : les deux pièces, le milieu (x, z), la demi-largeur, le sens du passage (« z » ou « x »), la naissance de
## l'arc et sa flèche.
const PORTES: Array[Array] = [
	["hall", "trone", Vector2(0, 5), 1.75, "z", 3.5, 1.9],
	["hall", "banquet", Vector2(-8, 12), 1.30, "x", 2.7, 1.3],
	["hall", "biblio", Vector2(8, 12), 1.30, "x", 2.7, 1.3],
	["trone", "chambre", Vector2(-9, -22.7), 0.95, "x", 2.35, 0.95],
	["trone", "tresor", Vector2(9, -22.7), 0.95, "x", 2.35, 0.95],
	["trone", "jardin", Vector2(-6.6, -27), 0.95, "z", 2.35, 0.95],
	["trone", "jardin", Vector2(6.6, -27), 0.95, "z", 2.35, 0.95],
]

# --- La salle du trône ---
const COLONNE_X := 5.3
const COLONNES_Z: Array[float] = [0.5, -4.5, -9.5, -14.5, -19.5]
const TRAVEES_Z: Array[float] = [-2.0, -7.0, -12.0, -17.0]        # les fenêtres
const ARCADE_H := 5.0                # dessus des chapiteaux
const BAS_COTE_H := 7.2
const VOUTE_H := 8.3                 # naissance de la voûte
const VOUTE_R := 4.95
const ESTRADE_H := 0.90
const ESTRADE_X := 4.4
const ESTRADE_Z := -20.4             # haut des marches
const MARCHES := 5
const MARCHES_X := 3.2
const MARCHES_Z := -18.6             # pied des marches
const TRONE := Vector2(0.0, -24.0)
const TAPIS_DEMI := 1.45

const LUSTRES: Array[Vector4] = [Vector4(0, 6.5, -2.0, 1.25), Vector4(0, 6.5, -9.5, 1.45), Vector4(0, 6.9, -16.4, 1.25)]     # x, bas, z, rayon

# --- Le grand hall ---
const ARMURES: Array[Vector3] = [Vector3(-3.1, 6.75, 0), Vector3(3.1, 6.75, 0), Vector3(20.9, -21.6, -90), Vector3(20.9, -19.0, -90), Vector3(20.9, -16.4, -90)]    # x, z, orientation
const VASES: Array[Vector2] = [Vector2(-6.2, 6.9), Vector2(6.2, 6.9), Vector2(-6.2, 17.1), Vector2(6.2, 17.1)]

# --- La salle de banquet ---
const TABLE := Vector4(-17.0, 12.0, 4.6, 0.82)       # x, z, demi-longueur (selon x), demi-largeur
const TABLE_H := 0.76
const CHAISES_X: Array[float] = [-3.75, -2.5, -1.25, 0.0, 1.25, 2.5, 3.75]
const BUFFET := Vector4(-17.0, 18.35, 1.9, 0.42)

# --- La bibliothèque ---
const GLOBE := Vector2(16.0, 12.0)
const PUPITRE := Vector4(16.0, 7.9, 1.5, 0.62)       # la table de lecture : x, z, demi-longueur, demi-largeur
const RAYON_P := 0.42                                # profondeur des rayonnages
const FAUTEUILS: Array[Vector3] = [Vector3(20.6, 10.4, -40), Vector3(20.6, 13.6, -140), Vector3(12.7, 15.6, 130), Vector3(14.6, 16.6, 170)]
const ECHELLE := Vector2(12.4, 5.75)

# --- La chambre royale ---
const LIT := Vector4(-20.9, -18.5, 1.25, 1.15)       # x, z (milieu du lit), demi-longueur (selon x), demi-largeur
const COIFFEUSE := Vector3(-13.4, -24.35, 0)
const TABOURET := Vector2(-13.4, -23.45)
const ARMOIRE := Vector3(-19.4, -12.55, 180)
const BERGERES: Array[Vector3] = [Vector3(-14.9, -14.6, 150), Vector3(-12.6, -14.6, -150)]

# --- La salle du trésor ---
const COURONNE := Vector2(16.0, -19.0)
const TAS: Array[Vector4] = [Vector4(12.4, -14.8, 1.7, 1.05), Vector4(19.8, -14.3, 1.5, 0.80), Vector4(12.6, -24.0, 1.1, 0.55), Vector4(18.6, -24.0, 1.8, 1.15)]    # x, z, rayon, hauteur
const COFFRES: Array[Vector3] = [Vector3(14.9, -14.2, 180), Vector3(17.4, -14.0, 170), Vector3(15.4, -24.1, 8)]

# --- Le jardin d'hiver ---
const FONTAINE := Vector2(0.0, -37.0)
const FONTAINE_R := 2.1
const BANCS_JARDIN: Array[Vector3] = [Vector3(-5.6, -37.0, 90), Vector3(5.6, -37.0, -90), Vector3(-2.6, -43.4, 20), Vector3(2.6, -43.4, -20)]
const MASSIFS: Array[Vector4] = [      # x, z, demi-longueur, demi-largeur
	Vector4(-8.6, -37.0, 0.95, 6.6), Vector4(8.6, -37.0, 0.95, 6.6), Vector4(0.0, -45.0, 6.4, 0.75), Vector4(0.0, -29.5, 3.6, 0.8),
]

const PROMENADES := {
	"Le trône": [Vector3(0, 0, 4.0), Vector3(0, 0, -17.6), Vector3(0, 0.9, -21.6)],
	"La salle de banquet": [Vector3(-10.6, 0, 12.0), Vector3(-15.0, 0, 9.4), Vector3(-20.6, 0, 9.4)],
	"La bibliothèque": [Vector3(10.6, 0, 12.0), Vector3(13.8, 0, 11.0)],
	"La chambre royale": [Vector3(-6.8, 0, -21.0), Vector3(-11.6, 0, -22.7), Vector3(-15.6, 0, -19.6)],
	"La salle du trésor": [Vector3(6.8, 0, -21.0), Vector3(11.4, 0, -22.4), Vector3(14.0, 0, -20.4)],
	"Le jardin d'hiver": [Vector3(6.8, 0, -21.0), Vector3(6.6, 0, -29.4), Vector3(4.2, 0, -34.4)],
}


## La pièce où se trouve ce point, passages compris (la première des deux) ; vide si c'est dans un mur.
static func piece(p: Vector2, marge := 0.0) -> String:
	for nom: String in PIECES:
		if (PIECES[nom] as Rect2).grow(-marge).has_point(p):
			return nom
	for d in PORTES:
		if passage(d, 0.02, -marge).has_point(p):
			return d[0]
	return ""


## Le rectangle d'une porte : l'épaisseur du mur, prolongée de `plus` mètres dans chaque pièce, élargie de `large`.
static func passage(d: Array, plus := 0.0, large := 0.0) -> Rect2:
	var c: Vector2 = d[2]
	var demi := Vector2(float(d[3]) + large, 1.0 + plus) if d[4] == "z" else Vector2(1.0 + plus, float(d[3]) + large)
	return Rect2(c - demi, demi * 2.0)


## Hauteur du sol : l'estrade du trône et ses marches.
static func sol(p: Vector2) -> float:
	if p.y > MARCHES_Z or p.y < -26.0 or absf(p.x) > ESTRADE_X:
		return 0.0
	if p.y <= ESTRADE_Z:
		return ESTRADE_H
	return ESTRADE_H * (MARCHES_Z - p.y) / (MARCHES_Z - ESTRADE_Z) if absf(p.x) <= MARCHES_X else 0.0


## La voûte de la salle du trône, au-dessus de x.
static func voute(x: float) -> float:
	return VOUTE_H + (HAUTEURS["trone"] - VOUTE_H) * sqrt(maxf(1.0 - pow(x / VOUTE_R, 2.0), 0.0))
