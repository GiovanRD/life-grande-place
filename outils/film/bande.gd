extends Node
## La bande-son du film : joue la partition et les bruits à leur heure. `avancer(t)` à chaque image, t en secondes de film.

const Partition := preload("res://outils/film/partition.gd")
const Scenario := preload("res://outils/film/scenario.gd")
const D := "res://outils/film/modeles/sons/"
const TENUES := {"cordes": [36, 43, 50, 57, 64, 71, 78, 85, 92], "choeur": [48, 55, 62, 69, 76, 83], "cors": [41, 48, 55, 62, 69]}
const COUPS := {"timbale": 43, "clochette": 88, "cymbale": 60, "boum": 40, "roulement": 43}
## [place de gauche à droite, réglage en dB, part envoyée dans la salle en dB]
const PUPITRES := {
	"cordes": [0.0, 1.0], "choeur": [0.0, 2.0], "cors": [0.35, 0.5], "violon": [-0.30, -1.0], "flute": [0.22, 0.0], "piano": [-0.12, 2.0], "harpe": [-0.42, 0.0],
	"contrebasse": [0.30, 0.0], "marimba": [0.38, 0.0], "boite": [0.05, 2.0], "clochette": [0.28, 0.0], "timbale": [0.0, 0.0], "cymbale": [0.0, 0.0], "boum": [0.0, 0.0], "roulement": [0.0, 0.0],
}

var _notes: Array[Dictionary] = []
var _suivante := 0
var _tenues: Array[Dictionary] = []         # celles qui sonnent
var _voix := {}                             # pupitre -> AudioStreamPlayer
var _sons := {}
var _bruits: Array[Array] = []              # [quand, son, vitesse, dB, bus]
var _fonds: Array[Array] = []               # [lecteur, clés de volume]
var _boite: AudioStreamWAV
var _hasard := RandomNumberGenerator.new()


func _ready() -> void:
	_hasard.seed = 5
	_salle("Orchestre", 0.88, 0.40, 0.26, -3.5)
	_salle("Dehors", 0.55, 0.75, 0.10, 0.0)
	_salle("Dedans", 0.92, 0.45, 0.30, 0.0)
	var fin := AudioEffectHardLimiter.new()
	fin.ceiling_db = -1.0
	fin.pre_gain_db = 0.0
	fin.release = 0.25
	AudioServer.add_bus_effect(0, fin)
	_boite = Ambiance._cloche()
	for p: String in PUPITRES:
		var bus := "P_" + p
		_bus(bus, "Orchestre", PUPITRES[p][1])
		var pan := AudioEffectPanner.new()
		pan.pan = PUPITRES[p][0]
		AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), pan)
		_voix[p] = _polyphonie(bus)
	for b: String in ["Dehors", "Dedans"]:
		_voix[b] = _polyphonie(b)
	_notes = Partition.new().ecrire()
	_poser_les_bruits()
	print("partition : ", _notes.size(), " notes ; ", _bruits.size(), " bruits")


func _bus(nom: String, vers: String, volume: float) -> int:
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, nom)
	AudioServer.set_bus_send(i, vers)
	AudioServer.set_bus_volume_db(i, volume)
	return i


func _salle(nom: String, grande: float, sourde: float, part: float, volume: float) -> void:
	var i := _bus(nom, "Master", volume)
	var r := AudioEffectReverb.new()
	r.room_size = grande
	r.damping = sourde
	r.spread = 1.0
	r.hipass = 0.10
	r.wet = part
	r.dry = 1.0 - part * 0.4
	r.predelay_msec = 28.0
	AudioServer.add_bus_effect(i, r)


func _polyphonie(bus: String) -> AudioStreamPlayer:
	var l := AudioStreamPlayer.new()
	var s := AudioStreamPolyphonic.new()
	s.polyphony = 128
	l.stream = s
	l.bus = bus
	add_child(l)
	l.play()
	return l


