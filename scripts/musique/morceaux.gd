class_name Morceaux
## Les morceaux que joue l'orchestre du Théâtre des Ailes. On écrit une mélodie et ses accords ; chaque instrument en tire sa
## partie. Tout est au même tempo que la valse de la place (Ambiance.TEMPS), pour que les danses restent en mesure.
##
## Mélodie : « C5 D5:2 -:0.5 » — la note, son octave, puis sa durée en temps (1 si rien n'est dit) ; « - » : silence.
## Accords : « Am:4 G7:2 ». Une partie est une suite d'évènements triés : {t, d (temps), n (notes midi), v (force), l (couloir
## 0 à 3 de l'écran), a (accent : fait partie de la version tranquille)}.

const LISTE: Array[Dictionary] = [
	{"id": "lune", "nom": "Au clair de la lune", "auteur": "Air traditionnel", "mesure": 4, "niveau": 1, "suite": [
		{"a": "C:4 G:4", "force": 1},
		{"m": "$lune_a $lune_a", "a": "C:4 C:2 G:2 C:2 G:2 C:4 C:4 C:2 G:2 C:2 G:2 C:4", "chant": ["flute"], "force": 1},
		{"m": "$lune_b $lune_a", "a": "G:4 D7:4 G:2 D7:2 G:4 C:4 C:2 G:2 C:2 G:2 C:4", "chant": ["flute"], "force": 2},
		{"m": "$lune_a $lune_a", "a": "C:4 C:2 G:2 Am:2 G:2 C:4 C:4 C:2 G:2 Am:2 G:2 C:4", "chant": ["violon", "marimba"], "force": 2},
		{"m": "$lune_b $lune_a", "a": "G:4 D7:4 G:2 D7:2 G:4 C:4 C:2 G:2 F:2 G:2 C:4", "chant": ["violon", "flute"], "force": 3},
		{"m": "C5:4", "a": "C:4", "chant": ["violon"], "force": 0}]},
	{"id": "ode", "nom": "Ode à la joie", "auteur": "Ludwig van Beethoven", "mesure": 4, "niveau": 1, "suite": [
		{"a": "C:4 G:4", "force": 1},
		{"m": "$ode_a $ode_f", "a": "C:4 G:4 Am:4 C:2 G:2 C:4 G:4 Am:4 G:2 C:2", "chant": ["flute"], "force": 1},
		{"m": "$ode_b $ode_f", "a": "G:2 C:2 G:2 C:2 G:2 E:2 Am:1 D7:1 G:2 C:4 G:4 Am:4 G:2 C:2", "chant": ["violon"], "force": 2},
		{"m": "$ode_a $ode_f", "a": "C:4 G:4 Am:4 F:2 G:2 C:4 G:4 Am:4 G:2 C:2", "chant": ["marimba", "piano"], "force": 2},
		{"m": "$ode_b $ode_f", "a": "G:2 C:2 G:2 C:2 G:2 E:2 Am:1 D7:1 G:2 C:4 G:4 F:4 G:2 C:2", "chant": ["violon", "flute"], "force": 3},
		{"m": "C5:4", "a": "C:4", "chant": ["violon", "flute"], "force": 0}]},
	{"id": "valse", "nom": "Valse de la Grande Place", "auteur": "Les LIFE", "mesure": 3, "niveau": 2, "suite": [
		{"a": "C:3 G:3", "force": 1},
		{"m": "$valse_a", "a": "$valse_acc", "chant": ["flute"], "force": 1},
		{"m": "$valse_a", "a": "$valse_acc", "chant": ["violon"], "force": 2},
		{"m": "$valse_b", "a": "$valse_acc", "chant": ["violon", "marimba"], "force": 2},
		{"m": "$valse_a", "a": "$valse_acc", "chant": ["piano", "flute"], "force": 2},
		{"m": "$valse_b", "a": "$valse_acc", "chant": ["violon", "flute"], "force": 3},
		{"m": "$valse_a", "a": "$valse_acc", "chant": ["violon", "flute"], "force": 3},
		{"m": "C6:3", "a": "C:3", "chant": ["violon"], "force": 0}]},
	{"id": "manches", "nom": "Greensleeves", "auteur": "Air anglais, vers 1580", "mesure": 3, "niveau": 2, "suite": [
		{"m": "-:5 A4", "a": "Am:3 Am:3", "chant": ["flute"], "force": 1},
		{"m": "$manches_a A4:3 A4:3", "a": "Am:3 C:3 G:3 Em:3 Am:3 Am:3 E:3 E:3 Am:3 C:3 G:3 Em:3 Am:3 E:3 Am:3 Am:3", "chant": ["flute"], "force": 1},
		{"m": "$manches_b A4:3 A4:3", "a": "C:3 C:3 G:3 Em:3 Am:3 Am:3 E:3 E:3 C:3 C:3 G:3 Em:3 Am:3 E:3 Am:3 Am:3", "chant": ["violon"], "force": 2},
		{"m": "$manches_b A4:3 A4:3", "a": "C:3 C:3 G:3 Em:3 F:3 Dm:3 E:3 E:3 C:3 C:3 G:3 Em:3 Am:3 E:3 Am:3 Am:3", "chant": ["violon", "flute"], "force": 3},
		{"m": "A5:3", "a": "Am:3", "chant": ["violon"], "force": 0}]},
	{"id": "canon", "nom": "Canon", "auteur": "Johann Pachelbel", "mesure": 4, "niveau": 3, "suite": [
		{"a": "C:4 G:4", "force": 1},
		{"m": "E5:4 D5:4 C5:4 B4:4 A4:4 G4:4 A4:4 B4:4", "a": "$canon_acc", "chant": ["violon"], "force": 1},
		{"m": "C5:2 E5:2 G5:2 F5:2 E5:2 C5:2 E5:2 D5:2 C5:2 A4:2 C5:2 G5:2 F5:2 A5:2 G5:2 F5:2", "a": "$canon_acc", "chant": ["flute"], "force": 1},
		{"m": "E5 G5 E5 C5 D5 G5 D5 B4 C5 E5 C5 A4 B4 E5 B4 G4 A4 C5 A4 F4 G4 C5 E5 C5 A4 C5 F5 C5 B4 D5 G5 D5", "a": "$canon_acc", "chant": ["marimba", "piano"], "force": 2},
		{"m": "$canon_v", "a": "$canon_acc", "chant": ["violon"], "force": 2},
		{"m": "E5:2 G5:2 D5:2 G5:2 C5:2 E5:2 B4:2 E5:2 A4:2 C5:2 G4:2 C5:2 F5:2 A5:2 G5:2 B5:2", "a": "$canon_acc", "chant": ["violon", "flute"], "force": 3},
		{"m": "C6:4", "a": "C:4", "chant": ["violon", "flute"], "force": 0}]},
	{"id": "ailes", "nom": "Les Ailes de LIFE", "auteur": "Les LIFE", "mesure": 4, "niveau": 3, "suite": [
		{"a": "Am:4 F:4 C:4 G:4", "force": 1},
		{"m": "$ailes_a", "a": "Am:4 F:4 C:4 G:4 Am:4 F:4 C:4 G:4", "chant": ["flute"], "force": 2},
		{"m": "$ailes_r", "a": "F:4 G:4 Em:4 Am:4 F:4 G:4 C:4 C:4", "chant": ["violon"], "force": 3},
		{"m": "$ailes_a", "a": "Am:4 F:4 C:4 G:4 Am:4 F:4 C:4 G:4", "chant": ["marimba", "violon"], "force": 2},
		{"m": "E5:2 C5:2 A4:2 C5:2 D5 F5 A5 F5 G5:4", "a": "Am:4 F:4 Dm:4 G:4", "chant": ["harpe", "flute"], "force": 1},
		{"m": "$ailes_r", "a": "F:4 G:4 Em:4 Am:4 F:4 G:4 C:4 C:4", "chant": ["violon", "flute"], "force": 3},
		{"m": "C6:4", "a": "C:4", "chant": ["violon", "flute"], "force": 0}]},
]
## Les phrases qui reviennent.
const PHRASES := {
	"lune_a": "C5 C5 C5 D5 E5:2 D5:2 C5 E5 D5 D5 C5:4", "lune_b": "D5 D5 D5 D5 A4:2 A4:2 D5 C5 B4 A4 G4:4",
	"ode_a": "E5 E5 F5 G5 G5 F5 E5 D5 C5 C5 D5 E5 E5:1.5 D5:0.5 D5:2", "ode_f": "E5 E5 F5 G5 G5 F5 E5 D5 C5 C5 D5 E5 D5:1.5 C5:0.5 C5:2",
	"ode_b": "D5 D5 E5 C5 D5 E5:0.5 F5:0.5 E5 C5 D5 E5:0.5 F5:0.5 E5 D5 C5 D5 G4:2",
	"valse_a": "E5:2 G5 C5:2 E5 F5 E5 C5 D5:3 E5 G5 C6 B5:2 G5 A5 F5 C5 D5 B4:2", "valse_b": "G5:2 E5 A5:2 E5 A5 G5 F5 G5:3 C6:2 G5 B5:2 E5 A5 G5 F5 D5 G5:2",
	"valse_acc": "C:3 Am:3 F:3 G:3 C:3 Em:3 F:3 G7:3",
	"manches_a": "C5:2 D5 E5:1.5 F5:0.5 E5 D5:2 B4 G4:1.5 A4:0.5 B4 C5:2 A4 A4:1.5 G#4:0.5 A4 B4:2 G#4 E4:2 A4 C5:2 D5 E5:1.5 F5:0.5 E5 D5:2 B4 G4:1.5 A4:0.5 B4 C5:1.5 B4:0.5 A4 G#4:1.5 F#4:0.5 G#4",
	"manches_b": "G5:3 G5:1.5 F#5:0.5 E5 D5:2 B4 G4:1.5 A4:0.5 B4 C5:2 A4 A4:1.5 G#4:0.5 A4 B4:2 G#4 E4:3 G5:3 G5:1.5 F#5:0.5 E5 D5:2 B4 G4:1.5 A4:0.5 B4 C5:1.5 B4:0.5 A4 G#4:1.5 F#4:0.5 G#4",
	"canon_acc": "C:4 G:4 Am:4 Em:4 F:4 C:4 F:4 G:4",
	"canon_v": "G5 E5:0.5 F5:0.5 G5 E5:0.5 F5:0.5 G5:0.5 G4:0.5 A4:0.5 B4:0.5 C5:0.5 D5:0.5 E5:0.5 F5:0.5 E5 C5:0.5 D5:0.5 E5 E4:0.5 F4:0.5 G4:0.5 A4:0.5 G4:0.5 F4:0.5 G4:0.5 E4:0.5 F4:0.5 G4:0.5 F4 A4:0.5 G4:0.5 F4 E4:0.5 D4:0.5 E4:0.5 D4:0.5 C4:0.5 D4:0.5 E4:0.5 F4:0.5 G4:0.5 A4:0.5 F4 A4:0.5 G4:0.5 A4 B4:0.5 C5:0.5 G4:0.5 A4:0.5 B4:0.5 C5:0.5 D5:0.5 E5:0.5 F5:0.5 G5:0.5",
	"ailes_a": "A4 C5 E5:2 D5 C5 A4:2 G4 C5 E5:1.5 D5:0.5 D5:3 -:1 A4 C5 E5:2 F5 E5 C5:2 E5 D5 C5 D5 B4:3 -:1",
	"ailes_r": "A5:1.5 G5:0.5 F5 E5 D5:1.5 E5:0.5 D5:2 G5:1.5 F5:0.5 E5 D5 C5:3 E5 F5:1.5 G5:0.5 A5 F5 G5:1.5 A5:0.5 B5 G5 C6:3 B5:0.5 A5:0.5 G5:3 -:1",
}
## Improvisation : la grille qui tourne, une mesure par accord (voir Instruments.accords).
const GRILLE := 32                         # temps avant que l'accompagnement recommence
const BOEUF := {"mesure": 4, "suite": [{"a": "Am:4 F:4 C:4 G:4 Am:4 F:4 C:4 G:4", "force": 2}]}
const ETENDUES := {"piano": [36, 91], "contrebasse": [28, 55], "harpe": [40, 84], "guitare": [40, 76], "violon": [55, 89], "flute": [67, 91], "marimba": [48, 79]}
const COULOIRS_BATTERIE: Array[int] = [0, 1, 2, 1, 0, 3, 3, 3]

