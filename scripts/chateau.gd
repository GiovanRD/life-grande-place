class_name Chateau
extends Lieu
## Le Château LIFE, derrière le grand arc de la Grande Place : grand hall, salle du trône, banquet, bibliothèque, chambre
## royale, trésor et jardin d'hiver. Assemble le décor construit par outils/batir.gd (dossier decor_chateau/) et dit où
## l'on marche. Mesures dans plan_chateau.gd.
##
## Pour rester léger, il ne montre que les pièces que la caméra peut voir à travers les portes (voir _regarder_les_pieces).

const MARGE := 0.42                                          # on ne marche pas tout contre les murs
const ETENDUE := AABB(Vector3(-27, -1, -48), Vector3(52, 16, 68))
const CASE := 0.4

var pieces_vues := {}                                        # nom de la pièce -> vrai

var _dans := {}                                              # nom de la pièce -> ses objets à montrer ou cacher
var _routes := AStarGrid2D.new()
var _zones_pres: Array[Rect2] = []
var trone := -1                                              # son numéro parmi les bancs
var _dossier: Array[MeshInstance3D] = []
var _couronne: Node3D
var _couronne_t := 0.0
var _portee := 0.0


func _init() -> void:
	id = "chateau"
	titre = "Château LIFE"
	bienvenue = "au Château LIFE"
	depart = PlanChateau.JOUEUR_DEPART
	lacet = 0.0
	tangage = deg_to_rad(-3.0)
	champ = PlanChateau.CAMERA_CHAMP
	ouverture = Transform3D(Basis.from_euler(Vector3(deg_to_rad(PlanChateau.OUVERTURE_TANGAGE), 0, 0)), PlanChateau.OUVERTURE)
	a_ouverture = true
	reflet_des_gens = 7.0
	economie = 1.5
	passages = {"place": Vector4(PlanChateau.PORTAIL.x, 0.0, PlanChateau.PORTAIL.y, 0.9)}
	promenades = PlanChateau.PROMENADES
	pistes = [Vector4(0.0, 0.0, -4.4, 2.6), Vector4(0.0, 0.0, -9.6, 2.6), Vector4(0.0, 0.0, -14.6, 2.6), Vector4(0.0, 0.0, 9.6, 2.4), Vector4(0.0, 0.0, -32.4, 1.7)]
	_zones_pres = _zones(MARGE)
	_relever_obstacles()
	_tracer_routes()


