class_name Casino
extends Lieu
## Le Casino LIFE : assemble le décor construit par outils/batir.gd (dossier decor_casino/), son sol en marbre miroir, sa
## cascade, la roue de la fortune et le cylindre de la roulette qui tournent, et dit où l'on peut marcher.

const MARGE := 0.42                        # on ne marche pas tout contre les murs

var roue: Node3D                           # la roue de la fortune tourne autour de son axe z
var cylindre: Node3D                       # celui de la roulette, autour de y
var rouleaux: Array[ShaderMaterial] = []   # un par machine à sous

var _polygones: Array[PackedVector2Array] = []       # vestibule, seuil, couloir
var _routes := AStarGrid2D.new()


func _init() -> void:
	id = "casino"
	titre = "Casino LIFE"
	bienvenue = "au Casino LIFE"
	depart = PlanCasino.JOUEUR_DEPART
	lacet = 0.0
	tangage = deg_to_rad(PlanCasino.CAMERA_TANGAGE)
	champ = PlanCasino.CAMERA_CHAMP
	ouverture = Transform3D(Basis.from_euler(Vector3(tangage, 0, 0)), PlanCasino.CAMERA_DEPART)
	a_ouverture = true
	reflet_des_gens = 6.0                    # le marbre noir est surtout plein de lumières
	economie = 1.8
	passages = {"place": Vector4(PlanCasino.PORTAIL.x, 0.0, PlanCasino.PORTAIL.y, 0.8)}
	promenades = PlanCasino.PROMENADES
	pistes = [Vector4(0.0, 0.0, 0.6, 1.9), Vector4(0.6, 0.0, 14.6, 1.7), Vector4(-3.2, 0.0, 1.0, 1.7), Vector4(0.0, 0.0, -5.6, 1.7), Vector4(2.0, 0.0, 3.6, 1.0)]
	var z := PlanCasino.MUR_FOND
	_polygones = [
		PackedVector2Array([Vector2(-4.6, z + 1.2), Vector2(4.6, z + 1.2), Vector2(4.6, z - 0.9), Vector2(3.6, z - 1.9), Vector2(2.0, PlanCasino.PORTE_Z + 0.4), Vector2(-2.0, PlanCasino.PORTE_Z + 0.4), Vector2(-3.6, z - 1.9), Vector2(-4.6, z - 0.9)]),
		PackedVector2Array([Vector2(-1.55, PlanCasino.PORTE_Z + 1.0), Vector2(1.55, PlanCasino.PORTE_Z + 1.0), Vector2(1.55, PlanCasino.PORTE_Z - 2.6), Vector2(-1.55, PlanCasino.PORTE_Z - 2.6)]),
		PackedVector2Array([Vector2(-1.9, PlanCasino.PORTE_Z - 2.3), Vector2(1.9, PlanCasino.PORTE_Z - 2.3), Vector2(1.9, PlanCasino.COULOIR_Z - 1.0), Vector2(-1.9, PlanCasino.COULOIR_Z - 1.0)]),
	]
	_relever_obstacles()
	_tracer_routes()


