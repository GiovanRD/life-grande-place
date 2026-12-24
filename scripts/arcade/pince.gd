class_name Pince
extends Node3D
## Une pince de l'arcade, vivante : ses quatorze lots tirés d'une graine (les mêmes chez tous les amis), le chariot que l'on déplace, et
## la pince qui plonge, serre, remonte et lâche au-dessus de la trappe. Un lot mal centré peut glisser.

signal bruit(nom: String, volume: float, ou: Vector3)
signal fini(lequel: int, prise: bool)      # la pince est revenue ; `lequel` : -1 si elle n'a rien touché
signal sorti(lequel: int)                  # le lot vient de tomber dans la trappe

enum Etape { LIBRE, VA, DESCEND, SERRE, REMONTE, RAMENE, LACHE, REVIENT }

const FOND := 0.90                         # le plancher où sont posés les lots
const HAUT := 1.78                         # le rail
const DEMI := 0.33                         # jusqu'où va le chariot
const TRAPPE := Vector3(-0.31, FOND, 0.31)
const PORTEE := 0.135                      # à moins de cela, les doigts se referment sur le lot
const DUREES := {Etape.VA: 0.5, Etape.DESCEND: 0.95, Etape.SERRE: 0.40, Etape.REMONTE: 1.05, Etape.RAMENE: 1.05, Etape.LACHE: 0.55, Etape.REVIENT: 0.6}

var etape := Etape.LIBRE
var place := Vector2(0.10, 0.0)            # du chariot : x, z
var vers := Vector2.ZERO                   # ce que demande le joueur, de -1 à 1
var lots: Array[Dictionary] = []           # {lot, m, p, t: sa pose ; m est null si le lot est déjà parti}

var _t := 0.0
var _ouverte := 1.0
var _bas := HAUT                           # hauteur du moyeu
var _fond := HAUT                          # où il s'arrête
var _de := Vector2.ZERO
var _a := Vector2.ZERO
var _lequel := -1
var _prise := false
var _glisse := 2.0                         # part de la montée où un lot mal pris retombe
var _moyeu: Node3D
var _doigts: Array[MeshInstance3D] = []
var _cable: MeshInstance3D
var _chariot: MeshInstance3D
var _rail: MeshInstance3D
var _attend := {}                          # un nouveau contenu, arrivé pendant qu'elle bouge
var _alea := RandomNumberGenerator.new()
var _balance := Vector2.ZERO
var _balance_v := Vector2.ZERO
var _tombe := -1
var _chute := 0.0


func _ready() -> void:
	_alea.randomize()
	var or_ := Color("ffcf6a")
	var c := Couture.new(18)
	c.revolution(Vector3(0, 0.0, 0), PackedVector2Array([Vector2(0, -0.035), Vector2(0.030, -0.030), Vector2(0.046, -0.010), Vector2(0.046, 0.012), Vector2(0.030, 0.030), Vector2(0.012, 0.045), Vector2(0.0, 0.050)]), or_, Vector3.ZERO, 0.12)
	c.boule(Vector3(0, -0.012, 0), Vector3(0.050, 0.006, 0.050), Color("ff5aa8"), Vector3.ZERO, 0.8)
	_moyeu = _objet(c.finir())
	var d := Couture.new(10)
	var avant := Vector3(0, 0, 0.040)
	for k in 7:                                                   # un doigt : un arc, puis une griffe
		var a := lerpf(0.35, 2.35, k / 6.0)
		var p := Vector3(0, -0.150 * k / 6.0 - 0.01, 0.040 + 0.062 * sin(a))
		if k == 6:
			p = Vector3(0, -0.168, 0.060)
		d.boule((avant + p) * 0.5, Vector3(0.0085, (p - avant).length() * 0.62 + 0.004, 0.0065), or_, Vector3(-atan2(p.z - avant.z, -(p.y - avant.y)) , 0, 0), 0.12)
		avant = p
	d.boule(avant, Vector3(0.012, 0.010, 0.012), Color("ff5aa8"), Vector3.ZERO, 0.5)
	var doigt := d.finir()
	for k in 3:
		var m := _objet(doigt)
		m.reparent(_moyeu)
		_doigts.append(m)
	var fil := CylinderMesh.new()
	fil.top_radius = 0.006
	fil.bottom_radius = 0.006
	fil.height = 1.0
	fil.radial_segments = 6
	_cable = _objet(fil)
	_cable.material_override = Lieu._shader("jouet_uni", {"ton": Color("ffd884")})
	var b := Couture.new(8)
	b.boite(Vector3.ZERO, Vector3(0.12, 0.045, 0.09), Color("8a3ad0"), Vector3.ZERO, 0.2)
	b.boite(Vector3(0, 0.026, 0), Vector3(0.14, 0.010, 0.11), or_)
	_chariot = _objet(b.finir())
	var r := Couture.new(8)
	r.boite(Vector3.ZERO, Vector3(0.90, 0.022, 0.028), or_)
	_rail = _objet(r.finir())
	_poser()


