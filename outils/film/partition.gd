extends RefCounted
## La musique du film, écrite note à note. Le thème est la petite valse de boîte à musique du jeu (voir Ambiance), que
## l'orchestre reprend. Une mesure (trois temps) dure 1,5 seconde : tous les changements de plan tombent dessus.
## Rend une liste de notes : {t, i, m, v, d, a, r, w} = quand, instrument, hauteur, force en dB, durée, attaque, relâche, force à la fin.

const M := 1.5
## [temps, note, durée en temps]
const THEME := [
	[[0, 76, 2], [2, 79, 1]], [[0, 72, 2], [2, 76, 1]], [[0, 77, 1], [1, 76, 1], [2, 72, 1]], [[0, 74, 3]],
	[[0, 76, 1], [1, 79, 1], [2, 84, 1]], [[0, 83, 2], [2, 79, 1]], [[0, 81, 1], [1, 77, 1], [2, 72, 1]], [[0, 74, 1.5], [1.5, 71, 1.5]],
]
const HARMONIE := ["C", "Am", "F", "G", "C", "Em", "F", "G7"]
## Basse, puis les notes de l'accord (0 = do).
const ACCORDS := {
	"C": [0, 0, 4, 7], "C9": [0, 0, 2, 4, 7], "C/E": [4, 0, 4, 7], "Am": [9, 9, 0, 4], "Am7": [9, 9, 0, 4, 7], "F": [5, 5, 9, 0], "FM7": [5, 5, 9, 0, 4],
	"G": [7, 7, 11, 2], "G/B": [11, 7, 11, 2], "G7": [7, 7, 11, 2, 5], "Gs": [7, 7, 0, 2], "Em": [4, 4, 7, 11], "Em7": [4, 4, 7, 11, 2], "Dm7": [2, 2, 5, 9, 0],
	"Ab": [8, 8, 0, 3], "Bb": [10, 10, 2, 5], "A7": [9, 9, 1, 4, 7],
}

var notes: Array[Dictionary] = []
var _hasard := RandomNumberGenerator.new()
var _mesure := M                            # durée de la mesure en cours
var _ton := 0                               # tout monter de tant de demi-tons


func ecrire() -> Array[Dictionary]:
	_hasard.seed = 12
	_noir()
	_eveil()
	_cour()
	_accueil()
	_jardin()
	_lettre()
	notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	return notes


# --- Les plans ----------------------------------------------------------------------------------------------------------------------------------

func _noir() -> void:
	_tenir(0.2, "cordes", 48, -20.0, 5.0, 2.6, 1.5)
	_tenir(0.6, "cordes", 67, -25.0, 4.6, 2.6, 1.5)
	_tenir(1.0, "choeur", 76, -30.0, 4.0, 2.4, 1.6)
	_note(0.95, "clochette", 91, -20.0)
	_note(1.95, "clochette", 88, -22.0)


func _eveil() -> void:
	var t := 3.0
	_chanter(t, THEME.slice(0, 6), [["boite", 12, [-7, -7, -7, -8, -10, -11]]])
	_nappe(t, HARMONIE.slice(0, 3), "cordes", [-23, -22, -20], [52, 57, 64, 67])
	for k in range(1, 6):
		_arpege(t + k * M, HARMONIE[k], "harpe", -15.0 + k * 0.8, 52)
	# Le papillon s'élance, le palais apparaît : les cordes s'ouvrent.
	_glissade(6.75, 7.5, 60, 91, -21.0, -15.0)
	_nappe(t + 3 * M, ["G", "C", "Em"], "cordes", [-15, -13, -12], [43, 50, 55, 59, 62, 67])
	_nappe(t + 3 * M, ["G", "C", "Em"], "choeur", [-23, -21, -20], [62, 67, 71])
	_chanter(t + 3 * M, THEME.slice(3, 6), [["cordes", 0, [-13, -11, -10]], ["violon", 0, [-15, -13, -12]], ["flute", 12, [-22, -20, -19]]])
	_basse(t + 3 * M, ["G", "C", "Em"], -9.0)
	# Le pont : tout monte vers les portes.
	t = 12.0
	var accords := ["F", "G", "Dm7", "G7"]
	var montee := [THEME[6], [[0, 74, 1.5], [1.5, 79, 1.5]], [[0, 74, 1], [1, 76, 1], [2, 77, 1]], [[0, 79, 1], [1, 81, 1], [2, 83, 1]]]
	_chanter(t, montee, [["cordes", 0, [-10, -9, -8, -6]], ["cordes", 12, [-18, -16, -14, -11]], ["violon", 0, [-12, -11, -10, -8]], ["flute", 12, [-19, -18, -16, -14]]])
	_nappe(t, accords, "cordes", [-12, -11, -10, -8], [36, 48, 53, 57, 62, 65])
	_nappe(t, accords, "cors", [-19, -17, -14, -11], [48, 53, 57])
	_nappe(t, accords, "choeur", [-22, -20, -17, -13], [60, 65, 69, 74])
	for k in 4:
		_arpege(t + k * M, accords[k], "harpe", -12.0 + k, 52)
	_basse(t, accords, -7.0)
	_note(18.0 - 3.0, "roulement", 43, -10.0)
	_note(18.0 - 3.0, "cymbale", 60, -8.0)
	_glissade(17.3, 18.0, 55, 96, -12.0, -6.0)


