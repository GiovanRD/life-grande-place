class_name JeuxArcade
## Les jeux de l'Arcade LIFE : leur nom, comment on y joue, où l'on se tient devant et d'où on les regarde, et combien de tickets ils
## rapportent. Aucun jeu ne coûte de l'argent, et rien ne s'y mise : on gagne des tickets en jouant bien, les tickets servent à la
## pince et au comptoir des lots.
##
## Repère d'une borne : le sol est à y = 0, son avant regarde vers +Z. `corps` : demi-largeur, puis z du fond et de l'avant.
## `places` : où se tiennent les joueurs (x, z, orientation en degrés). `oeil` et `cible` : la caméra du premier. `haut` : jusqu'où monte
## le meuble. `panneau` : le milieu de son panneau de scores, et sa largeur (il est haut des quatre cinquièmes).

## Sur l'écran d'une borne ; un objet à lancer ; ou un jeu à part (la pince, le hockey, le comptoir).
enum Genre { ECRAN, LANCER, TAPER, PINCE, HOCKEY }

const JEUX := {
	"flipper": {"nom": "Le Papillon d'or", "quoi": "Flipper", "genre": Genre.ECRAN, "corps": Vector3(0.38, -0.72, 0.70), "places": [Vector3(0, 1.10, 180)],
		"haut": 2.8, "panneau": Vector4(0, 2.42, -0.60, 0.80), "oeil": Vector3(0.75, 1.95, 2.05), "cible": Vector3(0.45, 1.15, -0.3), "ticket": 1500, "unite": "points",
		"regles": "Gardez la bille en jeu avec les deux battes.\n\nMaintenez A pour tirer le lanceur, relâchez pour envoyer la bille. Allumez les quatre lettres L, I, F, E pour doubler tous les points.",
		"doigt": "Touchez la moitié gauche ou droite de l'écran : la batte de ce côté se lève.", "clavier": "Flèches gauche et droite (ou Q et D) : les battes. A : le lanceur."},
	"glouton": {"nom": "Luciole gourmande", "quoi": "Labyrinthe", "genre": Genre.ECRAN, "corps": Vector3(0.45, -0.40, 0.33), "places": [Vector3(0, 0.85, 180)],
		"haut": 2.8, "panneau": Vector4(0, 2.42, 0.0, 0.84), "oeil": Vector3(0.72, 1.76, 1.72), "cible": Vector3(0.45, 1.36, 0.0), "ticket": 150, "unite": "points",
		"regles": "La luciole mange tout le pollen du jardin sans se faire prendre par les quatre ombres.\n\nUne grande fleur rend les ombres peureuses pendant quelques secondes : c'est à vous de les attraper.",
		"doigt": "Glissez le doigt dans la direction où aller.", "clavier": "Flèches, ou Z Q S D."},
	"meteores": {"nom": "Pluie d'étoiles", "quoi": "Tir dans l'espace", "genre": Genre.ECRAN, "corps": Vector3(0.45, -0.40, 0.33), "places": [Vector3(0, 0.85, 180)],
		"haut": 2.8, "panneau": Vector4(0, 2.42, 0.0, 0.84), "oeil": Vector3(0.72, 1.76, 1.72), "cible": Vector3(0.45, 1.36, 0.0), "ticket": 400, "unite": "points",
		"regles": "Votre vaisseau-papillon dérive au milieu des rochers du ciel. Cassez-les en morceaux, puis en poussière, sans en toucher un seul.\n\nLes cristaux qui s'en échappent donnent un bouclier.",
		"doigt": "Le manche dirige le vaisseau, le bouton A tire (gardez-le enfoncé).", "clavier": "Flèches ou Z Q S D : diriger. A : tirer."},
	"cristaux": {"nom": "Casse-cristaux", "quoi": "Briques", "genre": Genre.ECRAN, "corps": Vector3(0.45, -0.40, 0.33), "places": [Vector3(0, 0.85, 180)],
		"haut": 2.8, "panneau": Vector4(0, 2.42, 0.0, 0.84), "oeil": Vector3(0.72, 1.76, 1.72), "cible": Vector3(0.45, 1.36, 0.0), "ticket": 160, "unite": "points",
		"regles": "Renvoyez la perle pour briser tous les cristaux du vitrail.\n\nCertains lâchent un cadeau : raquette plus large, trois perles, ou perle ralentie. Attrapez-le !",
		"doigt": "Glissez le doigt : la raquette le suit. A lance la perle.", "clavier": "Flèches ou Q et D : la raquette. A : lancer la perle."},
	"chenille": {"nom": "La chenille", "quoi": "Serpent", "genre": Genre.ECRAN, "corps": Vector3(0.45, -0.40, 0.33), "places": [Vector3(0, 0.85, 180)],
		"haut": 2.8, "panneau": Vector4(0, 2.42, 0.0, 0.84), "oeil": Vector3(0.72, 1.76, 1.72), "cible": Vector3(0.45, 1.36, 0.0), "ticket": 8, "unite": "points",
		"regles": "La chenille grandit à chaque feuille. Ne touchez ni les bords, ni votre propre queue.\n\nToutes les dix feuilles, elle devient papillon : vous repartez petite, et les points comptent double, puis triple…",
		"doigt": "Glissez le doigt dans la direction où aller.", "clavier": "Flèches, ou Z Q S D."},
	"memoire": {"nom": "Les quatre ailes", "quoi": "Mémoire", "genre": Genre.ECRAN, "corps": Vector3(0.45, -0.40, 0.33), "places": [Vector3(0, 0.85, 180)],
		"haut": 2.8, "panneau": Vector4(0, 2.42, 0.0, 0.84), "oeil": Vector3(0.72, 1.76, 1.72), "cible": Vector3(0.45, 1.36, 0.0), "ticket": 1, "unite": "notes",
		"regles": "Le papillon allume ses ailes l'une après l'autre, chacune avec sa note. Refaites la même mélodie.\n\nElle s'allonge d'une note à chaque fois.",
		"doigt": "Touchez les ailes.", "clavier": "Flèches : haut, droite, bas, gauche."},
	"danse": {"nom": "Danse des néons", "quoi": "Rythme", "genre": Genre.ECRAN, "corps": Vector3(0.92, -0.98, -0.42), "places": [Vector3(0, 0.36, 180)],
		"haut": 3.7, "panneau": Vector4(0, 3.06, -0.66, 1.50), "oeil": Vector3(1.15, 2.05, 2.75), "cible": Vector3(0.75, 1.15, -0.4), "ticket": 220, "unite": "points",
		"regles": "Les flèches montent en musique. Appuyez au moment où elles passent sur la ligne d'or : la note sonne juste.\n\nLes longues séries multiplient les points.",
		"doigt": "Touchez les quatre flèches du bas.", "clavier": "Flèches, ou Q S Z D."},
	"panier": {"nom": "Le panier d'or", "quoi": "Basket", "genre": Genre.LANCER, "corps": Vector3(0.78, -1.40, 1.28), "places": [Vector3(-0.30, 1.88, 180)],
		"haut": 4.5, "panneau": Vector4(0, 4.02, -0.60, 1.10), "oeil": Vector3(0.42, 1.86, 3.65), "cible": Vector3(0.10, 1.86, -0.9), "ticket": 2, "unite": "points", "objet": "le ballon", "duree": 45.0,
		"regles": "Quarante-cinq secondes pour marquer un maximum de paniers : deux points chacun.\n\nDans les quinze dernières secondes, le panier bouge et chaque tir vaut trois points."},
	"rampe": {"nom": "La rampe aux lunes", "quoi": "Boules", "genre": Genre.LANCER, "corps": Vector3(0.52, -1.62, 1.45), "places": [Vector3(-0.10, 1.98, 180)],
		"haut": 3.1, "panneau": Vector4(0, 2.68, -1.50, 0.98), "oeil": Vector3(0.42, 2.10, 3.55), "cible": Vector3(0.10, 0.95, -1.0), "ticket": 14, "unite": "points", "objet": "la boule", "essais": 9,
		"regles": "Neuf boules à faire rouler sur la rampe. Elles sautent et retombent dans une lune : de dix à cent points.\n\nLes petites lunes du haut valent cent, mais il faut doser."},
	"boites": {"nom": "Le chamboule-tout", "quoi": "Boîtes à renverser", "genre": Genre.LANCER, "corps": Vector3(1.18, -1.15, 1.12), "places": [Vector3(-0.35, 1.66, 180)],
		"haut": 4.2, "panneau": Vector4(0, 3.66, 0.06, 1.25), "oeil": Vector3(0.42, 1.82, 3.20), "cible": Vector3(0.10, 1.16, -0.7), "ticket": 2, "unite": "points", "objet": "la balle", "essais": 9,
		"regles": "Trois pyramides de boîtes, trois balles pour chacune. Un point par boîte renversée, et cinq de plus si la pyramide tombe tout entière.\n\nVisez le bas !"},
	"flechettes": {"nom": "Les fléchettes de lune", "quoi": "Fléchettes", "genre": Genre.LANCER, "corps": Vector3(0.62, -1.42, -1.20), "places": [Vector3(-0.22, 1.22, 180)],
		"haut": 3.7, "panneau": Vector4(0, 3.17, -1.27, 1.10), "oeil": Vector3(0.30, 1.86, 2.05), "cible": Vector3(0.10, 1.68, -1.2), "ticket": 14, "unite": "points", "objet": "la fléchette", "essais": 9,
		"regles": "Neuf fléchettes. Le cœur d'or vaut cinquante, l'anneau suivant vingt-cinq, puis quinze, dix et cinq.\n\nVotre main tremble un peu : lancez quand le viseur passe où il faut."},
	"quilles": {"nom": "Les quilles de cristal", "quoi": "Bowling", "genre": Genre.LANCER, "corps": Vector3(0.70, -4.75, 4.35), "places": [Vector3(-0.32, 5.05, 180)],
		"haut": 0.5, "panneau": Vector4(0, 2.24, -2.86, 1.36), "oeil": Vector3(0.40, 1.95, 7.20), "cible": Vector3(0.05, 0.55, 0.6), "ticket": 4, "unite": "points", "objet": "la boule", "essais": 10,
		"regles": "Cinq manches de deux boules. Un point par quille.\n\nToutes les quilles du premier coup : dix points de plus. En deux coups : cinq de plus."},
	"taupes": {"nom": "Tape-champignons", "quoi": "Réflexes", "genre": Genre.TAPER, "corps": Vector3(0.62, -0.62, 0.52), "places": [Vector3(-0.84, 0.86, 170)],
		"haut": 3.0, "panneau": Vector4(0, 2.53, -0.54, 1.14), "oeil": Vector3(0.34, 2.36, 1.72), "cible": Vector3(-0.02, 0.80, -0.10), "ticket": 3, "unite": "points", "duree": 40.0,
		"regles": "Quarante secondes. Tapez les champignons dès qu'ils sortent : un point, trois pour ceux qui brillent.\n\nLaissez les hérissons tranquilles : ils piquent, et font perdre deux points.",
		"doigt": "Touchez les champignons.", "clavier": "Cliquez sur les champignons, ou touches 1 à 9."},
	"pince": {"nom": "La pince aux trésors", "quoi": "Pince", "genre": Genre.PINCE, "corps": Vector3(0.50, -0.50, 0.50), "places": [Vector3(-0.52, 1.04, 168)],
		"haut": 3.0, "panneau": Vector4(0, 2.60, 0.10, 0.96), "oeil": Vector3(0.36, 1.98, 2.20), "cible": Vector3(0.16, 1.32, 0.0), "ticket": 0, "unite": "lots",
		"regles": "Placez la pince au-dessus du lot voulu, puis touchez A : elle descend, se referme et remonte.\n\nPlus elle est bien centrée, moins le lot glisse. Une partie coûte dix tickets : ils se gagnent sur les autres jeux.",
		"doigt": "Le manche déplace la pince, A la fait descendre.", "clavier": "Flèches ou Z Q S D : déplacer. A : descendre."},
	"hockey": {"nom": "Hockey des glaces", "quoi": "Hockey à deux", "genre": Genre.HOCKEY, "corps": Vector3(0.72, -1.36, 1.36), "places": [Vector3(0, 1.86, 180), Vector3(0, -1.86, 0)],
		"haut": 1.0, "panneau": Vector4(0, 2.92, 0.17, 1.10), "oeil": Vector3(0, 3.15, 2.35), "cible": Vector3(0, 0.78, 0.36), "ticket": 0, "unite": "victoires",
		"regles": "Il faut être deux, chacun à un bout de la glace. Le premier à cinq buts gagne.\n\nPoussez le palet avec votre maillet ; il rebondit sur les bords. On ne passe pas la ligne du milieu.",
		"doigt": "Votre maillet suit votre doigt.", "clavier": "Votre maillet suit la souris."},
}