func _relever_obstacles() -> void:
	for c in PlanCasino.COLONNES:
		obstacles.append(Vector3(c.x, c.y, 0.66))
	for x: float in [-3.45, 3.45]:
		obstacles.append(Vector3(x, PlanCasino.MUR_FOND - 0.75, 0.55))
	for t in PlanCasino.TABLES:
		var a: float = t["a"]
		var b: float = t["b"]
		for k: float in [-1.0, 0.0, 1.0]:
			var q := PlanCasino.sur_table(t, Vector2(k * (a - b), 0))
			obstacles.append(Vector3(q.x, q.y, b + 0.02))
		if not t.get("debout", false):
			for d: float in t["places"]:
				var q := PlanCasino.autour(t, d)
				obstacles.append(Vector3(q.x, q.y, 0.30))
	for m in PlanCasino.MACHINES:
		obstacles.append(Vector3(m.x, m.y, 0.46))
	var centre := Vector2(7.6, 6.0)
	for p in PlanCasino.courbe(PlanCasino.COMPTOIR, 26):
		obstacles.append(Vector3(p.x + 0.0, p.y, 0.24))
		var d := (centre - p).normalized() * 0.35
		obstacles.append(Vector3(p.x + d.x, p.y + d.y, 0.42))
	for p in PlanCasino.courbe(PlanCasino.ETAGERES, 18):
		obstacles.append(Vector3(p.x, p.y, 0.50))
	for s in PlanCasino.TABOURETS:
		obstacles.append(Vector3(s.x, s.y, 0.24))
	for p in PlanCasino.PLANTES + PlanCasino.DEVANT:
		obstacles.append(Vector3(p[0], p[1], maxf(p[4], 0.4 if p[4] <= 0.0 else 0.0)))
	for l in PlanCasino.LANTERNES:
		obstacles.append(Vector3(l.x, l.y, 0.32 * l.z))
	obstacles.append(Vector3(2.62, 10.1, 0.24))
	obstacles.append(Vector3(1.44, 10.62, 0.12))
	# Canapé, table basse, cascade.
	var c := PlanCasino.CANAPE
	var g := deg_to_rad(c.z)
	var long := Vector2(cos(g), -sin(g))
	var avant := Vector2(sin(g), cos(g))
	var o := Vector2(c.x, c.y)
	for k in 7:
		var q := o + long * lerpf(-1.55, 1.55, k / 6.0) - avant * 0.05
		obstacles.append(Vector3(q.x, q.y, 0.50))
	var table := o + long * 0.1 + avant * 1.25
	obstacles.append(Vector3(table.x, table.y, 0.60))
	obstacles.append(Vector3(PlanCasino.CASCADE.x, PlanCasino.CASCADE.y, 1.9))
	for x: float in [-1.55, 1.55]:
		obstacles.append(Vector3(PlanCasino.PORTAIL.x + x, PlanCasino.PORTAIL.y, 0.40))
	# Où s'asseoir sans jouer : canapé, banquette du salon, tabourets du bar.
	for k in 4:
		var q := o + long * (k - 1.5) * 0.76 + avant * 0.10
		bancs.append(Vector4(q.x, q.y, c.z, 0.0))
	for k in 7:
		var a := lerpf(deg_to_rad(80.0), deg_to_rad(280.0), k / 6.0)
		bancs.append(Vector4(PlanCasino.SALON.x + sin(a) * (PlanCasino.SALON_R - 0.70), PlanCasino.SALON.y + cos(a) * (PlanCasino.SALON_R - 0.70), rad_to_deg(a) + 180.0, 0.0))
	var comptoir := PlanCasino.courbe(PlanCasino.COMPTOIR, 60)
	for s in PlanCasino.TABOURETS:
		var mieux := comptoir[0]
		for q in comptoir:
			if q.distance_to(s) < mieux.distance_to(s):
				mieux = q
		bancs.append(Vector4(s.x, s.y, rad_to_deg(atan2(mieux.x - s.x, mieux.y - s.y)), 0.33))


# --- Où l'on marche ----------------------------------------------------------------------------------------------------------

func _dans_la_salle(p: Vector2, marge: float) -> bool:
	return p.y > PlanCasino.MUR_FOND + marge and PlanCasino.part_salle(p, marge) <= 1.0


func _dans_le_salon(p: Vector2, marge: float) -> bool:
	return p.distance_to(PlanCasino.SALON) <= PlanCasino.SALON_R - marge


func borner(p: Vector2, marge := 1.0) -> Vector2:
	var serre := MARGE + maxf(marge - 1.0, 0.0)
	if _dans_la_salle(p, serre) or _dans_le_salon(p, serre + 0.75):
		return p
	for g in _polygones:
		if Geometry2D.is_point_in_polygon(p, g):
			return p
	# Le point le plus proche de chaque partie ; on garde le meilleur.
	var q := p - PlanCasino.SALLE
	var k := PlanCasino.part_salle(p, serre)
	if k > 1.0:
		q /= k * 1.0001
	var r := PlanCasino.SALLE + q
	r.y = maxf(r.y, PlanCasino.MUR_FOND + serre + 0.001)
	var essais: Array[Vector2] = [r, PlanCasino.SALON + (p - PlanCasino.SALON).limit_length(PlanCasino.SALON_R - serre - 0.751)]
	for g in _polygones:
		for i in g.size():
			essais.append(Geometry2D.get_closest_point_to_segment(p, g[i], g[(i + 1) % g.size()]))
	var mieux := r
	for e in essais:
		if e.distance_squared_to(p) < mieux.distance_squared_to(p):
			mieux = e
	return mieux


