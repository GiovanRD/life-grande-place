class_name CarnetDePeche
## Tout ce que le joueur garde de ses parties de pêche : son niveau, ses cannes, ses appâts, ses prises à échanger et ses
## records. Il est rangé dans le profil (voir Jeu) ; ce qu'on y relit est vérifié, comme le reste.

const NIVEAU_MAX := 60
const PRETES := 10                         # les appâts que Barnabé donne au début

static var experience := 0                 # depuis le début du niveau
static var niveau := 1
static var canne := 0
static var cannes := 1                     # celles qu'il a, une par bit
static var appats: Array[int] = [PRETES, 0, 0, 0, 0, 0, 0, 0, 0]          # [sorte + 3 × qualité]
static var appat := 0
static var panier: Array[int] = [0, 0, 0]  # petits, moyens et grands poissons à échanger
static var prises := {}                    # numéro du poisson -> [combien, la plus grande taille]
static var accueilli := false              # Barnabé lui a prêté sa canne


static func effacer() -> void:
	experience = 0
	niveau = 1
	canne = 0
	cannes = 1
	appats = [PRETES, 0, 0, 0, 0, 0, 0, 0, 0]
	appat = 0
	panier = [0, 0, 0]
	prises = {}
	accueilli = false


# --- Le niveau ------------------------------------------------------------------------------------------------------------------------

## Ce qu'il faut d'expérience pour passer au niveau suivant.
static func besoin() -> int:
	return roundi(20.0 * pow(niveau, 1.08))


## Renvoie de combien de niveaux il monte.
static func apprendre(combien: int) -> int:
	var avant := niveau
	experience += combien
	while niveau < NIVEAU_MAX and experience >= besoin():
		experience -= besoin()
		niveau += 1
	if niveau == NIVEAU_MAX:
		experience = mini(experience, besoin())
	return niveau - avant


## Puissance, adresse et maîtrise : les siennes, plus celles de la canne.
static func qualites() -> Array[int]:
	var c: Array = Cannes.CANNES[canne]["qualites"]
	var n := niveau - 1
	return [5 + n + int(c[0]), 1 + n + int(c[1]), 5 + 2 * n + int(c[2])]


# --- Le matériel ------------------------------------------------------------------------------------------------------------------------

static func a_la_canne(i: int) -> bool:
	return cannes & (1 << i) != 0


static func reste_appat() -> int:
	return appats[appat]


static func total_appats() -> int:
	return appats.reduce(func(a: int, b: int) -> int: return a + b, 0)


## Un appât de moins ; s'il n'y en a plus de cette sorte, on passe à un autre.
static func perdre_appat() -> void:
	appats[appat] = maxi(appats[appat] - 1, 0)
	if appats[appat] == 0:
		for i in appats.size():
			if appats[i] > 0:
				appat = i
				return


static func recevoir_appats(lequel: int, combien: int) -> void:
	appats[lequel] = mini(appats[lequel] + combien, 999)
	if appats[appat] == 0:
		appat = lequel


## Pourquoi il ne peut pas avoir cette canne ; un texte vide s'il le peut.
static func manque_pour(i: int, pieces: int) -> String:
	var c := Cannes.CANNES[i]
	if a_la_canne(i):
		return ""
	if niveau < int(c["niveau"]):
		return "Niveau %d" % c["niveau"]
	if pieces < int(c["pieces"]):
		return "Pas assez de pièces"
	for r in 3:
		if panier[r] < int(c["poissons"][r]):
			return "Pas assez de poissons"
	return ""


## Retire du panier ce que demande un échange ; faux s'il n'y a pas assez.
static func payer(poissons: Array) -> bool:
	for r in 3:
		if panier[r] < int(poissons[r]):
			return false
	for r in 3:
		panier[r] -= int(poissons[r])
	return true


# --- Les prises -------------------------------------------------------------------------------------------------------------------------

## Note une prise : est-elle nouvelle, est-ce un record, et quel était l'ancien ?
static func inscrire(espece: int, taille: float) -> Dictionary:
	var avant: Array = prises.get(espece, [0, 0.0])
	var r := {"nouveau": avant[0] == 0, "record": taille > float(avant[1]) + 0.05 and espece < Poissons.VRAIS, "avant": Poissons.score(espece, avant[1]) if avant[0] > 0 else 0}
	prises[espece] = [mini(int(avant[0]) + 1, 99999), maxf(avant[1], taille)]
	var rang: int = Poissons.TOUS[espece]["rang"]
	if rang < 3:
		panier[rang] = mini(panier[rang] + 1, 999)
	return r


static func especes_connues() -> int:
	return prises.keys().filter(func(i: int) -> bool: return i < Poissons.VRAIS).size()


static func meilleur_score() -> int:
	var m := 0
	for i: int in prises:
		m = maxi(m, Poissons.score(i, prises[i][1]))
	return m


# --- Le profil -----------------------------------------------------------------------------------------------------------------------------

static func garder(f: ConfigFile) -> void:
	f.set_value("peche", "niveau", niveau)
	f.set_value("peche", "experience", experience)
	f.set_value("peche", "canne", canne)
	f.set_value("peche", "cannes", cannes)
	f.set_value("peche", "appats", Array(appats))
	f.set_value("peche", "appat", appat)
	f.set_value("peche", "panier", Array(panier))
	f.set_value("peche", "accueilli", accueilli)
	var noms := {}                              # par leur nom : on pourra ajouter des poissons au milieu de la liste
	for i: int in prises:
		noms[Poissons.TOUS[i]["id"]] = prises[i]
	f.set_value("peche", "prises", noms)


static func lire(f: ConfigFile) -> void:
	effacer()
	niveau = clampi(_entier(f, "niveau", 1), 1, NIVEAU_MAX)
	experience = clampi(_entier(f, "experience", 0), 0, besoin())
	cannes = (_entier(f, "cannes", 1) & ((1 << Cannes.CANNES.size()) - 1)) | 1
	canne = clampi(_entier(f, "canne", 0), 0, Cannes.CANNES.size() - 1)
	if not a_la_canne(canne):
		canne = 0
	appats = _liste(f, "appats", appats)
	appat = clampi(_entier(f, "appat", 0), 0, appats.size() - 1)
	panier = _liste(f, "panier", panier)
	accueilli = f.get_value("peche", "accueilli", false) == true
	var noms: Variant = f.get_value("peche", "prises", {})
	if noms is Dictionary:
		for i in Poissons.TOUS.size():
			var l: Variant = noms.get(Poissons.TOUS[i]["id"])
			if l is Array and l.size() == 2 and l[0] is int and l[1] is float and l[0] > 0 and Poissons.bonne_taille(i, l[1]):
				prises[i] = [mini(l[0], 99999), l[1]]


static func _entier(f: ConfigFile, cle: String, sinon: int) -> int:
	var v: Variant = f.get_value("peche", cle, sinon)
	return v if v is int else sinon


static func _liste(f: ConfigFile, cle: String, sinon: Array[int]) -> Array[int]:
	var v: Variant = f.get_value("peche", cle, [])
	if not v is Array or v.size() != sinon.size():
		return sinon
	var r: Array[int] = []
	for x: Variant in v:
		r.append(clampi(x, 0, 999) if x is int else 0)
	return r