static var _parties := {}                  # « lune/piano » -> Array[Dictionary]


static func numero(id: String) -> int:
	for i in LISTE.size():
		if LISTE[i]["id"] == id:
			return i
	return -1


## Longueur d'un morceau, en temps.
static func longueur(morceau: int) -> float:
	var l := 0.0
	for s: Dictionary in LISTE[morceau]["suite"]:
		for a in _lire(s["a"]):
			l += a[1]
	return l


## La partie d'un instrument ; `morceau` -1 : l'accompagnement de l'improvisation.
static func partie(morceau: int, instrument: String) -> Array[Dictionary]:
	var cle := "%d/%s" % [morceau, instrument]
	if not _parties.has(cle):
		_parties[cle] = _composer(BOEUF if morceau < 0 else LISTE[morceau], instrument)
	return _parties[cle]


## Les notes que le joueur doit jouer (rangs dans la partie) : une par temps au plus, ou toutes pour un virtuose.
static func a_jouer(morceau: int, instrument: String, virtuose: bool) -> PackedInt32Array:
	var p := partie(morceau, instrument)
	var r := PackedInt32Array()
	var dernier := -9.0
	for i in p.size():
		var e := p[i]
		if (e["a"] or virtuose) and e["t"] - dernier >= (0.49 if virtuose else 0.99):
			r.append(i)
			dernier = e["t"]
	return r


