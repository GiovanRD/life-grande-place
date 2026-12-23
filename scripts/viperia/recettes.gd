class_name Recettes
extends RefCounted
## Le grimoire du chaudron de Vipéria : ce qu'on peut y jeter, et ce qui arrive à ceux qui sont autour.
##
## Un mélange, c'est trois ingrédients, dans n'importe quel ordre, deux fois le même si l'on veut. Une recette exacte donne
## tout son effet ; à un ingrédient près, l'effet est bref ; sinon, le chaudron crache de la suie.

const COMBIEN := 3
const BREF := 9.0                          # secondes, quand la recette n'est pas tout à fait la bonne

const INGREDIENTS: Array[Dictionary] = [
	{"nom": "Champignon de lune", "un": "un champignon de lune", "couleur": Color("3fe0e8")},
	{"nom": "Pétale de lys", "un": "un pétale de lys", "couleur": Color("b45cf0")},
	{"nom": "Poussière d'aile", "un": "de la poussière d'aile", "couleur": Color("ffc24a")},
	{"nom": "Bave de crapaud", "un": "de la bave de crapaud", "couleur": Color("7be04a")},
	{"nom": "Rosée de lune", "un": "de la rosée de lune", "couleur": Color("a8c8ff")},
	{"nom": "Écaille de vipère", "un": "une écaille de vipère", "couleur": Color("1fa86a")},
	{"nom": "Éclat d'améthyste", "un": "un éclat d'améthyste", "couleur": Color("e65cd8")},
	{"nom": "Piment de braise", "un": "un piment de braise", "couleur": Color("ff5a2a")},
]

## Les recettes à découvrir. « avec » : trois numéros d'ingrédients, du plus petit au plus grand. « dit » : ce que l'on
## annonce, derrière le nom de la personne ; « indice » : ce qu'en dit le grimoire tant qu'on ne l'a pas trouvée.
const RECETTES: Array[Dictionary] = [
	{"effet": "geant", "nom": "Potion de géant", "avec": [0, 6, 7], "duree": 30.0, "dit": "touche les branches !", "indice": "Un chapeau qui brille, un cristal, et ce qui brûle la langue."},
	{"effet": "minuscule", "nom": "Goutte de fourmi", "avec": [0, 2, 4], "duree": 30.0, "dit": "tient dans une chaussure !", "indice": "Un champignon, une goutte de rosée, un soupçon d'aile : gare aux semelles."},
	{"effet": "tete", "nom": "Grosse tête", "avec": [3, 6, 7], "duree": 32.0, "dit": "a pris la grosse tête !", "indice": "Du cristal et de la bave, relevés d'un piment. Ça monte à la tête."},
	{"effet": "champignon", "nom": "Racine de lune", "avec": [0, 0, 0], "duree": 25.0, "dit": "prend racine et s'allume.", "indice": "Trois fois la même lueur."},
	{"effet": "grenouille", "nom": "Baiser du crapaud", "avec": [3, 3, 4], "duree": 28.0, "dit": "attend un baiser. Croâ.", "indice": "Ce que laisse le crapaud, deux fois, et une goutte de rosée."},
	{"effet": "vipere", "nom": "Mue de Vipéria", "avec": [1, 5, 5], "duree": 28.0, "dit": "ondule comme une vraie vipère.", "indice": "Deux écailles et une fleur : la forêt te reconnaîtra."},
	{"effet": "citrouille", "nom": "Lanterne d'automne", "avec": [0, 1, 7], "duree": 26.0, "dit": "roule comme une citrouille !", "indice": "Du feu, une fleur et un champignon : tu souriras de toutes tes dents."},
	{"effet": "papillon", "nom": "Envol de LIFE", "avec": [1, 2, 2], "duree": 32.0, "dit": "s'envole en papillon d'or.", "indice": "Deux fois la poussière d'aile, et la fleur où l'on se pose."},
	{"effet": "fantome", "nom": "Souffle de brume", "avec": [4, 4, 6], "duree": 32.0, "dit": "n'est plus qu'un fantôme…", "indice": "Deux gouttes de rosée sur un cristal : on voit à travers."},
	{"effet": "arcenciel", "nom": "Mille couleurs", "avec": [1, 2, 6], "duree": 40.0, "dit": "brille de mille couleurs.", "indice": "La fleur, l'aile et le cristal, un de chaque."},
	{"effet": "lune", "nom": "Pas de lune", "avec": [2, 4, 6], "duree": 32.0, "dit": "ne pèse plus rien. Sautez !", "indice": "Rosée, cristal et poussière d'aile : saute, tu verras."},
	{"effet": "danse", "nom": "Pieds fous", "avec": [2, 7, 7], "duree": 15.0, "dit": "ne contrôle plus ses pieds !", "indice": "Deux piments et une poussière d'aile : tes pieds ne t'obéiront plus."},
]
const RATE := {"effet": "suie", "nom": "Raté !", "avec": [], "duree": 9.0, "dit": "est couvert de suie. Raté !", "indice": ""}


## Celles que ce joueur a trouvées : un chiffre binaire par recette (gardé dans son profil par Jeu).
static var grimoire := 0


static func connue(i: int) -> bool:
	return grimoire & (1 << i) != 0


static func combien() -> int:
	var n := 0
	for i in RECETTES.size():
		n += int(connue(i))
	return n


## Ce que donne un mélange : {recette: son numéro ou -1, effet: numéro (RECETTES.size() : la suie), duree}.
static func melanger(dans: Array) -> Dictionary:
	var m := dans.duplicate()
	m.sort()
	for i in RECETTES.size():
		if RECETTES[i]["avec"] == m:
			return {"recette": i, "effet": i, "duree": RECETTES[i]["duree"]}
	# À un ingrédient près : la première recette qui convient, en partant d'un endroit qui dépend du mélange.
	var de: int = (m[0] * 5 + m[1] * 3 + m[2]) % RECETTES.size()
	for k in RECETTES.size():
		var i: int = (de + k) % RECETTES.size()
		if communs(RECETTES[i]["avec"], m) == COMBIEN - 1:
			return {"recette": -1, "effet": i, "duree": BREF}
	return {"recette": -1, "effet": RECETTES.size(), "duree": RATE["duree"]}


## Combien d'ingrédients deux mélanges ont en commun.
static func communs(a: Array, b: Array) -> int:
	var reste := b.duplicate()
	var n := 0
	for x in a:
		var i := reste.find(x)
		if i >= 0:
			reste.remove_at(i)
			n += 1
	return n


static func fiche(effet: int) -> Dictionary:
	return RECETTES[effet] if effet >= 0 and effet < RECETTES.size() else RATE


## La couleur que prend la potion.
static func teinte(dans: Array) -> Color:
	if dans.is_empty():
		return Color(0.70, 0.18, 1.0)
	var c := Color(0, 0, 0)
	for i: int in dans:
		c += INGREDIENTS[i]["couleur"]
	c /= dans.size()
	c.s = minf(c.s * 1.35 + 0.1, 1.0)
	c.v = 1.0
	return Color(c, 1.0)
