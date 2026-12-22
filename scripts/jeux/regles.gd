class_name Regles
## Les règles des jeux du casino, sans rien d'autre : cartes, combinaisons, gains. Rien ici ne touche à l'écran ni au
## réseau, ce qui permet de tout vérifier par le calcul (outils/essai_jeux.gd).
##
## On ne joue que des pièces du jeu. Une « case » est un endroit du tapis où l'on pose une mise ; `rapport` dit combien
## de fois la mise est rendue, mise comprise (0 : perdue, 1 : rendue, 2 : doublée).

# --- Cartes ----------------------------------------------------------------------------------------------------------------

## Une carte est un nombre de 0 à 51 : rang (0 as, 1 deux … 12 roi) + 13 x couleur (0 pique, 1 cœur, 2 carreau, 3 trèfle).
const RANGS: Array[String] = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "V", "D", "R"]
const NOMS_RANGS: Array[String] = ["as", "deux", "trois", "quatre", "cinq", "six", "sept", "huit", "neuf", "dix", "valets", "dames", "rois"]
const CACHEE := -1


static func rang(carte: int) -> int:
	return carte % 13


static func couleur(carte: int) -> int:
	return carte / 13


## Un sabot mélangé de `jeux` paquets.
static func sabot(alea: RandomNumberGenerator, jeux := 1) -> Array[int]:
	var s: Array[int] = []
	for j in jeux:
		for c in 52:
			s.append(c)
	for i in range(s.size() - 1, 0, -1):
		var k := alea.randi_range(0, i)
		var t := s[i]
		s[i] = s[k]
		s[k] = t
	return s


# --- Blackjack ---------------------------------------------------------------------------------------------------------------

## x : le total ; y : 1 si un as y compte pour onze.
static func points_21(main: Array) -> Vector2i:
	var total := 0
	var as_ := 0
	for c: int in main:
		if c == CACHEE:
			continue
		var r := rang(c)
		total += mini(r + 1, 10)
		if r == 0:
			as_ += 1
	if as_ > 0 and total + 10 <= 21:
		return Vector2i(total + 10, 1)
	return Vector2i(total, 0)


static func est_blackjack(main: Array) -> bool:
	return main.size() == 2 and points_21(main).x == 21


## Ce que rend une main face à celle du croupier. `partagee` : vingt-et-un en deux cartes ne vaut plus blackjack.
static func rapport_21(main: Array, croupier: Array, partagee := false) -> float:
	var p := points_21(main).x
	var c := points_21(croupier).x
	if p > 21:
		return 0.0
	var bj := est_blackjack(main) and not partagee
	var bj_c := est_blackjack(croupier)
	if bj or bj_c:
		return 1.0 if bj and bj_c else (2.5 if bj else 0.0)
	if c > 21 or p > c:
		return 2.0
	return 1.0 if p == c else 0.0


# --- Roulette européenne ---------------------------------------------------------------------------------------------------------

const CYLINDRE: Array[int] = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const ROUGES: Array[int] = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
## Cases 0 à 36 : les numéros ; puis les chances simples, les douzaines et les colonnes.
const ROUGE := 37
const NOIR := 38
const PAIR := 39
const IMPAIR := 40
const MANQUE := 41
const PASSE := 42
const DOUZAINE := 43        # 43, 44, 45
const COLONNE := 46         # 46, 47, 48
const CASES_ROULETTE := 49


static func rapport_roulette(case_: int, n: int) -> float:
	if case_ <= 36:
		return 36.0 if case_ == n else 0.0
	if n == 0:
		return 0.0
	match case_:
		ROUGE: return 2.0 if n in ROUGES else 0.0
		NOIR: return 0.0 if n in ROUGES else 2.0
		PAIR: return 2.0 if n % 2 == 0 else 0.0
		IMPAIR: return 2.0 if n % 2 == 1 else 0.0
		MANQUE: return 2.0 if n <= 18 else 0.0
		PASSE: return 2.0 if n >= 19 else 0.0
	if case_ < COLONNE:
		return 3.0 if (n - 1) / 12 == case_ - DOUZAINE else 0.0
	return 3.0 if (n - 1) % 3 == case_ - COLONNE else 0.0


static func nom_case_roulette(case_: int) -> String:
	if case_ <= 36:
		return str(case_)
	return ["Rouge", "Noir", "Pair", "Impair", "1 à 18", "19 à 36", "1re douzaine", "2e douzaine", "3e douzaine", "1re colonne", "2e colonne", "3e colonne"][case_ - ROUGE]