func _relever_obstacles() -> void:
	for z in PlanChateau.COLONNES_Z:
		for c: float in [-1.0, 1.0]:
			obstacles.append(Vector3(c * PlanChateau.COLONNE_X, z, 0.50))
	for c: float in [-1.0, 1.0]:
		obstacles.append(Vector3(c * PlanChateau.COLONNE_X, -25.6, 0.52))
		obstacles.append(Vector3(c * 3.80, -20.05, 0.52))
		obstacles.append(Vector3(c * 3.55, -25.2, 0.28))
		obstacles.append(Vector3(c * 2.75, -25.35, 0.36))
		for z: float in [6.3, 17.7]:
			obstacles.append(Vector3(c * 6.72, z, 0.34))
	obstacles.append(Vector3(PlanChateau.TRONE.x, PlanChateau.TRONE.y - 0.45, 0.95))
	for a in PlanChateau.ARMURES:
		obstacles.append(Vector3(a.x, a.y, 0.52))
	for v in PlanChateau.VASES:
		obstacles.append(Vector3(v.x * 0.94, v.y + (0.25 if v.y < 10.0 else -0.25), 0.40))
	# Banquet.
	var t := PlanChateau.TABLE
	_barre(Vector2(t.x, t.y), Vector2(t.z, 0), t.w - 0.05)
	for x in PlanChateau.CHAISES_X:
		for c: float in [-1.0, 1.0]:
			_siege_a(Vector2(t.x + x, t.y + c * (t.w + 0.30)), 180.0 if c > 0.0 else 0.0, 0.32)
	for c: float in [-1.0, 1.0]:
		_siege_a(Vector2(t.x + c * (t.z + 0.45), t.y), -90.0 * c, 0.42)
	_barre(Vector2(PlanChateau.BUFFET.x, PlanChateau.BUFFET.y), Vector2(PlanChateau.BUFFET.z, 0), PlanChateau.BUFFET.w + 0.08)
	_barre(Vector2(-24.5, 12.0), Vector2(0, 1.45), 0.60)
	for q: Vector2 in [Vector2(-24.3, 5.7), Vector2(-9.7, 5.7), Vector2(-24.3, 18.3), Vector2(-9.7, 18.3), Vector2(-10.55, -12.6), Vector2(-22.4, -12.6)]:
		obstacles.append(Vector3(q.x, q.y, 0.40))
	# Bibliothèque.
	obstacles.append(Vector3(PlanChateau.GLOBE.x, PlanChateau.GLOBE.y, 0.80))
	var p := PlanChateau.PUPITRE
	_barre(Vector2(p.x, p.y), Vector2(p.z, 0), p.w)
	for c: float in [-1.0, 1.0]:
		_siege_a(Vector2(p.x + c * 0.62, p.y + 0.98), 180.0, 0.30)
	for q in PlanChateau.FAUTEUILS + PlanChateau.BERGERES:
		_siege_a(Vector2(q.x, q.y), q.z, 0.44)
	for q: Vector3 in [Vector3(21.2, 12.0, 0.36), Vector3(13.4, 17.0, 0.34), Vector3(-13.75, -14.2, 0.32), Vector3(-22.4, -20.35, 0.32), Vector3(-22.4, -16.65, 0.32)]:
		obstacles.append(q)
	obstacles.append(Vector3(PlanChateau.ECHELLE.x, PlanChateau.ECHELLE.y + 0.5, 0.34))
	# Chambre.
	var l := PlanChateau.LIT
	for z: float in [-0.62, 0.0, 0.62]:
		_barre(Vector2(l.x - 0.1, l.y + z), Vector2(l.z - 0.5, 0), 0.66)
	vues_des_sieges[bancs.size()] = {"oeil": Vector3(-21.75, 1.86, -18.0), "cible": Vector3(-17.0, 1.10, -18.75), "libre": true}      # du fond du lit, entre les rideaux
	bancs.append(Vector4(l.x + l.z - 0.12, l.y, 90.0, 0.18))
	_barre(Vector2(PlanChateau.COIFFEUSE.x, PlanChateau.COIFFEUSE.y), Vector2(0.62, 0), 0.32)
	_siege_a(PlanChateau.TABOURET, 180.0, 0.28)
	_barre(Vector2(PlanChateau.ARMOIRE.x, PlanChateau.ARMOIRE.y), Vector2(0.8, 0), 0.42)
	_barre(Vector2(-10.45, -16.8), Vector2(0, 1.1), 0.55)
	# Trésor.
	obstacles.append(Vector3(PlanChateau.COURONNE.x, PlanChateau.COURONNE.y, 1.0))
	for q in PlanChateau.TAS:
		obstacles.append(Vector3(q.x, q.y, q.z * 0.92))
	for q in PlanChateau.COFFRES:
		obstacles.append(Vector3(q.x, q.y, 0.56))
	# Jardin.
	obstacles.append(Vector3(PlanChateau.FONTAINE.x, PlanChateau.FONTAINE.y, PlanChateau.FONTAINE_R + 0.15))
	for m in PlanChateau.MASSIFS:
		_barre(Vector2(m.x, m.y), Vector2(maxf(m.z - m.w, 0.0), maxf(m.w - m.z, 0.0)), minf(m.z, m.w) + 0.12)
	for b in PlanChateau.BANCS_JARDIN:
		var d := Vector2(cos(deg_to_rad(b.z)), -sin(deg_to_rad(b.z)))
		_barre(Vector2(b.x, b.y), d * 0.6, 0.30)
		bancs.append(Vector4(b.x, b.y, b.z, 0.0))
	for q: Vector2 in [Vector2(-7.1, -30.2), Vector2(7.1, -30.2), Vector2(-7.1, -43.8), Vector2(7.1, -43.8)]:
		obstacles.append(Vector3(q.x, q.y, 0.36))
	for x: float in [-1.55, 1.55]:
		obstacles.append(Vector3(x, -41.9, 0.40))
	# Le trône, en dernier : on ne s'y assied que si l'on est tout près.
	trone = bancs.size()
	seuls[trone] = true
	vues_des_sieges[trone] = {"oeil": Vector3(0, 3.35, -25.66), "cible": Vector3(0, 1.62, -17.0), "libre": true}      # par-dessus son épaule : la nef et la cour
	bancs.append(Vector4(PlanChateau.TRONE.x, PlanChateau.TRONE.y, 0.0, PlanChateau.ESTRADE_H + 0.16))


