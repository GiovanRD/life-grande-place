class_name Place
extends Lieu
## La Grande Place : assemble le décor construit par outils/batir.gd, ses matières, les eaux, les papillons d'or,
## le ciel et le reflet du sol. Rien n'est calculé ici, tout est lu dans decor/ et textures/.


func _init() -> void:
	id = "place"
	titre = "Grande Place"
	bienvenue = "sur la Grande Place"
	depart = Plan.JOUEUR_DEPART
	lacet = deg_to_rad(Plan.CAMERA_LACET)
	tangage = deg_to_rad(Plan.CAMERA_TANGAGE)
	champ = Plan.CAMERA_CHAMP
	passages = {"lac": Vector4(Plan.PORTAIL.x, 0, Plan.PORTAIL.y, 0.8), "arcade": Vector4(Plan.ARCADE.x - 0.29, 0, Plan.ARCADE.y - 0.41, 0.9),
		"theatre": Vector4(Plan.THEATRE.x + 0.14, 0, Plan.THEATRE.y - 0.21, 0.9), "viperia": Vector4(Plan.VIPERIA.x, 0, Plan.VIPERIA.y, 0.7),
		"chateau": Vector4(Plan.AXE_PALAIS, Plan.PONT_H, Plan.PONT_Z.x - 1.2, 1.1)}
	var sortie := Plan.porte_viperia() * Vector3(0, 0, 3.0)
	arrivees = {"chateau": Vector3(Plan.AXE_PALAIS, -15.6, 180.0),      # dos au palais, la fontaine devant soi
		"viperia": Vector3(sortie.x, sortie.z, Plan.VIPERIA.z - 180.0)}      # dos à l'arche à la lune
	promenades = Plan.PROMENADES
	for b in Plan.BANCS:
		bancs.append(Vector4(b.x, b.y, b.z, 0))
	pistes = [Vector4(9.2, 0, 4.2, 2.6), Vector4(-7.6, 0, 9.6, 2.6), Vector4(3.4, 0, 14.6, 2.6), Vector4(-9.0, 0, -3.2, 2.2), Vector4(2.0, 0, 21.4, 2.8)]
	_relever_obstacles()


func _relever_obstacles() -> void:
	obstacles.append(Vector3(0, 0, Plan.FONTAINE_MARCHE + 0.55))
	for l in Plan.LAMPES:
		obstacles.append(Vector3(l.x, l.y, 0.42))
	for b in Plan.BANCS:
		var le_long := Vector2(cos(deg_to_rad(b.z)), -sin(deg_to_rad(b.z)))
		for k: float in [-0.75, 0.0, 0.75]:
			obstacles.append(Vector3(b.x + le_long.x * k, b.y + le_long.y * k, 0.45))
	for m: Array in Plan.MASSIFS:
		var a := deg_to_rad(m[4])
		var le_long := Vector2(cos(a), -sin(a))
		var n := maxi(1, int(ceil(m[2] / m[3])))
		for k in n * 2 + 1:
			var d: float = lerpf(-1.0, 1.0, k / (n * 2.0)) * maxf(m[2] - m[3] * 0.8, 0.0)
			obstacles.append(Vector3(m[0] + le_long.x * d, m[1] + le_long.y * d, m[3] + 0.1))
	for a in Plan.ARBRES:
		obstacles.append(Vector3(a.x, a.y, 0.6 * a.z))
	for x: float in [-1.0, 1.0]:
		obstacles.append(Vector3(Plan.PORTAIL.x + 1.55 * x, Plan.PORTAIL.y, 0.4))
	for x: float in [-1.28, 1.28]:                        # l'arche à la lune
		var q := Plan.porte_viperia() * Vector3(x, 0, 0)
		obstacles.append(Vector3(q.x, q.z, 0.36))
	# L'entrée de l'arcade : murs, colonnes, potelets et lanternes.
	var base := Transform2D(-deg_to_rad(Plan.ARCADE.z), Vector2(Plan.ARCADE.x, Plan.ARCADE.y))
	for x: float in [-1.0, 1.0]:
		for o: Vector3 in [Vector3(1.62, 0.0, 0.42), Vector3(1.72, 0.42, 0.40), Vector3(1.22, 1.05, 0.12), Vector3(1.22, 2.05, 0.12), Vector3(1.22, 3.05, 0.12), Vector3(1.95, 1.05, 0.22)]:
			var q := base * Vector2(o.x * x, o.y)
			obstacles.append(Vector3(q.x, q.y, o.z))
	# Celle du théâtre : colonnes et lanternes.
	base = Transform2D(-deg_to_rad(Plan.THEATRE.z), Vector2(Plan.THEATRE.x, Plan.THEATRE.y))
	for x: float in [-1.0, 1.0]:
		for o: Vector3 in [Vector3(1.62, 0.0, 0.50), Vector3(1.60, -0.7, 0.35), Vector3(1.95, 1.25, 0.24)]:
			var q := base * Vector2(o.x * x, o.y)
			obstacles.append(Vector3(q.x, q.y, o.z))


