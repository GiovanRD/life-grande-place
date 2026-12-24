class_name Boites
extends Epreuve
## Le chamboule-tout : trois pyramides de dix boîtes, trois balles pour chacune. Une boîte touchée s'envole et pousse les autres ; celle
## qui perd un de ses deux appuis tombe à son tour.

const TABLETTE := Vector3(0, 0.98, -0.72)
const TABLETTE_DEMI := Vector2(0.62, 0.17)            # demi-largeur, demi-profondeur
const RB := 0.062                          # une boîte : rayon, hauteur
const HB := 0.150
const R := 0.052                           # la balle
const MAIN := Vector3(-0.12, 1.55, 1.40)
const VOL := 0.40
const TONS: Array[Color] = [Color("d8325a"), Color("7a48d8"), Color("e8a02a"), Color("2f8fd0")]

var _boites: Array[Dictionary] = []        # {m, p, v, w, etat, rang, col} ; etat : 0 debout, 1 en l'air, 2 à terre
var _balles: Array[Dictionary] = []        # {m, p, v, vol}
var _pyramide := 0
var _tombees := 0
var _relever := 0.0                        # avant la pyramide suivante
var _balle := 0


func ideale() -> float:
	return 0.66


func cadence() -> float:
	return 0.9


func monter() -> void:
	for i in 10:
		var c := Couture.new(18)
		var ton := TONS[i % 4]
		var or_ := Color("ffd884")
		c.revolution(Vector3(0, -HB * 0.5, 0), PackedVector2Array([Vector2(0, 0), Vector2(RB * 0.94, 0), Vector2(RB, 0.006), Vector2(RB, 0.030), Vector2(RB, 0.031), Vector2(RB, HB - 0.031), Vector2(RB, HB - 0.030), Vector2(RB, HB - 0.006), Vector2(RB * 0.94, HB), Vector2(0, HB)]), ton, Vector3.ZERO, 0.0, 1.0,
			[or_, or_, or_, or_, ton, ton, or_, or_, or_, Color("fff0d0")] as Array[Color])
		c.boule(Vector3(0, 0, RB * 0.90), Vector3(0.026, 0.034, 0.010), Color("fff0d0"), Vector3.ZERO, 0.2)
		_boites.append({"m": objet(c.finir(), verni()), "p": Vector3.ZERO, "v": Vector3.ZERO, "w": Vector3.ZERO, "etat": 0, "rang": 0, "col": 0})
	for i in 3:
		var b := boule(R, 3)
		add_child(b)
		_balles.append({"m": b, "p": Vector3(0.28 + i * 0.12, 0.98, 1.02), "v": Vector3.ZERO, "vol": false})
	_dresser()


func _dresser() -> void:
	var i := 0
	for rang in 4:
		for col in 4 - rang:
			var b := _boites[i]
			b["p"] = TABLETTE + Vector3((col - (3 - rang) * 0.5) * RB * 2.12, HB * (rang + 0.5), 0)
			b["v"] = Vector3.ZERO
			b["w"] = Vector3.ZERO
			b["etat"] = 0
			b["rang"] = rang
			b["col"] = col
			(b["m"] as Node3D).transform = Transform3D(Basis(Vector3.UP, 0.4 * sin(i * 2.3)), b["p"])
			(b["m"] as Node3D).show()
			i += 1
	_tombees = 0
	_balle = 0


func preparer() -> void:
	_pyramide = 0
	_relever = 0.0
	_dresser()


func en_vol() -> bool:
	return _relever > 0.0 or _balles.any(func(b: Dictionary) -> bool: return b["vol"]) or _boites.any(func(b: Dictionary) -> bool: return b["etat"] == 1)


func pret() -> bool:
	return super() and _relever <= 0.0 and _balle < 3


func partir(visee: float, force: float) -> void:
	var b := _balles[_balle % 3]
	_balle += 1
	b["p"] = MAIN
	b["v"] = _depart(visee, force)
	b["vol"] = true


func _depart(visee: float, force: float) -> Vector3:
	return jet(MAIN, Vector3(arrondir(visee, 0.03) * 0.66, TABLETTE.y + HB * 0.95 + (force - ideale()) * 1.55, TABLETTE.z), VOL)


func apercu(visee: float, force: float) -> PackedVector3Array:
	return vol(MAIN, _depart(visee, force), VOL * 0.8)


func avancer(d: float) -> void:
	for b in _balles:
		if b["vol"]:
			for k in 4:
				_voler(b, d / 4.0)
		var m: Node3D = b["m"]
		m.position = b["p"]
		m.rotate_x(-(b["v"] as Vector3).length() * d * 3.0)
	for b in _boites:
		if b["etat"] == 1:
			_tomber(b, d)
	_appuis()
	if _relever > 0.0:
		_relever -= d
		if _relever <= 0.0 and (en_partie and essais > 0 or not en_partie):
			_dresser()
	elif not en_vol() and (_balle >= 3 or _tombees >= 10):
		_pyramide += 1
		_relever = 0.7
		if en_partie:                       # les balles qui restaient pour cette pyramide
			essais = maxi(9 - _pyramide * 3, 0)
			change.emit()