## La couleur de chaque jeu : le cadre de son panneau de scores.
const TONS := {
	"flipper": Color("ffb43a"), "glouton": Color("ff6ab4"), "meteores": Color("6ac8ff"), "cristaux": Color("a06aff"), "chenille": Color("7ff0a8"), "memoire": Color("ffc04a"), "danse": Color("ff5aa8"),
	"panier": Color("ff8a3a"), "rampe": Color("6ac8ff"), "boites": Color("ff5a7a"), "flechettes": Color("c08aff"), "quilles": Color("6ad8ff"), "taupes": Color("8ae07a"), "pince": Color("ff7ac0"), "hockey": Color("7ad0ff"),
}
## Ici le score est un total qui grandit (lots attrapés, matchs gagnés) : chacun n'a qu'une ligne au tableau.
const TOTAUX: Array[String] = ["pince", "hockey"]

const PAR_PARTIE := 40                     # tickets au plus, pour une partie
const PRIX_PINCE := 10
const LANCER_DOIGT := "Glissez le doigt vers la cible : plus le geste est vif, plus %s part loin. Ou maintenez A, puis relâchez."
const LANCER_CLAVIER := "Glissez la souris vers la cible, ou maintenez A et relâchez dans la zone verte. Flèches : viser."


static func fiche(jeu: String) -> Dictionary:
	return JEUX[jeu]