func gene(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	if p.y < 0.12:
		return true
	if _dans_la_salle(q, 0.28):
		if p.y > PlanCasino.SOFFITE - 0.25 and PlanCasino.part_salle(q) > 0.70:
			return true
		if q.x > 5.6 and q.y > -0.4 and q.y < 9.6:                       # derrière les bouteilles
			for i in PlanCasino.ETAGERES.size() - 1:
				var a := PlanCasino.ETAGERES[i]
				var b := PlanCasino.ETAGERES[i + 1]
				if (b - a).cross(q - a) < 0.35 * a.distance_to(b) and q.y >= a.y - 0.2 and q.y <= b.y + 0.2:
					return true
		for c in PlanCasino.COLONNES:
			if q.distance_to(c) < 0.62:
				return true
		return false
	if _dans_le_salon(q, 0.35):
		return p.y > PlanCasino.SALON_H - 0.3
	if q.y < PlanCasino.MUR_FOND + 0.3 and q.y > PlanCasino.PORTE_Z:
		return absf(q.x) > lerpf(2.3, 4.7, (q.y - PlanCasino.PORTE_Z) / 3.4) or p.y > 4.4
	if q.y <= PlanCasino.PORTE_Z and q.y > PlanCasino.COULOIR_Z - 1.0:
		return absf(q.x) > 1.9 or p.y > (3.3 if q.y > PlanCasino.PORTE_Z - 0.5 else 3.6)
	return true


func atteignable(p: Vector2) -> bool:
	return borner(p).distance_to(p) < 0.6


func un_coin(alea: RandomNumberGenerator) -> Vector3:
	for essai in 40:
		var p := Vector2(alea.randf_range(-8.0, 8.0), alea.randf_range(-22.0, 18.0))
		if degage(p, 0.25) and p.distance_to(Vector2(depart.x, depart.z)) > 4.0:
			return Vector3(p.x, alea.randf_range(1.0, 1.6), p.y)
	return Vector3(0, 1.3, 1.0)


## Une grille de 40 cm : les cases où l'on tient debout.
func _tracer_routes() -> void:
	_routes.region = Rect2i(-26, -70, 52, 120)
	_routes.cell_size = Vector2(0.4, 0.4)
	_routes.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_routes.update()
	for x in range(-26, 26):
		for z in range(-70, 50):
			var p := Vector2(x, z) * 0.4
			var plein := borner(p).distance_to(p) > 0.02
			for o in obstacles:
				if plein:
					break
				plein = p.distance_to(Vector2(o.x, o.y)) < o.z + 0.34
			_routes.set_point_solid(Vector2i(x, z), plein)


func _case(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x / 0.4), roundi(p.z / 0.4))
	var mieux := c
	var d := INF
	for x in range(-4, 5):
		for z in range(-4, 5):
			var q := c + Vector2i(x, z)
			if _routes.region.has_point(q) and not _routes.is_point_solid(q):
				var e := (Vector2(q) * 0.4).distance_to(Vector2(p.x, p.z))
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
			r.append(Vector3(garde.x, 0, garde.y))
	var q := borner(Vector2(b.x, b.z))
	r.append(Vector3(q.x, 0, q.y))
	return r


func _voie_libre(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.2)
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		var c := Vector2i(roundi(p.x / 0.4), roundi(p.y / 0.4))
		if not _routes.region.has_point(c) or _routes.is_point_solid(c):
			return false
	return true


# --- Décor ----------------------------------------------------------------------------------------------------------------------

func _ready() -> void:
	_bruit = load("res://textures/bruit.png")
	_faire_reflet()
	_faire_ciel("ciel_lac", Color(0.92, 0.62, 0.52), 0.80, [
		[Vector3(-2.0, 4.0, 5.0), Color(1.0, 0.70, 0.44), 0.95],
		[Vector3(3.0, 3.0, -5.0), Color(1.0, 0.52, 0.28), 1.10]])
	var poses := _charger("res://decor_casino/", ["salle-tapis", "tables-jeton"], AABB(Vector3(-12, -1, -29), Vector3(24, 13, 51)))
	var sol_ := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(24, 52)
	sol_.mesh = plan
	sol_.position = Vector3(0, 0, -4.0)
	sol_.name = "Sol"
	sol_.layers = COUCHE_SANS_REFLET
	var incrustes: Array[Vector4] = PlanCasino.INCRUSTES
	sol_.material_override = _shader("sol_casino", {"image": load("res://textures/marbre_noir.png"), "neon": load("res://textures/neon.png"), "reflet": reflet.get_texture(), "bruit": _bruit, "papillons": incrustes})
	add_child(sol_)
	for t in PlanCasino.TABLES:
		var base := Transform3D(Basis(Vector3.UP, PlanCasino.lacet_table(t)), Vector3(t["x"], 0, t["z"]))
		if t["jeu"] == "roue":
			roue = _sur_pivot(poses, "disque-", base * Transform3D(Basis.IDENTITY, Vector3(0, PlanCasino.ROUE_H, 0.05)))
		elif t["jeu"] == "roulette":
			cylindre = _sur_pivot(poses, "cylindre-", base * Transform3D(Basis.IDENTITY, Vector3(PlanCasino.CYLINDRE.x, PlanCasino.TABLE_H + 0.055, PlanCasino.CYLINDRE.y)))
	var chute := _shader("chute", {"bruit": _bruit, "debit": 0.74, "force": 0.95, "vitesse": 0.42, "haut": Color(0.44, 0.34, 1.0), "bas": Color(0.72, 0.52, 1.0)})
	var c := PlanCasino.CASCADE
	_cascade(Vector3(c.x + 0.10, 3.55, c.y + 0.05), 1.5, 3.5, deg_to_rad(38.0), chute)
	_cascade(Vector3(c.x + 0.75, 1.15, c.y + 0.75), 2.2, 1.1, deg_to_rad(38.0), chute)
	_faire_rouleaux()
	_faire_lumieres()