func _objet(m: Mesh) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = Epreuve.verni()
	add_child(o)
	return Epreuve.discret(o, 9.0)


# --- Ce qu'elle contient ----------------------------------------------------------------------------------------------------------------

func remplir(contenu: Dictionary) -> void:
	if etape != Etape.LIBRE:
		_attend = contenu
		return
	for l in lots:
		if is_instance_valid(l["m"]):
			l["m"].queue_free()
	lots.clear()
	var alea := RandomNumberGenerator.new()
	alea.seed = contenu["graine"]
	var cases: Array[Vector2] = []
	for x in 4:
		for z in 4:
			if x > 0 or z < 3:                                     # la trappe est dans un coin
				cases.append(Vector2(x - 1.5, z - 1.5) * 0.205)
	cases.remove_at(alea.randi() % cases.size())
	for i in cases.size():
		var lot := Lots.au_hasard(alea)
		var p := Vector3(cases[i].x + alea.randf_range(-0.018, 0.018), FOND + alea.randf_range(0.0, 0.030), cases[i].y + alea.randf_range(-0.018, 0.018))
		var pose := Basis.from_euler(Vector3(alea.randf_range(-0.35, 0.10), alea.randf_range(-0.7, 0.7), alea.randf_range(-0.35, 0.35)))
		var m: MeshInstance3D = null
		if not i in (contenu["pris"] as Array):
			m = Lots.poser(lot)
			Epreuve.discret(m, 8.0)
			add_child(m)
			m.transform = Transform3D(pose, p)
		lots.append({"lot": lot, "m": m, "p": p, "pose": pose})


func reste() -> int:
	return lots.filter(func(l: Dictionary) -> bool: return is_instance_valid(l["m"])).size()


## Le lot le plus proche sous le chariot, et à quel point il est bien centré (1 : juste dessous) ; [-1, 0] s'il n'y a rien.
func dessous() -> Array:
	var mieux := -1
	var d := PORTEE
	for i in lots.size():
		if is_instance_valid(lots[i]["m"]):
			var p: Vector3 = lots[i]["p"]
			var e := Vector2(p.x, p.z).distance_to(place)
			if e < d:
				d = e
				mieux = i
	return [mieux, 1.0 - d / PORTEE if mieux >= 0 else 0.0]


# --- La faire marcher -----------------------------------------------------------------------------------------------------------------------

func libre() -> bool:
	return etape == Etape.LIBRE


## Le joueur la fait plonger ; elle dit [lequel, prise] pour les amis. Plus c'est centré, mieux ça tient ; les beaux lots glissent plus.
func plonger() -> Array:
	if not libre():
		return []
	var d := dessous()
	_lequel = d[0]
	_prise = false
	if _lequel >= 0:
		var rang: int = Lots.TOUS[lots[_lequel]["lot"]]["rang"]
		_prise = _alea.randf() < clampf(0.34 + 0.78 * float(d[1]), 0.0, 1.0) * ([1.0, 0.86, 0.72] as Array[float])[rang]
	_partir(Etape.DESCEND)
	return [_lequel, _prise]


## Chez les amis : la même plongée, au même endroit.
func rejouer(x: float, z: float, lequel: int, prise: bool) -> void:
	_de = place
	_a = Vector2(x, z).clamp(Vector2.ONE * -DEMI, Vector2.ONE * DEMI)
	_lequel = lequel if lequel < lots.size() and lequel >= 0 and is_instance_valid(lots[lequel]["m"]) else -1
	_prise = prise and _lequel >= 0
	_partir(Etape.VA)


func _partir(e: Etape) -> void:
	etape = e
	_t = 0.0
	match e:
		Etape.DESCEND:
			_fond = FOND + 0.175
			if _lequel >= 0:
				_fond = lots[_lequel]["p"].y + 0.255
			_glisse = 2.0 if _prise else _alea.randf_range(0.12, 0.62)
			bruit.emit("treuil", -8.0, global_position + Vector3(0, 1.6, 0))
		Etape.SERRE:
			bruit.emit("pince", -4.0, global_position + Vector3(0, 1.2, 0))
		Etape.REMONTE:
			bruit.emit("treuil", -8.0, global_position + Vector3(0, 1.6, 0))
		Etape.RAMENE:
			_de = place
			_a = Vector2(TRAPPE.x, TRAPPE.z)
		Etape.LACHE:
			bruit.emit("pince", -4.0, global_position + Vector3(0, 1.6, 0))
			if _lequel >= 0 and _prise:
				_lacher()
		Etape.REVIENT:
			_de = place
			_a = Vector2(0.08, 0.02)