# --- Lire --------------------------------------------------------------------------------------------------------------------------------

## « C5 D5:2 $phrase » -> [["C5", 1.0], ["D5", 2.0], …]
static func _lire(texte: String) -> Array[Array]:
	var r: Array[Array] = []
	for mot in texte.split(" ", false):
		if mot.begins_with("$"):
			r.append_array(_lire(PHRASES[mot.substr(1)]))
		else:
			r.append([mot.get_slice(":", 0), float(mot.get_slice(":", 1)) if ":" in mot else 1.0])
	return r


static func _ton(nom: String) -> int:
	return {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[nom[0]] + (1 if nom.length() > 1 and nom[1] == "#" else 0)


static func midi(nom: String) -> int:
	return 12 * (int(nom.right(1)) + 1) + _ton(nom)


## Fondamentale et degrés d'un accord : [ton, [0, 3, 7]].
static func _accord(nom: String) -> Array:
	var suite := nom.substr(2 if nom.length() > 1 and nom[1] == "#" else 1)
	return [_ton(nom), {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10]}[suite]]


## Les notes de l'accord comprises entre deux hauteurs.
static func _voix(accord: Array, bas: int, haut: int) -> Array[int]:
	var r: Array[int] = []
	for m in range(bas, haut + 1):
		if posmod(m - accord[0], 12) in accord[1]:
			r.append(m)
	return r


