class_name Rampe
extends Epreuve
## La rampe aux lunes : une boule roule sur la piste, saute au bout et retombe dans une lune. Plus on lance fort, plus elle retombe
## haut : dix points en bas, cinquante en haut, cent dans les deux petites lunes des coins.

const R := 0.048
const DEPART := Vector3(0, 0.655, 1.25)
const SAUT := Vector3(0, 0.72, -0.42)      # le bout de la piste
## La cible est un plan penché : son bord bas, puis son bord haut.
const BAS := Vector3(0, 0.80, -0.66)
const HAUT := Vector3(0, 1.62, -1.50)
const LARGE := 0.92
## Les lunes : x (m), hauteur sur la cible (0 en bas, 1 en haut), rayon (m), points.
const LUNES: Array[Vector4] = [Vector4(-0.34, 0.905, 0.066, 100), Vector4(0.34, 0.905, 0.066, 100), Vector4(0, 0.80, 0.080, 50), Vector4(0, 0.615, 0.090, 40), Vector4(0, 0.42, 0.110, 30), Vector4(0, 0.42, 0.250, 20)]

var _boules: Array[Dictionary] = []        # {m, phase, u, x, but, points, vite, t}


func ideale() -> float:
	return 0.755


func cadence() -> float:
	return 0.75


func monter() -> void:
	for i in 9:
		var b := boule(R, 1)
		add_child(b)
		_boules.append({"m": b, "phase": 0, "t": 0.0})
	_ranger()


func _ranger() -> void:
	for i in _boules.size():
		_boules[i]["phase"] = 0
		(_boules[i]["m"] as Node3D).position = Vector3(-0.42, 0.70, 1.30 - i * 0.10)


func preparer() -> void:
	_ranger()


func en_vol() -> bool:
	return _boules.any(func(b: Dictionary) -> bool: return b["phase"] in [1, 2, 3])


static func sur_la_cible(x: float, haut: float) -> Vector3:
	return BAS.lerp(HAUT, haut) + Vector3(x, 0, 0)


func partir(visee: float, force: float) -> void:
	var b: Dictionary = {}
	for x in _boules:
		if b.is_empty() and x["phase"] == 0:
			b = x
	if b.is_empty():
		b = _boules[_lances % 9]
	# Où elle retombe : la force fait la hauteur, la visée le côté.
	var haut := clampf(0.80 + arrondir(force - ideale(), 0.035) * 1.35, 0.06, 1.0)
	var x := clampf(arrondir(visee, 0.05) * 0.62, -LARGE * 0.5 + R, LARGE * 0.5 - R)
	var points := 10
	for l in LUNES:
		if Vector2(x - l.x, (haut - l.y) * BAS.distance_to(HAUT)).length() < l.z:
			points = int(l.w)
			if points > 20:
				x = l.x
				haut = l.y
			break
	b.merge({"phase": 1, "t": 0.0, "x": x, "haut": haut, "points": points, "vite": 2.6 + force * 1.8}, true)
	sonner("bille", -6.0, DEPART)


func apercu(visee: float, _force: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in 12:
		var k := (i + 1) / 12.0
		r.append(DEPART.lerp(SAUT, k) + Vector3(arrondir(visee, 0.05) * 0.62 * 0.55 * k, R, 0))
	return r


func avancer(d: float) -> void:
	for b in _boules:
		var m: Node3D = b["m"]
		match b["phase"]:
			1:                                              # sur la piste
				b["t"] += d * float(b["vite"]) / DEPART.distance_to(SAUT)
				var k: float = minf(b["t"], 1.0)
				var avant := m.position
				m.position = DEPART.lerp(SAUT, k) + Vector3(float(b["x"]) * 0.55 * k, R, 0)
				rouler(m, (m.position - avant) / maxf(d, 0.001), R, d)
				if b["t"] >= 1.0:
					b["phase"] = 2
					b["t"] = 0.0
					sonner("ressort", -8.0, SAUT)
			2:                                              # en l'air
				b["t"] += d / 0.42
				var k: float = minf(b["t"], 1.0)
				var a := SAUT + Vector3(float(b["x"]) * 0.55, R, 0)
				var c := sur_la_cible(b["x"], b["haut"]) + Vector3(0, R, 0)
				m.position = a.lerp(c, k) + Vector3(0, 0.42 * 4.0 * k * (1.0 - k) * (0.6 + 0.6 * float(b["haut"])), 0)
				if b["t"] >= 1.0:
					b["t"] = 0.0
					b["phase"] = 3
					sonner("palet" if b["points"] <= 20 else "ballon", -4.0, m.position)
			3:                                              # elle tombe dans sa lune, ou redescend jusqu'en bas
				b["t"] += d / 0.45
				var k: float = minf(b["t"], 1.0)
				var depart := sur_la_cible(b["x"], b["haut"])
				if b["points"] > 20:
					m.position = depart + Vector3(0, R - 0.16 * k, -0.10 * k)
				else:
					var bas := 0.42 - 0.16 if b["points"] == 20 else 0.02
					m.position = sur_la_cible(float(b["x"]) * (1.0 - k * 0.6), lerpf(b["haut"], minf(bas, b["haut"]), k * k)) + Vector3(0, R, 0)
				if b["t"] >= 1.0:
					b["phase"] = 4
					m.position = Vector3(0, -1, 0)
					sonner("bonus" if b["points"] >= 40 else "cristal", -4.0, depart)
					gagner(b["points"], depart + Vector3(0, 0.15, 0.1), {100: "Lune d'or !", 50: "Superbe !"}.get(b["points"], ""))