func _cour() -> void:
	# Les portes s'ouvrent : tout l'orchestre.
	var t := 18.0
	var f := [0, -1, -1.5, -1.5, -1, -0.5, 0, 0.5]
	_chanter(t, THEME, [["cordes", 0, _plus(f, -5.0)], ["cordes", 12, _plus(f, -9.0)], ["violon", 0, _plus(f, -9.0)], ["violon", 12, _plus(f, -14.0)], ["flute", 12, _plus(f, -15.0)], ["cors", -12, _plus(f, -13.0)]])
	_nappe(t, HARMONIE, "cordes", _plus(f, -9.0), [36, 43, 52, 55, 60, 64])
	_nappe(t, HARMONIE, "choeur", _plus(f, -10.5), [55, 60, 64, 67, 72, 76])
	_nappe(t, HARMONIE, "cors", _plus(f, -12.0), [48, 55, 60])
	_basse(t, HARMONIE, -4.0)
	for k in 8:
		_arpege(t + k * M, HARMONIE[k], "harpe", -9.0, 52)
		_note(t + k * M, "timbale", _racine(HARMONIE[k], 38), -7.0 if k % 4 == 0 else -13.0)
		_note(t + k * M, "clochette", (THEME[k][0][1] as int) + 12, -19.0)
	_note(t, "boum", 40, -8.0)
	_note(t + 7 * M + 1.0, "timbale", 43, -13.0)
	_note(t + 7 * M + 1.25, "timbale", 43, -11.0)
	_glissade(29.35, 30.0, 60, 92, -15.0, -9.0)
	# Elle se retourne : le temps s'arrête, le chœur reste seul avec la boîte à musique.
	t = 30.0
	_nappe(t, ["Ab", "Bb"], "choeur", [-11, -12], [51, 56, 60, 63, 68, 72], 0.25)
	_nappe(t, ["Ab", "Bb"], "cordes", [-14, -14], [44, 51, 56, 63, 72], 0.25)
	_chanter(t, [[[0, 75, 2], [2, 72, 1]], [[0, 74, 2], [2, 77, 1]]], [["boite", 12, [-6, -7]], ["clochette", 12, [-16, -17]]])
	_note(t, "timbale", 44, -12.0)
	# Elle descend vers nous.
	t = 33.0
	var accords := ["C9", "F", "Am7", "Gs"]
	_chanter(t, [[[0, 79, 2], [2, 76, 1]], [[0, 81, 2], [2, 79, 1]], [[0, 84, 2], [2, 83, 1]], [[0, 79, 3]]], [["flute", 0, [-13, -13, -12, -13]], ["violon", -12, [-19, -18, -16, -16]]])
	_nappe(t, accords, "cordes", [-15, -15, -14, -14], [40, 48, 55, 60, 64])
	_nappe(t, accords, "choeur", [-20, -21, -21, -22], [60, 64, 67, 72])
	for k in 4:
		_arpege(t + k * M, accords[k], "harpe", -12.0, 48)
	_basse(t, accords, -11.0)


