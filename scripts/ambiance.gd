class_name Ambiance
extends Node
## Les sons du jeu, fabriqués par lui-même : l'eau, une petite valse de boîte à musique et les bruits de l'arcade.
## (Les instruments du théâtre ont leurs propres sons : voir Sonorites.)

const CADENCE := 22050
const TEMPS := 0.62                    # durée d'un temps de la valse, en secondes
## Huit mesures à trois temps : [basse, note, note], puis la mélodie, en demi-tons au-dessus de la note de référence.
const ACCOMPAGNEMENT: Array[Array] = [[-12, 4, 7], [-15, 0, 4], [-7, 0, 5], [-5, 2, 7], [-12, 4, 7], [-8, 4, 7], [-7, 0, 9], [-5, 5, 7]]
const MELODIE: Array[Array] = [[16, null, 19], [12, null, 16], [17, 16, 12], [14, null, null], [16, 19, 24], [23, null, 19], [21, 17, 12], [14, 11, null]]

## Où en est la musique, en temps (les mesures commencent aux multiples de trois) : les danses s'y accordent.
static var battement := 0.0

var valse := true                      # faux au théâtre : c'est l'orchestre qui donne la mesure (voir Orchestre)

var _musique: AudioStreamPlayer
var _note: AudioStreamWAV
var _temps := 0
var _attente := 1.5
var _eau_ici: AudioStreamPlayer3D
var _effets: AudioStreamPlayer
var _bille: AudioStreamPlayer
var _bruits := {}


func _ready() -> void:
	_note = _cloche()
	_musique = AudioStreamPlayer.new()
	var voix := AudioStreamPolyphonic.new()
	voix.polyphony = 24
	_musique.stream = voix
	_musique.volume_db = -17.0
	add_child(_musique)
	_musique.play()
	_faire_bruits()
	_eau_ici = AudioStreamPlayer3D.new()
	_eau_ici.stream = _eau()
	_eau_ici.position = Vector3(0, 1.8, 0)
	_eau_ici.unit_size = 5.0
	_eau_ici.max_db = -9.0
	_eau_ici.volume_db = -9.0
	add_child(_eau_ici)
	_eau_ici.play()


func regler(oui: bool) -> void:
	AudioServer.set_bus_mute(0, not oui)


## Trois notes montantes : un papillon d'or attrapé.
func tinter() -> void:
	for i in 3:
		_jouer([12, 16, 24][i], 2.0)
		await get_tree().create_timer(0.09).timeout


## Une danse à deux commence : la mesure repart avec elle. `depuis` : secondes écoulées dans la danse.
func caler(depuis: float) -> void:
	if not valse:
		return
	var t := depuis / TEMPS
	_temps = ceili(t)
	_attente = (_temps - t) * TEMPS


func _process(delta: float) -> void:
	if not valse:
		return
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


# --- Les jeux ------------------------------------------------------------------------------------------------------------------------

## Où est l'eau de ce lieu : la fontaine, les jets du lac, le jardin d'hiver du château, les chutes de Vipéria.
func placer(lieu: Lieu) -> void:
	valse = lieu.id != "theatre"
	_eau_ici.position = {"theatre": Vector3(PlanTheatre.CASCADES[0][0], 1.0, PlanTheatre.CASCADES[0][1]),
		"chateau": Vector3(PlanChateau.FONTAINE.x, 1.0, PlanChateau.FONTAINE.y), "viperia": Vector3(7.2, 1.2, -12.0), "psykoria": PlanPsykoria.SOURCE}.get(lieu.id, Vector3(0, 1.8, 0))
	_eau_ici.volume_db = {"arcade": -80.0, "theatre": -13.0, "chateau": -14.0, "viperia": -8.0, "psykoria": -20.0}.get(lieu.id, -9.0)


## Une note de boîte à musique, en demi-tons au-dessus du do : la mélodie des jeux de l'arcade.
func note(demi_tons: int, volume := 0.0) -> void:
	_jouer(demi_tons, volume)


const ARPEGES := {"bonus": [19, 24], "perdu": [12, 9, 5, 0], "but": [12, 16, 19, 24, 19, 24], "depart": [12, 19]}