# --- Ce que le joueur demande au lieu -------------------------------------------------------------------------------

## La hauteur du sol : le pont du château est une marche au-dessus de la place.
func sol(p: Vector2) -> float:
	return Plan.PONT_H * smoothstep(Plan.PONT_Z.y + 0.10, Plan.PONT_Z.y - 0.18, p.y) if Plan.sur_le_pont(p, 0.6) else 0.0


func borner(q: Vector2, marge := 1.0) -> Vector2:
	if Plan.sur_le_pont(q, marge - 0.62):
		return q
	if q.y < Plan.PONT_Z.y and absf(q.x - Plan.AXE_PALAIS) < Plan.PONT_DEMI:      # on longe le garde-corps
		return Vector2(clampf(q.x, Plan.AXE_PALAIS - Plan.PONT_DEMI + marge - 0.62, Plan.AXE_PALAIS + Plan.PONT_DEMI - marge + 0.62), maxf(q.y, Plan.PONT_Z.x - 1.6))
	var rz := (Plan.BORD_Z_PALAIS if q.y < 0.0 else Plan.BORD_Z_JARDIN) - marge
	var n := Vector2(q.x / (Plan.BORD_X - marge), q.y / rz)
	if n.length() > 1.0:
		n = n.normalized()
		q = Vector2(n.x * (Plan.BORD_X - marge), n.y * rz)
	return q


func gene(p: Vector3) -> bool:
	if p.y < 0.28:
		return true
	if p.y < 1.9 and Vector2(p.x, p.z).length() < Plan.FONTAINE_BASSIN + 0.5:
		return true
	if Plan.sur_le_pont(Vector2(p.x, p.z), 0.0 if p.z > -21.5 else 0.45):
		return p.y < Plan.PONT_H + 0.3 or (p.z < -21.5 and p.y > 3.9)
	return not Plan.dans_la_place(Vector2(p.x, p.z), -0.4)


func atteignable(p: Vector2) -> bool:
	return Plan.dans_la_place(p, 1.2) or Plan.sur_le_pont(p, 0.5)


func un_coin(alea: RandomNumberGenerator) -> Vector3:
	for essai in 40:
		var p := Vector2(alea.randf_range(-14.0, 14.0), alea.randf_range(-15.0, 26.0))
		if p.length() > 8.2 and Plan.dans_la_place(p, 2.5) and p.distance_to(Vector2(depart.x, depart.z)) > 4.0:
			return Vector3(p.x, alea.randf_range(1.0, 1.5), p.y)
	return Vector3(9.0, 1.2, 3.0)


