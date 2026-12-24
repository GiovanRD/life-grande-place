class_name Arcade
extends Lieu
## L'Arcade LIFE : assemble le décor construit par outils/batir.gd (dossier decor_arcade/), son allée en marbre miroir et les panneaux
## de scores, et dit où l'on peut marcher. Ce qui bouge dans les jeux est posé par AuArcade.

const MARGE := 0.42                        # on ne marche pas tout contre les murs

## Une grille de 20 cm : jusqu'où montent les meubles, pour que la caméra n'y entre pas.
const MAILLE := 0.2
const GRILLE := Rect2i(-51, -71, 102, 172)

var palmares: Palmares

var _routes := AStarGrid2D.new()
var _hauteurs := PackedFloat32Array()


func _init() -> void:
	id = "arcade"
	titre = "Arcade LIFE"
	bienvenue = "à l'Arcade LIFE"
	depart = PlanArcade.JOUEUR_DEPART
	lacet = 0.0
	tangage = deg_to_rad(PlanArcade.CAMERA_TANGAGE)
	champ = PlanArcade.CAMERA_CHAMP
	ouverture = Transform3D(Basis.from_euler(Vector3(tangage, 0, 0)), PlanArcade.CAMERA_DEPART)
	a_ouverture = true
	reflet_des_gens = 6.0                    # le marbre noir est surtout plein de lumières
	economie = 1.8
	repos_du_reflet = 20
	passages = {"place": Vector4(PlanArcade.PORTAIL.x, 0.0, PlanArcade.PORTAIL.y, 0.8)}
	promenades = PlanArcade.PROMENADES
	pistes = [Vector4(0.0, 0.0, 5.0, 1.8), Vector4(0.0, 0.0, 13.8, 2.0), Vector4(0.0, 0.0, 1.6, 1.8), Vector4(0.0, 0.0, -9.6, 1.6), Vector4(-4.4, 0.0, 15.2, 1.7)]
	_relever_obstacles()
	_relever_hauteurs()
	_tracer_routes()


func _relever_obstacles() -> void:
	for c in PlanArcade.PILIERS:
		obstacles.append(Vector3(c.x, c.y, 0.30))
	for i in PlanArcade.BORNES.size():
		obstacles.append_array(JeuxArcade.emprise(i))
	var w := PlanArcade.CLOISON
	for k in 9:
		obstacles.append(Vector3(lerpf(w.y + 0.15, w.z - 0.10, k / 8.0), w.x, 0.20))
	var centre := PlanArcade.COMPTOIR_CENTRE
	for p in PlanArcade.courbe(PlanArcade.COMPTOIR, 26):
		obstacles.append(Vector3(p.x, p.y, 0.24))
		var d := (centre - p).normalized() * 0.35
		obstacles.append(Vector3(p.x + d.x, p.y + d.y, 0.42))
	for p in PlanArcade.courbe(PlanArcade.ETAGERES, 18):
		obstacles.append(Vector3(p.x, p.y, 0.50))
	for p in PlanArcade.PLANTES:
		obstacles.append(Vector3(p[0], p[1], p[4]))
	for l in PlanArcade.LANTERNES:
		obstacles.append(Vector3(l.x, l.y, 0.32 * l.z))
	# Canapé et table basse.
	var c := PlanArcade.CANAPE
	var g := deg_to_rad(c.z)
	var long := Vector2(cos(g), -sin(g))
	var avant := Vector2(sin(g), cos(g))
	var o := Vector2(c.x, c.y)
	for k in 7:
		var q := o + long * lerpf(-1.55, 1.55, k / 6.0) - avant * 0.05
		obstacles.append(Vector3(q.x, q.y, 0.50))
	var table := o + long * 0.1 + avant * 1.25
	obstacles.append(Vector3(table.x, table.y, 0.60))
	for x: float in [-1.55, 1.55]:
		obstacles.append(Vector3(PlanArcade.PORTAIL.x + x, PlanArcade.PORTAIL.y, 0.40))
	for k in 4:                                # où s'asseoir sans jouer
		var q := o + long * (k - 1.5) * 0.76 + avant * 0.10
		bancs.append(Vector4(q.x, q.y, c.z, 0.0))