## Un obstacle long : des cercles de `r` entre c - demi et c + demi.
func _barre(c: Vector2, demi: Vector2, r: float) -> void:
	var n := maxi(ceili(demi.length() * 2.0 / maxf(r * 0.8, 0.3)), 1)
	for i in n + 1:
		var q := c + demi * (2.0 * i / n - 1.0)
		obstacles.append(Vector3(q.x, q.y, r))
		if demi == Vector2.ZERO:
			return


## Un siège pour une seule personne.
func _siege_a(p: Vector2, angle: float, r: float) -> void:
	obstacles.append(Vector3(p.x, p.y, r))
	seuls[bancs.size()] = true
	bancs.append(Vector4(p.x, p.y, angle, 0.0))


# --- Où l'on marche -----------------------------------------------------------------------------------------------------------------

func sol(p: Vector2) -> float:
	return PlanChateau.sol(p)


## Là où l'on peut poser les pieds : des rectangles qui se touchent.
func _zones(serre: float) -> Array[Rect2]:
	var r: Array[Rect2] = []
	for nom: String in PlanChateau.PIECES:
		if nom == "trone":
			continue
		r.append((PlanChateau.PIECES[nom] as Rect2).grow(-serre))
	var bas := PlanChateau.MARCHES_Z + 0.02
	r.append(_entre(-8.0 + serre, bas, 8.0 - serre, 4.0 - serre))
	for c: float in [-1.0, 1.0]:                        # les bas-côtés, de part et d'autre de l'estrade
		var a := c * (PlanChateau.ESTRADE_X + serre)
		r.append(_entre(minf(a, c * (8.0 - serre)), -26.0 + serre, maxf(a, c * (8.0 - serre)), bas + 0.1))
	var m := PlanChateau.MARCHES_X - serre * 0.8
	r.append(_entre(-m, PlanChateau.ESTRADE_Z - 0.3, m, bas + 0.1))
	r.append(_entre(-PlanChateau.ESTRADE_X + serre * 0.6, -26.0 + serre, PlanChateau.ESTRADE_X - serre * 0.6, PlanChateau.ESTRADE_Z - 0.2))
	for d in PlanChateau.PORTES:
		if float(d[3]) > serre + 0.1:
			r.append(PlanChateau.passage(d, serre + 0.1, -serre * 0.85))
	return r


static func _entre(x0: float, z0: float, x1: float, z1: float) -> Rect2:
	return Rect2(x0, z0, x1 - x0, z1 - z0)


func borner(p: Vector2, marge := 1.0) -> Vector2:
	var zones := _zones_pres if marge <= 1.0 else _zones(MARGE + marge - 1.0)
	var mieux := p
	var d := INF
	for r in zones:
		var q := p.clamp(r.position, r.end)
		var e := q.distance_squared_to(p)
		if e == 0.0:
			return p
		if e < d:
			d = e
			mieux = q
	return mieux


## Le plafond au-dessus d'un point d'une pièce.
func _plafond(piece: String, p: Vector2) -> float:
	var h: float = PlanChateau.HAUTEURS[piece]
	match piece:
		"trone": return PlanChateau.voute(p.x) if absf(p.x) < PlanChateau.VOUTE_R else PlanChateau.BAS_COTE_H
		"hall", "tresor":
			var r: Rect2 = PlanChateau.PIECES[piece]
			var bas := 5.4 if piece == "hall" else 3.2
			var q := ((p - r.get_center()) / (r.size * 0.5)).abs().clampf(0.0, 1.0)
			return bas + (h - bas) * sqrt(maxf(1.0 - pow(minf(q.x, q.y), 2.0), 0.0))
		"jardin": return 4.6 + (h - 4.6) * sqrt(maxf(1.0 - pow(p.x / 9.85, 2.0), 0.0))
	return h