## Les rouleaux des machines à sous : un petit écran de trois sur trois devant chaque machine.
func _faire_rouleaux() -> void:
	var ecran := _en_maillage(PackedVector3Array([Vector3(-0.35, -0.235, 0), Vector3(0.35, -0.235, 0), Vector3(0.35, 0.235, 0), Vector3(-0.35, 0.235, 0)]),
		PackedVector2Array([Vector2(0, 3), Vector2(3, 3), Vector2(3, 0), Vector2(0, 0)]), PackedInt32Array([0, 1, 2, 0, 2, 3]))
	for i in PlanCasino.MACHINES.size():
		var m := PlanCasino.MACHINES[i]
		var matiere := _shader("rouleaux", {"image": load("res://textures/symboles.png"), "bande": PackedInt32Array(Regles.BANDE), "arret": Vector3((i * 7) % 24, (i * 5 + 3) % 24, (i * 11 + 8) % 24)})
		var e := MeshInstance3D.new()
		e.mesh = ecran
		e.material_override = matiere
		e.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(m.z)), Vector3(m.x, 0, m.y)) * Transform3D(Basis.IDENTITY, Vector3(0, 1.462, 0.142))
		add_child(e)
		rouleaux.append(matiere)


## Met les maillages d'une section sur un pivot, pour les faire tourner.
func _sur_pivot(poses: Dictionary, debut: String, t: Transform3D) -> Node3D:
	var p := Node3D.new()
	p.transform = t
	add_child(p)
	for nom: String in poses:
		if nom.begins_with(debut):
			var m: MeshInstance3D = poses[nom]
			m.reparent(p, false)
			m.transform = t.affine_inverse()
	return p