## Jusqu'où montent les bornes, les stands, le comptoir et ses étagères.
func _relever_hauteurs() -> void:
	_hauteurs.resize(GRILLE.size.x * GRILLE.size.y)
	_hauteurs.fill(0.0)
	for i in PlanArcade.BORNES.size():
		var f := JeuxArcade.fiche(PlanArcade.BORNES[i][0])
		var c: Vector3 = f["corps"]
		var t := PlanArcade.borne(i)
		var haut: float = f["haut"]
		_couvrir(t, Rect2(-c.x, c.y, c.x * 2.0, c.z - c.y), haut)
	for p in PlanArcade.courbe(PlanArcade.ETAGERES, 40):
		_couvrir(Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y)), Rect2(-0.4, -0.4, 0.8, 0.8), 3.7)
	for p in PlanArcade.courbe(PlanArcade.COMPTOIR, 40):
		_couvrir(Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y)), Rect2(-0.3, -0.3, 0.6, 0.6), 1.35)
	var w := PlanArcade.CLOISON
	_couvrir(Transform3D.IDENTITY, Rect2(w.y, w.x - 0.15, w.z - w.y, 0.3), PlanArcade.CLOISON_H)
	for p in PlanArcade.PILIERS:
		_couvrir(Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y)), Rect2(-0.25, -0.25, 0.5, 0.5), 9.0)


func _couvrir(t: Transform3D, r: Rect2, haut: float) -> void:
	var nx := ceili(r.size.x / 0.1)
	var nz := ceili(r.size.y / 0.1)
	for i in nx + 1:
		for k in nz + 1:
			var q := t * Vector3(r.position.x + r.size.x * i / nx, 0, r.position.y + r.size.y * k / nz)
			var c := Vector2i(roundi(q.x / MAILLE), roundi(q.z / MAILLE))
			if GRILLE.has_point(c):
				var n := (c.y - GRILLE.position.y) * GRILLE.size.x + c.x - GRILLE.position.x
				_hauteurs[n] = maxf(_hauteurs[n], haut)


# --- Où l'on marche ----------------------------------------------------------------------------------------------------------

func borner(p: Vector2, marge := 1.0) -> Vector2:
	var serre := MARGE + maxf(marge - 1.0, 0.0)
	if PlanArcade.au_mur(p) >= serre:
		return p
	var q := Vector2(clampf(p.x, -PlanArcade.DEMI + serre, PlanArcade.DEMI - serre), clampf(p.y, PlanArcade.FOND + serre, PlanArcade.ENTREE - serre))
	var manque := serre - PlanArcade.au_mur(q)                              # un angle coupé : on glisse le long
	if manque > 0.001:
		var milieu := (PlanArcade.FOND + PlanArcade.ENTREE) * 0.5
		q -= Vector2(signf(q.x), signf(q.y - milieu)) * 0.7071 * manque
	return q