func gene(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	if p.y < sol(q) + 0.12:
		return true
	for nom: String in PlanChateau.PIECES:
		if not (PlanChateau.PIECES[nom] as Rect2).grow(-0.24).has_point(q):
			continue
		if p.y > _plafond(nom, q) - 0.35:
			return true
		match nom:
			"trone":
				for z in PlanChateau.COLONNES_Z:
					if Vector2(absf(q.x), q.y).distance_to(Vector2(PlanChateau.COLONNE_X, z)) < 0.52:
						return true
				if absf(absf(q.x) - PlanChateau.COLONNE_X) < 0.6 and (p.y > 5.6 or q.y < -25.0):
					return true
				if absf(q.x) < PlanChateau.ESTRADE_X + 0.15 and q.y < PlanChateau.ESTRADE_Z + 0.2 and p.y < PlanChateau.ESTRADE_H + 0.15:
					return true
				if absf(q.x) < 2.6 and q.y < -24.1:                   # derrière les ailes du trône
					return true
			"biblio":
				if absf(q.y - 12.0) > 7.0 - 0.62 or absf(q.y - 12.0) > 5.6 and p.y > 3.0 and p.y < 4.7 or q.x < 9.7 and absf(q.y - 12.0) > 1.6:
					return true
			"banquet":
				if q.x < -24.1 and absf(q.y - 12.0) < 1.7 or q.y > 17.7 and absf(q.x + 17.0) < 2.2 and p.y < 1.8:
					return true
			"chambre":
				if q.x < -19.4 and absf(q.y + 18.5) < 1.4 or q.x > -10.6 and absf(q.y + 16.8) < 1.5 or q.y > -13.1 and absf(q.x + 19.4) < 1.2:
					return true
		return false
	for d in PlanChateau.PORTES:
		if PlanChateau.passage(d, 0.3, -0.20).has_point(q):
			return p.y > float(d[5]) + float(d[6]) * 0.62
	return true


func atteignable(p: Vector2) -> bool:
	return borner(p).distance_to(p) < 0.6


func un_coin(alea: RandomNumberGenerator) -> Vector3:
	var noms := PlanChateau.PIECES.keys()
	for essai in 60:
		var r: Rect2 = PlanChateau.PIECES[noms[alea.randi() % noms.size()]]
		var p := r.position + Vector2(alea.randf(), alea.randf()) * r.size
		if degage(p, 0.25) and p.distance_to(Vector2(depart.x, depart.z)) > 4.0:
			return Vector3(p.x, sol(p) + alea.randf_range(1.0, 1.6), p.y)
	return Vector3(0, 1.3, -6.0)


## Une grille de 40 cm : les cases où l'on tient debout. On ouvre les zones, puis on referme autour des obstacles.
func _tracer_routes() -> void:
	_routes.region = Rect2i(-66, -118, 128, 168)
	_routes.cell_size = Vector2(CASE, CASE)
	_routes.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_routes.update()
	_routes.fill_solid_region(_routes.region)
	for r in _zones_pres:
		var a := (r.position / CASE).ceil()
		var b := (r.end / CASE).floor()
		if b.x >= a.x and b.y >= a.y:
			_routes.fill_solid_region(Rect2i(Vector2i(a), Vector2i(b - a) + Vector2i.ONE), false)
	for o in obstacles:
		var r := o.z + 0.34
		for x in range(floori((o.x - r) / CASE), ceili((o.x + r) / CASE) + 1):
			for z in range(floori((o.y - r) / CASE), ceili((o.y + r) / CASE) + 1):
				if _routes.region.has_point(Vector2i(x, z)) and (Vector2(x, z) * CASE).distance_to(Vector2(o.x, o.y)) < r:
					_routes.set_point_solid(Vector2i(x, z))


func _case(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x / CASE), roundi(p.z / CASE))
	var mieux := c
	var d := INF
	for x in range(-4, 5):
		for z in range(-4, 5):
			var q := c + Vector2i(x, z)
			if _routes.region.has_point(q) and not _routes.is_point_solid(q):
				var e := (Vector2(q) * CASE).distance_to(Vector2(p.x, p.z))
				if e < d:
					d = e
					mieux = q
	return mieux


func itineraire(a: Vector3, b: Vector3) -> PackedVector3Array:
	var r := PackedVector3Array()
	var ca := _case(a)
	var cb := _case(b)
	if not _routes.region.has_point(ca) or not _routes.region.has_point(cb) or Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) < 0.9:
		return PackedVector3Array([b])
	var brut := _routes.get_point_path(ca, cb)
	var garde := Vector2(a.x, a.z)
	for i in brut.size():                 # on ne garde que les tournants : la marche est plus naturelle
		if i == brut.size() - 1 or not _voie_libre(garde, brut[i + 1]):
			garde = brut[i]
			r.append(Vector3(garde.x, sol(garde), garde.y))
	var q := borner(Vector2(b.x, b.z))
	r.append(Vector3(q.x, sol(q), q.y))
	return r


func _voie_libre(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.2)
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		var c := Vector2i(roundi(p.x / CASE), roundi(p.y / CASE))
		if not _routes.region.has_point(c) or _routes.is_point_solid(c):
			return false
	return true


# --- Les pièces en vue ---------------------------------------------------------------------------------------------------------------------

func voit(p: Vector3) -> bool:
	return pieces_vues.is_empty() or pieces_vues.has(PlanChateau.piece(Vector2(p.x, p.z), -0.2))


