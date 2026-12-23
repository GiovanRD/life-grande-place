extends RefCounted
## Le découpage du film : l'ordre des plans, leur durée (secondes) et ce que l'on y lit. film.gd les tourne, monter.gd les
## assemble.

const IMAGES := 30                          # par seconde
const PLANS := {
	"eveil": 9.0, "pont": 6.0, "nef": 15.0, "descente": 6.0, "visage": 9.0, "chemin": 10.5, "adieu": 4.0,
	"serre": 8.0, "tenue": 7.0, "cadeaux": 5.0, "lettre": 10.0,
}
const NOIR := 3.0                           # l'écran noir du début
const FIGE := 4.5                           # la dernière image, arrêtée, sous le titre
## Les paroles de Niham : début et fin, dans le plan.
const DITS := {
	"visage": [[0.9, 2.7, "Te voilà enfin."], [3.7, 7.9, "Je suis Niham. Bienvenue chez les LIFE."]],
	"chemin": [[0.6, 3.5, "Ici, personne ne marche seul."], [4.3, 9.6, "Tout ce qu'il te faut pour commencer ton aventure\nt'attend un peu plus loin."]],
	"adieu": [[0.5, 3.3, "Va. Nous sommes avec toi."]],
}


## Les lèvres : 0 au repos, jusqu'à 1 sur les syllabes.
static func levres(plan: String, t: float) -> float:
	for d: Array in DITS.get(plan, []):
		var debut: float = d[0]
		var fin := minf(d[1], debut + 0.35 + (d[2] as String).length() * 0.066)
		if t > debut and t < fin:
			var bord := smoothstep(debut, debut + 0.12, t) * smoothstep(fin, fin - 0.2, t)
			return bord * clampf(0.42 + 0.42 * sin(t * 24.0 + 1.3 * sin(t * 7.3)) + 0.22 * sin(t * 11.0 + 0.6), 0.0, 1.0)
	return 0.0


## Quand commence ce plan, dans le film.
static func debut(plan: String) -> float:
	var t := NOIR
	for p: String in PLANS:
		if p == plan:
			return t
		t += PLANS[p]
	return t


## La dernière image de la lettre : à partir de là, plus rien ne bouge.
static func arret() -> float:
	return debut("")


static func duree() -> float:
	return arret() + FIGE