## Un bruit de jeu, par son nom (voir _faire_bruits).
func bruit(nom: String, volume := 0.0) -> void:
	if nom == "gain":
		for n: int in [12, 16, 19, 24, 28, 31]:
			_jouer(n, 3.0 + volume)
			await get_tree().create_timer(0.075).timeout
		return
	if ARPEGES.has(nom):                                    # l'arcade
		for n: int in ARPEGES[nom]:
			_jouer(n, volume + 3.0)
			await get_tree().create_timer(0.065).timeout
		return
	if nom in ["mord", "bien", "parfait", "manque", "sortie_douce"]:      # la pêche
		var notes: Array = {"mord": [31, 36, 31], "bien": [19], "parfait": [24, 31], "manque": [1], "sortie_douce": [12, 16, 19]}[nom]
		for n: int in notes:
			_jouer(n, volume + 4.0)
			await get_tree().create_timer(0.07).timeout
		return
	if nom == "sacre":                                      # quelqu'un monte sur le trône
		for accord: Array in [[0, 12, 0.22], [0, 12, 0.11], [4, 16, 0.11], [7, 19, 0.34], [4, 16, 0.17], [12, 24, 0.5]]:
			_jouer(accord[0], 2.0 + volume)
			_jouer(accord[1], 3.0 + volume)
			await get_tree().create_timer(accord[2]).timeout
		return
	if nom == "pouf" or nom == "rate":                      # la potion déborde
		_un_bruit("souffle", volume + 3.0)
		for n: int in ([12, 18, 24, 30, 36] if nom == "pouf" else [9, 8, 7, 1]):
			_jouer(n, volume + 1.0)
			await get_tree().create_timer(0.07 if nom == "pouf" else 0.20).timeout
		return
	if nom == "bille":                                      # une boule qui roule, et s'éloigne
		_bille.stop()
		_bille.pitch_scale = 0.75
		_bille.volume_db = -20.0 + volume
		_bille.play()
		var t := create_tween().set_parallel()
		t.tween_property(_bille, "pitch_scale", 0.5, 1.5)
		t.tween_property(_bille, "volume_db", -40.0 + volume, 1.5).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(_bille.stop)
		return
	_un_bruit(nom, volume)


func _un_bruit(nom: String, volume: float) -> void:
	var p := _effets.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if p and _bruits.has(nom):
		p.play_stream(_bruits[nom], 0.0, volume, randf_range(0.94, 1.06))


func _faire_bruits() -> void:
	_effets = AudioStreamPlayer.new()
	var voix := AudioStreamPolyphonic.new()
	voix.polyphony = 18
	_effets.stream = voix
	_effets.volume_db = -11.0
	add_child(_effets)
	_effets.play()
	# [durée, notes (Hz), extinction, part de souffle, force, second coup (s)]
	_bruits["piece"] = _choc(0.11, [3150.0, 4720.0, 6900.0], 70.0, 0.10, 0.60, 0.042)
	_bruits["ballon"] = _choc(0.20, [118.0, 176.0], 30.0, 0.18, 0.95, 0.0)
	_bruits["cercle"] = _choc(0.42, [610.0, 1490.0, 2350.0], 13.0, 0.06, 0.50, 0.0)
	_bruits["filet"] = _choc(0.24, [900.0], 17.0, 0.97, 0.80, 0.0)
	_bruits["palet"] = _choc(0.10, [720.0, 1260.0], 62.0, 0.22, 0.75, 0.0)
	_bruits["boite"] = _choc(0.22, [980.0, 1730.0, 2610.0], 30.0, 0.26, 0.62, 0.035)
	_bruits["quille"] = _choc(0.16, [540.0, 1130.0], 40.0, 0.22, 0.90, 0.030)
	_bruits["plante"] = _choc(0.12, [165.0, 420.0], 52.0, 0.40, 0.95, 0.0)
	_bruits["tape"] = _choc(0.14, [140.0, 96.0], 38.0, 0.35, 1.0, 0.0)
	_bruits["batte"] = _choc(0.08, [260.0, 560.0], 66.0, 0.35, 0.70, 0.0)
	_bruits["fleur"] = _choc(0.26, [880.0, 1320.0, 1760.0], 17.0, 0.04, 0.55, 0.0)
	_bruits["rebond"] = _choc(0.07, [440.0], 70.0, 0.05, 0.60, 0.0)
	_bruits["cristal"] = _choc(0.30, [2090.0, 3140.0], 18.0, 0.03, 0.40, 0.0)
	_bruits["boum"] = _choc(0.55, [84.0, 58.0], 9.0, 0.75, 1.0, 0.0)
	_bruits["tambour"] = _choc(0.24, [70.0, 104.0], 20.0, 0.12, 1.0, 0.0)
	_bruits["claque"] = _choc(0.12, [400.0], 34.0, 0.96, 0.80, 0.0)
	_bruits["pince"] = _choc(0.16, [330.0, 910.0], 34.0, 0.30, 0.70, 0.06)
	_bruits["souffle_court"] = _choc(0.18, [130.0], 17.0, 0.95, 0.60, 0.0)
	_bruits["laser"] = _glissade(0.16, 1500.0, 420.0, 0.42)
	_bruits["ressort"] = _glissade(0.22, 180.0, 640.0, 0.55)
	_bruits["pouic"] = _glissade(0.13, 900.0, 1500.0, 0.45)
	_bruits["oups"] = _glissade(0.46, 520.0, 170.0, 0.50)
	_bruits["treuil"] = _glissade(0.85, 190.0, 230.0, 0.30)
	_bruits["plouf"] = _choc(0.34, [150.0, 92.0], 13.0, 0.50, 0.85, 0.10)
	_bruits["glou"] = _bulle()
	_bruits["fouet"] = _choc(0.26, [95.0], 11.0, 0.94, 0.75, 0.0)
	_bruits["sortie"] = _choc(0.55, [190.0, 120.0], 7.5, 0.72, 0.95, 0.13)
	_bruits["moulinet"] = _choc(0.20, [1250.0, 2100.0], 38.0, 0.22, 0.42, 0.055)
	_bruits["souffle"] = _souffle()
	_bille = AudioStreamPlayer.new()
	_bille.stream = _roulement()
	add_child(_bille)