## [son, vitesse, silence au début]
func _son(i: String, m: int) -> Array:
	if i == "boite":
		return [_boite, pow(2.0, (m - 60) / 12.0), 0.0]
	if TENUES.has(i) or COUPS.has(i):
		var b: int = COUPS.get(i, 0)
		if TENUES.has(i):
			b = TENUES[i][0]
			for x: int in TENUES[i]:
				if absi(x - m) < absi(b - m):
					b = x
		var cle := "%s_%d" % [i, b] if TENUES.has(i) else i
		return [_charger(cle), pow(2.0, (m - b) / 12.0), 0.0 if TENUES.has(i) else Sonorites.AVANCE]
	return Sonorites.note(i, m) + [Sonorites.AVANCE]


func _charger(cle: String) -> AudioStreamWAV:
	if not _sons.has(cle):
		_sons[cle] = load(D + cle + ".res")
	return _sons[cle]


func avancer(t: float) -> void:
	while _suivante < _notes.size() and _notes[_suivante].t - t < 0.07:
		_lancer(_notes[_suivante], t)
		_suivante += 1
	while not _bruits.is_empty() and _bruits[0][0] - t < 0.07:
		var b: Array = _bruits.pop_front()
		_jouer(_voix[b[4]], _charger(b[1]), b[2], b[3], Sonorites.AVANCE, b[0] - t)
	for k in range(_tenues.size() - 1, -1, -1):
		var n := _tenues[k]
		var u: float = t + 1.0 / Scenario.IMAGES - n.t                       # à la fin de cette image
		var p: AudioStreamPlaybackPolyphonic = n.p
		if u > n.d + n.r:
			p.stop_stream(n.id)
			_tenues.remove_at(k)
			continue
		p.set_stream_volume(n.id, _force(n, u))
	for f: Array in _fonds:
		(f[0] as AudioStreamPlayer).volume_db = linear_to_db(maxf(_cle(t, f[1]), 0.00001))


func _force(n: Dictionary, u: float) -> float:
	var e := smoothstep(0.0, maxf(n.a, 0.001), u)
	if u > n.d:
		e *= pow(1.0 - (u - n.d) / n.r, 1.6)
	return lerpf(n.v, n.w, clampf(u / maxf(n.d, 0.01), 0.0, 1.0)) + linear_to_db(maxf(e, 0.0001))


func _lancer(n: Dictionary, t: float) -> void:
	var s := _son(n.i, n.m)
	var l: AudioStreamPlayer = _voix[n.i]
	var p := l.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if n.d <= 0.0:
		_jouer(l, s[0], s[1], n.v, s[2], n.t - t)
		return
	var depart := maxf(s[2] - (n.t - t) * s[1], 0.0) if s[2] > 0.0 else _hasard.randf_range(0.0, 3.5)
	n.p = p
	n.id = p.play_stream(s[0], depart, -80.0, s[1])
	if n.id != AudioStreamPlaybackPolyphonic.INVALID_ID:
		_tenues.append(n)
	else:
		print("plus de place pour ", n.i, " à ", t)


## Tombe juste : une partie du silence du début est sautée, selon le temps qui reste avant l'heure de la note.
func _jouer(l: AudioStreamPlayer, s: AudioStreamWAV, vitesse: float, v: float, avance: float, reste: float) -> void:
	(l.get_stream_playback() as AudioStreamPlaybackPolyphonic).play_stream(s, maxf(avance - reste * vitesse, 0.0), v, vitesse)


static func _cle(t: float, points: Array) -> float:
	if t <= points[0][0]:
		return points[0][1]
	for k in range(1, points.size()):
		if t < points[k][0]:
			return lerpf(points[k - 1][1], points[k][1], smoothstep(points[k - 1][0], points[k][0], t))
	return points[-1][1]


# --- Les bruits ---------------------------------------------------------------------------------------------------------------------------------

func _bruit(t: float, nom: String, v: float, bus: String, vitesse := 1.0) -> void:
	_bruits.append([t, nom, vitesse * _hasard.randf_range(0.95, 1.05), v + _hasard.randf_range(-1.5, 1.5), bus])