func _accueil() -> void:
	# « Te voilà enfin. » Un piano, tout près.
	var t := 39.0
	var accords := ["FM7", "G", "Em7", "Am", "Dm7", "Gs"]
	var chant := [[[0, 76, 2], [2, 79, 1]], [[0, 74, 2], [2, 79, 1]], [[0, 79, 1.5], [1.5, 83, 1.5]], [[0, 81, 2], [2, 76, 1]], [[0, 77, 1], [1, 76, 1], [2, 72, 1]], [[0, 74, 3]]]
	_chanter(t, chant, [["piano", 0, [-8, -8, -7, -7, -8, -9]], ["piano", -12, [-16, -16, -15, -15, -16, -17]]])
	for k in 6:
		_arpege(t + k * M, accords[k], "piano", -16.0, 45, 3)
	_nappe(t, accords, "cordes", [-18, -18, -17, -16, -16, -16], [41, 48, 55, 60, 64])
	_chanter(t + 3 * M, [[[0, 72, 1.5], [1.5, 76, 1.5]], [[0, 69, 3]], [[0, 67, 3]]], [["violon", 0, [-19, -18, -18]]])
	# « Ici, personne ne marche seul. » L'orchestre revient, doucement, l'un après l'autre.
	t = 48.0
	accords = ["C", "G/B", "Am", "F", "C/E", "Dm7", "G"]
	chant = [[[0, 76, 2], [2, 79, 1]], [[0, 74, 2], [2, 79, 1]], [[0, 84, 2], [2, 83, 1]], [[0, 81, 2], [2, 84, 1]], [[0, 79, 1], [1, 76, 1], [2, 72, 1]], [[0, 74, 1], [1, 77, 1], [2, 81, 1]], [[0, 79, 3]]]
	_chanter(t, chant, [["cordes", 0, [-15, -14, -12, -11, -11, -12, -13]], ["violon", 0, [-16, -15, -13, -12, -13, -14, -15]], ["piano", 0, [-12, -13, -14, -15, -14, -15, -16]]])
	_nappe(t, accords, "cordes", [-15, -15, -14, -13, -13, -13, -13], [43, 50, 55, 60, 64])
	_nappe(t + 2 * M, accords.slice(2), "choeur", [-20, -19, -19, -19, -19], [60, 64, 69])
	_nappe(t + 3 * M, accords.slice(3), "cors", [-20, -19, -19, -20], [48, 53, 57])
	for k in 7:
		_arpege(t + k * M, accords[k], "harpe", -13.0, 48)
	_basse(t, accords, -10.0)
	# Le papillon quitte sa main et file vers la porte.
	for k in 6:
		_note(55.0 + k * 0.125, "clochette", [84, 88, 91, 93, 96, 100][k], -20.0 - k * 0.6)
	_chanter(t + 5 * M, [[[0, 86, 0.5], [0.5, 88, 0.5], [1, 89, 0.5], [1.5, 91, 0.5], [2, 93, 0.5], [2.5, 91, 0.5]], [[0, 95, 1], [1, 93, 0.5], [1.5, 91, 1.5]]], [["flute", 0, [-18, -19]]])
	# « Va. Nous sommes avec toi. »
	t = 58.5
	_chanter(t, [[[0, 76, 1.5], [1.5, 72, 1.5]], [[0, 81, 2], [2, 79, 1]], [[0, 79, 3]]], [["violon", 0, [-11, -10, -11]], ["piano", 0, [-12, -12, -14]]])
	_nappe(t, ["Am", "F", "G"], "cordes", [-14, -13, -13], [45, 52, 57, 60, 64])
	_nappe(t, ["Am", "F", "G"], "choeur", [-18, -17, -17], [57, 60, 64, 69])
	for k in 2:
		_arpege(t + k * M, ["Am", "F"][k], "harpe", -14.0, 48)