func gene(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	if p.y < 0.12 or PlanArcade.au_mur(q) < 0.28 or p.y > PlanArcade.plafond(q) - 0.25:
		return true
	var c := Vector2i(roundi(p.x / MAILLE), roundi(p.z / MAILLE))
	return GRILLE.has_point(c) and p.y < _hauteurs[(c.y - GRILLE.position.y) * GRILLE.size.x + c.x - GRILLE.position.x] + 0.10


func atteignable(p: Vector2) -> bool:
	return borner(p).distance_to(p) < 0.6


func un_coin(alea: RandomNumberGenerator) -> Vector3:
	for essai in 40:
		var p := Vector2(alea.randf_range(-8.5, 8.5), alea.randf_range(-12.5, 18.0))
		if degage(p, 0.25) and p.distance_to(Vector2(depart.x, depart.z)) > 4.0:
			return Vector3(p.x, alea.randf_range(1.0, 1.6), p.y)
	return Vector3(0, 1.3, 1.0)


## Une grille de 40 cm : les cases où l'on tient debout.
func _tracer_routes() -> void:
	_routes.region = Rect2i(-26, -36, 52, 87)
	_routes.cell_size = Vector2(0.4, 0.4)
	_routes.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_routes.update()
	for x in range(-26, 26):
		for z in range(-36, 51):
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
	var etendue := AABB(Vector3(-11, -1, -15), Vector3(22, 9, 36))
	_charger("res://decor_arcade/", ["sol-moquette"], etendue)
	var sol_ := MeshInstance3D.new()
	sol_.mesh = _marbre()
	sol_.name = "Sol"
	sol_.layers = COUCHE_SANS_REFLET
	var incrustes: Array[Vector4] = PlanArcade.INCRUSTES
	sol_.material_override = _shader("sol_arcade", {"image": load("res://textures/marbre_noir.png"), "neon": load("res://textures/neon.png"), "reflet": reflet.get_texture(), "bruit": _bruit, "papillons": incrustes})
	add_child(sol_)
	palmares = Palmares.new()
	add_child(palmares)
	_faire_lumieres(etendue)


## Le marbre miroir : l'allée, et l'entrée d'un mur à l'autre.
static func _marbre() -> ArrayMesh:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	var a := PlanArcade.ALLEE
	for r: Rect2 in [Rect2(-a, PlanArcade.FOND, a * 2.0, PlanArcade.SEUIL - PlanArcade.FOND), Rect2(-PlanArcade.DEMI, PlanArcade.SEUIL, PlanArcade.DEMI * 2.0, PlanArcade.ENTREE - PlanArcade.SEUIL)]:
		var o := v.size()
		for q: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			v.append(Vector3(q.x, 0, q.y))
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	return _en_maillage(v, PackedVector2Array(), idx)


func _creer(nom: String) -> ShaderMaterial:
	match nom:
		"marbre": return _pierre("marbre", 0.25, Color(0.96, 0.66, 0.50), 0.5, 0.12, 0.72, 0.5)
		"cuir": return _shader("metal", {"teinte": Color(0.13, 0.08, 0.08), "creux": Color(0.03, 0.02, 0.025), "eclat": 0.75})
		"bois_verni": return _shader("metal", {"teinte": Color(0.56, 0.22, 0.08), "creux": Color(0.14, 0.05, 0.02), "eclat": 0.85})
		"etoffe_or": return _shader("tissu", {"coeur": Color(0.98, 0.66, 0.24), "bord": Color(0.90, 0.50, 0.16), "travers": 0.08, "soie": 0.6})
		"lumiere_violette": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(0.72, 0.42, 1.0), "force": 1.6, "halo": 0.0})
		"lueur_violette": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(0.52, 0.30, 0.95), "force": 0.70, "halo": 0.9, "coeur": Vector2(0.5, 0.75)})
		"cristal": return _imprime("cristaux", {"lueur": 0.92, "gain": 0.12, "trou": 1.0, "echelle": 1.6, "teinte": Color(1.0, 0.90, 0.74)})
		"bornes": return _imprime(nom, {"gain": 0.05, "lueur": 0.96})
		"decor_jeux": return _imprime(nom, {"gain": 0.16, "lueur": 0.84})
		"tube_rose": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.34, 0.66), "force": 1.05, "halo": 0.0})
		"tube_bleu": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(0.36, 0.72, 1.0), "force": 1.05, "halo": 0.0})
		"tube_vert": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(0.40, 1.0, 0.62), "force": 1.0, "halo": 0.0})
		"flippers": return _imprime(nom, {"gain": 0.10, "lueur": 0.90})
		"enseignes_jeux": return _imprime(nom, {"gain": 0.0, "lueur": 1.10, "trou": 1.0})
		"piste": return _imprime(nom, {"gain": 0.55, "lueur": 0.30, "lustre": 0.5})
		"glace": return _imprime(nom, {"gain": 0.10, "lueur": 0.86})
		"coque": return _shader("metal", {"teinte": Color(0.62, 0.20, 0.80), "creux": Color(0.20, 0.06, 0.30), "eclat": 0.75})
		"coque_noire": return _shader("metal", {"teinte": Color(0.24, 0.12, 0.32), "creux": Color(0.065, 0.03, 0.10), "eclat": 0.85})
		"vitre": return _shader("vitre_borne", {})
		"peluches": return _imprime("lots", {"gain": 0.55, "lueur": 0.52, "trou": 1.0})
		"comptoir": return _imprime("onyx", {"gain": 0.62, "lueur": 0.05, "lustre": 0.55, "echelle": 0.42})
		"moquette": return _imprime("moquette", {"gain": 0.95, "lueur": 0.42, "echelle": 0.30})
		"mur_violet": return _pierre("marbre_noir", 0.24, Color(0.74, 0.44, 1.0), 0.2, 0.34, 2.5)
		"plafond": return _pierre("marbre_noir", 0.24, Color(0.62, 0.44, 0.95), 0.1, 0.10, 1.5)
		"ciel_nef": return _shader("ciel_nef", {"image": load("res://textures/voute.png"), "bruit": _bruit})
		"neons_salle": return _shader("neon", {"image": load("res://textures/neons_salle.png")})
		"exotique": return _shader("feuillage", {"image": load("res://textures/feuillage_exotique.png"), "gain": 1.75, "teinte": Color(0.82, 1.0, 0.50), "brume": 0.0})
		"fleurs": return _shader("feuillage", {"image": load("res://textures/feuillage_exotique.png"), "gain": 1.05, "teinte": Color(1.0, 0.92, 1.0), "brume": 0.0})
		"tronc": return _pierre("roche", 1.6, Color(0.62, 0.40, 0.26), 0.9, 0.05, 1.3)
		"feuillage_lac": return _shader("feuillage", {"image": load("res://textures/feuillage_lac.png"), "gain": 1.05, "teinte": Color(0.96, 0.86, 1.0), "brume": 0.0})
	return super(nom)



