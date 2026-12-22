class_name JeuDeNotes
extends RefCounted
## La partie d'un joueur pendant un morceau : les notes qu'il doit jouer, au bon moment et dans le bon couloir, ses points
## et sa série. Les autres notes de sa partie se jouent toutes seules.

enum {ATTEND, PARFAIT, BIEN, RATE}

const JUSTE := 0.070                       # secondes : parfait
const PASSE := 0.150                       # bien ; au-delà, la note est perdue

var morceau := 0
var partie: Array[Dictionary] = []
var cibles := PackedInt32Array()           # rangs dans la partie
var etats := PackedInt32Array()
var depart := 0.0
var virtuose := false
var points := 0
var serie := 0
var plus_longue := 0
var parfaits := 0
var biens := 0
var rates := 0
var total := 0                              # ce qu'il y a à jouer dans le morceau entier
var ecart := 0.0                           # celui de la dernière note, en secondes (négatif : trop tôt)

var _de := 0                               # première note encore à jouer


static func creer(quel: int, instrument: String, difficile: bool, heure_de_depart: float) -> JeuDeNotes:
	var j := JeuDeNotes.new()
	j.morceau = quel
	j.partie = Morceaux.partie(quel, instrument)
	j.cibles = Morceaux.a_jouer(quel, instrument, difficile)
	j.etats.resize(j.cibles.size())
	j.total = j.cibles.size()
	j.depart = heure_de_depart
	j.virtuose = difficile
	return j


## On rejoint un morceau commencé : ce qui est déjà passé ne compte pas.
func sauter(h: float) -> void:
	while not cibles.is_empty() and heure(0) < h + 0.8:
		cibles.remove_at(0)
		etats.remove_at(0)


func heure(k: int) -> float:
	return depart + float(partie[cibles[k]]["t"]) * Ambiance.TEMPS


## Le joueur appuie : la note jouée (son rang parmi les cibles), ou -1.
func appuyer(couloir: int, h: float) -> int:
	var mieux := -1
	var plus_pres := PASSE
	for k in range(_de, cibles.size()):
		var d := h - heure(k)
		if d < -PASSE:
			break
		if etats[k] == ATTEND and partie[cibles[k]]["l"] == couloir and absf(d) < plus_pres:
			plus_pres = absf(d)
			mieux = k
	if mieux < 0:
		return -1
	ecart = h - heure(mieux)
	etats[mieux] = PARFAIT if plus_pres <= JUSTE else BIEN
	serie += 1
	plus_longue = maxi(plus_longue, serie)
	if etats[mieux] == PARFAIT:
		parfaits += 1
	else:
		biens += 1
	points += roundi((100 if etats[mieux] == PARFAIT else 60) * multiplicateur())
	return mieux


func multiplicateur() -> float:
	return 1.0 + 0.25 * mini(serie / 10, 4)


## Compte les notes manquées ; rend combien viennent de l'être.
func avancer(h: float) -> int:
	var n := 0
	while _de < cibles.size() and (etats[_de] != ATTEND or h - heure(_de) > PASSE):
		if etats[_de] == ATTEND:
			etats[_de] = RATE
			rates += 1
			serie = 0
			n += 1
		_de += 1
	return n


## De 0 à 100 : ce qui a été joué juste jusqu'ici.
func juste() -> int:
	var total := parfaits + biens + rates
	return 100 if total == 0 else roundi(100.0 * (parfaits + 0.7 * biens) / total)


func finie() -> bool:
	return _de >= cibles.size()


## Les pièces gagnées à la fin, selon la justesse, la difficulté et le nombre d'amis sur scène.
func recompense(amis: int) -> int:
	if parfaits + biens < 5:
		return 0
	var part := float(parfaits + biens + rates) / maxi(total, 1)
	return roundi((juste() * (0.5 + 0.2 * int(Morceaux.LISTE[morceau]["niveau"])) * (1.35 if virtuose else 1.0) + 25.0 * amis) * part / 5.0) * 5