func _jardin() -> void:
	_glissade(62.15, 63.0, 55, 91, -20.0, -15.0)
	var t := 63.0
	var accords := ["C", "Am", "F", "G", "A7"]
	var chant := THEME.slice(0, 4)
	chant.append([[0, 76, 0.5], [0.5, 78, 0.5], [1, 79, 0.5], [1.5, 81, 0.5], [2, 83, 0.5], [2.5, 85, 0.5]])
	_chanter(t, chant, [["flute", 0, [-11, -11, -11, -11, -10]], ["boite", 12, [-11, -11, -11, -12, -14]], ["clochette", 12, [-20, -20, -20, -20, -20]]])
	_nappe(t, accords, "cordes", [-17, -17, -16, -15, -12], [48, 55, 60, 64, 67])
	for k in 5:
		_arpege(t + k * M, accords[k], "harpe", -11.0 + k * 0.4, 52)
		for b in [1, 2]:
			for n in _placer(accords[k], [64, 69]):
				_note(t + (k + b / 3.0) * M, "marimba", n, -19.0)
	_basse(t, accords, -8.0)
	_nappe(t + 3 * M, ["G", "A7"], "choeur", [-22, -17], [62, 67, 71])
	# La tenue : le thème, plus haut, plus clair.
	t = 70.5
	_ton = 2
	var f := [-4, -3, -1.5, 0, 0, -3.5, -6, -8]
	_chanter(t, THEME, [["cordes", 0, _plus(f, -7.0)], ["cordes", 12, _plus(f, -12.0)], ["violon", 0, _plus(f, -10.0)], ["flute", 12, _plus(f, -17.0)]])
	_chanter(t + 5 * M, THEME.slice(5), [["boite", 12, [-10, -8, -8]]])
	_nappe(t, HARMONIE, "cordes", _plus(f, -10.5), [38, 45, 54, 57, 62, 66])
	_nappe(t, HARMONIE, "choeur", _plus(f, -11.5), [57, 62, 66, 69, 74])
	_nappe(t + 2 * M, HARMONIE.slice(2, 6), "cors", [-15, -12, -12, -17], [50, 57, 62])
	_basse(t, HARMONIE, -7.0)
	for k in 8:
		_arpege(t + k * M, HARMONIE[k], "harpe", -10.0 + minf(f[k], 0.0) * 0.3, 52)
	_note(75.0 - 3.0, "cymbale", 60, -13.0)
	for k in [3, 4]:
		_note(t + k * M, "timbale", _racine(HARMONIE[k], 38) + 2, -10.0)
	_glissade(74.4, 75.0, 62, 93, -17.0, -13.0)
	_ton = 0


func _lettre() -> void:
	# La main s'approche. Une mesure un peu plus large.
	_mesure = 10.0 / 6.0
	_ton = 2
	var t := 82.5
	var accords := ["Am", "F", "C/E", "Dm7", "Gs", "G7"]
	var chant := [[[0, 76, 2], [2, 79, 1]], [[0, 81, 2], [2, 84, 1]], [[0, 79, 3]], [[0, 77, 1], [1, 79, 1], [2, 81, 1]], [[0, 84, 1.5], [1.5, 79, 1.5]], [[0, 83, 1], [1, 86, 1], [2, 88, 1]]]
	_chanter(t, chant, [["piano", 0, [-7, -7, -7, -8, -8, -7]], ["violon", 0, [-19, -16, -14, -12, -10, -8]], ["cordes", 0, [-22, -19, -16, -13, -10, -7]], ["cordes", -12, [-24, -20, -17, -14, -11, -8]]])
	_nappe(t, accords, "cordes", [-18, -17, -15, -13, -11, -8], [38, 45, 52, 57, 62, 66])
	_nappe(t + 2 * _mesure, accords.slice(2), "choeur", [-22, -18, -14, -10], [57, 62, 66, 69])
	_nappe(t + 3 * _mesure, accords.slice(3), "cors", [-19, -16, -12], [50, 57, 62])
	for k in 6:
		_arpege(t + k * _mesure, accords[k], "piano" if k < 2 else "harpe", -15.0 + k * 0.8, 48)
	_basse(t + 2 * _mesure, accords.slice(2), -9.0)
	_note(92.5 - 3.0, "roulement", 45, -9.0)
	_note(92.5 - 3.0, "cymbale", 60, -7.0)
	_glissade(91.8, 92.5, 57, 93, -13.0, -7.0)
	# L'image s'arrête.
	t = 92.5
	for q: Array in [["cordes", [36, 43, 52, 60, 67, 72, 76, 79], -8.0], ["cordes", [84, 91], -13.0], ["choeur", [55, 60, 64, 67, 72, 76, 79], -10.0], ["cors", [48, 55, 60, 64], -11.0], ["violon", [79, 84], -14.0]]:
		for n: int in q[1]:
			_tenir(t, q[0], n + 2, q[2], 2.6, 0.03, 1.7, float(q[2]) - 7.0)
	for n: int in [36, 48, 55, 60, 64, 72]:
		_note(t, "piano", n + 2, -9.0)
	_note(t, "timbale", 38, -5.0)
	_note(t, "boum", 40, -4.0)
	for k in 7:
		_note(t + 0.10 + k * 0.09, "clochette", [84, 88, 91, 96, 91, 96, 100][k] + 2, -17.0 - k * 0.5)
	_note(94.75, "boite", 78 + 12, -9.0)
	_note(95.25, "boite", 81 + 12, -10.0)
	_ton = 0