func _voler(b: Dictionary, d: float) -> void:
	var v: Vector3 = b["v"]
	v.y -= PESANTEUR * d
	var p: Vector3 = b["p"] + v * d
	for x in _boites:
		if x["etat"] == 2:
			continue
		var c: Vector3 = x["p"]
		var pres := Vector3(c.x, clampf(p.y, c.y - HB * 0.5, c.y + HB * 0.5), c.z)
		var n := p - pres
		if n.length() < R + RB:
			var vite := v.length()
			_heurter(x, v * 0.62 + (c - p).normalized() * vite * 0.34, vite)
			v = v * 0.74 + n.normalized() * vite * 0.10
	if p.z < -1.05:                                              # la toile du fond l'arrête
		p.z = -1.05
		v = Vector3(v.x * 0.2, minf(v.y, 0.0) * 0.3, 0.35)
	if p.y < 0.10:
		b["vol"] = false
		p.y = 0.10
		v = Vector3.ZERO
	b["p"] = p
	b["v"] = v


func _heurter(b: Dictionary, v: Vector3, force: float) -> void:
	if b["etat"] == 0:
		b["etat"] = 1
		_tombees += 1
		gagner(1, b["p"] + Vector3(0, 0.05, 0))
		if _tombees == 10:
			gagner(5, TABLETTE + Vector3(0, 0.55, 0), "Pyramide renversée !")
			sonner("bonus", 0.0, TABLETTE)
	sonner("boite", -3.0 - 3.0 * alea.randf(), b["p"])
	b["v"] = (b["v"] as Vector3) * 0.3 + v * alea.randf_range(0.65, 1.0) + Vector3(0, 0.4, 0)
	b["w"] = Vector3(alea.randf_range(-1, 1), alea.randf_range(-0.6, 0.6), alea.randf_range(-1, 1)) * clampf(force * 2.0, 3.0, 13.0)


## Une boîte repose sur deux autres ; qu'il en manque une et elle bascule de ce côté.
func _appuis() -> void:
	for b in _boites:
		if b["etat"] != 0 or b["rang"] == 0:
			continue
		var manque := 0.0
		for x in _boites:
			if x["rang"] == b["rang"] - 1 and x["etat"] != 0:
				if x["col"] == b["col"]:
					manque -= 1.0
				elif x["col"] == b["col"] + 1:
					manque += 1.0
		var perdus := _boites.filter(func(x: Dictionary) -> bool: return x["rang"] == b["rang"] - 1 and x["col"] in [b["col"], int(b["col"]) + 1] and x["etat"] != 0).size()
		if perdus > 0:
			_heurter(b, Vector3(manque * 0.5, 0.0, alea.randf_range(-0.2, 0.3)), 1.4)


func _tomber(b: Dictionary, d: float) -> void:
	var v: Vector3 = b["v"]
	v.y -= PESANTEUR * d
	var p: Vector3 = b["p"] + v * d
	var w: Vector3 = b["w"]
	var m: Node3D = b["m"]
	var sur_la_tablette := absf(p.x - TABLETTE.x) < TABLETTE_DEMI.x and absf(p.z - TABLETTE.z) < TABLETTE_DEMI.y
	if sur_la_tablette and p.y < TABLETTE.y + RB and p.y > TABLETTE.y - 0.08 and v.y < 0.0:
		p.y = TABLETTE.y + RB
		v = Vector3(v.x * 0.86, -v.y * 0.28 if v.y < -0.8 else 0.0, v.z * 0.86 + 0.12)      # elle roule vers le bord
		w *= 0.8
		if v.y > 0.25:
			sonner("boite", -9.0, p)
	if p.z < -1.03:
		p.z = -1.03
		v.z = absf(v.z) * 0.25
	for x in _boites:                                            # elle en pousse d'autres
		if x["etat"] == 0:
			var e: Vector3 = x["p"] - p
			if Vector2(e.x, e.z).length() < RB * 1.9 and absf(e.y) < HB * 0.8 and v.length() > 0.9:
				_heurter(x, v * 0.55 + e.normalized() * 0.3, v.length())
				v *= 0.7
	if p.y < 0.12:
		p.y = 0.12
		b["etat"] = 2
		v = Vector3.ZERO
		sonner("boite", -8.0, p)
	b["p"] = p
	b["v"] = v
	b["w"] = w * (1.0 - 0.5 * d)
	if w.length() > 0.01:
		m.basis = (Basis(w.normalized(), w.length() * d) * m.basis).orthonormalized()
	m.position = p