func _process(d: float) -> void:
	_regarder_les_pieces()
	_poser_la_couronne(d)
	var c := get_viewport().get_camera_3d()
	var derriere := c != null and c.global_position.z < PlanChateau.TRONE.y - 0.35 and absf(c.global_position.x) < 2.5 and c.global_position.z > -26.0
	for m in _dossier:                                     # vu de dos, le dossier cacherait qui est assis
		m.layers = 0 if derriere else COUCHE_DECOR
	super(d)


## Depuis la caméra, on regarde à travers les portes : chaque embrasure rétrécit ce qu'on peut voir au-delà.
func _regarder_les_pieces() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var p := Vector2(c.global_position.x, c.global_position.z)
	var ici := PlanChateau.piece(p)
	if ici == "":
		return
	var avant := -c.global_basis.z
	var v := get_viewport().get_visible_rect().size
	var haut := tan(deg_to_rad(c.fov) * 0.5)
	var bas := Vector2(avant.x, avant.z).length() - haut * absf(avant.y)
	var demi := atan(haut * v.x / maxf(v.y, 1.0) / bas) + 0.03 if bas > 0.12 else PI
	var vues := {}
	_voir(ici, "", p, atan2(avant.x, avant.z), -demi, demi, vues, 0)
	for porte in PlanChateau.PORTES:                       # dans une embrasure, on est dans les deux pièces à la fois
		if PlanChateau.passage(porte, 0.05).has_point(p):
			_voir(porte[1] if porte[0] == ici else porte[0], ici, p, atan2(avant.x, avant.z), -demi, demi, vues, 1)
	if vues.keys() == pieces_vues.keys():
		return
	pieces_vues = vues
	for nom: String in _dans:
		for n: Node3D in _dans[nom]:
			n.visible = vues.has(nom)


func _voir(piece: String, venant_de: String, p: Vector2, cap: float, g: float, d: float, vues: Dictionary, fond: int) -> void:
	vues[piece] = true
	if fond > 4:
		return
	for porte in PlanChateau.PORTES:
		if piece != porte[0] and piece != porte[1]:
			continue
		var autre: String = porte[1] if porte[0] == piece else porte[0]
		if autre == venant_de:
			continue
		var r := PlanChateau.passage(porte)
		if r.grow(0.3).has_point(p):
			_voir(autre, piece, p, cap, g, d, vues, fond + 1)
			continue
		# Les deux bords de l'embrasure, à l'entrée puis à la sortie du mur.
		var g2 := g
		var d2 := d
		for k in 2:
			var a: Vector2
			var b: Vector2
			if porte[4] == "z":
				var z := r.position.y if k == 0 else r.end.y
				a = Vector2(r.position.x, z)
				b = Vector2(r.end.x, z)
			else:
				var x := r.position.x if k == 0 else r.end.x
				a = Vector2(x, r.position.y)
				b = Vector2(x, r.end.y)
			var u := wrapf(atan2(a.x - p.x, a.y - p.y) - cap, -PI, PI)
			var w := wrapf(atan2(b.x - p.x, b.y - p.y) - cap, -PI, PI)
			if absf(u - w) > PI:                             # l'embrasure est derrière nous
				g2 = 1.0
				d2 = 0.0
				break
			g2 = maxf(g2, minf(u, w))
			d2 = minf(d2, maxf(u, w))
		if g2 < d2:
			_voir(autre, piece, p, cap, g2, d2, vues, fond + 1)


func _ranger(piece: String, n: Node3D) -> void:
	if not _dans.has(piece):
		_dans[piece] = []
	_dans[piece].append(n)


# --- Décor -------------------------------------------------------------------------------------------------------------------------------------

func _ready() -> void:
	_bruit = load("res://textures/bruit.png")
	_faire_reflet()
	_faire_ciel("ciel_lac", Color(0.98, 0.76, 0.66), 0.86, [
		[Vector3(-2.0, 4.0, 5.0), Color(1.0, 0.74, 0.50), 0.95],
		[Vector3(3.0, 3.0, -5.0), Color(1.0, 0.56, 0.40), 1.05]])
	var poses := _charger("res://decor_chateau/", ["trone_tapis-tapis"], ETENDUE)
	for nom: String in poses:
		if nom != "lueurs":
			_ranger(nom.get_slice("_", 0), poses[nom])
		if nom.begins_with("trone_dossier-"):
			_dossier.append(poses[nom])
	_faire_sols()
	_faire_eau()
	_faire_rayons()
	if poses.has("tresor_couronne-or"):
		_faire_couronne(poses)


