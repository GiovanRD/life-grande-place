class_name Flechettes
extends Epreuve
## Les fléchettes de lune : la main tremble, et le viseur se promène autour de ce qu'on vise. La visée fait la gauche et la droite, la
## force la hauteur.

const CENTRE := Vector3(0, 1.70, -1.185)
const RAYONS: Array[float] = [0.034, 0.078, 0.140, 0.215, 0.300]
const POINTS: Array[int] = [50, 25, 15, 10, 5]
const MAIN := Vector3(-0.10, 1.60, 0.78)
const VOL := 0.34

var vise := 0.0                            # où le joueur vise en ce moment ; AuArcade le tient à jour
var _dards: Array[Dictionary] = []         # {m, de, a, t, points}
var _viseur: MeshInstance3D


func cadence() -> float:
	return 0.7


static func dard() -> ArrayMesh:
	var c := Couture.new(8)
	var couche := Vector3(PI * 0.5, 0, 0)                      # la pointe vers -Z
	c.revolution(Vector3(0, 0, 0.0), PackedVector2Array([Vector2(0.0, -0.030), Vector2(0.0022, 0.0), Vector2(0.0085, 0.016), Vector2(0.0095, 0.050), Vector2(0.0045, 0.072), Vector2(0.0035, 0.112)]), Color("ffd070"), couche, 0.35)
	for k in 3:
		var a := TAU * k / 3.0
		c.boite(Vector3(sin(a) * 0.014, cos(a) * 0.014, 0.112), Vector3(0.0025, 0.028, 0.046), [Color("ff5aa8"), Color("a06aff"), Color("ff5aa8")][k], Vector3(0, 0, -a), 0.5)
	return c.finir()


func monter() -> void:
	var m := dard()
	for i in 9:
		_dards.append({"m": objet(m, verni()), "de": Vector3.ZERO, "a": Vector3.ZERO, "t": -1.0, "points": 0})
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE * 0.15
	_viseur = objet(carre, Lieu._shader("viseur", {}))
	_viseur.hide()
	_ranger()


func _ranger() -> void:
	for i in 9:
		_dards[i]["t"] = -1.0
		(_dards[i]["m"] as Node3D).hide()


func preparer() -> void:
	_ranger()


func en_vol() -> bool:
	return _dards.any(func(x: Dictionary) -> bool: return x["t"] >= 0.0 and x["t"] < 1.0)


func tremble() -> Vector2:
	return Vector2(sin(t * 2.3) + 0.5 * sin(t * 4.1 + 1.0), cos(t * 1.9) + 0.5 * sin(t * 3.3)) * 0.042


## La graine porte aussi le tremblement : chez les amis, elle se plante au même endroit.
static func avec_tremblement(graine: int, q: Vector2) -> int:
	return (graine & 0x7fff) << 16 | roundi(clampf(q.x / 0.08, -1.0, 1.0) * 127.0 + 128.0) << 8 | roundi(clampf(q.y / 0.08, -1.0, 1.0) * 127.0 + 128.0)


func lancer(visee: float, force: float, graine: int) -> void:
	_q = Vector2(((graine >> 8) & 255) - 128.0, (graine & 255) - 128.0) / 127.0 * 0.08
	super(visee, force, graine)


var _q := Vector2.ZERO


func partir(visee: float, force: float) -> void:
	var b := _dards[(_lances - 1) % 9]
	var ou := Vector2(visee * 0.34, arrondir(force - ideale(), 0.02) * 0.95) + _q
	ou = ou.limit_length(0.52)
	b["points"] = 0
	for k in RAYONS.size():
		if ou.length() < RAYONS[k]:
			b["points"] = POINTS[k]
			break
	b["de"] = MAIN
	b["a"] = CENTRE + Vector3(ou.x, ou.y, -0.02)
	b["t"] = 0.0
	(b["m"] as Node3D).show()


func avancer(d: float) -> void:
	_viseur.visible = en_partie and essais > 0
	if _viseur.visible:
		var q := tremble()
		_viseur.position = CENTRE + Vector3(vise * 0.34 + q.x, q.y, 0.035)
	for b in _dards:
		if b["t"] < 0.0 or b["t"] >= 1.0:
			continue
		b["t"] = minf(b["t"] + d / VOL, 1.0)
		var k: float = b["t"]
		var a: Vector3 = b["de"]
		var c: Vector3 = b["a"]
		var arc := 0.16
		var p := a.lerp(c, k) + Vector3(0, arc * 4.0 * k * (1.0 - k), 0)
		var v := (c - a) + Vector3(0, arc * 4.0 * (1.0 - 2.0 * k), 0)
		var m: Node3D = b["m"]
		m.transform = Transform3D(Basis.looking_at(v.normalized(), Vector3.UP), p)
		if k >= 1.0:
			sonner("plante", -1.0, p)
			var n: int = b["points"]
			if n >= 25:
				sonner("bonus", -3.0, p)
			gagner(n, c + Vector3(0, 0.10, 0.06), {50: "En plein cœur !", 0: "Raté…"}.get(n, ""))
