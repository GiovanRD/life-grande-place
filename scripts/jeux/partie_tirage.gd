class_name PartieTirage
extends Partie
## Les jeux où tout le monde mise, puis l'on tire : roulette, baccara, trois dés, roue de la fortune.

const TIRAGE := 1
const RESULTAT := 2
## Le temps que dure le tirage à l'écran.
const DUREES := {"roulette": 8.5, "baccara": 7.0, "des": 4.4, "roue": 7.5}
const PAUSE := 5.5

var tirage: Array = []
var passe: Array = []                # les derniers résultats, du plus récent au plus ancien


func _cases() -> int:
	return Regles.cases(jeu)


func _lancer() -> void:
	tirage = Regles.tirer(jeu, alea)
	manche += 1
	phase = TIRAGE
	fin = heure() + float(DUREES[jeu])
	change.emit()


func avancer() -> void:
	if fin <= 0.0 or heure() < fin:
		return
	match phase:
		MISES: _lancer()
		TIRAGE: _payer()
		RESULTAT: _nouveau_tour()


func _payer() -> void:
	phase = RESULTAT
	fin = heure() + PAUSE
	for i in places.size():
		if places[i].is_empty():
			continue
		var gain := 0
		var mises: Dictionary = places[i]["mises"]
		for c: int in mises:
			gain += int(float(mises[c]) * Regles.rapport(jeu, c, tirage) + 0.001)
		places[i]["gain"] = gain
		if gain > 0:
			compte.emit(places[i]["id"], gain, "gain")
	passe.push_front(resume(jeu, tirage))
	passe = passe.slice(0, 12)
	change.emit()


## Un tirage en un seul nombre, pour l'historique.
static func resume(quel: String, t: Array) -> int:
	match quel:
		"des": return t[0] + t[1] + t[2]
		"roue": return Regles.SECTEURS[t[0]]
		"baccara":
			var j := Regles.points_baccara(t.slice(1, 1 + t[0]))
			var b := Regles.points_baccara(t.slice(1 + t[0]))
			return Regles.EGALITE if j == b else (Regles.JOUEUR if j > b else Regles.BANQUE)
	return t[0]


func du(i: int) -> int:
	return total(i) if phase != RESULTAT else 0


func _en_cours() -> bool:
	return phase == TIRAGE


func _completer(e: Dictionary) -> void:
	e["tirage"] = tirage.duplicate() if phase != MISES else []
	e["passe"] = passe.duplicate()
