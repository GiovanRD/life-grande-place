class_name Panier
extends Epreuve
## Le panier d'or : quarante-cinq secondes de basket. Le ballon rebondit vraiment sur le cercle et la planche. Dans les quinze dernières
## secondes, le panier se promène et chaque tir vaut trois points.

const CERCLE := Vector3(0, 2.32, -0.74)
const RAYON := 0.225
const TUBE := 0.014
const BALLON := 0.105
const PLANCHE_Z := -1.02
const PLANCHE := Rect2(-0.56, 2.16, 1.12, 0.84)         # x, y du bas, largeur, hauteur
const MAIN := Vector3(-0.10, 1.62, 1.42)
const VOL := 0.92
const COTE := 0.70                         # les filets des deux côtés

var _ballons: Array[Dictionary] = []       # {m, p, v, etat, passe} ; etat : 0 au repos, 1 en l'air, 2 qui revient
var _panier: Node3D                        # le cercle, le filet et la planche bougent ensemble
var _filet: MeshInstance3D
var _secoue := 0.0
var _serie := 0


func cadence() -> float:
	return 0.42


func monter() -> void:
	_panier = Node3D.new()
	add_child(_panier)
	var c := Couture.new(28)
	var tour := PackedVector2Array()
	for i in 9:
		var a := TAU * i / 8.0
		tour.append(Vector2(RAYON + TUBE * cos(a), TUBE * sin(a)))
	tour.reverse()
	c.revolution(CERCLE, tour, Color("ff7a2a"), Vector3.ZERO, 0.45)
	c.boite(Vector3(0, CERCLE.y - 0.01, (CERCLE.z - RAYON + PLANCHE_Z) * 0.5), Vector3(0.12, 0.03, CERCLE.z - RAYON - PLANCHE_Z), Color("ff7a2a"), Vector3.ZERO, 0.3)
	var m := objet(c.finir(), verni())
	m.reparent(_panier)
	var planche := QuadMesh.new()
	planche.size = PLANCHE.size
	var vue := objet(planche, Lieu._shader("imprime", {"image": load("res://textures/panier.png"), "gain": 0.0, "lueur": 1.0}))
	vue.position = Vector3(0, PLANCHE.get_center().y, PLANCHE_Z + 0.004)
	vue.reparent(_panier)
	var f := Couture.new(12)
	for k in 12:                                              # le filet : des mailles en losange
		for s: float in [-1.0, 1.0]:
			var avant := Vector3.ZERO
			for j in 5:
				var a := TAU * (k + s * j * 0.5) / 12.0
				var r := lerpf(RAYON, RAYON * 0.56, j / 4.0)
				var q := Vector3(sin(a) * r, -0.34 * j / 4.0, cos(a) * r)
				if j > 0:
					var d := q - avant
					f.boite((q + avant) * 0.5, Vector3(0.007, d.length(), 0.007), Color("fff2e0"), Basis(Quaternion(Vector3.UP, d.normalized())).get_euler(), 0.2)
				avant = q
	_filet = objet(f.finir(), verni())
	_filet.position = CERCLE
	_filet.reparent(_panier)
	for i in 5:
		var b := boule(BALLON, 0)
		add_child(b)
		_ballons.append({"m": b, "p": _au_repos(i), "v": Vector3.ZERO, "etat": 0, "passe": false})


## Les ballons attendent en bas de la pente, devant le joueur.
static func _au_repos(i: int) -> Vector3:
	return Vector3((i - 2) * 0.235, 0.92, 1.12)


func preparer() -> void:
	_serie = 0
	for i in _ballons.size():
		_ballons[i]["etat"] = 0


func en_vol() -> bool:
	return _ballons.any(func(b: Dictionary) -> bool: return b["etat"] == 1 and b["p"].y > 1.6)


func partir(visee: float, force: float) -> void:
	var b: Dictionary = {}
	for x in _ballons:
		if b.is_empty() and x["etat"] == 0:
			b = x
	if b.is_empty():
		b = _ballons[_lances % 5]
	b["p"] = MAIN
	b["v"] = _depart(visee, force)
	b["etat"] = 1
	b["passe"] = false


func _depart(visee: float, force: float) -> Vector3:
	var v := jet(MAIN, CERCLE + Vector3(0, 0.02, 0.01), VOL)
	v *= 1.0 + arrondir(force - ideale(), 0.055) * 0.62
	return v.rotated(Vector3.UP, -arrondir(visee, 0.07) * 0.34)


