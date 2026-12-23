class_name Poissons
## Ce que l'on peut pêcher au Lac au papillon : les quatre coins, leurs poissons et les trésors du fond. Un nouveau poisson
## s'ajoute ici, puis `outils/poissons.gd` refait son portrait.
##
## Rang : 0 petit (« ! »), 1 moyen (« !! »), 2 grand et 3 trésor (« !!! »). `pv` : ce qu'il faut lui retirer pour le sortir de
## l'eau ; `fuite` : ses chances de s'échapper, au départ (%) ; `vite` : à quelle allure il parcourt la jauge (tours par seconde).

const PETIT := 0
const MOYEN := 1
const GRAND := 2
const TRESOR := 3
const RANGS: Array[String] = ["petit", "moyen", "grand", "trésor"]

const COINS: Array[Dictionary] = [
	{"nom": "La rive aux nénuphars", "niveau": 1},
	{"nom": "L'anse du pont", "niveau": 6},
	{"nom": "Le grand large", "niveau": 11},
	{"nom": "L'eau de la lune", "niveau": 16},
]

## Les six premiers vivent au premier coin, les six suivants au deuxième, et ainsi de suite ; les trois derniers partout.
const TOUS: Array[Dictionary] = [
	{"id": "vairon_lanterne", "nom": "Vairon des lanternes", "coin": 0, "rang": 0, "pv": 24, "exp": 4, "fuite": 3.0, "vite": 0.62, "taille": [6.0, 14.0], "score": 90},
	{"id": "gardon_lilas", "nom": "Gardon lilas", "coin": 0, "rang": 0, "pv": 29, "exp": 5, "fuite": 4.0, "vite": 0.68, "taille": [14.0, 28.0], "score": 140},
	{"id": "perche_rosee", "nom": "Perche rosée", "coin": 0, "rang": 0, "pv": 33, "exp": 6, "fuite": 5.0, "vite": 0.74, "taille": [16.0, 32.0], "score": 170},
	{"id": "tanche_ambre", "nom": "Tanche d'ambre", "coin": 0, "rang": 1, "pv": 52, "exp": 11, "fuite": 6.0, "vite": 0.80, "taille": [28.0, 52.0], "score": 330},
	{"id": "carpe_nenuphar", "nom": "Carpe aux nénuphars", "coin": 0, "rang": 1, "pv": 62, "exp": 13, "fuite": 7.0, "vite": 0.86, "taille": [36.0, 70.0], "score": 400},
	{"id": "brochet_ponton", "nom": "Brochet du ponton", "coin": 0, "rang": 2, "pv": 105, "exp": 28, "fuite": 9.0, "vite": 1.00, "taille": [62.0, 118.0], "score": 760},
	{"id": "ablette_or", "nom": "Ablette d'or", "coin": 1, "rang": 0, "pv": 68, "exp": 10, "fuite": 5.0, "vite": 0.86, "taille": [9.0, 19.0], "score": 200},
	{"id": "loche_marbre", "nom": "Loche de marbre", "coin": 1, "rang": 0, "pv": 76, "exp": 11, "fuite": 5.0, "vite": 0.84, "taille": [10.0, 24.0], "score": 220},
	{"id": "epinoche_couronne", "nom": "Épinoche couronnée", "coin": 1, "rang": 0, "pv": 82, "exp": 12, "fuite": 6.0, "vite": 0.94, "taille": [7.0, 13.0], "score": 240},
	{"id": "truite_arches", "nom": "Truite des arches", "coin": 1, "rang": 1, "pv": 118, "exp": 21, "fuite": 7.0, "vite": 1.04, "taille": [30.0, 62.0], "score": 520},
	{"id": "barbeau_cuivre", "nom": "Barbeau cuivré", "coin": 1, "rang": 1, "pv": 134, "exp": 24, "fuite": 8.0, "vite": 1.00, "taille": [38.0, 78.0], "score": 580},
	{"id": "sandre_couchant", "nom": "Sandre du couchant", "coin": 1, "rang": 2, "pv": 205, "exp": 48, "fuite": 10.0, "vite": 1.18, "taille": [58.0, 112.0], "score": 1020},
	{"id": "goujon_jets", "nom": "Goujon des jets", "coin": 2, "rang": 0, "pv": 124, "exp": 17, "fuite": 6.0, "vite": 1.05, "taille": [9.0, 18.0], "score": 290},
	{"id": "rotengle_ecarlate", "nom": "Rotengle écarlate", "coin": 2, "rang": 0, "pv": 138, "exp": 19, "fuite": 7.0, "vite": 1.10, "taille": [18.0, 38.0], "score": 330},
	{"id": "poisson_lampion", "nom": "Poisson-lampion", "coin": 2, "rang": 0, "pv": 146, "exp": 20, "fuite": 7.0, "vite": 1.00, "taille": [14.0, 27.0], "score": 350},
	{"id": "omble_verre", "nom": "Omble de verre", "coin": 2, "rang": 1, "pv": 205, "exp": 34, "fuite": 8.0, "vite": 1.24, "taille": [34.0, 72.0], "score": 720},
	{"id": "carassin_royal", "nom": "Carassin royal", "coin": 2, "rang": 1, "pv": 228, "exp": 38, "fuite": 9.0, "vite": 1.20, "taille": [26.0, 50.0], "score": 780},
	{"id": "silure_vieux", "nom": "Silure du vieux lac", "coin": 2, "rang": 2, "pv": 345, "exp": 76, "fuite": 11.0, "vite": 1.34, "taille": [110.0, 235.0], "score": 1480},
	{"id": "luciole_eau", "nom": "Luciole d'eau", "coin": 3, "rang": 0, "pv": 190, "exp": 27, "fuite": 7.0, "vite": 1.30, "taille": [8.0, 17.0], "score": 400},
	{"id": "poisson_suie", "nom": "Poisson-suie", "coin": 3, "rang": 0, "pv": 206, "exp": 29, "fuite": 8.0, "vite": 1.34, "taille": [15.0, 30.0], "score": 430},
	{"id": "viperin", "nom": "Vipérin à collerette", "coin": 3, "rang": 0, "pv": 218, "exp": 31, "fuite": 8.0, "vite": 1.40, "taille": [20.0, 41.0], "score": 460},
	{"id": "anguille_violette", "nom": "Anguille violette", "coin": 3, "rang": 1, "pv": 300, "exp": 52, "fuite": 9.0, "vite": 1.52, "taille": [60.0, 128.0], "score": 940},
	{"id": "carpe_songes", "nom": "Carpe des songes", "coin": 3, "rang": 1, "pv": 330, "exp": 58, "fuite": 10.0, "vite": 1.46, "taille": [44.0, 88.0], "score": 1020},
	{"id": "koi_papillon", "nom": "Koï-papillon d'or", "coin": 3, "rang": 2, "pv": 500, "exp": 120, "fuite": 12.0, "vite": 1.62, "taille": [70.0, 150.0], "score": 2100},
	{"id": "bourse", "nom": "Bourse oubliée", "coin": -1, "rang": 3, "pv": 14, "exp": 8, "fuite": 2.0, "vite": 0.50, "taille": [12.0, 12.0], "score": 0},
	{"id": "coffret", "nom": "Coffret d'appâts royaux", "coin": -1, "rang": 3, "pv": 16, "exp": 10, "fuite": 2.0, "vite": 0.54, "taille": [22.0, 22.0], "score": 0},
	{"id": "papillon_ambre", "nom": "Papillon d'ambre", "coin": -1, "rang": 3, "pv": 20, "exp": 20, "fuite": 3.0, "vite": 0.60, "taille": [16.0, 16.0], "score": 0},
]
const VRAIS := 24                          # les poissons ; après viennent les trésors
const BOURSE := 24
const COFFRET := 25
const PAPILLON := 26
const TAILLE_ROYALE := 1.18                # un appât royal peut attirer un peu plus grand que la normale