## Les pas de l'arrivant : exactement quand son regard s'abaisse (voir Scene.regarder).
func _marcher(plan: String, de: float, a: float, cadence: float, son: String, v: float, bus: String) -> void:
	var k := ceili(de * cadence)
	while k / cadence < a:
		_bruit(Scenario.debut(plan) + k / cadence, "%s_%d" % [son, _hasard.randi_range(0, 3 if son == "pas" else 2)], v, bus)
		k += 1


func _poser_les_bruits() -> void:
	var d := Scenario.debut
	var t: float = d.call("eveil")
	_bruit(t + 2.55, "ailes", -24.0, "Dehors", 1.1)
	_bruit(t + 3.30, "ailes", -13.0, "Dehors")
	_marcher("eveil", 5.0, 9.0, 1.75, "pas", -19.0, "Dehors")
	_marcher("pont", 0.0, 2.2, 1.95, "pas", -19.0, "Dehors")
	_marcher("pont", 2.2, 6.0, 1.95, "tapis", -16.0, "Dehors")
	t = d.call("nef")
	_bruit(t - 1.9, "souffle", -17.0, "Dedans")
	_marcher("nef", 0.0, 14.6, 1.75, "tapis", -15.0, "Dedans")
	for k in 9:                                                # la cour s'incline
		_bruit(t + 0.8 + k * 0.92, "tissu_%d" % (k % 2), -19.0, "Dedans", 0.85 + 0.05 * (k % 4))
	_bruit(t + 10.3, "tissu_0", -18.0, "Dedans", 0.8)
	t = d.call("descente")
	for k in 9:
		_bruit(t + 0.7 + k * 0.56, "talon_%d" % (k % 2), -25.0 + k * 0.5, "Dedans", 0.9)
	for k in 4:
		_bruit(t + 0.5 + k * 1.25, "tissu_%d" % (k % 2), -20.0 + k, "Dedans", 0.8)
	t = d.call("chemin")
	_bruit(t + 0.45, "tissu_1", -20.0, "Dedans")
	_bruit(t + 4.6, "tissu_0", -19.0, "Dedans")
	_bruit(t + 7.0, "ailes", -17.0, "Dedans", 1.05)
	_marcher("serre", 0.0, 8.0, 1.8, "pas", -21.0, "Dedans")
	_marcher("tenue", 0.0, 4.6, 1.4, "pas", -25.0, "Dedans")
	_bruit(d.call("cadeaux") + 0.55, "piece", -23.0, "Dedans")
	t = d.call("lettre")
	_bruit(t + 0.8, "tissu_1", -24.0, "Dehors", 1.2)
	_bruit(t + 2.25, "papier_0", -13.0, "Dehors")
	_bruit(t + 3.5, "papier_1", -17.0, "Dehors")
	_bruit(t + 10.0 - 2.05, "souffle", -20.0, "Dedans")
	_bruits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	# L'eau et l'air du soir, en fond.
	var serre: float = d.call("serre")
	_fond(Ambiance._eau(), [[0.0, 0.0], [2.6, 0.02], [7.5, 0.10], [12.0, 0.11], [16.5, 0.03], [18.0, 0.0], [serre - 0.6, 0.0], [serre + 1.0, 0.07], [serre + 7.0, 0.16], [serre + 9.0, 0.07], [serre + 20.0, 0.035], [92.4, 0.03], [92.6, 0.0]], "Dehors")
	_fond(_charger("vent"), [[0.0, 0.0], [1.5, 0.45], [9.0, 0.35], [17.0, 0.15], [18.5, 0.05], [60.0, 0.05], [64.0, 0.12], [92.4, 0.10], [92.8, 0.0]], "Dehors")


func _fond(s: AudioStreamWAV, cles: Array, bus: String) -> void:
	var l := AudioStreamPlayer.new()
	l.stream = s
	l.bus = bus
	l.volume_db = -80.0
	add_child(l)
	l.play()
	_fonds.append([l, cles])