func _faire_lumieres(etendue: AABB) -> void:
	var h: Array[Array] = []
	h.append([PlanArcade.ENSEIGNE + Vector3(0, 0, 0.5), 4.2, Color(1.0, 0.44, 0.14) * 0.12])
	var g := PlanArcade.BORNES[PlanArcade.ou_est("hockey")]
	h.append([Vector3(g[1], 1.3, g[2]), 2.6, Color(0.42, 0.62, 1.0) * 0.16])
	h.append([PlanArcade.RECORDS + Vector3(0, 0, 0.8), 4.4, Color(0.80, 0.36, 1.0) * 0.16])
	for x: float in [-2.35, 2.35]:
		h.append([Vector3(x, 1.6, -12.4), 2.0, Color(1.0, 0.30, 0.62) * 0.18])
	for i in PlanArcade.ARCHES.size():
		h.append([Vector3(0, 6.2, PlanArcade.ARCHES[i]), 3.4, [Color(1.0, 0.30, 0.64), Color(1.0, 0.56, 0.20), Color(0.34, 0.58, 1.0)][i % 3] * 0.13])
	for z: float in [5.6, 0.0, -4.6]:                       # l'air coloré au-dessus des rangées
		h.append([Vector3(-6.0, 2.6, z), 3.4, Color(0.50, 0.26, 1.0) * 0.12])
		h.append([Vector3(6.0, 2.6, z - 1.5), 3.4, Color(1.0, 0.30, 0.60) * 0.10])
	for t in [0.2, 0.5, 0.8]:
		var p := PlanArcade.courbe(PlanArcade.COMPTOIR, 11)[int(t * 10)]
		h.append([Vector3(p.x, 0.6, p.y), 1.6, Color(1.0, 0.44, 0.70) * 0.16])
	_faire_halos(h, etendue)