# --- L'écriture ---------------------------------------------------------------------------------------------------------------------------------

static func _plus(f: Array, x: float) -> Array:
	return f.map(func(a: float) -> float: return a + x)


## Une note qui s'éteint seule.
func _note(t: float, i: String, m: int, v: float) -> void:
	notes.append({"t": t, "i": i, "m": m, "v": v, "d": 0.0, "a": 0.0, "r": 0.0, "w": v})


## Une note tenue, qui peut enfler ou diminuer jusqu'à `w`.
func _tenir(t: float, i: String, m: int, v: float, d: float, a: float, r: float, w := 99.0) -> void:
	notes.append({"t": t, "i": i, "m": m, "v": v, "d": d, "a": a, "r": r, "w": v if w > 90.0 else w})


## Une mélodie, à plusieurs : [instrument, transposition, force par mesure].
func _chanter(t: float, mesures: Array, qui: Array) -> void:
	for q: Array in qui:
		var tenu: bool = q[0] in ["cordes", "violon", "flute", "cors", "choeur"]
		for k in mesures.size():
			for n: Array in mesures[k]:
				var quand := t + (k + float(n[0]) / 3.0) * _mesure + _hasard.randf_range(-0.006, 0.010)
				var v: float = float(q[2][k]) + _hasard.randf_range(-0.7, 0.7) + (0.8 if n[0] == 0 else 0.0)
				var long: float = float(n[2]) / 3.0 * _mesure
				if tenu:                                            # les longues notes respirent : elles enflent un peu
					_tenir(quand - (0.03 if q[0] == "cordes" else 0.0), q[0], int(n[1]) + int(q[1]) + _ton, v - 0.8, long, 0.07 if q[0] == "cordes" else 0.02, 0.22, v + (0.8 if long > 0.8 else 0.0))
				else:
					_note(quand, q[0], int(n[1]) + int(q[1]) + _ton, v)


## Les notes de l'accord les plus proches de chaque endroit demandé, toutes différentes.
func _placer(accord: String, centres: Array) -> Array[int]:
	var tons: Array = (ACCORDS[accord] as Array).slice(1)
	var r: Array[int] = []
	for c: int in centres:
		var mieux := -1
		for m in range(c - 7, c + 8):
			if (m % 12) in tons and not m in r and (mieux < 0 or absi(m - c) < absi(mieux - c)):
				mieux = m
		if mieux > 0:
			r.append(mieux)
	return r


## La fondamentale la plus proche au-dessus de `bas`.
func _racine(accord: String, bas: int) -> int:
	var b: int = ACCORDS[accord][0]
	return bas + posmod(b - bas, 12)


func _nappe(t: float, accords: Array, i: String, force: Array, centres: Array, attaque := 0.16) -> void:
	for k in accords.size():
		var suite: float = force[mini(k + 1, accords.size() - 1)]
		for n in _placer(accords[k], centres):
			_tenir(t + k * _mesure - 0.04, i, n + _ton, force[k], _mesure + 0.06, attaque, 0.42, (float(force[k]) + suite) * 0.5)


func _arpege(t: float, accord: String, i: String, v: float, bas: int, pas := 6) -> void:
	var tons: Array[int] = []
	for m in range(bas, bas + 30):
		if (m % 12) in (ACCORDS[accord] as Array).slice(1):
			tons.append(m)
	var ordre := [0, 2, 3, 4, 5, 3] if pas == 6 else [0, 2, 1]
	for k in pas:
		_note(t + k * _mesure / pas + _hasard.randf_range(0.0, 0.012), i, tons[ordre[k]] + _ton, v + (0.0 if k == 0 else -2.0) + _hasard.randf_range(-1.0, 1.0))


func _basse(t: float, accords: Array, v: float) -> void:
	for k in accords.size():
		_note(t + k * _mesure, "contrebasse", _racine(accords[k], 29) + _ton, v)


## La harpe balaie la gamme.
func _glissade(t0: float, t1: float, de: int, a: int, v0: float, v1: float) -> void:
	var gamme: Array[int] = []
	for m in range(de, a + 1):
		if posmod(m - _ton, 12) in [0, 2, 4, 5, 7, 9, 11]:
			gamme.append(m)
	for k in gamme.size():
		var u := float(k) / gamme.size()
		_note(lerpf(t0, t1, pow(u, 0.85)), "harpe", gamme[k], lerpf(v0, v1, u))
