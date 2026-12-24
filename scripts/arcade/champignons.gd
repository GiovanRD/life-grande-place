class_name Champignons
extends Epreuve
## Tape-champignons : neuf trous, un maillet et quarante secondes. Les champignons sortent de plus en plus vite ; ceux qui brillent
## valent trois points, et les hérissons piquent.

enum Sorte { SIMPLE, BRILLANT, HERISSON }

const COLS: Array[float] = [-0.36, 0.0, 0.36]
const RANGS: Array[float] = [-0.32, -0.02, 0.28]
const CREUX := 0.20                        # de combien il se cache

var _trous: Array[Dictionary] = []         # {n: les trois objets, haut, vers, sorte, reste, ecrase}
var _prochain := 0.0


static func trou(k: int) -> Vector3:
	@warning_ignore("integer_division")
	var z := RANGS[k / 3]
	return Vector3(COLS[k % 3], 0.800 - z * 0.26, z)


static func _modele(sorte: Sorte) -> ArrayMesh:
	var c := Couture.new(16)
	if sorte == Sorte.HERISSON:
		c.boule(Vector3(0, 0.06, 0), Vector3(0.080, 0.075, 0.080), Color("6a4630"))
		for k in 26:
			var a := k * 2.399
			var h := 1.0 - k / 26.0
			var d := Vector3(sin(a) * sqrt(1.0 - h * h), h, cos(a) * sqrt(1.0 - h * h))
			if d.z > 0.55 and d.y < 0.8:
				continue
			c.cone(Vector3(0, 0.06, 0) + d * 0.070, 0.012, 0.040, Color("3a241a"), Vector3(acos(clampf(d.y, -1.0, 1.0)), atan2(d.x, d.z), 0))
		c.boule(Vector3(0, 0.055, 0.062), Vector3(0.042, 0.036, 0.040), Color("e8c89a"))
		c.boule(Vector3(0, 0.058, 0.104), Vector3.ONE * 0.011, Lots.NOIR)
		Lots._yeux(c, Vector3(0, 0.055, 0.030), 0.022, 0.020, 0.062, 0.009)
		return c.finir()
	var chapeau := Color("d8283f") if sorte == Sorte.SIMPLE else Color("ffc23a")
	var lueur := 0.0 if sorte == Sorte.SIMPLE else 0.65
	c.boule(Vector3(0, 0.040, 0), Vector3(0.056, 0.080, 0.054), Color("fbe8cc"))
	c.boule(Vector3(0, 0.112, 0), Vector3(0.106, 0.066, 0.106), chapeau, Vector3.ZERO, lueur)
	for p: Vector3 in [Vector3(0.0, 0.176, 0.02), Vector3(-0.055, 0.156, 0.04), Vector3(0.055, 0.156, 0.045), Vector3(0.0, 0.140, 0.092), Vector3(0.085, 0.130, -0.02), Vector3(-0.085, 0.130, -0.02), Vector3(0.0, 0.158, -0.066)]:
		c.boule(p, Vector3(0.018, 0.012, 0.018), Color("fff6e0"), Vector3.ZERO, lueur)
	Lots._yeux(c, Vector3(0, 0.040, 0), 0.021, 0.018, 0.052, 0.011)
	c.boule(Vector3(0, 0.040, 0.054), Vector3(0.011, 0.008, 0.005), Color("c0304a"))
	return c.finir()


## Le maillet, debout, son manche vers le bas ; la main le tient à y = 0.
static func maillet() -> ArrayMesh:
	var c := Couture.new(16)
	c.revolution(Vector3(0, -0.05, 0), PackedVector2Array([Vector2(0, 0), Vector2(0.017, 0.0), Vector2(0.014, 0.05), Vector2(0.012, 0.30)]), Color("ffcf6a"), Vector3.ZERO, 0.1)
	c.revolution(Vector3(0, 0.29, -0.095), PackedVector2Array([Vector2(0, 0), Vector2(0.056, 0.0), Vector2(0.066, 0.012), Vector2(0.066, 0.050), Vector2(0.060, 0.056), Vector2(0.060, 0.134), Vector2(0.066, 0.140), Vector2(0.066, 0.178), Vector2(0.056, 0.19), Vector2(0, 0.19)]), Color("a03ae0"), Vector3(PI * 0.5, 0, 0), 0.1, 1.0,
		[Color("ffd884"), Color("ffd884"), Color("ff5aa8"), Color("ff5aa8"), Color("a03ae0"), Color("a03ae0"), Color("ff5aa8"), Color("ff5aa8"), Color("ffd884"), Color("ffd884")] as Array[Color])
	return c.finir()


