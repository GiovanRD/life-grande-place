class_name Lac
extends Lieu
## Le Lac au papillon : assemble le décor construit par outils/batir.gd (dossier decor_lac/), son eau, ses jets
## illuminés, ses barques qui se balancent, et dit où l'on peut marcher (PlanLac.bandes).

var _bandes: Array[Dictionary] = []
var _routes := AStar3D.new()
var _barques: Array[Node3D] = []
var _t := 0.0


func _init() -> void:
	id = "lac"
	titre = "Lac au papillon"
	bienvenue = "au Lac au papillon"
	depart = PlanLac.JOUEUR_DEPART
	lacet = 0.0
	tangage = deg_to_rad(PlanLac.CAMERA_TANGAGE)
	champ = PlanLac.CAMERA_CHAMP
	ouverture = Transform3D(Basis.from_euler(Vector3(tangage, 0, 0)), PlanLac.CAMERA_DEPART)
	a_ouverture = true
	passage = Vector4(PlanLac.PORTAIL.x, PlanLac.ALLEE_H, PlanLac.PORTAIL.y, 0.8)
	destination = "place"
	promenades = PlanLac.PROMENADES
	var h := PlanLac.PISTE_H
	pistes = [Vector4(PlanLac.PISTE.x + 1.75, h, PlanLac.PISTE.y - 0.3, 1.65), Vector4(PlanLac.PISTE.x - 1.75, h, PlanLac.PISTE.y + 0.4, 1.65)]
	_bandes = PlanLac.bandes()
	_relever_obstacles()
	_tracer_pistes()
	_tracer_routes()


## On danse aussi sur l'allée, partout où rien ne gêne, et devant la statue.
func _tracer_pistes() -> void:
	for i in 32:
		var p := PlanLac.sur_la_rive(TAU * i / 32.0, PlanLac.ALLEE_RECUL + 0.35)
		var libre := obstacles.all(func(o: Vector3) -> bool: return p.distance_to(Vector2(o.x, o.y)) > o.z + 1.35)
		if libre and p.distance_to(PlanLac.PISTE) > 6.5 and p.distance_to(PlanLac.PORTAIL) > 3.5:
			pistes.append(Vector4(p.x, PlanLac.ALLEE_H, p.y, 1.35))
	for a: float in [0.0, 60.0, 180.0, 270.0]:
		var q := Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a))) * PlanLac.ILE_ALLEE
		pistes.append(Vector4(q.x, PlanLac.ILE_H, q.y, 1.3))


func piste_libre(p: Vector3) -> Vector4:
	var choix := pistes[0]
	var mieux := INF
	for z in pistes:
		var d := Vector2(z.x, z.z).distance_to(Vector2(p.x, p.z)) + (0.0 if _personne(Vector2(z.x, z.z)) else 60.0)
		if d < mieux:
			mieux = d
			choix = z
	return choix


func _relever_obstacles() -> void:
	for l in PlanLac.LANTERNES:
		obstacles.append(Vector3(l.x, l.y, 0.34 * l.w))
	for p in PlanLac.PAVILLONS:
		var c := Vector2(p.x, p.y)
		var face := deg_to_rad(p.w)
		var rc := p.z * PlanLac.PAVILLON_COLONNES
		obstacles.append(Vector3(c.x, c.y, 0.62))        # table basse
		for k in 8:
			var a := face + PI * 0.25 * (k + 0.5)
			obstacles.append(Vector3(c.x + sin(a) * rc, c.y + cos(a) * rc, 0.24))
		for k in 13:                                      # banquette
			var a := face + deg_to_rad(lerpf(86.0, 274.0, k / 12.0))
			obstacles.append(Vector3(c.x + sin(a) * (rc - 0.72), c.y + cos(a) * (rc - 0.72), 0.52))
			obstacles.append(Vector3(c.x + sin(a) * rc, c.y + cos(a) * rc, 0.30))
		for k in 5:                                       # garde-corps, de chaque côté de l'entrée
			for cote: float in ([1.0, -1.0] if p != PlanLac.PAVILLONS[0] else [1.0]):
				var a := face + cote * deg_to_rad(lerpf(28.0, 84.0, k / 4.0))
				obstacles.append(Vector3(c.x + sin(a) * rc * 0.97, c.y + cos(a) * rc * 0.97, 0.22))
		for a: float in [118.0, 149.0, 180.0, 211.0, 242.0]:
			var d := Vector2(sin(face + deg_to_rad(a)), cos(face + deg_to_rad(a)))
			bancs.append(Vector4(c.x + d.x * (rc - 0.60), c.y + d.y * (rc - 0.60), rad_to_deg(face) + a + 180.0, PlanLac.PAVILLON_H))
	for a in PlanLac.ARBRES:
		obstacles.append(Vector3(a.x, a.y, 0.45 * a.z))
	for x: float in [-1.55, 1.55]:
		var d := Vector2(cos(PI - 0.36), -sin(PI - 0.36)) * x
		obstacles.append(Vector3(PlanLac.PORTAIL.x + d.x, PlanLac.PORTAIL.y + d.y, 0.40))