# --- Baccara -----------------------------------------------------------------------------------------------------------------------

const JOUEUR := 0
const BANQUE := 1
const EGALITE := 2
const PAIRE_JOUEUR := 3
const PAIRE_BANQUE := 4
const CASES_BACCARA := 5
const NOMS_BACCARA: Array[String] = ["Joueur", "Banque", "Égalité", "Paire joueur", "Paire banque"]


static func points_baccara(main: Array) -> int:
	var t := 0
	for c: int in main:
		var r := rang(c) + 1
		t += r if r < 10 else 0
	return t % 10


## Distribue une manche entière : [main du joueur, main de la banque], troisième carte comprise.
static func manche_baccara(alea: RandomNumberGenerator) -> Array:
	var s := sabot(alea, 6)
	var j: Array[int] = [s[0], s[2]]
	var b: Array[int] = [s[1], s[3]]
	if points_baccara(j) < 8 and points_baccara(b) < 8:
		var troisieme := -1
		if points_baccara(j) <= 5:
			j.append(s[4])
			troisieme = mini(rang(s[4]) + 1, 10) % 10
		if banque_tire(points_baccara(b), troisieme):
			b.append(s[5])
	return [j, b]


## La règle de la banque ; `troisieme` : valeur de la troisième carte du joueur, -1 s'il n'en a pas pris.
static func banque_tire(points: int, troisieme: int) -> bool:
	if troisieme < 0:
		return points <= 5
	match points:
		0, 1, 2: return true
		3: return troisieme != 8
		4: return troisieme >= 2 and troisieme <= 7
		5: return troisieme >= 4 and troisieme <= 7
		6: return troisieme == 6 or troisieme == 7
	return false


static func rapport_baccara(case_: int, j: Array, b: Array) -> float:
	var pj := points_baccara(j)
	var pb := points_baccara(b)
	match case_:
		JOUEUR: return 1.0 if pj == pb else (2.0 if pj > pb else 0.0)
		BANQUE: return 1.0 if pj == pb else (1.95 if pb > pj else 0.0)
		EGALITE: return 9.0 if pj == pb else 0.0
		PAIRE_JOUEUR: return 12.0 if rang(j[0]) == rang(j[1]) else 0.0
		PAIRE_BANQUE: return 12.0 if rang(b[0]) == rang(b[1]) else 0.0
	return 0.0


# --- Les trois dés -------------------------------------------------------------------------------------------------------------------

const PETIT := 0
const GRAND := 1
const DES_PAIR := 2
const DES_IMPAIR := 3
const FACE := 4             # 4 à 9 : la face 1 à 6 sort sur un, deux ou trois dés
const TOTAL := 10           # 10 à 23 : la somme vaut 4 à 17
const TRIPLE := 24
const CASES_DES := 25
const GAINS_TOTAUX: Array[int] = [61, 31, 18, 13, 9, 7, 7, 7, 7, 9, 13, 18, 31, 61]


static func rapport_des(case_: int, d: Array) -> float:
	var s: int = d[0] + d[1] + d[2]
	var triple: bool = d[0] == d[1] and d[1] == d[2]
	if case_ == TRIPLE:
		return 31.0 if triple else 0.0
	if case_ >= TOTAL:
		return float(GAINS_TOTAUX[case_ - TOTAL]) if s == case_ - TOTAL + 4 else 0.0
	if case_ >= FACE:
		var n := d.count(case_ - FACE + 1)
		return 0.0 if n == 0 else 1.0 + n
	if triple:
		return 0.0
	match case_:
		PETIT: return 2.0 if s <= 10 else 0.0
		GRAND: return 2.0 if s >= 11 else 0.0
		DES_PAIR: return 2.0 if s % 2 == 0 else 0.0
	return 2.0 if s % 2 == 1 else 0.0


static func nom_case_des(case_: int) -> String:
	if case_ == TRIPLE:
		return "Triple"
	if case_ >= TOTAL:
		return "Total %d" % (case_ - TOTAL + 4)
	if case_ >= FACE:
		return "Face %d" % (case_ - FACE + 1)
	return ["Petit", "Grand", "Pair", "Impair"][case_]


# --- Roue de la fortune ---------------------------------------------------------------------------------------------------------------