## La basse de l'accord, au plus près au-dessus de `bas`.
static func _basse(accord: Array, bas: int) -> int:
	return bas + posmod(int(accord[0]) - bas, 12)


static func _ramener(m: int, instrument: String) -> int:
	var e: Array = ETENDUES[instrument]
	while m < e[0]:
		m += 12
	while m > e[1]:
		m -= 12
	return m


# --- Écrire la partie d'un instrument --------------------------------------------------------------------------------------------------------

static func _composer(morceau: Dictionary, instrument: String) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var t := 0.0
	var trois: bool = morceau["mesure"] == 3
	var suite: Array = morceau["suite"]
	for k in suite.size():
		var s: Dictionary = suite[k]
		var force: int = s["force"]
		var accords: Array[Array] = []                       # [temps, durée, accord]
		var fin := t
		for a in _lire(s["a"]):
			accords.append([fin, a[1], _accord(a[0])])
			fin += a[1]
		var chante: bool = instrument in s.get("chant", [])
		if force == 0:                                          # l'accord final, tous ensemble
			_poser(r, t, fin - t, _final(accords[0][2], instrument, int(midi(_lire(s.get("m", "C5"))[0][0]))), 0.9, true)
		elif chante:
			_chanter(r, t, s["m"], instrument, force)
			if instrument == "piano":                            # la main gauche garde l'harmonie
				for a in accords:
					_poser(r, a[0], a[1], [_basse(a[2], 40)], 0.5, false)
		else:
			for i in accords.size():
				var a := accords[i]
				_accompagner(r, instrument, a[0], a[1], a[2], force, trois, i)
			if instrument == "batterie":
				_battre(r, t, fin, force, trois, k > 0 and force >= 2, morceau == BOEUF)
		t = fin
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["t"] < b["t"])
	_reunir(r)
	_couloirs(r, instrument)
	return r


