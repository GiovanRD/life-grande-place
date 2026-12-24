class_name Vitrine
## Ce que le joueur garde de l'arcade : ses tickets, ses lots, celui qu'il porte sur le dos et ses meilleurs scores. Rangé dans le profil (voir
## Jeu) ; ce qu'on y relit est vérifié. Rien de tout cela ne s'achète : cela se gagne en jouant.

const TICKETS_MAX := 99999
const OFFERTS := 3                         # parties de pince offertes à qui découvre l'arcade

static var tickets := 0
static var lots: Array[int] = []           # combien de chaque (voir Lots.TOUS)
static var porte := -1                     # celui qu'il porte ; -1 : aucun
static var records := {}                   # jeu -> meilleur score
static var palmares := {}                  # jeu -> [[pseudo, score]…] : ses meilleures parties, de la meilleure à la moins bonne
static var offerts := OFFERTS
static var accueilli := false


static func effacer() -> void:
	tickets = 0
	lots = []
	lots.resize(Lots.TOUS.size())
	lots.fill(0)
	porte = -1
	records = {}
	palmares = {}
	offerts = OFFERTS
	accueilli = false


static func _static_init() -> void:
	effacer()


static func gagner(n: int) -> void:
	tickets = clampi(tickets + n, 0, TICKETS_MAX)


## Vrai si c'est la première fois qu'il gagne ce lot.
static func recevoir(lot: int) -> bool:
	lots[lot] = mini(lots[lot] + 1, 999)
	return lots[lot] == 1


static func combien_de_lots() -> int:
	return lots.filter(func(n: int) -> bool: return n > 0).size()


static func record(jeu: String) -> int:
	return records.get(jeu, 0)


## Note un score ; vrai si c'est un record.
static func noter(jeu: String, score: int, pseudo := "") -> bool:
	if score > 0 and pseudo != "":
		palmares[jeu] = classer(palmares.get(jeu, []), [[pseudo, mini(score, SalleDeJeux.SCORE_MAX)]], jeu in JeuxArcade.TOTAUX)
	if score <= record(jeu):
		return false
	records[jeu] = mini(score, SalleDeJeux.SCORE_MAX)
	return true


## Réunit deux listes [[nom, score]…], du meilleur au moins bon. `un_seul` : chacun n'a qu'une ligne.
static func classer(a: Array, b: Array, un_seul := false) -> Array:
	var tous := a + b
	tous.sort_custom(func(x: Array, y: Array) -> bool: return x[1] > y[1])
	var r: Array = []
	for x: Array in tous:
		if r.size() < SalleDeJeux.INSCRITS and not r.any(func(y: Array) -> bool: return y[0] == x[0] and (un_seul or y[1] == x[1])):
			r.append(x)
	return r


## Peut-on jouer à la pince ? Les premières parties sont offertes.
static func parties_de_pince() -> int:
	@warning_ignore("integer_division")
	return offerts + tickets / JeuxArcade.PRIX_PINCE


static func payer_la_pince() -> bool:
	if offerts > 0:
		offerts -= 1
	elif tickets >= JeuxArcade.PRIX_PINCE:
		tickets -= JeuxArcade.PRIX_PINCE
	else:
		return false
	return true


# --- Le profil -----------------------------------------------------------------------------------------------------------------------------

static func garder(f: ConfigFile) -> void:
	f.set_value("arcade", "tickets", tickets)
	f.set_value("arcade", "offerts", offerts)
	f.set_value("arcade", "accueilli", accueilli)
	f.set_value("arcade", "records", records)
	f.set_value("arcade", "palmares", palmares)
	f.set_value("arcade", "porte", Lots.TOUS[porte]["id"] if porte >= 0 else "")
	var noms := {}                              # par leur nom : on pourra ajouter des lots au milieu de la liste
	for i in lots.size():
		if lots[i] > 0:
			noms[Lots.TOUS[i]["id"]] = lots[i]
	f.set_value("arcade", "lots", noms)


static func lire(f: ConfigFile) -> void:
	effacer()
	tickets = clampi(_entier(f.get_value("arcade", "tickets", 0)), 0, TICKETS_MAX)
	offerts = clampi(_entier(f.get_value("arcade", "offerts", OFFERTS), OFFERTS), 0, OFFERTS)
	accueilli = f.get_value("arcade", "accueilli", false) == true
	var r: Variant = f.get_value("arcade", "records", {})
	if r is Dictionary:
		for j: String in JeuxArcade.JEUX:
			var s := _entier(r.get(j, 0))
			if s > 0:
				records[j] = mini(s, SalleDeJeux.SCORE_MAX)
	var p5: Variant = f.get_value("arcade", "palmares", {})
	var moi := Reseau.propre(str(f.get_value("joueur", "pseudo", "")), Reseau.LONGUEUR_NOM)
	for j: String in JeuxArcade.JEUX:
		var bons: Array = []
		if p5 is Dictionary and p5.get(j) is Array:
			for x: Variant in p5[j]:
				if x is Array and x.size() == 2 and x[0] is String and _entier(x[1]) > 0:
					bons.append([Reseau.propre(x[0], Reseau.LONGUEUR_NOM, "?"), mini(x[1], SalleDeJeux.SCORE_MAX)])
		if record(j) > 0 and moi != "" and bons.is_empty():                 # un profil d'avant les panneaux : son record y entre
			bons.append([moi, record(j)])
		if not bons.is_empty():
			palmares[j] = classer(bons, [], j in JeuxArcade.TOTAUX)
	var noms: Variant = f.get_value("arcade", "lots", {})
	if noms is Dictionary:
		for i in Lots.TOUS.size():
			lots[i] = clampi(_entier(noms.get(Lots.TOUS[i]["id"], 0)), 0, 999)
	var p: Variant = f.get_value("arcade", "porte", "")
	porte = Lots.numero(p) if p is String else -1
	if porte >= 0 and lots[porte] == 0:
		porte = -1


static func _entier(v: Variant, sinon := 0) -> int:
	return v if v is int else sinon
