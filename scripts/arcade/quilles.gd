class_name Quilles
extends Epreuve
## Les quilles de cristal : cinq manches de deux boules. La boule pousse les quilles, qui se poussent entre elles : des ronds sur la
## piste, qui s'échangent leur élan.

const DEMI := 0.53                         # demi-largeur de la piste ; au-delà, les rigoles
const RIGOLE := 0.61
const DEPART := Vector3(0, 0.0, 4.15)
const PREMIERE := -3.30                    # z de la première quille
const ECART := 0.285
const SOL := 0.085                         # hauteur de la piste
const R := 0.108
const RQ := 0.058                          # une quille, à son plus large
const HQ := 0.38
const MB := 4.4                            # la boule pèse autant que quatre quilles et demie
const FIN := -4.40

var _quilles: Array[Dictionary] = []       # {m, p, v, etat, axe, chute} ; etat : 0 debout, 1 tombe, 2 enlevée
var _boule: MeshInstance3D
var _p := Vector2.ZERO                     # x, z
var _v := Vector2.ZERO
var _roule := false
var _rigole := false
var _attente := 0.0
var _coup := 0                             # 0 : première boule de la manche, 1 : seconde
var _avant := 0                            # quilles déjà tombées avant ce coup
var _courbe := 0.0


func ideale() -> float:
	return 0.70


func cadence() -> float:
	return 0.4


static func quille() -> ArrayMesh:
	var c := Couture.new(16)
	var blanc := Color("f4e6ff")
	var rose := Color("ff5aa8")
	c.revolution(Vector3.ZERO, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.040, 0.030), Vector2(RQ, 0.115), Vector2(0.050, 0.175), Vector2(0.027, 0.240), Vector2(0.024, 0.250), Vector2(0.023, 0.275), Vector2(0.024, 0.285), Vector2(0.032, 0.325), Vector2(0.026, 0.362), Vector2(0.0, HQ)]), blanc, Vector3.ZERO, 0.28, 1.0,
		[blanc, blanc, blanc, blanc, blanc, blanc, rose, rose, blanc, blanc, blanc, blanc] as Array[Color])
	return c.finir()


func monter() -> void:
	var m := quille()
	for i in 10:
		_quilles.append({"m": objet(m, verni()), "p": Vector2.ZERO, "v": Vector2.ZERO, "etat": 0, "axe": Vector3.RIGHT, "chute": 0.0})
	_boule = boule(R, 2)
	add_child(_boule)
	_dresser()
	_rendre_la_boule()


func _dresser() -> void:
	var i := 0
	for rang in 4:
		for k in rang + 1:
			var q := _quilles[i]
			q["p"] = Vector2((k - rang * 0.5) * ECART, PREMIERE - rang * ECART * 0.866)
			q["v"] = Vector2.ZERO
			q["etat"] = 0
			q["chute"] = 0.0
			(q["m"] as Node3D).show()
			i += 1
	_coup = 0
	_avant = 0


func _rendre_la_boule() -> void:
	_roule = false
	_p = Vector2(0.36, 4.62)
	_boule.position = Vector3(0.52, 0.62, 4.78)
	_boule.visible = true


func preparer() -> void:
	_dresser()
	_rendre_la_boule()
	_attente = 0.0


func en_vol() -> bool:
	return _roule or _attente > 0.0


func pret() -> bool:
	return super() and not en_vol()


func _tombees() -> int:
	return _quilles.filter(func(q: Dictionary) -> bool: return q["etat"] != 0).size()


func partir(visee: float, force: float) -> void:
	_boule.show()
	_p = Vector2(0, DEPART.z)
	var x := arrondir(visee, 0.02) * 0.72
	var vite := lerpf(3.4, 9.0, clampf(force, 0.0, 1.0))
	_v = (Vector2(x, PREMIERE) - _p).normalized() * vite
	# Lancée trop fort, elle échappe un peu à la main.
	_courbe = alea.randf_range(-1.0, 1.0) * maxf(force - 0.86, 0.0) * 2.4 + alea.randf_range(-0.04, 0.04)
	_roule = true
	_rigole = false
	sonner("bille", -2.0, Vector3(0, SOL, DEPART.z))