## Le sol de chaque pièce, jusqu'au milieu des murs qui l'entourent.
func _faire_sols() -> void:
	var fichier := "res://decor_chateau/lumiere_sol.res"
	var lumiere: Texture2D = load(fichier) if ResourceLoader.exists(fichier) else _uni()
	var genres := {
		"hall": {"image": "dallage", "echelle": 0.25, "poli": 1.0, "gain": 1.0},
		"trone": {"image": "dallage", "echelle": 0.25, "poli": 1.0, "gain": 1.0},
		"banquet": {"image": "parquet", "echelle": 0.4167, "poli": 0.62, "gain": 1.15},
		"biblio": {"image": "parquet", "echelle": 0.4167, "poli": 0.62, "gain": 1.15},
		"chambre": {"image": "parquet", "echelle": 0.4167, "poli": 0.55, "gain": 1.25, "teinte": Color(1.0, 0.86, 0.80)},
		"tresor": {"image": "dallage", "echelle": 0.25, "poli": 0.9, "gain": 0.9, "teinte": Color(0.86, 0.66, 0.62)},
		"jardin": {"image": "travertin", "echelle": 0.30, "biais": 1.0, "poli": 0.45, "gain": 1.0, "teinte": Color(1.0, 0.86, 0.76)},
	}
	for nom: String in PlanChateau.PIECES:
		var r := (PlanChateau.PIECES[nom] as Rect2).grow(1.0)
		var plan := PlaneMesh.new()
		plan.size = r.size
		var e := MeshInstance3D.new()
		e.name = "Sol_" + nom
		e.mesh = plan
		e.position = Vector3(r.get_center().x, 0, r.get_center().y)
		e.layers = COUCHE_SANS_REFLET
		var g: Dictionary = genres[nom].duplicate()
		g["image"] = load("res://textures/%s.png" % g["image"])
		e.material_override = _shader("sol_chateau", g.merged({"lumiere": lumiere, "reflet": reflet.get_texture(), "bruit": _bruit}))
		add_child(e)
		_ranger(nom, e)


func _faire_eau() -> void:
	var c := Vector3(PlanChateau.FONTAINE.x, 0, PlanChateau.FONTAINE.y)
	var r := PlanChateau.FONTAINE_R
	for q: Vector2 in [Vector2(r - 0.22, 0.47), Vector2(0.80, 1.385)]:
		var d := CylinderMesh.new()
		d.top_radius = q.x
		d.bottom_radius = q.x
		d.height = 0.01
		d.cap_bottom = false
		var e := MeshInstance3D.new()
		e.mesh = d
		e.position = c + Vector3(0, q.y, 0)
		e.material_override = _shader("eau", {"bruit": _bruit, "reflet": _bruit, "a_reflet": 0.0, "fond": Color(0.40, 0.32, 0.66), "ecume": 0.30})
		add_child(e)
		_ranger("jardin", e)
	var jets: Array[Array] = []
	for k in 12:                                             # de la vasque au bassin, puis du bassin vers la vasque
		var a := TAU * k / 12.0
		var d := Vector3(sin(a), 0, cos(a))
		var chute := PackedVector3Array()
		var gerbe := PackedVector3Array()
		for i in 9:
			var t := i / 8.0
			chute.append(c + d * (0.88 + 0.26 * t) + Vector3(0, 1.42 - 0.95 * t * t, 0))
			gerbe.append(c + d * lerpf(r - 0.35, 0.62, t) + Vector3(0, 0.50 + 4.0 * 0.92 * t * (1.0 - t) + 0.88 * t, 0))
		jets.append([chute, 0.08, 0.16, Color(0.75, 0, 0)])
		jets.append([gerbe, 0.05, 0.13, Color(0.85, 0, 0)])
	_ranger("jardin", _faire_rubans(jets, _shader("jet", {"bruit": _bruit, "force": 0.85, "pied": Color(1.0, 0.84, 0.72), "cime": Color(0.96, 0.80, 1.0)}), AABB(c - Vector3(3, 0, 3), Vector3(6, 4, 6))))