## Chemin de `a` à `b` qui fait le tour de la fontaine si elle est sur la route.
func itineraire(a: Vector3, b: Vector3) -> PackedVector3Array:
	var r := PackedVector3Array()
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, p, q).length() < 7.4:
		var a0 := p.angle()
		var ecart := wrapf(q.angle() - a0, -PI, PI)
		var n := int(absf(ecart) / 0.3)
		for k in range(1, n):
			var d := Vector2.from_angle(a0 + ecart * k / n) * 8.4
			r.append(Vector3(d.x, 0, d.y))
	r.append(b)
	return r


# --- Décor --------------------------------------------------------------------------------------------------------------------

func _ready() -> void:
	_bruit = load("res://textures/bruit.png")
	_faire_reflet()
	_faire_ciel("ciel", Color(0.66, 0.50, 0.86), 0.75, [
		[Vector3(5.2, 4.2, 7.4), Color(1.0, 0.72, 0.52), 0.9],
		[Vector3(3.0, 3.4, -8.0), Color(1.0, 0.58, 0.26), 1.3]])        # contre-jour doré venu du palais
	_charger("res://decor/", ["collines-feuillage", "collines-colline", "massifs-terre", "place-bois"], AABB(Vector3(-60, -2, -60), Vector3(120, 60, 120)))
	_faire_sol()
	_faire_eaux()
	_faire_papillons(Plan.PAPILLONS)
	add_child(LieuDeNuit.fenetre(Plan.porte_viperia(), "apercu_viperia", Color(0.72, 0.38, 1.0), 1.25))


func _nom_matiere(nom: String, section: String) -> String:
	return nom + ("_loin" if section == "collines" else "")


func _creer(nom: String) -> ShaderMaterial:
	match nom:
		"toit": return _pierre("marbre", 0.25, Color(1.0, 0.98, 0.98), 0.3, 0.15, 1.12, 0.8, 0.6)
		"doree": return _pierre("marbre", 0.5, Color(0.84, 0.70, 0.58), 0.6, 0.2, 0.92, 0.3, 0.3)
		"vasque": return _pierre("marbre", 0.5, Color(0.36, 0.23, 0.22), 0.6, 0.4, 0.75, 0.3)
		"roche": return _pierre("roche", 0.17, Color(1.0, 0.90, 0.98), 1.2, 0.05, 2.0)
		"colline_loin": return _pierre("roche", 0.4, Color(0.30, 0.34, 0.26), 0.4, 0.0)
		"terre": return _pierre("roche", 0.8, Color(0.26, 0.18, 0.2), 0.6, 0.0)
		"ardoise": return _pierre("roche", 0.5, Color(0.40, 0.31, 0.33), 0.5, 0.2)
		"lettre": return _pierre("marbre", 0.5, Color(1.0, 0.84, 0.58), 0.2, 0.2, 1.35)
		"coupole": return _shader("metal", {"teinte": Color(0.92, 0.80, 0.42), "creux": Color(0.34, 0.22, 0.10), "eclat": 1.0})
		"aile": return _shader("verre", {"image": load("res://textures/aile.png"), "bruit": _bruit, "teinte": Color(1.0, 0.72, 0.68), "force": 1.0, "coeur": Vector2(0.55, 0.62), "halo": 0.25})
		"vitrail": return _shader("verre", {"image": load("res://textures/vitrail.png"), "bruit": _bruit, "teinte": Color(1.0, 0.70, 0.54), "force": 0.56, "coeur": Vector2(0.5, 0.42), "halo": 0.45})
		"fleche": return _shader("verre", {"image": load("res://textures/fleche.png"), "bruit": _bruit, "teinte": Color(1.0, 0.62, 0.50), "force": 0.62, "coeur": Vector2(0.5, 0.75), "halo": 0.2})
		"vitre": return _shader("verre", {"image": load("res://textures/fleche.png"), "bruit": _bruit, "force": 1.0, "coeur": Vector2(0.5, 0.9), "halo": 0.7})
		"cristal": return _shader("cristal", {"bruit": _bruit})
		"banniere": return _shader("etoffe", {"image": load("res://textures/banniere.png")})
		"tapis":                                             # celui qui mène au château
			var motifs: Array[Vector4] = [Vector4(Plan.AXE_PALAIS, -18.9, 0.72, 1.05), Vector4(0, 999, 1, 1), Vector4(0, 999, 1, 1)]
			return _shader("tapis", {"image": load("res://textures/damas.png"), "neon": load("res://textures/neon.png"), "demi": 0.95, "motifs": motifs})
		"feuillage": return _shader("feuillage", {"image": load("res://textures/feuillage.png")})
		"feuillage_loin": return _shader("feuillage", {"image": load("res://textures/feuillage.png"), "gain": 1.5, "vent": 0.5, "teinte": Color(0.74, 0.92, 0.62)})
		"champi_pied", "champi_chapeau", "champi_lames", "feuilles", "fleurs_nuit", "herbes", "pierre_usee", "signe":      # l'arche à la lune vient de la forêt
			var de_nuit := LieuDeNuit.creer_de_nuit(nom, _bruit)
			if nom in ["herbes", "feuilles"]:                    # il fait moins sombre ici que là-bas
				de_nuit.set_shader_parameter("gain", 1.15)
				de_nuit.set_shader_parameter("teinte", Color(0.80, 1.0, 0.66))
			return de_nuit
	return super(nom)