func apercu(visee: float, _force: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in 14:
		var k := (i + 1) / 16.0
		r.append(Vector3(arrondir(visee, 0.02) * 0.72 * k, SOL + 0.03, lerpf(DEPART.z, PREMIERE, k)))
	return r


func avancer(d: float) -> void:
	if _roule:
		for k in 6:
			_un_pas(d / 6.0)
		var y := SOL + R - (0.075 if _rigole else 0.0)
		if _p.y < FIN:
			y -= minf((FIN - _p.y) * 1.6, 0.5)
		_boule.position = Vector3(_p.x, y, _p.y)
		rouler(_boule, Vector3(_v.x, 0, _v.y), R, d)
		if _p.y < FIN - 0.45 or _v.length() < 0.15:
			_roule = false
			_attente = 1.5
			_boule.hide()
	elif _attente > 0.0:
		for k in 3:
			_pousser(d / 3.0)
		_attente -= d
		if _attente <= 0.0:
			_compter()
	for q in _quilles:
		var m: Node3D = q["m"]
		if q["etat"] == 1:
			q["chute"] = minf(q["chute"] + d * 5.5, 1.0)
		var a := PI * 0.5 * ease(q["chute"], 1.8)
		m.transform = Transform3D(Basis(q["axe"], a), Vector3(q["p"].x, SOL + sin(a) * RQ * 0.8, q["p"].y))


func _un_pas(d: float) -> void:
	_v.x += _courbe * d
	_p += _v * d
	_v *= 1.0 - 0.06 * d
	if not _rigole and absf(_p.x) > DEMI:
		_rigole = true
		_p.x = signf(_p.x) * RIGOLE
		_v = Vector2(0, -maxf(_v.length() * 0.8, 1.4))
		_courbe = 0.0
		sonner("rebond", -4.0, Vector3(_p.x, SOL, _p.y))
	if not _rigole:
		for q in _quilles:
			if q["etat"] == 2:
				continue
			var n: Vector2 = q["p"] - _p
			var l := n.length()
			if l < R + RQ and l > 0.0001:
				n /= l
				var u := (_v - (q["v"] as Vector2)).dot(n)
				if u > 0.0:
					var j := 1.62 * u / (1.0 / MB + 1.0)
					q["v"] += n * j
					_v -= n * j / MB
					_renverser(q, u)
				q["p"] = _p + n * (R + RQ)
	_pousser(d)


## Les quilles entre elles.
func _pousser(d: float) -> void:
	for i in 10:
		var a := _quilles[i]
		if a["etat"] != 1:
			continue
		a["p"] += (a["v"] as Vector2) * d
		a["v"] *= maxf(1.0 - 1.9 * d, 0.0)
		if absf(a["p"].x) > RIGOLE:
			a["p"].x = signf(a["p"].x) * RIGOLE
			a["v"].x *= -0.35
		if a["p"].y < FIN - 0.2:
			a["v"] *= 0.8
		for k in 10:
			var b := _quilles[k]
			if k == i or b["etat"] == 2:
				continue
			var n: Vector2 = b["p"] - a["p"]
			var l := n.length()
			# Couchée, une quille balaie plus large que debout.
			var portee := RQ * (2.0 + 1.15 * float(a["chute"]) * (0.0 if b["etat"] == 1 else 1.0))
			if l < portee and l > 0.0001:
				n /= l
				var u := ((a["v"] as Vector2) - (b["v"] as Vector2)).dot(n)
				if u > 0.12:
					var j := u * 0.86
					a["v"] -= n * j
					b["v"] += n * j
					_renverser(b, u)


func _renverser(q: Dictionary, vite: float) -> void:
	if q["etat"] != 0:
		return
	q["etat"] = 1
	var v: Vector2 = q["v"]
	var vers := Vector3(v.x, 0, v.y).normalized() if v.length() > 0.01 else Vector3.FORWARD
	q["axe"] = Vector3.UP.cross(vers).normalized()
	sonner("quille", clampf(-9.0 + vite * 1.4, -9.0, 0.0), Vector3(q["p"].x, 0.2, q["p"].y))


func _compter() -> void:
	var tombees := _tombees()
	var n := tombees - _avant
	_avant = tombees
	var ou := Vector3(0, 0.72, PREMIERE)
	for q in _quilles:
		if q["etat"] == 1:
			q["etat"] = 2
			(q["m"] as Node3D).hide()
	if n > 0:
		gagner(n, ou, "Abat ! +10" if tombees == 10 and _coup == 0 else ("Réserve ! +5" if tombees == 10 else ""))
	else:
		marque.emit(0, global_transform * ou, "Aucune quille…")
	if tombees == 10:
		gagner(10 if _coup == 0 else 5, ou + Vector3(0, 0.2, 0))
		sonner("gain" if _coup == 0 else "bonus", -3.0, ou)
		if _coup == 0 and en_partie:                         # l'autre boule de la manche ne sert plus
			essais = maxi(essais - 1, 0)
			change.emit()
	if _coup == 1 or tombees == 10:
		_dresser()
	else:
		_coup = 1
	_rendre_la_boule()