## Ce que rend chaque case, et la case de chacun des vingt-quatre secteurs. Douze x2, six x4, trois x8, deux x12 et un
## papillon x24 : la roue est équitable, elle rend en moyenne tout ce qu'on y mise.
const GAINS_ROUE: Array[int] = [2, 4, 8, 12, 24]
const NOMS_ROUE: Array[String] = ["Rose", "Lune", "Étoile", "Couronne", "Papillon"]
const SECTEURS: Array[int] = [4, 0, 1, 0, 2, 0, 1, 0, 3, 0, 1, 0, 2, 0, 1, 0, 1, 0, 3, 0, 2, 0, 1, 0]


static func rapport_roue(case_: int, secteur: int) -> float:
	return float(GAINS_ROUE[case_]) if SECTEURS[secteur] == case_ else 0.0


# --- Machines à sous --------------------------------------------------------------------------------------------------------------------

## Symboles dans l'ordre de textures/symboles.png.
const SYMBOLES: Array[String] = ["papillon", "sept", "diamant", "cloche", "fleur", "cerise", "lune", "barre"]
## La bande de chaque rouleau.
const BANDE: Array[int] = [0, 5, 6, 4, 7, 5, 3, 6, 4, 5, 1, 7, 6, 5, 3, 4, 2, 6, 7, 5, 4, 3, 6, 7]
const GAINS_TROIS: Array[int] = [250, 80, 50, 20, 14, 10, 8, 12]


## `r` : les trois symboles de la ligne du milieu.
static func rapport_machine(r: Array) -> float:
	if r[0] == r[1] and r[1] == r[2]:
		return float(GAINS_TROIS[r[0]])
	var papillons := r.count(0)
	if papillons == 2:
		return 12.0
	var cerises := r.count(5)
	if papillons == 1:                                    # le papillon remplace n'importe quel symbole
		var autres := r.filter(func(x: int) -> bool: return x != 0)
		if autres[0] == autres[1]:
			return float(GAINS_TROIS[autres[0]])
		return 1.0                                        # la mise est rendue
	return 2.0 if cerises == 2 else 0.0


## Ce que la machine rend en moyenne, calculé sur tous les tirages possibles.
static func retour_machine() -> float:
	var somme := 0.0
	for a in BANDE:
		for b in BANDE:
			for c in BANDE:
				somme += rapport_machine([a, b, c])
	return somme / pow(BANDE.size(), 3)


# --- Poker ------------------------------------------------------------------------------------------------------------------------------

const NOMS_MAINS: Array[String] = ["Carte haute", "Paire", "Deux paires", "Brelan", "Suite", "Couleur", "Full", "Carré", "Quinte flush"]


## Force d'une main de cinq à sept cartes : plus c'est grand, mieux c'est. Le chiffre de tête est la combinaison.
static func force_poker(cartes: Array) -> int:
	var par_rang := PackedInt32Array()
	par_rang.resize(15)
	var par_couleur: Array[Array] = [[], [], [], []]
	for c: int in cartes:
		var v := 14 if rang(c) == 0 else rang(c) + 1
		par_rang[v] += 1
		(par_couleur[couleur(c)] as Array).append(v)
	for k in par_couleur:
		if k.size() >= 5:
			var s := _suite(k)
			if s > 0:
				return _note(8, [s])
	var carres: Array[int] = []
	var brelans: Array[int] = []
	var paires: Array[int] = []
	var seules: Array[int] = []
	for v in range(14, 1, -1):
		match par_rang[v]:
			4: carres.append(v)
			3: brelans.append(v)
			2: paires.append(v)
			1: seules.append(v)
	if not carres.is_empty():
		return _note(7, [carres[0], _plus_haute(par_rang, [carres[0]])])
	if brelans.size() > 1 or (brelans.size() == 1 and not paires.is_empty()):
		return _note(6, [brelans[0], maxi(brelans[1] if brelans.size() > 1 else 0, paires[0] if not paires.is_empty() else 0)])
	for k in par_couleur:
		if k.size() >= 5:
			k.sort()
			k.reverse()
			return _note(5, k.slice(0, 5))
	var toutes: Array = []
	for v in range(2, 15):
		if par_rang[v] > 0:
			toutes.append(v)
	var suite := _suite(toutes)
	if suite > 0:
		return _note(4, [suite])
	if brelans.size() == 1:
		return _note(3, [brelans[0]] + seules.slice(0, 2))
	if paires.size() >= 2:
		return _note(2, [paires[0], paires[1], _plus_haute(par_rang, [paires[0], paires[1]])])
	if paires.size() == 1:
		return _note(1, [paires[0]] + seules.slice(0, 3))
	return _note(0, seules.slice(0, 5))