func _faire_sol() -> void:
	var m := MeshInstance3D.new()
	m.name = "Sol"
	m.mesh = _disque(96)
	m.layers = COUCHE_SANS_REFLET
	m.material_override = _shader("sol", {"image": load("res://textures/dalles.png"), "relief": load("res://textures/dalles_relief.png"),
		"lumiere": load("res://decor/lumiere_sol.res"), "rosace": load("res://textures/rosace.png"), "reflet": reflet.get_texture()})
	add_child(m)


func _disque(n: int) -> ArrayMesh:
	var v := PackedVector3Array([Vector3.ZERO])
	var idx := PackedInt32Array()
	for i in n:
		var a := TAU * i / n
		var rz := Plan.BORD_Z_PALAIS if cos(a) < 0.0 else Plan.BORD_Z_JARDIN
		v.append(Vector3(sin(a) * Plan.BORD_X, 0, cos(a) * rz))
		idx.append_array([0, 1 + (i + 1) % n, 1 + i])
	return _en_maillage(v, PackedVector2Array(), idx)


# --- Eaux -----------------------------------------------------------------------------------------------------------------

func _faire_eaux() -> void:
	var canal := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(90, 90)
	canal.mesh = plan
	canal.position = Vector3(0, -0.45, 0)
	canal.layers = COUCHE_SANS_REFLET
	canal.material_override = _shader("eau", {"bruit": _bruit, "reflet": reflet.get_texture()})
	add_child(canal)
	var bassin := MeshInstance3D.new()
	var disque := CylinderMesh.new()
	disque.top_radius = Plan.FONTAINE_BASSIN - 0.35
	disque.bottom_radius = disque.top_radius
	disque.height = 0.02
	disque.cap_bottom = false
	bassin.mesh = disque
	bassin.position.y = 1.4
	bassin.material_override = _shader("eau", {"bruit": _bruit, "reflet": _bruit, "a_reflet": 0.0, "fond": Color(0.46, 0.36, 0.78), "ecume": 0.35})
	add_child(bassin)
	# Rideaux des vasques : ils s'écartent en tombant.
	_rideau(2.97, 3.05, 1.42, 1.15, _shader("chute", {"bruit": _bruit, "debit": 0.40, "force": 1.0, "jets": 4.2, "haut": Color(0.80, 0.78, 1.0), "bas": Color(0.96, 0.88, 1.0)}))
	_rideau(1.79, 4.06, 3.08, 0.75, _shader("chute", {"bruit": _bruit, "debit": 0.40, "force": 1.0, "jets": 4.8, "haut": Color(0.80, 0.78, 1.0), "bas": Color(0.96, 0.88, 1.0)}))
	# Cascades : terrasse, puis derrière les viaducs.
	var cascade := _shader("chute", {"bruit": _bruit, "debit": 0.66, "force": 0.85, "vitesse": 0.4, "haut": Color(0.42, 0.48, 0.95), "bas": Color(0.92, 0.80, 1.0)})
	for x: float in [17.0, -16.7]:
		_cascade(Vector3(x, 5.2, Plan.Z_TERRASSE + 0.7), 3.6, 5.7, 0.0, cascade)
	# Ces deux-là se voient dans les arches de gauche depuis l'arrivée ; les autres bordent la promenade.
	_cascade(Vector3(-28.9, 5.0, -15.4), 2.2, 5.6, 0.62, cascade)
	_cascade(Vector3(-25.0, 5.0, -25.4), 2.2, 5.6, 0.45, cascade)
	for points: Array[Vector2] in [Plan.VIADUC_GAUCHE, Plan.VIADUC_DROIT]:
		for t: float in [0.30, 0.56]:
			var v := Plan.viaduc(points, t)
			var p: Vector2 = v[0] + v[1] * 8.2
			_cascade(Vector3(p.x, 6.0, p.y), 2.4, 6.6, atan2(-v[1].x, -v[1].y), cascade)
	_embruns()