static func genre(jeu: String) -> Genre:
	return JEUX[jeu]["genre"]


static func comment(jeu: String) -> String:
	var j: Dictionary = JEUX[jeu]
	if j["genre"] == Genre.LANCER:
		return LANCER_DOIGT % j["objet"] if Telephone.est_la() else LANCER_CLAVIER
	return j["doigt"] if Telephone.est_la() else j["clavier"]


## Ce que vaut une partie. Jouer, même mal, rapporte toujours un ticket.
static func tickets(jeu: String, score: int) -> int:
	var pas: int = JEUX[jeu]["ticket"]
	if pas <= 0 or score <= 0:
		return 0
	@warning_ignore("integer_division")
	return clampi(score / pas, 1, PAR_PARTIE)


## Où se tient le joueur de cette borne, et vers où il regarde.
static func place(borne: int, k: int) -> Vector3:
	var q: Vector3 = JEUX[PlanArcade.BORNES[borne][0]]["places"][k]
	return PlanArcade.borne(borne) * Vector3(q.x, 0, q.y)


static func angle(borne: int, k: int) -> float:
	var q: Vector3 = JEUX[PlanArcade.BORNES[borne][0]]["places"][k]
	return wrapf(deg_to_rad(float(PlanArcade.BORNES[borne][3]) + q.z), -PI, PI)


