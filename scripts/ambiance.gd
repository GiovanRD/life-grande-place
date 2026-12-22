class_name Ambiance
extends Node
## Les sons de la place, fabriqués par le jeu lui-même : l'eau de la fontaine et une petite valse de boîte à musique.

const CADENCE := 22050
const TEMPS := 0.62                    # durée d'un temps de la valse, en secondes
## Huit mesures à trois temps : [basse, note, note], puis la mélodie, en demi-tons au-dessus de la note de référence.
const ACCOMPAGNEMENT: Array[Array] = [[-12, 4, 7], [-15, 0, 4], [-7, 0, 5], [-5, 2, 7], [-12, 4, 7], [-8, 4, 7], [-7, 0, 9], [-5, 5, 7]]
const MELODIE: Array[Array] = [[16, null, 19], [12, null, 16], [17, 16, 12], [14, null, null], [16, 19, 24], [23, null, 19], [21, 17, 12], [14, 11, null]]

## Où en est la musique, en temps (les mesures commencent aux multiples de trois) : les danses s'y accordent.
static var battement := 0.0

var _musique: AudioStreamPlayer
var _note: AudioStreamWAV
var _temps := 0
var _attente := 1.5


func _ready() -> void:
	_note = _cloche()
	_musique = AudioStreamPlayer.new()
	var voix := AudioStreamPolyphonic.new()
	voix.polyphony = 24
	_musique.stream = voix
	_musique.volume_db = -17.0
	add_child(_musique)
	_musique.play()
	var eau := AudioStreamPlayer3D.new()
	eau.stream = _eau()
	eau.position = Vector3(0, 1.8, 0)
	eau.unit_size = 5.0
	eau.max_db = -9.0
	eau.volume_db = -9.0
	add_child(eau)
	eau.play()


func regler(oui: bool) -> void:
	AudioServer.set_bus_mute(0, not oui)


## Trois notes montantes : un papillon d'or attrapé.
func tinter() -> void:
	for i in 3:
		_jouer([12, 16, 24][i], 2.0)
		await get_tree().create_timer(0.09).timeout


## Une danse à deux commence : la mesure repart avec elle. `depuis` : secondes écoulées dans la danse.
func caler(depuis: float) -> void:
	var t := depuis / TEMPS
	_temps = ceili(t)
	_attente = (_temps - t) * TEMPS


func _process(delta: float) -> void:
	_attente -= delta
	battement = _temps - _attente / TEMPS
	if _attente > 0.0:
		return
	_attente = maxf(_attente + TEMPS, 0.0)
	var mesure := (_temps / 3) % 8
	var temps := _temps % 3
	_jouer(ACCOMPAGNEMENT[mesure][temps], -7.0 if temps else -3.0)
	# La mélodie se tait une reprise sur trois : la place respire.
	if (_temps / 24) % 3 != 2 and MELODIE[mesure][temps] != null:
		_jouer(MELODIE[mesure][temps], 0.0)
	_temps += 1


func _jouer(demi_tons: int, volume: float) -> void:
	var p := _musique.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if p:
		p.play_stream(_note, 0.0, volume, pow(2.0, demi_tons / 12.0))


## Une lame de boîte à musique (do), qui s'éteint en deux secondes.
static func _cloche() -> AudioStreamWAV:
	var n := CADENCE * 2
	var o := PackedByteArray()
	o.resize(n * 2)
	for i in n:
		var t := float(i) / CADENCE
		var a := TAU * 261.63 * t
		var s := sin(a) * exp(-t * 2.4) + 0.34 * sin(a * 3.0) * exp(-t * 5.0) + 0.16 * sin(a * 6.27) * exp(-t * 11.0)
		s *= minf(t * 400.0, 1.0) * (1.0 - smoothstep(1.7, 2.0, t))
		o.encode_s16(i * 2, int(s * 15000.0))
	return _son(o)


## L'eau : un souffle filtré qui se raccorde, avec des gouttes plus claires.
static func _eau() -> AudioStreamWAV:
	var alea := RandomNumberGenerator.new()
	alea.seed = 11
	var n := CADENCE * 3
	var fondu := CADENCE / 2
	var v := PackedFloat32Array()
	v.resize(n + fondu)
	var grave := 0.0
	var medium := 0.0
	for i in n + fondu:
		var b := alea.randf_range(-1.0, 1.0)
		grave += (b - grave) * 0.06
		medium += (b - medium) * 0.35
		v[i] = grave * 1.5 + (medium - grave) * (0.40 + 0.12 * sin(i * 0.0011) * sin(i * 0.00037))
	var o := PackedByteArray()
	o.resize(n * 2)
	for i in n:
		var s := v[i]
		if i < fondu:                     # la fin se fond dans le début
			var k := float(i) / fondu
			s = v[i] * sqrt(k) + v[n + i] * sqrt(1.0 - k)
		o.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 22000.0))
	var son := _son(o)
	son.loop_mode = AudioStreamWAV.LOOP_FORWARD
	son.loop_end = n
	return son


static func _son(octets: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = CADENCE
	s.data = octets
	return s