func _rideau(r: float, haut: float, bas: float, ecart: float, m: ShaderMaterial) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var nc := 56
	var nh := 8
	for j in nh + 1:
		var t := float(j) / nh
		for i in nc + 1:
			var a := TAU * i / nc
			var rr := r + ecart * sqrt(t) * 0.75
			v.append(Vector3(sin(a) * rr, haut + 0.05 * sin(PI * minf(t * 3.0, 1.0)) - (haut - bas) * t, cos(a) * rr))
			uv.append(Vector2(a * r, t))
	for j in nh:
		for i in nc:
			var k := j * (nc + 1) + i
			idx.append_array([k, k + 1, k + nc + 2, k, k + nc + 2, k + nc + 1])
	var e := MeshInstance3D.new()
	e.mesh = _en_maillage(v, uv, idx)
	e.material_override = m
	add_child(e)


## Brume lumineuse au pied des chutes : quelques grands halos dans la même matière que les ampoules.
func _embruns() -> void:
	var halos: Array[Array] = []
	for k in 12:
		var a := TAU * k / 12.0
		halos.append([Vector3(sin(a) * 4.2, 1.75, cos(a) * 4.2), 1.05, Color(0.95, 0.55, 1.0) * 0.26])
	for k in 8:
		var a := TAU * k / 8.0
		halos.append([Vector3(sin(a) * 2.5, 3.65, cos(a) * 2.5), 0.8, Color(1.0, 0.55, 0.95) * 0.24])
	halos.append([Vector3(0, 2.8, -1.5), 4.4, Color(0.62, 0.30, 0.95) * 0.34])
	halos.append([Vector3(0, 4.4, 0), 2.2, Color(0.95, 0.45, 0.8) * 0.26])
	for p: Array in Plan.PAPILLONS:       # chaque papillon d'or rayonne un peu
		halos.append([(p[0] as Vector3) + Vector3(0, 0, 0.12), p[1] * 0.62, Color(1.0, 0.48, 0.14) * 0.34])
	halos.append([Vector3(Plan.VIPERIA.x, 2.0, Plan.VIPERIA.y), 2.6, Color(0.70, 0.30, 1.0) * 0.26])
	for x: float in [17.0, -16.7]:
		halos.append([Vector3(x, 0.3, Plan.Z_TERRASSE + 1.9), 1.9, Color(0.8, 0.72, 1.0) * 0.28])
	_faire_halos(halos, AABB(Vector3(-25, -2, -30), Vector3(50, 15, 62)))