static func _choc(duree: float, notes: Array, vite: float, souffle: float, force: float, second: float) -> AudioStreamWAV:
	var alea := RandomNumberGenerator.new()
	alea.seed = 5
	var n := int(CADENCE * duree)
	var o := PackedByteArray()
	o.resize(n * 2)
	var doux := 0.0
	for i in n:
		var t := float(i) / CADENCE
		var u := t - second if second > 0.0 and t > second else t
		doux += (alea.randf_range(-1.0, 1.0) - doux) * 0.55
		var s := doux * souffle
		for f: float in notes:
			s += sin(TAU * f * u) * (1.0 - souffle) / notes.size()
		s *= exp(-u * vite) * minf(u * 1500.0 + 0.1, 1.0) * force * minf((duree - t) * 200.0, 1.0)
		o.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 26000.0))
	return _son(o)


## Une note qui glisse d'une hauteur à l'autre.
static func _glissade(duree: float, de: float, vers: float, force: float) -> AudioStreamWAV:
	var n := int(CADENCE * duree)
	var o := PackedByteArray()
	o.resize(n * 2)
	var a := 0.0
	for i in n:
		var t := float(i) / n
		a += TAU * lerpf(de, vers, sqrt(t)) / CADENCE
		var s := sin(a) + 0.33 * sin(a * 3.0) + 0.14 * sin(a * 5.0)
		o.encode_s16(i * 2, int(s * force * minf(t * 40.0, 1.0) * (1.0 - t) * 21000.0))
	return _son(o)


## Une bulle qui crève : une note qui monte, très courte.
static func _bulle() -> AudioStreamWAV:
	var n := int(CADENCE * 0.13)
	var o := PackedByteArray()
	o.resize(n * 2)
	var a := 0.0
	for i in n:
		var t := float(i) / n
		a += TAU * lerpf(210.0, 620.0, t * t) / CADENCE
		o.encode_s16(i * 2, int(sin(a) * sin(PI * minf(t * 1.6, 1.0)) * (1.0 - t) * 21000.0))
	return _son(o)


## « Pouf » : un grand souffle sourd, qui s'éclaircit en s'éteignant.
static func _souffle() -> AudioStreamWAV:
	var alea := RandomNumberGenerator.new()
	alea.seed = 9
	var n := int(CADENCE * 0.8)
	var o := PackedByteArray()
	o.resize(n * 2)
	var a := 0.0
	var b := 0.0
	for i in n:
		var t := float(i) / n
		a += (alea.randf_range(-1.0, 1.0) - a) * lerpf(0.10, 0.42, t)
		b += (a - b) * 0.35
		var s := b * 3.0 * exp(-t * 5.0) + sin(TAU * 62.0 * t * 0.8 * (1.0 - 0.4 * t)) * exp(-t * 9.0) * 0.8
		o.encode_s16(i * 2, int(clampf(s * minf(t * 60.0, 1.0) * (1.0 - t), -1.0, 1.0) * 25000.0))
	return _son(o)


## La bille sur le bois : un grondement d'une seconde, qui boucle.
static func _roulement() -> AudioStreamWAV:
	var alea := RandomNumberGenerator.new()
	alea.seed = 3
	var o := PackedByteArray()
	o.resize(CADENCE * 2)
	var a := 0.0
	var b := 0.0
	for i in CADENCE:
		var x := alea.randf_range(-1.0, 1.0)
		a += (x - a) * 0.30
		b += (a - b) * 0.08
		var s := (a - b) * (0.65 + 0.35 * sin(TAU * 5.0 * i / CADENCE))
		o.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 24000.0))
	var son := _son(o)
	son.loop_mode = AudioStreamWAV.LOOP_FORWARD
	son.loop_end = CADENCE
	return son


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