func cadence() -> float:
	return 0.0


func monter() -> void:
	var m := [_modele(Sorte.SIMPLE), _modele(Sorte.BRILLANT), _modele(Sorte.HERISSON)]
	for k in 9:
		var n: Array[MeshInstance3D] = []
		for s in 3:
			var o := objet(m[s], verni())
			o.hide()
			n.append(o)
		_trous.append({"n": n, "haut": 0.0, "vers": 0.0, "sorte": 0, "reste": 0.0, "ecrase": 0.0})


func preparer() -> void:
	for x in _trous:
		x["vers"] = 0.0
		x["ecrase"] = 0.0
	_prochain = 0.8


func en_vol() -> bool:
	return false


## Celui que le joueur touche à l'écran ; -1 : aucun.
func sous(oeil: Camera3D, point: Vector2) -> int:
	var mieux := -1
	var pres := 95.0 * oeil.get_viewport().get_visible_rect().size.y / 768.0
	for k in 9:
		var d := oeil.unproject_position(global_transform * (trou(k) + Vector3(0, 0.07, 0))).distance_to(point)
		if d < pres:
			pres = d
			mieux = k
	return mieux


## Pour les amis : le numéro du trou voyage dans la visée.
static func en_visee(k: int) -> float:
	return k / 4.0 - 1.0


func partir(visee: float, _force: float) -> void:
	var k := clampi(roundi((visee + 1.0) * 4.0), 0, 8)
	var x := _trous[k]
	var ou := trou(k) + Vector3(0, 0.12, 0)
	sonner("tape", -2.0, ou)
	if not en_partie:                       # on regarde un ami : le champignon sort juste à temps
		if x["haut"] < 0.4:
			x["sorte"] = Sorte.SIMPLE
			x["haut"] = 0.9
		x["ecrase"] = 1.0
		x["vers"] = 0.0
		return
	if x["haut"] < 0.35 or x["ecrase"] > 0.0:
		return
	x["ecrase"] = 1.0
	x["vers"] = 0.0
	match x["sorte"]:
		Sorte.SIMPLE:
			gagner(1, ou)
			sonner("pouic", -3.0, ou)
		Sorte.BRILLANT:
			gagner(3, ou, "Brillant !")
			sonner("bonus", -3.0, ou)
		Sorte.HERISSON:
			gagner(-2, ou, "Aïe !")
			sonner("perdu", -4.0, ou)


func avancer(d: float) -> void:
	if en_partie and reste > 0.0:
		_prochain -= d
		if _prochain <= 0.0:
			var fait := 1.0 - reste / 40.0
			_prochain = lerpf(0.85, 0.36, fait) * randf_range(0.75, 1.25)
			var libres := range(9).filter(func(k: int) -> bool: return _trous[k]["haut"] < 0.02 and _trous[k]["vers"] == 0.0)
			if not libres.is_empty():
				var x: Dictionary = _trous[libres[randi() % libres.size()]]
				var de := randf()
				x["sorte"] = Sorte.HERISSON if de < 0.17 else (Sorte.BRILLANT if de < 0.30 else Sorte.SIMPLE)
				x["vers"] = 1.0
				x["reste"] = lerpf(1.55, 0.85, fait) * (0.75 if x["sorte"] == Sorte.BRILLANT else 1.0)
	for k in 9:
		var x := _trous[k]
		if x["vers"] == 1.0:
			x["reste"] -= d
			if x["reste"] <= 0.0 or not en_partie:
				x["vers"] = 0.0
		x["haut"] = move_toward(x["haut"], x["vers"], d * (7.0 if x["vers"] == 1.0 else 5.0))
		x["ecrase"] = maxf(x["ecrase"] - d * 3.2, 0.0)
		for s in 3:
			var m: MeshInstance3D = x["n"][s]
			m.visible = s == x["sorte"] and x["haut"] > 0.01
			if m.visible:
				var plat: float = smoothstep(0.0, 0.7, x["ecrase"])
				var h: float = x["haut"]
				m.transform = Transform3D(Basis.from_scale(Vector3(1.0 + 0.25 * plat, 1.0 - 0.55 * plat, 1.0 + 0.25 * plat)), trou(k) - Vector3(0, CREUX * (1.0 - h) - 0.012 * h * sin(t * 9.0 + k), 0))