func _lacher() -> void:
	_tombe = _lequel
	_chute = 0.0


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var avant := place
	if etape == Etape.LIBRE:
		place = (place + vers * delta * 0.42).clamp(Vector2.ONE * -DEMI, Vector2.ONE * DEMI)
	else:
		_t += delta / float(DUREES[etape])
		var k := smoothstep(0.0, 1.0, minf(_t, 1.0))
		match etape:
			Etape.VA, Etape.RAMENE, Etape.REVIENT:
				place = _de.lerp(_a, k)
				if etape == Etape.REVIENT:
					_ouverte = 1.0
			Etape.DESCEND:
				_bas = lerpf(HAUT - 0.10, _fond, k)
				_ouverte = 1.0
			Etape.SERRE:
				_ouverte = lerpf(1.0, 0.34 if _lequel >= 0 else 0.0, k)
			Etape.REMONTE:
				_bas = lerpf(_fond, HAUT - 0.10, k)
				if _lequel >= 0 and _tombe != _lequel and k > _glisse:     # il a glissé
					_lacher()
					_ouverte = 0.10
					bruit.emit("oups", -4.0, global_position + Vector3(0, 1.3, 0))
			Etape.LACHE:
				_ouverte = maxf(_ouverte, k)
		if _t >= 1.0:
			match etape:
				Etape.VA: _partir(Etape.DESCEND)
				Etape.DESCEND: _partir(Etape.SERRE)
				Etape.SERRE: _partir(Etape.REMONTE)
				Etape.REMONTE: _partir(Etape.RAMENE if _prise else Etape.REVIENT)
				Etape.RAMENE: _partir(Etape.LACHE)
				Etape.LACHE: _partir(Etape.REVIENT)
				Etape.REVIENT: _finir()
	# Le câble balance avec le chariot.
	var elan := (place - avant) / maxf(delta, 0.001)
	_balance_v += (-_balance * 46.0 - _balance_v * 3.4 - elan * 5.0) * delta
	_balance += _balance_v * delta
	_poser()
	_porter(delta)


func _finir() -> void:
	etape = Etape.LIBRE
	var l := _lequel
	var p := _prise
	_lequel = -1
	fini.emit(l, p)
	if not _attend.is_empty():
		var c := _attend
		_attend = {}
		remplir(c)


func _poser() -> void:
	if etape == Etape.LIBRE:
		_bas = HAUT - 0.10
		_ouverte = 1.0
	_rail.position = Vector3(0, HAUT + 0.035, place.y)
	_chariot.position = Vector3(place.x, HAUT, place.y)
	var long := HAUT - _bas
	var penche := Vector3(_balance.x, 0, _balance.y) * minf(long, 1.0) * 0.6
	var moyeu := Vector3(place.x, _bas, place.y) + penche
	_moyeu.position = moyeu
	_moyeu.rotation = Vector3(-_balance.y * 0.5, 0, _balance.x * 0.5)
	for k in 3:
		_doigts[k].transform = Transform3D(Basis(Vector3.UP, TAU * k / 3.0 + PI) * Basis(Vector3.RIGHT, -0.75 * _ouverte), Vector3.ZERO)
	var haut := Vector3(place.x, HAUT, place.y)
	var bas := moyeu + Vector3(0, 0.045, 0)
	var d := haut - bas
	_cable.transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, maxf(d.length(), 0.01), 1)), (haut + bas) * 0.5)


## Le lot serré suit la pince ; lâché, il tombe.
func _porter(delta: float) -> void:
	if _tombe >= 0:
		var l := lots[_tombe]
		if not is_instance_valid(l["m"]):
			_tombe = -1
			return
		var m: MeshInstance3D = l["m"]
		_chute += delta * 9.8
		m.position.y -= _chute * delta
		if _prise:                                                # dans la trappe
			if m.position.y < FOND - 0.35:
				m.queue_free()
				l["m"] = null
				bruit.emit("boite", -2.0, global_position + Vector3(0, 0.6, 0))
				sorti.emit(_tombe)
				_tombe = -1
		else:
			var p: Vector3 = l["p"]
			m.position.x = lerpf(m.position.x, p.x, 1.0 - exp(-delta * 6.0))
			m.position.z = lerpf(m.position.z, p.z, 1.0 - exp(-delta * 6.0))
			if m.position.y <= p.y:
				m.position = p
				m.basis = l["pose"]
				_tombe = -1
				_lequel = -1
	elif _lequel >= 0 and etape in [Etape.SERRE, Etape.REMONTE, Etape.RAMENE] and is_instance_valid(lots[_lequel]["m"]):
		var m: MeshInstance3D = lots[_lequel]["m"]
		var but := _moyeu.position - Vector3(0, 0.255, 0)
		var f := 1.0 - exp(-delta * 10.0) if etape == Etape.SERRE else 1.0
		m.position = m.position.lerp(but, f)
		m.basis = m.basis.orthonormalized().slerp(Basis(Vector3.UP, 0.2) * _moyeu.basis.orthonormalized(), 1.0 - exp(-delta * 5.0))