static func _note(combinaison: int, suite: Array) -> int:
	var n := combinaison
	for i in 5:
		n = n * 15 + (int(suite[i]) if i < suite.size() else 0)
	return n


static func _plus_haute(par_rang: PackedInt32Array, sauf: Array) -> int:
	for v in range(14, 1, -1):
		if par_rang[v] > 0 and v not in sauf:
			return v
	return 0


## La plus haute carte d'une suite de cinq dans ces valeurs, 0 s'il n'y en a pas. L'as commence aussi la plus petite.
static func _suite(valeurs: Array) -> int:
	for haut in range(14, 4, -1):
		var bon := true
		for k in 5:
			var v := haut - k
			if v == 1:
				v = 14
			if v not in valeurs:
				bon = false
				break
		if bon:
			return haut
	return 0


static func nom_poker(force: int) -> String:
	return NOMS_MAINS[force / 759375]                    # 15 puissance 5


## Partage un pot : `mises` et `forces` par joueur (force -1 : couché). Rend ce que chacun reçoit. Celui qui a mis moins
## que les autres ne gagne que sa part de chacun ; le reste fait des pots à part.
static func partager(mises: Array, forces: Array) -> Array[int]:
	var gains: Array[int] = []
	gains.resize(mises.size())
	gains.fill(0)
	var reste := mises.duplicate()
	while true:
		var palier := 0
		for i in reste.size():
			if reste[i] > 0 and (palier == 0 or reste[i] < palier):
				palier = reste[i]
		if palier == 0:
			break
		var pot := 0
		var mieux := -1
		var qui: Array[int] = []
		for i in reste.size():
			if reste[i] <= 0:
				continue
			pot += palier
			reste[i] -= palier
			if int(forces[i]) < 0:
				continue
			if int(forces[i]) > mieux:
				mieux = forces[i]
				qui = [i]
			elif forces[i] == mieux:
				qui.append(i)
		if qui.is_empty():                                # tous ceux de ce palier sont couchés : aux meilleurs qui restent
			for i in forces.size():
				if int(forces[i]) > mieux:
					mieux = forces[i]
					qui = [i]
				elif int(forces[i]) >= 0 and forces[i] == mieux:
					qui.append(i)
		if qui.is_empty():
			break
		for k in qui.size():
			gains[qui[k]] += pot / qui.size() + (1 if k < pot % qui.size() else 0)
	return gains


# --- Commun --------------------------------------------------------------------------------------------------------------------------

## Nombre de cases où miser, pour les jeux où tout le monde mise puis l'on tire.
static func cases(jeu: String) -> int:
	return {"roulette": CASES_ROULETTE, "baccara": CASES_BACCARA, "des": CASES_DES, "roue": GAINS_ROUE.size()}.get(jeu, 0)


## Un tirage : une petite liste de nombres, la même que celle envoyée aux autres joueurs.
static func tirer(jeu: String, alea: RandomNumberGenerator) -> Array:
	match jeu:
		"roulette": return [alea.randi_range(0, 36)]
		"des": return [alea.randi_range(1, 6), alea.randi_range(1, 6), alea.randi_range(1, 6)]
		"roue": return [alea.randi_range(0, SECTEURS.size() - 1)]
		"baccara":
			var m := manche_baccara(alea)
			return [(m[0] as Array).size()] + m[0] + m[1]
	return []


static func rapport(jeu: String, case_: int, tirage: Array) -> float:
	match jeu:
		"roulette": return rapport_roulette(case_, tirage[0])
		"des": return rapport_des(case_, tirage)
		"roue": return rapport_roue(case_, tirage[0])
		"baccara": return rapport_baccara(case_, tirage.slice(1, 1 + tirage[0]), tirage.slice(1 + tirage[0]))
	return 0.0


static func nom_case(jeu: String, case_: int) -> String:
	match jeu:
		"roulette": return nom_case_roulette(case_)
		"des": return nom_case_des(case_)
		"roue": return NOMS_ROUE[case_]
		"baccara": return NOMS_BACCARA[case_]
	return ""