## Un poisson mord : lequel, et sa taille (cm). `appat` : la ligne de Cannes.APPATS ; `qualite` : 0 ordinaire, 1 de choix, 2 royal.
static func tirer(coin: int, appat: int, qualite: int, alea: RandomNumberGenerator) -> Dictionary:
	var chances: Array = Cannes.APPATS[appat]["chances"].duplicate()
	var mieux: float = [0.0, 0.08, 0.17][qualite]              # la part des petits qui devient de grands poissons et des trésors
	var pris := minf(mieux, float(chances[0]) * 0.8)
	chances[0] -= pris
	chances[2] += pris * 0.72
	chances[3] += pris * 0.28
	var de := alea.randf()
	var rang := 0
	while rang < 3 and de > chances[rang]:
		de -= chances[rang]
		rang += 1
	if rang == TRESOR:
		var sort := alea.randf()
		return {"espece": PAPILLON if sort > 0.86 else COFFRET if sort > 0.52 else BOURSE, "taille": TOUS[BOURSE + (2 if sort > 0.86 else 1 if sort > 0.52 else 0)]["taille"][0]}
	var choix: Array[int] = []
	for i in VRAIS:
		if TOUS[i]["coin"] == coin and TOUS[i]["rang"] == rang:
			choix.append(i)
	var e := choix[alea.randi() % choix.size()]
	# Les tailles moyennes sont les plus courantes ; un bon appât tire vers le haut.
	var u := clampf((alea.randf() + alea.randf() + alea.randf()) / 3.0 + 0.10 * qualite, 0.0, 1.0)
	var bornes: Array = TOUS[e]["taille"]
	return {"espece": e, "taille": snappedf(lerpf(bornes[0], bornes[1], u) * (lerpf(1.0, TAILLE_ROYALE, alea.randf()) if qualite == 2 else 1.0), 0.1)}