func _creer(nom: String) -> ShaderMaterial:
	match nom:
		"platre": return _pierre("marbre", 0.6, Color(0.86, 0.62, 0.55), 0.25, 0.05, 0.92, 0.8)
		"roche": return _pierre("roche", 0.5, Color(0.52, 0.42, 0.56), 0.9, 0.18, 1.2)
		"marbre": return _pierre("marbre", 0.25, Color(0.96, 0.66, 0.50), 0.5, 0.12, 0.72, 0.5)
		"cuivre": return _shader("metal", {"teinte": Color(0.80, 0.38, 0.17), "creux": Color(0.10, 0.035, 0.02), "eclat": 0.85})
		"cuir": return _shader("metal", {"teinte": Color(0.13, 0.08, 0.08), "creux": Color(0.03, 0.02, 0.025), "eclat": 0.75})
		"bois_verni": return _shader("metal", {"teinte": Color(0.56, 0.22, 0.08), "creux": Color(0.14, 0.05, 0.02), "eclat": 0.85})
		"velours": return _shader("tissu", {"coeur": Color(0.84, 0.32, 0.075), "bord": Color(0.84, 0.32, 0.075), "travers": 0.035, "soie": 0.75, "gain": 0.80})
		"etoffe_or": return _shader("tissu", {"coeur": Color(0.98, 0.66, 0.24), "bord": Color(0.90, 0.50, 0.16), "travers": 0.08, "soie": 0.6})
		"lumiere_violette": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(0.72, 0.42, 1.0), "force": 1.6, "halo": 0.0})
		"lueur_violette": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(0.52, 0.30, 0.95), "force": 0.70, "halo": 0.9, "coeur": Vector2(0.5, 0.75)})
		"boisson_or": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.58, 0.14), "force": 0.95, "halo": 0.4})
		"boisson_rose": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.24, 0.16), "force": 0.95, "halo": 0.4})
		"boisson_verte": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(0.78, 0.86, 0.36), "force": 0.95, "halo": 0.4})
		"cristal": return _imprime("cristaux", {"lueur": 0.92, "gain": 0.12, "trou": 1.0, "echelle": 1.6, "teinte": Color(1.0, 0.90, 0.74)})
		"feutre_blackjack", "feutre_roulette", "feutre_baccara", "feutre_des", "feutre_poker": return _imprime(nom, {"gain": 0.62, "lueur": 0.07, "teinte": Color(0.92, 0.94, 0.86)})
		"roue_fortune": return _imprime(nom, {"gain": 0.34, "lueur": 0.42})
		"cylindre": return _imprime(nom, {"gain": 1.0, "lueur": 0.15, "lustre": 0.3})
		"machine": return _imprime(nom, {"gain": 0.20, "lueur": 0.78})
		"bouteilles": return _imprime(nom, {"gain": 0.35, "lueur": 0.72, "trou": 1.0})
		"nuit": return _imprime("voute", {"gain": 0.0, "lueur": 1.0, "teinte": Color(0.50, 0.58, 1.0)})
		"comptoir": return _imprime("onyx", {"gain": 0.62, "lueur": 0.05, "lustre": 0.55, "echelle": 0.42})
		"onyx": return _shader("onyx", {"image": load("res://textures/onyx.png")})
		"jeton": return _shader("jeton", {})
		"voute": return _shader("voute", {"image": load("res://textures/voute.png"), "bruit": _bruit})
		"banniere": return _shader("etoffe", {"image": load("res://textures/banniere_casino.png")})
		"tapis":
			var motifs: Array[Vector4] = [Vector4(0.0, 3.4, 0.98, 1.70), Vector4(0.0, -5.0, 0.98, 1.70), Vector4(0.0, -14.8, 0.98, 1.6)]
			return _shader("tapis", {"image": load("res://textures/damas.png"), "neon": load("res://textures/neon.png"), "demi": PlanCasino.TAPIS_DEMI, "motifs": motifs})
		"exotique": return _shader("feuillage", {"image": load("res://textures/feuillage_casino.png"), "gain": 1.75, "teinte": Color(0.82, 1.0, 0.50), "brume": 0.0})
		"fleurs": return _shader("feuillage", {"image": load("res://textures/feuillage_casino.png"), "gain": 1.05, "teinte": Color(1.0, 0.92, 1.0), "brume": 0.0})
		"tronc": return _pierre("roche", 1.6, Color(0.62, 0.40, 0.26), 0.9, 0.05, 1.3)
		"feuillage_lac": return _shader("feuillage", {"image": load("res://textures/feuillage_lac.png"), "gain": 1.05, "teinte": Color(0.96, 0.86, 1.0), "brume": 0.0})
	return super(nom)



func _faire_lumieres() -> void:
	var h: Array[Array] = []
	var l := PlanCasino.LUSTRE
	h.append([l + Vector3(0, 1.1, 0), 4.2, Color(1.0, 0.50, 0.18) * 0.20])
	h.append([PlanCasino.ENSEIGNE + Vector3(0, 0, 0.5), 4.6, Color(1.0, 0.44, 0.14) * 0.12])
	h.append([Vector3(0, 3.6, -10.3), 2.2, Color(1.0, 0.50, 0.18) * 0.22])
	h.append([Vector3(PlanCasino.CASCADE.x + 1.1, 0.7, PlanCasino.CASCADE.y + 1.0), 1.7, Color(0.62, 0.44, 1.0) * 0.34])
	h.append([Vector3(PlanCasino.CASCADE.x + 0.7, 2.6, PlanCasino.CASCADE.y + 0.6), 2.2, Color(0.46, 0.28, 1.0) * 0.22])
	h.append([Vector3(2.62, 0.35, 10.1), 0.9, Color(1.0, 0.52, 0.18) * 0.30])
	for n in PlanCasino.NEONS:
		h.append([n[0], float(n[1]) * 0.95, Color(1.0, 0.40, 0.10) * 0.22])
	for t in [0.2, 0.5, 0.8]:
		var p := PlanCasino.courbe(PlanCasino.COMPTOIR, 11)[int(t * 10)]
		h.append([Vector3(p.x, 0.6, p.y), 1.6, Color(1.0, 0.44, 0.14) * 0.16])
	_faire_halos(h, AABB(Vector3(-12, -1, -29), Vector3(24, 13, 51)))