## La lumière des vitraux : des rayons dans l'air, et leurs couleurs couchées sur le marbre.
func _faire_rayons() -> void:
	var rayon := _shader("faisceau", {"bruit": _bruit, "force": 0.42})
	var ombre := _shader("neon", {"image": load("res://textures/vitrail_royal.png")})
	var fenetres := {
		"trone": [], "banquet": [[Vector3(-21.6, 0, 5), 0.0], [Vector3(-17.0, 0, 5), 0.0], [Vector3(-12.4, 0, 5), 0.0]],
		"biblio": [[Vector3(23, 0, 8.6), -PI * 0.5], [Vector3(23, 0, 12.0), -PI * 0.5], [Vector3(23, 0, 15.4), -PI * 0.5]],
		"chambre": [[Vector3(-18.2, 0, -25), 0.0], [Vector3(-23, 0, -22.6), PI * 0.5], [Vector3(-23, 0, -14.4), PI * 0.5]],
		"hall": [[Vector3(-4.6, 0, 18), PI], [Vector3(4.6, 0, 18), PI]],
	}
	for z in PlanChateau.TRAVEES_Z:
		fenetres["trone"].append([Vector3(8, 0, z), -PI * 0.5])
		fenetres["trone"].append([Vector3(-8, 0, z), PI * 0.5])
	for nom: String in fenetres:
		var rubans: Array[Array] = []
		for q: Array in fenetres[nom]:
			var t := Transform3D(Basis(Vector3.UP, q[1]), q[0])
			for k in 2:
				var haut := Vector3(-0.35 + 0.7 * k, 4.6 - 0.9 * k, -0.2)
				var pts := PackedVector3Array()
				for i in 5:
					pts.append(t * haut.lerp(Vector3(haut.x * 1.5, 0.0, 3.9 + 0.7 * k), i / 4.0))
				rubans.append([pts, 0.42, 0.85, Color(1.0, 0.62, 0.34) if k == 0 else Color(0.92, 0.44, 0.62)])
			var s := MeshInstance3D.new()
			s.mesh = _en_maillage(PackedVector3Array([Vector3(-0.85, 0, 0.7), Vector3(0.85, 0, 0.7), Vector3(1.05, 0, 4.0), Vector3(-1.05, 0, 4.0)]),
				PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]), PackedInt32Array([0, 1, 2, 0, 2, 3]),
				PackedVector2Array([Vector2(0.20, 0), Vector2(0.20, 0), Vector2(0.03, 0), Vector2(0.03, 0)]))
			s.transform = t * Transform3D(Basis.IDENTITY, Vector3(0, 0.021, 0))
			s.material_override = ombre
			s.layers = COUCHE_SANS_REFLET
			add_child(s)
			_ranger(nom, s)
		_ranger(nom, _faire_rubans(rubans, rayon, ETENDUE))


## La couronne qui flotte au-dessus du trône : la même que celle du trésor. Elle descend sur la tête de qui s'y assied.
func _faire_couronne(poses: Dictionary) -> void:
	var chez := Vector3(PlanChateau.COURONNE.x, 1.265, PlanChateau.COURONNE.y)
	var pivot: Node3D = null
	for nom: String in poses:
		if nom.begins_with("tresor_couronne-"):
			var m := MeshInstance3D.new()
			m.mesh = (poses[nom] as MeshInstance3D).mesh
			m.material_override = (poses[nom] as MeshInstance3D).material_override
			if pivot == null:
				pivot = Node3D.new()
				add_child(pivot)
			m.position = -chez
			pivot.add_child(m)
	_couronne = pivot
	_ranger("trone", pivot)


func _poser_la_couronne(d: float) -> void:
	if _couronne == null or not _couronne.visible:
		return
	_couronne_t += d
	var t := Vector3(PlanChateau.TRONE.x, 0, PlanChateau.TRONE.y)
	var but := t + Vector3(0, PlanChateau.ESTRADE_H + 3.05 + 0.05 * sin(_couronne_t * 1.3), -0.46)
	var tourne := Basis(Vector3.UP, wrapf(_couronne_t * 0.5, -PI, PI))
	var portee := false
	if tete_du_trone.is_valid():
		var t0: Transform3D = tete_du_trone.call()
		if t0 != Transform3D.IDENTITY:
			portee = true
			but = t0.origin
			tourne = t0.basis
	_portee = move_toward(_portee, 1.0 if portee else 0.0, d * 0.7)        # posée, elle suit la tête de près
	var suit := 1.0 - exp(-d * lerpf(2.6, 30.0, _portee * _portee))
	_couronne.position = _couronne.position.lerp(but, suit) if _couronne.position != Vector3.ZERO else but
	_couronne.basis = Basis(_couronne.basis.get_rotation_quaternion().slerp(tourne.get_rotation_quaternion(), suit)).scaled(Vector3.ONE * lerpf(1.0, 0.90, _portee))


## Donne la tête de qui est assis sur le trône (l'identité : personne) : Jeu connaît les joueurs, pas le château.
var tete_du_trone := Callable()