static func _poser(r: Array[Dictionary], t: float, d: float, notes: Array, v: float, accent: bool) -> void:
	r.append({"t": t, "d": d, "n": notes, "v": v, "l": 0, "a": accent})


static func _final(accord: Array, instrument: String, chant: int) -> Array:
	match instrument:
		"piano": return [_basse(accord, 36), _basse(accord, 48)] + _voix(accord, 60, 72).slice(0, 3)
		"batterie": return [0, 7]
		"contrebasse": return [_basse(accord, 28)]
		"harpe": return _voix(accord, 48, 76).slice(0, 5)
		"guitare": return _voix(accord, 45, 67).slice(0, 5)
		"marimba": return _voix(accord, 55, 72).slice(0, 2)
		"violon": return [_ramener(chant, "violon")]
	return [_ramener(chant + 12, "flute")]


static func _chanter(r: Array[Dictionary], t: float, melodie: String, instrument: String, force: int) -> void:
	for m in _lire(melodie):
		if m[0] != "-":
			var note := midi(m[0])
			if instrument == "flute" and force >= 3:
				note += 12
			var notes: Array = [_ramener(note, instrument)]
			_poser(r, t, m[1], notes, 0.72 + 0.09 * force, is_equal_approx(t, roundf(t)))
		t += m[1]