## Où l'habitant du salon attend qu'on l'invite à jouer, à côté de la table de hockey ; il regarde vers GUET.
const GUET := -41.0


static func a_cote_du_hockey() -> Vector3:
	return PlanArcade.borne(PlanArcade.ou_est("hockey")) * Vector3(1.35, 0, -1.55)


static func vue(borne: int, k: int) -> Dictionary:
	var j: Dictionary = JEUX[PlanArcade.BORNES[borne][0]]
	var t := PlanArcade.borne(borne) * Transform3D(Basis(Vector3.UP, PI * k), Vector3.ZERO)
	return {"oeil": t * (j["oeil"] as Vector3), "cible": t * (j["cible"] as Vector3)}


## Le panneau de scores d'une borne : son repère, l'image vers +Z, et sa taille. Celui du hockey se lit des deux côtés.
const PENCHE := 8.0

static func panneau(borne: int, cote := 0) -> Transform3D:
	var p: Vector4 = JEUX[PlanArcade.BORNES[borne][0]]["panneau"]
	return PlanArcade.borne(borne) * Transform3D(Basis(Vector3.UP, PI * cote), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(PENCHE)), Vector3(p.x, p.y, p.z))


static func large_panneau(borne: int) -> float:
	return JEUX[PlanArcade.BORNES[borne][0]]["panneau"].w


## Ce qui empêche de marcher : des ronds (x, z, rayon) le long du corps de la borne.
static func emprise(borne: int) -> Array[Vector3]:
	var j: Dictionary = JEUX[PlanArcade.BORNES[borne][0]]
	var c: Vector3 = j["corps"]
	var t := PlanArcade.borne(borne)
	var r: Array[Vector3] = []
	var l := c.x * 2.0
	var p := c.z - c.y
	var rayon := minf(l, p) * 0.5
	var n := ceili((maxf(l, p) - rayon * 2.0) / maxf(rayon, 0.1)) + 1
	for i in n:
		var k := 0.5 if n == 1 else float(i) / (n - 1)
		var q := Vector3(0, 0, lerpf(c.y + rayon, c.z - rayon, k)) if p >= l else Vector3(lerpf(-c.x + rayon, c.x - rayon, k), 0, (c.y + c.z) * 0.5)
		var m := t * q
		r.append(Vector3(m.x, m.z, rayon + 0.04))
	return r