func _creer(nom: String) -> ShaderMaterial:
	match nom:
		"marbre": return _pierre("marbre", 0.25, Color(1.0, 0.92, 0.84), 0.30, 0.10, 1.18, 0.72, 0.45)
		"bois_sculpte": return _pierre("planches", 0.5, Color(0.72, 0.40, 0.26), 0.7, 0.22, 1.25)
		"soierie_rose": return _imprime("damas_prune", {"echelle": 0.62, "gain": 1.55, "lueur": 0.08, "lustre": 0.10, "teinte": Color(0.86, 1.0, 1.0)})
		"semis_bas": return _imprime("semis", {"echelle": 0.42, "gain": 0.75, "lueur": 0.16, "lustre": 0.06})
		"velours_prune": return _shader("tissu", {"coeur": Color(0.34, 0.035, 0.155), "bord": Color(0.34, 0.035, 0.155), "travers": 0.02, "soie": 0.60, "gain": 0.95, "creux": Color(0.20, 0.05, 0.14)})
		"soie_or": return _shader("tissu", {"coeur": Color(0.98, 0.68, 0.30), "bord": Color(0.92, 0.54, 0.22), "travers": 0.04, "soie": 0.6})
		"nappe": return _shader("tissu", {"coeur": Color(0.84, 0.76, 0.70), "bord": Color(0.84, 0.76, 0.70), "gain": 0.46, "travers": 0.03, "soie": 0.15})
		"acier": return _shader("metal", {"teinte": Color(0.74, 0.72, 0.80), "creux": Color(0.16, 0.12, 0.18), "eclat": 0.88})
		"miroir": return _shader("metal", {"teinte": Color(0.62, 0.52, 0.72), "creux": Color(0.26, 0.18, 0.32), "eclat": 0.62})
		"cuir": return _shader("metal", {"teinte": Color(0.20, 0.10, 0.10), "creux": Color(0.05, 0.03, 0.035), "eclat": 0.7})
		"cristaux": return _imprime("cristaux", {"lueur": 0.92, "gain": 0.12, "trou": 1.0, "echelle": 1.6, "teinte": Color(1.0, 0.90, 0.76)})
		"cristal_ambre": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.50, 0.16), "force": 1.15, "halo": 0.0})
		"tableaux": return _imprime("tableaux", {"gain": 0.70, "lueur": 0.42})
		"tapisserie": return _imprime("tapisserie", {"gain": 1.10, "lueur": 0.10})
		"tapis_persan": return _imprime("tapis_persan", {"gain": 1.10, "lueur": 0.04})
		"livres": return _imprime("livres", {"gain": 1.8, "lueur": 0.05, "lustre": 0.08})
		"palette": return _imprime("palette", {"gain": 0.70, "lueur": 0.04, "lustre": 0.22})
		"pieces_or": return _imprime("pieces_or", {"gain": 1.05, "lueur": 0.10, "lustre": 0.25})
		"globe": return _imprime("globe", {"gain": 1.05, "lueur": 0.05, "lustre": 0.25})
		"feu": return _shader("feu", {"bruit": _bruit})
		"gravure": return _shader("neon", {"image": load("res://textures/gravure.png")})
		"verriere", "vitrail_royal": return _shader("verre", {"image": load("res://textures/%s.png" % nom), "bruit": _bruit, "force": 1.05, "coeur": Vector2(0.5, 0.48), "halo": 0.40})
		"vitrail": return _shader("verre", {"image": load("res://textures/vitrail.png"), "bruit": _bruit, "force": 1.0, "coeur": Vector2(0.5, 0.85), "halo": 0.5})
		"banniere": return _shader("etoffe", {"image": load("res://textures/banniere.png")})
		"terre": return _pierre("roche", 0.8, Color(0.26, 0.18, 0.2), 0.6, 0.0)
		"tapis":
			var motifs: Array[Vector4] = [Vector4(0.0, 11.8, 1.02, 1.75), Vector4(0.0, -5.4, 1.02, 1.75), Vector4(0.0, -15.4, 1.02, 1.75)]
			return _shader("tapis", {"image": load("res://textures/damas.png"), "neon": load("res://textures/neon.png"), "demi": PlanChateau.TAPIS_DEMI, "motifs": motifs})
		"tronc": return _pierre("roche", 1.6, Color(0.62, 0.40, 0.26), 0.9, 0.05, 1.3)
		"feuillage_lac": return _shader("feuillage", {"image": load("res://textures/feuillage_lac.png"), "gain": 1.15, "teinte": Color(0.96, 0.86, 1.0), "brume": 0.0})
	return super(nom)
