class_name Voix
extends AudioStreamPlayer3D
## La voix d'un instrument, à sa place sur la scène. On lui demande une note pour dans quelques centièmes de seconde : elle
## tombe à l'heure exacte, parce que chaque son commence par un silence dont on saute ce qu'il faut (voir Sonorites).

const BUS := "Scene"
const PREAVIS := 0.09                      # on lance une note au plus tôt tant de secondes à l'avance
const LAISSER := {"piano": 0.35, "guitare": 0.40, "harpe": 1.3, "contrebasse": 0.16, "violon": 0.05, "flute": 0.04}     # après sa durée
const EGRENER := {"guitare": 0.013, "harpe": 0.017}     # un accord se joue corde après corde

static var _latence := -1.0
static var _latence_vue := 0

var instrument := ""
var niveau := 0.0                          # décibels en plus ou en moins, selon qui joue

var _sonnent: Array[Array] = []            # [flux, fin (s), durée du fondu, volume, note]
var _tient := false


static func creer(i: int) -> Voix:
	_preparer_le_bus()
	var v := Voix.new()
	v.instrument = Instruments.TOUS[i]["id"]
	v.name = "Voix_" + v.instrument
	v.position = Instruments.pose(i) * Vector3(0, 1.0, 0.5)
	v._tient = v.instrument in Sonorites.TENUS
	var p := AudioStreamPolyphonic.new()
	p.polyphony = 24
	v.stream = p
	v.bus = BUS
	v.unit_size = 11.0
	v.max_db = 3.0
	v.panning_strength = 0.55
	v.attenuation_filter_cutoff_hz = 20500.0
	Sonorites.preparer(v.instrument)
	return v


## Un peu d'écho pour tout l'orchestre : le bois et la pierre autour de la scène.
static func _preparer_le_bus() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	var n := AudioServer.bus_count
	AudioServer.add_bus(n)
	AudioServer.set_bus_name(n, BUS)
	AudioServer.set_bus_send(n, "Master")
	AudioServer.set_bus_volume_db(n, -5.0)
	var e := AudioEffectReverb.new()
	e.room_size = 0.62
	e.damping = 0.45
	e.wet = 0.15
	e.dry = 0.92
	e.hipass = 0.12
	AudioServer.add_bus_effect(n, e)
	var l := AudioEffectHardLimiter.new()
	l.ceiling_db = -1.0
	AudioServer.add_bus_effect(n, l)


static func _ici() -> float:
	return Time.get_ticks_usec() / 1000000.0


## Le temps que met un son à sortir du haut-parleur (coûteux à demander : pas à chaque image).
static func latence() -> float:
	if _latence < 0.0 or Time.get_ticks_msec() - _latence_vue > 3000:
		_latence = clampf(AudioServer.get_output_latency(), 0.0, 0.25)
		_latence_vue = Time.get_ticks_msec()
	return _latence


func _ready() -> void:
	play()


## Joue ces notes, à entendre dans `dans` secondes (0 ou moins : tout de suite), pendant `duree` secondes (INF : jusqu'à
## lacher). Trop en retard, une note est oubliée.
func jouer(notes: Array, force: float, dans := 0.0, duree := INF) -> void:
	var p := get_stream_playback() as AudioStreamPlaybackPolyphonic if playing else null
	if p == null or dans < -0.20:
		return
	var db := linear_to_db(pow(clampf(force, 0.05, 1.0), 1.25)) + float(Instruments.TOUS[Instruments.numero(instrument)]["volume"]) + niveau - 7.0 * log(maxf(notes.size(), 1.0)) / log(10.0)
	if _tient or instrument in ["contrebasse"]:                # une seule note à la fois : l'archet passe à la suivante
		for s in _sonnent:
			s[1] = minf(s[1], _ici() + maxf(dans, 0.0))
	var pas: float = EGRENER.get(instrument, 0.0)
	for k in notes.size():
		var n: int = notes[k]
		var son := Sonorites.note(instrument, n)
		var vitesse: float = son[1]
		var de := Sonorites.AVANCE - k * pas * vitesse
		if dans > 0.0:
			de = clampf(Sonorites.AVANCE - (dans + k * pas - AudioServer.get_time_to_next_mix() - latence()) * vitesse, 0.0, Sonorites.AVANCE)
		var id := p.play_stream(son[0], de, db, vitesse, AudioServer.PLAYBACK_TYPE_DEFAULT, BUS)
		if id != AudioStreamPlaybackPolyphonic.INVALID_ID and LAISSER.has(instrument):
			_sonnent.append([id, _ici() + maxf(dans, 0.0) + duree + float(LAISSER[instrument]), 0.09 if _tient else 0.22, db, n])


## Le doigt se lève : la note s'éteint (toutes, si `note` vaut -1).
func lacher(note := -1) -> void:
	for s in _sonnent:
		if note < 0 or s[4] == note:
			s[1] = minf(s[1], _ici() + (0.0 if _tient else 0.12))


func se_taire() -> void:
	for s in _sonnent:
		s[1] = minf(s[1], _ici())


func _process(_delta: float) -> void:
	if _sonnent.is_empty() or not playing:
		return
	var p := get_stream_playback() as AudioStreamPlaybackPolyphonic
	var t := _ici()
	for i in range(_sonnent.size() - 1, -1, -1):
		var s := _sonnent[i]
		if t <= s[1]:
			continue
		var f: float = 1.0 - (t - float(s[1])) / float(s[2])
		if f <= 0.0 or not p.is_stream_playing(s[0]):
			p.stop_stream(s[0])
			_sonnent.remove_at(i)
		else:
			p.set_stream_volume(s[0], float(s[3]) + linear_to_db(maxf(f, 0.001)))