## Ce que joue l'instrument sous la mélodie, pendant un accord.
static func _accompagner(r: Array[Dictionary], instrument: String, t: float, d: float, accord: Array, force: int, trois: bool, rang: int) -> void:
	var n := int(d)
	match instrument:
		"piano":
			var basse := _basse(accord, 40)
			var main := _voix(accord, 59, 72).slice(0, 3)
			if trois:
				_poser(r, t, 1.0, [basse], 0.62, true)
				for i in range(1, n):
					_poser(r, t + i, 0.8, main, 0.42 + 0.06 * force, true)
			elif force == 1:
				_poser(r, t, d, [basse] + main, 0.52, true)
			else:
				for i in range(0, n, 2 if force == 2 else 1):
					_poser(r, t + i, 2.0 if force == 2 else 1.0, ([basse] if i % 2 == 0 else []) + main, 0.56 if i % 2 == 0 else 0.46, true)
				if force == 2 and n >= 4:
					_poser(r, t + n - 0.5, 0.5, [main[main.size() - 1]], 0.40, false)
		"contrebasse":
			var f := _basse(accord, 28)
			var quinte := f + 7 if f + 7 <= 47 else f - 5
			if trois or n < 4:
				_poser(r, t, d - 0.2, [f], 0.78, true)
				if force >= 2 and n >= 3:
					_poser(r, t + 2, 0.9, [quinte], 0.60, true)
			elif force < 3:
				_poser(r, t, 1.9, [f], 0.80, true)
				_poser(r, t + 2, 1.9, [quinte], 0.66, true)
				if force == 2:
					_poser(r, t + 3.5, 0.5, [f], 0.50, false)
			else:
				for i in 4:
					_poser(r, t + i, 0.95, [[f, f, quinte, f + 12][i]], 0.80 if i % 2 == 0 else 0.66, true)
				_poser(r, t + 1.5, 0.45, [f], 0.50, false)
		"harpe":
			var v := _voix(accord, 45, 77)
			if force == 1:
				_poser(r, t, d, v.slice(0, 5), 0.58, true)
				if n >= 4:
					_poser(r, t + 2, 2.0, [v[5 % v.size()]], 0.46, true)
			else:
				var montee: Array = [0, 1, 2, 3, 4, 3, 2, 1] if not trois else [0, 1, 2, 3, 2, 1, 0, 0]
				for i in n * 2:
					_poser(r, t + i * 0.5, 1.6, [v[mini(montee[i % 8] + (2 if rang % 2 else 1), v.size() - 1)]], 0.56 if i % 2 == 0 else 0.42, i % 2 == 0)
		"guitare":
			var v := _voix(accord, 43 if accord[0] > 4 else 47, 69)
			if force == 3 and not trois:
				for q: float in [0.0, 1.0, 1.5, 2.5, 3.0]:
					if q < d:
						_poser(r, t + q, 1.0, v.slice(0 if q in [0.0, 2.5] else 2, 6), 0.60 if q in [0.0, 1.0, 3.0] else 0.44, q in [0.0, 1.0, 3.0])
			elif trois and force >= 2:
				_poser(r, t, 1.0, [v[0]], 0.62, true)
				for i in range(1, n):
					_poser(r, t + i, 0.9, v.slice(2, 5), 0.46, true)
			else:
				var doigts: Array = [0, 2, 3, 4, 3, 2, 4, 3] if not trois else [0, 2, 3, 4, 3, 2, 0, 0]
				for i in n * (2 if force >= 2 else 1):
					var q := i * (0.5 if force >= 2 else 1.0)
					_poser(r, t + q, 1.4, [v[mini(doigts[i % 8], v.size() - 1)]], 0.58 if q == floorf(q) else 0.44, q == floorf(q))
		"marimba":
			var v := _voix(accord, 55, 77)
			if force == 1:
				_poser(r, t, 1.0, v.slice(0, 2), 0.46, true)
				if n >= 3:
					_poser(r, t + 2, 1.0, v.slice(1, 3), 0.40, true)
			else:
				var saute: Array[int] = [0, 2, 1, 2, 3, 2, 1, 2]
				for i in n * 2:
					_poser(r, t + i * 0.5, 0.5, [v[mini(saute[i % 8], v.size() - 1)]], 0.54 if i % 2 == 0 else 0.38, i % 2 == 0)
		"violon", "flute":
			if force == 1 and instrument == "flute":
				return
			var v := _voix(accord, 67 if instrument == "violon" else 76, 91)
			var note := v[1 if rang % 2 == 0 else 0]
			if force == 3 and n >= 4 and not trois:
				_poser(r, t, 2.0, [note], 0.50, true)
				_poser(r, t + 2, 2.0, [v[2 if rang % 2 == 0 else 1]], 0.50, true)
			else:
				_poser(r, t, d, [note], 0.42 + 0.04 * force, true)


