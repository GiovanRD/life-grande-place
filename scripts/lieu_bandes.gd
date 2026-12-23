class_name LieuEnBandes
extends Lieu
## Un lieu dont le sol praticable est fait de bandes le long de chemins (points, demi-largeur) et de ronds (un seul point) :
## le Lac au papillon et le Théâtre des Ailes. Donne la hauteur du sol, les limites et les itinéraires à pied.

var _bandes: Array[Dictionary] = []
var _routes := AStar3D.new()


## La plus haute des bandes sous le point ; à défaut, la plus proche.
func sol(p: Vector2) -> float:
	var haut := -INF
	var mieux := INF
	var pres := 0.0
	for b in _bandes:
		var c := _sur(b, p)
		var d := Vector2(c.x, c.z).distance_to(p) - float(b["demi"])
		if d <= 0.02:
			haut = maxf(haut, c.y)
		elif d < mieux:
			mieux = d
			pres = c.y
	return haut if haut > -100.0 else pres


## Le point d'une bande le plus proche de `p` (x, z), avec sa hauteur.
static func _sur(b: Dictionary, p: Vector2) -> Vector3:
	var pts: PackedVector3Array = b["points"]
	if pts.size() == 1:
		return pts[0]
	var r := pts[0]
	var mieux := INF
	for i in pts.size() - 1:
		var u := Vector2(pts[i].x, pts[i].z)
		var v := Vector2(pts[i + 1].x, pts[i + 1].z)
		var l := v - u
		var t := clampf((p - u).dot(l) / maxf(l.length_squared(), 0.0001), 0.0, 1.0)
		var d := (u + l * t).distance_squared_to(p)
		if d < mieux:
			mieux = d
			r = pts[i].lerp(pts[i + 1], t)
	return r


func borner(p: Vector2, marge := 1.0) -> Vector2:
	var serre := marge - 1.0             # au-delà de 1, on demande de rester plus loin du bord
	var mieux := INF
	var r := p
	for b in _bandes:
		var c := _sur(b, p)
		var q := Vector2(c.x, c.z)
		var demi := maxf(float(b["demi"]) - serre, 0.05)
		var d := q.distance_to(p)
		if d <= demi:
			return p
		if d - demi < mieux:
			mieux = d - demi
			r = q + (p - q) / d * demi
	return r


func atteignable(p: Vector2) -> bool:
	return borner(p).distance_to(p) < 0.6


## Par où passer sur une bande : ses points, sauf si le lieu en dit autrement (contourner une table…).
func _route_de(b: Dictionary) -> PackedVector3Array:
	return b.get("route", b["points"])


## Un point tous les mètres sur chaque bande ; ceux de deux bandes qui se touchent sont reliés.
func _tracer_routes(lien := 1.7) -> void:
	var bande_de: Array[int] = []
	for n in _bandes.size():
		var pts := _route_de(_bandes[n])
		var avant := -1
		for i in pts.size():
			var pas := 1 if i == pts.size() - 1 else maxi(ceili(pts[i].distance_to(pts[i + 1])), 1)
			for k in pas:
				var p := pts[i] if i == pts.size() - 1 else pts[i].lerp(pts[i + 1], float(k) / pas)
				var id_ := _routes.get_point_count()
				_routes.add_point(id_, p)
				bande_de.append(n)
				if avant >= 0:
					_routes.connect_points(avant, id_)
				avant = id_
	for i in _routes.get_point_count():
		for j in range(i + 1, _routes.get_point_count()):
			if bande_de[i] != bande_de[j] and _routes.get_point_position(i).distance_to(_routes.get_point_position(j)) < lien and _relier(_bandes[bande_de[i]], _bandes[bande_de[j]]):
				_routes.connect_points(i, j)


## Peut-on passer d'une bande à l'autre ?
func _relier(_a: Dictionary, _b: Dictionary) -> bool:
	return true


func itineraire(a: Vector3, b: Vector3) -> PackedVector3Array:
	var direct := Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
	if direct < 1.6:
		return PackedVector3Array([b])
	var r := _routes.get_point_path(_routes.get_closest_point(a), _routes.get_closest_point(b))
	if r.size() > 1 and r[0].distance_to(r[1]) > a.distance_to(r[1]) * 0.7:
		r.remove_at(0)
	var q := borner(Vector2(b.x, b.z))
	r.append(Vector3(q.x, sol(q), q.y))
	return r
