class_name Cannes
## Le matériel du pêcheur : les cannes, les appâts, et ce que Barnabé en demande au comptoir.
##
## Chaque canne ajoute ses qualités à celles du pêcheur : la puissance (les dégâts), l'adresse (les coups parfaits) et la
## maîtrise (le poisson bouge moins vite sur la jauge et s'échappe moins). Le prix en poissons : [petits, moyens, grands].

const CANNES: Array[Dictionary] = [
	{"nom": "Canne prêtée", "niveau": 1, "qualites": [0, 0, 0], "pieces": 0, "poissons": [0, 0, 0], "teinte": Color("8a6a4a"), "fil": Color("c9b79a")},
	{"nom": "Canne de roseau", "niveau": 1, "qualites": [2, 2, 5], "pieces": 1000, "poissons": [0, 0, 0], "teinte": Color("c8a35c"), "fil": Color("f0dfb8")},
	{"nom": "Colosse de saule", "niveau": 5, "qualites": [4, 2, 4], "pieces": 300, "poissons": [6, 2, 0], "teinte": Color("8a3a34"), "fil": Color("ffcf9a")},
	{"nom": "Libellule de saule", "niveau": 5, "qualites": [2, 15, 2], "pieces": 300, "poissons": [6, 2, 0], "teinte": Color("2f8f8a"), "fil": Color("c8fff4")},
	{"nom": "Héron de saule", "niveau": 5, "qualites": [2, 1, 18], "pieces": 300, "poissons": [6, 2, 0], "teinte": Color("5b6bb8"), "fil": Color("d4dcff")},
	{"nom": "Colosse de laiton", "niveau": 10, "qualites": [8, 4, 8], "pieces": 600, "poissons": [10, 5, 1], "teinte": Color("a4483a"), "fil": Color("ffd9a0")},
	{"nom": "Libellule de laiton", "niveau": 10, "qualites": [4, 34, 4], "pieces": 600, "poissons": [10, 5, 1], "teinte": Color("36a59a"), "fil": Color("d0fff6")},
	{"nom": "Héron de laiton", "niveau": 10, "qualites": [4, 2, 32], "pieces": 600, "poissons": [10, 5, 1], "teinte": Color("6a7bd0"), "fil": Color("dfe5ff")},
	{"nom": "Colosse de nacre", "niveau": 15, "qualites": [13, 6, 12], "pieces": 1200, "poissons": [15, 8, 3], "teinte": Color("d8727a"), "fil": Color("ffe4d0")},
	{"nom": "Libellule de nacre", "niveau": 15, "qualites": [7, 58, 6], "pieces": 1200, "poissons": [15, 8, 3], "teinte": Color("7ad6c4"), "fil": Color("e4fffa")},
	{"nom": "Héron de nacre", "niveau": 15, "qualites": [7, 4, 48], "pieces": 1200, "poissons": [15, 8, 3], "teinte": Color("a4b2f4"), "fil": Color("f0f3ff")},
	{"nom": "Colosse de cristal", "niveau": 20, "qualites": [19, 9, 16], "pieces": 2500, "poissons": [20, 12, 6], "teinte": Color("ff9a70"), "fil": Color("fff0dc")},
	{"nom": "Libellule de cristal", "niveau": 20, "qualites": [11, 90, 10], "pieces": 2500, "poissons": [20, 12, 6], "teinte": Color("a4fff0"), "fil": Color("ffffff")},
	{"nom": "Héron de cristal", "niveau": 20, "qualites": [11, 6, 64], "pieces": 2500, "poissons": [20, 12, 6], "teinte": Color("cfa8ff"), "fil": Color("ffffff")},
]
## Pour qui sont les trois familles de cannes, à partir de la troisième.
const FAMILLES: Array[String] = ["puissante : pour tout le monde", "adroite : pour qui vise les coups parfaits", "calme : le poisson bouge moins vite"]

## `chances` : petit, moyen, grand, trésor.
const APPATS: Array[Dictionary] = [
	{"nom": "Ver luisant", "chances": [0.72, 0.23, 0.04, 0.01], "dit": "surtout de petits poissons", "teinte": Color("b8f07a")},
	{"nom": "Mouche de soie", "chances": [0.50, 0.36, 0.11, 0.03], "dit": "un peu de tout, et des trésors", "teinte": Color("f29ad8")},
	{"nom": "Vairon d'argent", "chances": [0.26, 0.50, 0.22, 0.02], "dit": "les moyens et les grands", "teinte": Color("bcd6ee")},
]
const QUALITES: Array[String] = ["", " de choix", " royal"]
const PRIX_APPAT := 20                     # la pièce, vendus par cinq
const PAR := 5
## Les appâts de choix s'échangent contre du poisson : trois appâts pour deux petits et un moyen.
const TROC_APPAT: Array[int] = [2, 1, 0]
const PAR_TROC := 3
const VENTE: Array[int] = [25, 70, 220]    # ce que Barnabé donne d'un petit, d'un moyen, d'un grand poisson


static func nom_appat(quel: int, qualite: int) -> String:
	var nom: String = APPATS[quel]["nom"]
	return nom + (" royale" if quel == 1 and qualite == 2 else QUALITES[qualite])