static func marques(espece: int) -> int:
	return [1, 2, 3, 3][TOUS[espece]["rang"]]


## Une taille est-elle possible pour ce poisson ? (Ce qui arrive du réseau est vérifié.)
static func bonne_taille(espece: int, taille: float) -> bool:
	if espece < 0 or espece >= TOUS.size() or not is_finite(taille):
		return false
	return taille >= float(TOUS[espece]["taille"][0]) - 0.1 and taille <= float(TOUS[espece]["taille"][1]) * TAILLE_ROYALE + 0.1


## Le poids (kg) : un poisson deux fois plus long pèse huit fois plus.
static func poids(espece: int, taille: float) -> float:
	var rondeur: float = {"anguille_violette": 0.0022, "silure_vieux": 0.0068, "brochet_ponton": 0.0072, "carassin_royal": 0.0185, "carpe_nenuphar": 0.0160, "carpe_songes": 0.0160}.get(TOUS[espece]["id"], 0.0115)
	return rondeur * pow(taille, 3.0) / 1000.0


## Le score d'une prise : celui de l'espèce, à sa taille moyenne ; plus elle est grande, plus il monte.
static func score(espece: int, taille: float) -> int:
	var b: Array = TOUS[espece]["taille"]
	return roundi(float(TOUS[espece]["score"]) * pow(taille * 2.0 / (float(b[0]) + float(b[1])), 1.35))


## « 43,5 cm · 1,20 kg »
static func mesures(espece: int, taille: float) -> String:
	return "%s cm · %s" % [virgule(taille, 1), dire_poids(poids(espece, taille))]


static func dire_poids(kg: float) -> String:
	return "%d g" % maxi(roundi(kg * 1000.0), 1) if kg < 0.1 else virgule(kg, 2) + " kg"


static func virgule(v: float, chiffres: int) -> String:
	return String.num(v, chiffres).pad_decimals(chiffres).replace(".", ",")