# --- Où l'on marche ----------------------------------------------------------------------------------------------------------

func sol(p: Vector2) -> float:
	var haut := -INF
	var mieux := INF
	var pres := PlanLac.ALLEE_H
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


func gene(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	var a := atan2(q.x, q.y)
	var e := q.length() - PlanLac.rive(a)
	if q.length() < PlanLac.ILE:
		return p.y < 1.75 or q.length() < 2.8
	for v in PlanLac.PAVILLONS:
		var d := q.distance_to(Vector2(v.x, v.y))
		if d < v.z and p.y < PlanLac.PAVILLON_H + 0.75:
			return true
	return p.y < maxf(PlanLac.terrain(a, e), 0.0) + 0.35


func atteignable(p: Vector2) -> bool:
	return borner(p).distance_to(p) < 0.6


func un_coin(alea: RandomNumberGenerator) -> Vector3:
	for essai in 30:
		var b := _bandes[alea.randi() % _bandes.size()]
		if b["nom"] not in ["allee", "ile", "pont", "piste"]:
			continue
		var pts: PackedVector3Array = b["points"]
		var p := pts[alea.randi() % pts.size()]
		if p.distance_to(depart) > 5.0:
			return p + Vector3(alea.randf_range(-0.5, 0.5), alea.randf_range(1.0, 1.4), alea.randf_range(-0.5, 0.5))
	return Vector3(12.0, 1.4, 40.0)


## Un point tous les mètres sur chaque bande ; ceux de deux bandes qui se touchent sont reliés.
func _tracer_routes() -> void:
	var bande_de: Array[int] = []
	for n in _bandes.size():
		var pts: PackedVector3Array = _bandes[n]["points"]
		if pts.size() == 1 and _bandes[n]["nom"] == "pavillon":       # on tourne autour de la table
			var c := pts[0]
			pts = PackedVector3Array()
			var v := PlanLac.PAVILLONS[0]
			for q in PlanLac.PAVILLONS:
				if Vector2(q.x, q.y).distance_to(Vector2(c.x, c.z)) < 0.1:
					v = q
			var face := deg_to_rad(v.w)
			for a: float in [180.0, 120.0, 60.0, 0.0]:
				pts.append(c + Vector3(sin(face + deg_to_rad(a)), 0, cos(face + deg_to_rad(a))) * 1.35)
			pts.append(c + Vector3(sin(face), 0, cos(face)) * (v.z - 0.4))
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
			if bande_de[i] != bande_de[j] and _routes.get_point_position(i).distance_to(_routes.get_point_position(j)) < 1.7:
				_routes.connect_points(i, j)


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


# --- Décor ----------------------------------------------------------------------------------------------------------------------

func _ready() -> void:
	_bruit = load("res://textures/bruit.png")
	_faire_reflet()
	_faire_ciel("ciel_lac", Color(0.74, 0.50, 0.70), 0.78, [
		[Vector3(-3.0, 2.6, 6.0), Color(1.0, 0.66, 0.42), 0.85],
		[Vector3(5.0, 3.4, -4.6), Color(1.0, 0.52, 0.34), 1.35]])
	var poses := _charger("res://decor_lac/", ["rive-herbe", "rive-allee", "piste-dalle", "nenuphars-nenuphar", "ponton-planches", "piste-or", "devant-dahlia"], AABB(Vector3(-120, -4, -120), Vector3(240, 80, 240)))
	for i in PlanLac.BARQUES.size():
		var b := PlanLac.BARQUES[i]
		var pivot := Node3D.new()
		pivot.position = Vector3(b.x, 0, b.y)
		add_child(pivot)
		for nom: String in poses:
			if nom.begins_with("barque%d-" % i):
				var m: MeshInstance3D = poses[nom]
				m.reparent(pivot, false)
				m.position = -pivot.position
		_barques.append(pivot)
	var eau := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(96, 96)
	eau.mesh = plan
	eau.name = "Eau"
	eau.layers = COUCHE_SANS_REFLET
	eau.material_override = _shader("lac", {"bruit": _bruit, "reflet": reflet.get_texture()})
	add_child(eau)
	_faire_jets()
	_faire_papillons(PlanLac.PAPILLONS)
	_faire_lumieres()


func _process(d: float) -> void:
	super(d)
	_t += d
	for i in _barques.size():
		var a := _t * 0.7 + i * 2.1
		_barques[i].position.y = 0.018 * sin(a)
		_barques[i].rotation = Vector3(0.006 * sin(a * 0.83), 0, 0.012 * sin(a * 1.13 + 1.0))


func _nom_matiere(nom: String, section: String) -> String:
	return "chateau" if section == "loin" and nom == "marbre" else nom


func _creer(nom: String) -> ShaderMaterial:
	match nom:
		"chateau": return _pierre("marbre", 1.0, Color(1.0, 0.72, 0.50), 0.2, 0.2, 1.5, 0.5, 0.0)
		"marbre": return _pierre("marbre", 0.25, Color(1.0, 0.82, 0.60), 0.5, 0.12, 1.06, 0.6, 0.22)
		"herbe": return _pierre("roche", 0.45, Color(0.38, 0.60, 0.26), 0.7, 0.0, 1.9)
		"allee": return _pierre("dalles", 0.30, Color(1.0, 0.86, 0.72), 0.5, 0.25, 1.25)
		"dalle": return _pierre("dalles", 0.26, Color(1.0, 0.86, 0.84), 0.5, 0.40, 1.15)
		"galet": return _pierre("roche", 0.5, Color(0.74, 0.62, 0.68), 0.9, 0.14, 1.45)
		"planches": return _pierre("planches", 0.5, Color(0.78, 0.74, 0.80), 0.9, 0.55, 0.88)
		"bois": return _pierre("roche", 1.4, Color(0.78, 0.52, 0.42), 0.5, 0.18, 1.15, 0.2)
		"ecorce": return _pierre("roche", 1.1, Color(0.62, 0.46, 0.40), 1.0, 0.05, 1.5)
		"corde": return _pierre("roche", 3.0, Color(0.95, 0.74, 0.48), 0.5, 0.0, 1.4)
		"laiton": return _shader("metal", {"teinte": Color(1.0, 0.76, 0.36), "creux": Color(0.62, 0.32, 0.12), "eclat": 1.25})
		"toit_violet": return _pierre("marbre", 1.0, Color(0.56, 0.34, 0.74), 0.2, 0.2, 1.3, 0.4)
		"coque": return _shader("metal", {"teinte": Color(0.82, 0.48, 0.17), "creux": Color(0.26, 0.10, 0.05), "eclat": 0.72})
		"lanterne": return _shader("verre", {"image": load("res://textures/lanterne.png"), "bruit": _bruit, "force": 0.88, "coeur": Vector2(0.5, 0.52), "halo": 0.30})
		"statue_haute": return _shader("verre", {"image": load("res://textures/statue_haute.png"), "bruit": _bruit, "teinte": Color(1.0, 0.72, 0.50), "force": 1.26, "coeur": Vector2(0.10, 0.84), "halo": 0.55})
		"statue_basse": return _shader("verre", {"image": load("res://textures/statue_basse.png"), "bruit": _bruit, "teinte": Color(1.0, 0.72, 0.50), "force": 1.26, "coeur": Vector2(0.12, 0.14), "halo": 0.55})
		"coupole": return _shader("verre", {"image": load("res://textures/verrieres.png"), "bruit": _bruit, "teinte": Color(1.0, 0.90, 1.0), "force": 0.85, "coeur": Vector2(0.25, 0.7), "halo": 0.35})
		"eventail": return _shader("verre", {"image": load("res://textures/verrieres.png"), "bruit": _bruit, "teinte": Color(0.94, 0.62, 0.66), "force": 0.74, "coeur": Vector2(0.75, 0.5), "halo": 0.4})
		"rideau": return _shader("tissu", {"coeur": Color(1.0, 0.90, 0.74), "bord": Color(1.0, 0.84, 0.62), "travers": 0.14, "gain": 0.80, "vent": 1.0, "creux": Color(0.74, 0.50, 0.40)})
		"etoffe_creme": return _shader("tissu", {"coeur": Color(0.96, 0.84, 0.74), "bord": Color(0.96, 0.84, 0.74), "travers": 0.05})
		"etoffe_orange": return _shader("tissu", {"coeur": Color(0.96, 0.52, 0.24), "bord": Color(0.96, 0.52, 0.24), "travers": 0.05, "soie": 0.3})
		"etoffe_rose": return _shader("tissu", {"coeur": Color(0.88, 0.52, 0.60), "bord": Color(0.88, 0.52, 0.60), "travers": 0.05, "soie": 0.3})
		"etoffe_violette": return _shader("tissu", {"coeur": Color(0.56, 0.18, 0.50), "bord": Color(0.56, 0.18, 0.50), "travers": 0.05, "soie": 0.4})
		"dahlia": return _shader("tissu", {"coeur": Color(0.66, 0.10, 0.52), "bord": Color(1.0, 0.56, 0.90), "travers": 0.05, "gain": 1.40})
		"lotus": return _shader("tissu", {"coeur": Color(1.0, 0.74, 0.70), "bord": Color(0.96, 0.30, 0.62), "travers": 0.12, "gain": 0.9})
		"etamine": return _shader("tissu", {"coeur": Color(1.0, 0.80, 0.24), "bord": Color(1.0, 0.70, 0.16), "travers": 0.4})
		"nenuphar": return _shader("tissu", {"coeur": Color(0.62, 0.66, 0.26), "bord": Color(0.34, 0.42, 0.18), "travers": 0.03, "gain": 0.75, "creux": Color(0.40, 0.42, 0.40)})
		"feuillage_lac": return _shader("feuillage", {"image": load("res://textures/feuillage_lac.png"), "gain": 0.74, "teinte": Color(0.90, 0.82, 0.86)})
		"verdure": return _shader("feuillage", {"image": load("res://textures/feuillage_lac.png"), "gain": 1.45, "teinte": Color(0.98, 1.12, 0.62), "brume": 0.45})
	return super(nom)


# --- Jets d'eau ---------------------------------------------------------------------------------------------------------------------

func _faire_jets() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var ruban := func(points: PackedVector3Array, l0: float, l1: float, force: float) -> void:
		var h := fmod(v.size() * 0.137, 1.0)
		var debut := v.size()
		var nb := points.size()
		for i in nb:
			var t := float(i) / (nb - 1)
			var axe := (points[mini(i + 1, nb - 1)] - points[maxi(i - 1, 0)]).normalized()
			for k in 2:
				v.append(points[i])
				n.append(axe)
				uv.append(Vector2(k, t))
				uv2.append(Vector2(lerpf(l0, l1, t), h))
				c.append(Color(force, 0, 0))
			if i > 0:
				var o := debut + i * 2
				idx.append_array([o - 2, o - 1, o + 1, o - 2, o + 1, o])
	var droit := func(p: Vector3, h: float, force: float) -> void:
		var pts := PackedVector3Array()
		for i in 9:
			pts.append(p + Vector3(0, h * i / 8.0, 0))
		ruban.call(pts, 0.50, 0.16, 1.0 * force)
		ruban.call(pts, 1.75, 0.14, 0.55 * force)
		ruban.call(pts, 1.15, 0.12, 0.55 * force)
	for s: float in [-1.0, 1.0]:
		droit.call(Vector3(8.6 * s, 0.0, -5.0), 9.9, 1.0)
		droit.call(Vector3(10.5 * s, 0.0, 0.6), 7.2, 1.0)
		droit.call(Vector3(6.4 * s, 0.0, -8.2), 7.0, 0.6)
		for k in 9:            # gerbes en arc, de l'îlot vers le large
			var a := deg_to_rad(lerpf(38.0, 142.0, k / 8.0))
			var d := Vector3(sin(a) * s, 0, cos(a))
			var de := d * 7.9 + Vector3(0, 0.9, 0)
			var vers := d * (12.0 + 0.5 * sin(k * 2.0))
			var pts := PackedVector3Array()
			for i in 15:
				var t := i / 14.0
				pts.append(de.lerp(vers, t) + Vector3(0, (3.5 + 0.5 * cos(k * 1.7)) * 4.0 * t * (1.0 - t), 0))
			ruban.call(pts, 0.14, 0.42, 1.0)
	for k in 13:               # rideau de jets sous le corps du papillon
		var a := TAU * k / 13.0
		var pts := PackedVector3Array()
		var h := 3.4 + 0.8 * sin(k * 2.3)
		for i in 7:
			pts.append(Vector3(sin(a) * (1.9 + 0.3 * i / 6.0), 1.75 + h * i / 6.0, cos(a) * (1.9 + 0.3 * i / 6.0)))
		ruban.call(pts, 0.26, 0.09, 0.85)
	var e := MeshInstance3D.new()
	e.name = "Jets"
	e.mesh = _en_maillage(v, uv, idx, uv2, c, n)
	e.material_override = _shader("jet", {"bruit": _bruit, "force": 0.78})
	e.custom_aabb = AABB(Vector3(-16, -1, -16), Vector3(32, 13, 32))
	add_child(e)


func _faire_lumieres() -> void:
	var h: Array[Array] = []
	var coeur := Vector3(0, PlanLac.STATUE_H, 0.6)
	h.append([coeur, 6.4, Color(1.0, 0.46, 0.14) * 0.13])
	h.append([coeur + Vector3(0, -3.6, 1.0), 3.4, Color(1.0, 0.66, 0.62) * 0.46])
	for s: float in [-1.0, 1.0]:
		h.append([coeur + Vector3(2.0 * s, 0.5, 0.3), 2.0, Color(1.0, 0.70, 0.24) * 0.16])
		h.append([Vector3(9.4 * s, 0.9, 0.6), 2.9, Color(1.0, 0.62, 0.86) * 0.40])
		h.append([Vector3(8.6 * s, 1.0, -5.0), 2.8, Color(1.0, 0.62, 0.86) * 0.34])
		h.append([Vector3(8.6 * s, 4.6, -5.0), 2.2, Color(0.80, 0.55, 1.0) * 0.16])
		h.append([Vector3(10.5 * s, 3.4, 0.6), 1.9, Color(0.80, 0.55, 1.0) * 0.14])
	for p in PlanLac.PAPILLONS:
		h.append([(p[0] as Vector3) + Vector3(0, 0, 0.15), p[1] * 0.75, Color(1.0, 0.50, 0.14) * 0.36])
	for p in PlanLac.PAVILLONS:
		h.append([Vector3(p.x, 3.1, p.y), 3.4, Color(1.0, 0.48, 0.16) * 0.16])
	for k in 5:               # la brume dorée de l'horizon, sous le château
		h.append([Vector3(lerpf(20.0, 66.0, k / 4.0), 9.0 + 2.0 * k, -72.0), 15.0, Color(1.0, 0.46, 0.22) * 0.10])
	_faire_halos(h, AABB(Vector3(-40, -2, -90), Vector3(130, 40, 140)))