func apercu(visee: float, force: float) -> PackedVector3Array:
	return vol(MAIN, _depart(visee, force), VOL * 0.66)


func decale() -> float:
	return 0.36 * sin(t * 1.5) if en_partie and reste < 15.0 else 0.0


func avancer(d: float) -> void:
	_panier.position.x = lerpf(_panier.position.x, decale(), 1.0 - exp(-d * 5.0))
	_secoue = maxf(_secoue - d * 2.2, 0.0)
	_filet.scale = Vector3(1.0 + 0.12 * _secoue * sin(t * 26.0), 1.0 + 0.25 * _secoue, 1.0 + 0.12 * _secoue * sin(t * 26.0 + 1.0))
	for i in _ballons.size():
		var b := _ballons[i]
		match b["etat"]:
			1:
				for k in 4:
					_voler(b, d / 4.0)
			2:                                              # il redescend la pente jusqu'à sa place
				var but := _au_repos(i)
				var p: Vector3 = b["p"]
				var pas := (but - p)
				var v := pas.limit_length(1.9)
				p += v * minf(d * 1.6, 1.0)
				p.y = lerpf(p.y, _sol(p.z) + BALLON, 1.0 - exp(-d * 12.0))
				b["v"] = v
				b["p"] = p
				if pas.length() < 0.03:
					b["etat"] = 0
			0:
				b["p"] = (b["p"] as Vector3).lerp(_au_repos(i), 1.0 - exp(-d * 9.0))
				b["v"] = Vector3.ZERO
		var m: Node3D = b["m"]
		m.position = b["p"]
		rouler(m, b["v"], BALLON, d)


## La pente qui ramène les ballons.
static func _sol(z: float) -> float:
	return lerpf(1.18, 0.81, clampf((z + 1.35) / 2.5, 0.0, 1.0))


func _voler(b: Dictionary, d: float) -> void:
	var p: Vector3 = b["p"]
	var v: Vector3 = b["v"]
	var y := p.y
	v.y -= PESANTEUR * d
	p += v * d
	var c := CERCLE + Vector3(_panier.position.x, 0, 0)
	# La planche.
	if p.z < PLANCHE_Z + BALLON and v.z < 0.0 and absf(p.x - c.x) < PLANCHE.size.x * 0.5 + 0.04 and p.y > PLANCHE.position.y - 0.05 and p.y < PLANCHE.end.y + 0.06:
		p.z = PLANCHE_Z + BALLON
		v.z = -v.z * 0.62
		v.x *= 0.92
		sonner("ballon", -3.0, p)
	elif p.z < PLANCHE_Z - 0.24 and v.z < 0.0:
		p.z = PLANCHE_Z - 0.24
		v.z = -v.z * 0.3
	# Le cercle : le point du tube le plus proche.
	var a := Vector3(p.x - c.x, 0, p.z - c.z)
	if a.length() > 0.001:
		var q := c + a.normalized() * RAYON
		var n := p - q
		if n.length() < BALLON + TUBE and v.dot(n) < 0.0:
			n = n.normalized()
			p = q + n * (BALLON + TUBE)
			v -= n * v.dot(n) * 1.56
			sonner("cercle", -2.0, p)
	# Les filets des côtés.
	if absf(p.x) > COTE - BALLON and v.x * p.x > 0.0:
		p.x = signf(p.x) * (COTE - BALLON)
		v.x = -v.x * 0.4
	# Il passe dans le cercle, de haut en bas.
	if y >= c.y and p.y < c.y and Vector2(p.x - c.x, p.z - c.z).length() < RAYON and not b["passe"]:
		b["passe"] = true
		v = Vector3(v.x * 0.22, v.y * 0.62, v.z * 0.22)
		_secoue = 1.0
		_serie += 1
		sonner("filet", 0.0, p)
		sonner("bonus", -4.0, p)
		var points := 3 if en_partie and reste < 15.0 else 2
		gagner(points, c + Vector3(0, 0.35, 0.1), "%d à la suite !" % _serie if _serie >= 3 else "")
	var sol := _sol(p.z) + BALLON
	if p.y < sol:
		p.y = sol
		if not b["passe"]:
			_serie = 0
		sonner("ballon", -5.0, p)
		if v.y < -1.6:
			v = Vector3(v.x * 0.6, -v.y * 0.42, v.z * 0.5 + 0.4)
			b["passe"] = true
		else:
			b["etat"] = 2
	b["p"] = p
	b["v"] = v