## La batterie : un rythme par mesure, une cymbale au début des reprises, une roulade avant la suivante.
static func _battre(r: Array[Dictionary], t: float, fin: float, force: int, trois: bool, entree: bool, boeuf: bool) -> void:
	var mesure := 3 if trois else 4
	var de := t
	while t < fin - 0.01:
		var derniere := t + mesure >= fin - 0.01 and force >= 2
		if t == de and entree:
			_poser(r, t, 2.0, [7], 0.62, false)
		if trois:
			_poser(r, t, 1.0, [0], 0.72, true)
			for i in [1, 2]:
				_poser(r, t + i, 0.5, [2] if force == 1 else [2, 1] if i == 2 else [2], 0.46 + 0.05 * force, true)
			if force == 3:
				for i in 3:
					_poser(r, t + i + 0.5, 0.5, [2], 0.34, false)
		elif force == 1:
			_poser(r, t, 1.0, [0], 0.62, true)
			for i in range(1, 4):
				_poser(r, t + i, 0.5, [2], 0.42, true)
		else:
			_poser(r, t, 1.0, [0], 0.82, true)
			_poser(r, t + 1, 1.0, [1], 0.66, true)
			_poser(r, t + 2, 1.0, [0], 0.72, true)
			if force == 3:
				_poser(r, t + 2.5, 0.5, [0], 0.60, false)
			if derniere:
				for i in 4:
					_poser(r, t + 2 + i * 0.5, 0.5, [[3, 3, 4, 4][i]], 0.56 + 0.07 * i, i % 2 == 0)
			else:
				_poser(r, t + 3, 1.0, [1], 0.70, true)
			for i in (4 if derniere else 8):
				_poser(r, t + i * 0.5, 0.5, [6 if force == 3 else (5 if boeuf and i == 7 else 2)], 0.46 if i % 2 == 0 else 0.32, false)
		t += mesure


## Deux coups au même instant n'en font qu'un.
static func _reunir(r: Array[Dictionary]) -> void:
	var i := 1
	while i < r.size():
		if absf(r[i]["t"] - r[i - 1]["t"]) < 0.01:
			var notes: Array = (r[i - 1]["n"] as Array).duplicate()
			for n: int in r[i]["n"]:
				if n not in notes:
					notes.append(n)
			notes.sort()
			r[i - 1]["n"] = notes
			r[i - 1]["v"] = maxf(r[i - 1]["v"], r[i]["v"])
			r[i - 1]["d"] = maxf(r[i - 1]["d"], r[i]["d"])
			r[i - 1]["a"] = r[i - 1]["a"] or r[i]["a"]
			r.remove_at(i)
		else:
			i += 1


## À quel doigt revient chaque note : la même hauteur toujours au même, les plus graves à gauche. Quand la partie tourne
## toujours sur les mêmes notes, les couloirs suivent plutôt la mesure.
static func _couloirs(r: Array[Dictionary], instrument: String) -> void:
	if instrument == "batterie":
		for e in r:
			var l := 3
			for n: int in e["n"]:                              # le plus important des coups donne le couloir
				l = mini(l, COULOIRS_BATTERIE[n]) if n != 2 else (l if l < 3 else 2)
			e["l"] = l
		return
	for de in range(0, r.size(), 24):                           # par passages : la mélodie se déplace
		var morceau := r.slice(de, de + 24)
		var hauteurs: Array[int] = []
		var multiples := 0
		for e in morceau:
			var h: int = e["n"][(e["n"] as Array).size() - 1]
			if h not in hauteurs:
				hauteurs.append(h)
			multiples += 1 if (e["n"] as Array).size() > 1 else 0
		hauteurs.sort()
		var en_mesure := multiples * 2 > morceau.size() or hauteurs.size() < 4
		for i in morceau.size():
			var e: Dictionary = morceau[i]
			var h: int = e["n"][(e["n"] as Array).size() - 1]
			if en_mesure:
				e["l"] = [0, 2, 1, 3][(int(e["t"]) + int(e["t"] / 8.0)) % 4]
			else:
				e["l"] = mini(hauteurs.find(h) * 4 / hauteurs.size(), 3)
