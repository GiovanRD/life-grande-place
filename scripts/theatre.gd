class_name Theatre
extends LieuEnBandes
## Le Théâtre des Ailes : assemble le décor construit par outils/batir.gd (dossier decor_theatre/), ses bassins, ses jets
## et ses cascades, les faisceaux de la scène, et dit où l'on peut marcher (PlanTheatre.bandes).

const ETENDUE := AABB(Vector3(-110, -4, -110), Vector3(220, 60, 220))
const AILES := 0.84                              # la lumière des ailes de vitrail au repos

var orchestre: Array[InstrumentVivant] = []        # les huit instruments, dans l'ordre d'Instruments

var _faisceaux: Array[ShaderMaterial] = []       # projecteurs du haut, puis ceux du sol
var _papillon: ShaderMaterial                    # celui du rideau
var _ailes: ShaderMaterial
var _elan := 0.0                                 # monte à chaque temps fort, retombe aussitôt
var _spectacle := 0.0                            # 0 : la scène attend ; 1 : on joue
var _joue := false


func _init() -> void:
	id = "theatre"
	titre = "Théâtre des Ailes"
	bienvenue = "au Théâtre des Ailes"
	depart = PlanTheatre.JOUEUR_DEPART
	lacet = 0.0
	tangage = deg_to_rad(PlanTheatre.CAMERA_TANGAGE)
	champ = PlanTheatre.CAMERA_CHAMP
	ouverture = Transform3D(Basis.from_euler(Vector3(tangage, 0, 0)), PlanTheatre.CAMERA_DEPART)
	a_ouverture = true
	reflet_des_gens = 0.0                        # seuls les bassins reflètent, et personne n'y marche
	economie = 1.5
	passages = {"place": Vector4(PlanTheatre.PORTAIL.x, 0.0, PlanTheatre.PORTAIL.y, 0.8)}
	promenades = PlanTheatre.PROMENADES
	pistes = [Vector4(0.0, PlanTheatre.AVANT_H, 0.0, 2.2), Vector4(-2.5, 0.0, 14.9, 1.3), Vector4(-3.4, 0.0, 20.0, 1.3), Vector4(0.7, 0.0, 6.3, 1.4), Vector4(-4.6, 0.0, 2.6, 1.0)]
	_bandes = PlanTheatre.bandes()
	_relever_obstacles()
	_relever_sieges()
	_tracer_routes(1.15)


func _relever_obstacles() -> void:
	for l in PlanTheatre.LANTERNES:
		obstacles.append(Vector3(l.x, l.y, 0.26 * l.z))
	for a in PlanTheatre.ARBRES:
		obstacles.append(Vector3(a.x, a.y, 0.36 * a.z))
	for x: float in [-1.55, 1.55]:
		var d := Vector2(cos(PI - 0.1), -sin(PI - 0.1)) * x
		obstacles.append(Vector3(PlanTheatre.PORTAIL.x + d.x, PlanTheatre.PORTAIL.y + d.y, 0.40))
	# Le bord de la scène, hors des marches ; colonnes, enceintes et retours dessus.
	for c: float in [-1.0, 1.0]:
		for k in 8:
			var x := c * lerpf(2.25, 6.4, k / 7.0)
			_barrer(Vector2(x, PlanTheatre.bord_avant(x) + 0.22), 0.30)
		_barrer(Vector2(c * PlanTheatre.COLONNES_X, 0.0), 0.85)
		_barrer(Vector2(c * 5.0, -0.75), 0.45)
		_barrer(Vector2(c * 2.45, 2.38), 0.28)
	for i in Instruments.TOUS.size():                      # sur la scène : les instruments
		for g: Vector3 in Instruments.TOUS[i]["genes"]:
			var q := Instruments.pose(i) * Vector3(g.x, 0, g.y)
			obstacles.append(Vector3(q.x, q.z, g.z))
	# Le croissant de fleurs du rond, et le massif de droite.
	for k in 11:
		var p := PlanTheatre.polaire(lerpf(-84.0, -20.0, k / 10.0), PlanTheatre.AVANT_R + 0.68)
		obstacles.append(Vector3(p.x, p.y, 0.32))
	for q: Vector3 in [Vector3(3.75, -0.2, 0.7), Vector3(3.95, 1.0, 1.25), Vector3(4.1, 2.6, 1.45), Vector3(4.2, 4.2, 1.45), Vector3(4.5, 5.6, 1.35)]:
		obstacles.append(q)


func _barrer(p: Vector2, r: float) -> void:
	var q := PlanTheatre.en_scene(Vector3(p.x, 0, p.y))
	obstacles.append(Vector3(q.x, q.z, r))


func _relever_sieges() -> void:
	for k in PlanTheatre.RANGS:
		var r := PlanTheatre.rang_r(k)
		var marge := rad_to_deg((PlanTheatre.ESCALIER_DEMI + 0.45) / r)
		for moitie in 2:
			var a := PlanTheatre.RANG_DEBUT[k] - rad_to_deg(1.5 / r) if moitie == 0 else PlanTheatre.ESCALIER - marge
			var fin := PlanTheatre.ESCALIER + marge if moitie == 0 else PlanTheatre.RANG_FIN + rad_to_deg(0.5 / r)
			while a > fin:
				var p := PlanTheatre.polaire(a, r + 0.12)
				bancs.append(Vector4(p.x, p.y, a + 180.0, PlanTheatre.gradin(a, r - 0.2)))
				a -= rad_to_deg(0.95 / r)


# --- Où l'on marche ----------------------------------------------------------------------------------------------------------

## On n'enjambe pas un dossier : seuls les passages, le rond et la terrasse relient les rangs.
func _relier(a: Dictionary, b: Dictionary) -> bool:
	return not (a["nom"] == "rang" and b["nom"] in ["rang", "terrasse"]) and not (a["nom"] == "scene" and b["nom"] in ["avant", "rond"]) and not (b["nom"] == "scene" and a["nom"] in ["avant", "rond"])


func gene(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	var s := PlanTheatre.vers_scene(q)
	if absf(s.x) < PlanTheatre.SCENE_DEMI and s.y > PlanTheatre.SCENE_ARRIERE and s.y < PlanTheatre.bord_avant(s.x):
		if p.y < PlanTheatre.SCENE_H + 0.3:
			return true
		return s.y < 0.1 and (absf(s.x) > 4.75 or p.y > 4.9 or s.y < PlanTheatre.RIDEAU_Z + 0.35)
	if s.y > -4.2 and s.y < -3.2 and absf(s.x) < 5.4 and p.y < 5.8:
		return true
	var d := rad_to_deg(atan2(q.x, q.y))
	var r := q.length()
	if d < -2.0 and d > PlanTheatre.RANG_FIN and r > PlanTheatre.RANG_R and r < 12.9:
		return p.y < PlanTheatre.gradin(d, r) + PlanTheatre.DOSSIER_H + 0.18
	for a in PlanTheatre.ARBRES:
		if q.distance_to(Vector2(a.x, a.y)) < 0.34 * a.z:
			return true
	return p.y < maxf(PlanTheatre.terrain(q), 0.0) + 0.32


func un_coin(alea: RandomNumberGenerator) -> Vector3:
	for essai in 30:
		var b := _bandes[alea.randi() % _bandes.size()]
		if b["nom"] in ["avant", "marches", "scene"]:
			continue
		var pts: PackedVector3Array = b["points"]
		var p := pts[alea.randi() % pts.size()]
		if p.distance_to(depart) > 5.0 and p.length() > 3.4:
			return p + Vector3(0, alea.randf_range(1.0, 1.5), 0)
	return Vector3(-4.6, 1.3, 2.6)


# --- Décor ----------------------------------------------------------------------------------------------------------------------

func _ready() -> void:
	_bruit = load("res://textures/bruit.png")
	_faire_reflet()
	_faire_ciel("ciel_theatre", Color(0.80, 0.56, 0.46), 0.78, [
		[Vector3(-3.0, 2.6, 5.0), Color(1.0, 0.64, 0.38), 0.95],
		[Vector3(4.0, 3.2, -5.0), Color(1.0, 0.48, 0.30), 1.20]])
	_charger("res://decor_theatre/", ["sol-herbe", "sol-opus", "gradins-opus", "devant-flore", "devant-pivoine", "jardin-gravure"], ETENDUE)
	var eau := _shader("lac", {"bruit": _bruit, "reflet": reflet.get_texture(), "calme": 0.55, "fond": Color(0.16, 0.12, 0.24)})
	for b in PlanTheatre.BASSINS:
		var e := MeshInstance3D.new()
		var plan := PlaneMesh.new()
		plan.size = Vector2(b.z, b.w) * 2.06
		e.mesh = plan
		e.position = Vector3(b.x, PlanTheatre.EAU, b.y)
		e.layers = COUCHE_SANS_REFLET
		e.material_override = eau
		add_child(e)
	var chute := _shader("chute", {"bruit": _bruit, "debit": 0.72, "force": 0.95, "vitesse": 0.42, "haut": Color(0.62, 0.42, 1.0), "bas": Color(0.72, 0.36, 1.0)})
	for c: Array in PlanTheatre.CASCADES:
		_cascade(Vector3(c[0], c[2], c[1]), c[4], c[2] - c[3], deg_to_rad(c[5]), chute)
	var jets: Array[Array] = []
	for j in PlanTheatre.JETS:
		jets.append_array(jet_droit(Vector3(j.x, PlanTheatre.EAU, j.y), j.z, 1.0, 0.42 * j.w))
	_faire_rubans(jets, _shader("jet", {"bruit": _bruit, "force": 1.5, "pied": Color(1.0, 0.80, 0.52), "cime": Color(1.0, 0.86, 0.88)}), AABB(Vector3(-12, -1, -16), Vector3(26, 6, 26)))
	_faire_papillons([[PlanTheatre.en_scene(Vector3(0.05, 6.45, 0.55)), 2.0, PlanTheatre.SCENE_LACET, 0.0], [Vector3(-14.7, 3.95, -5.0), 1.95, 52.0, 0.0], [Vector3(-3.9, 3.55, 25.0), 1.5, 174.0, 0.0]])
	_faire_faisceaux()
	_faire_lumieres()
	for i in Instruments.TOUS.size():
		var v := InstrumentVivant.creer(i, _matiere("instrument"), _matiere("papillon_fond"))
		orchestre.append(v)
		add_child(v)


func _creer(nom: String) -> ShaderMaterial:
	match nom:
		"instrument": return _shader("instrument", {"bruit": _bruit})
		"gradin": return _pierre("travertin", 0.333, Color(1.0, 0.86, 0.72), 1.0, 0.05, 0.98, 0.0, 0.42)
		"scene": return _pierre("travertin", 0.333, Color(1.0, 0.80, 0.60), 0.9, 0.08, 0.95, 0.0, 0.2)
		"estrade": return _shader("estrade", {"image": load("res://textures/travertin.png"), "bruit": _bruit, "vers_scene": Projection(PlanTheatre.pose_scene().affine_inverse()), "rideau": Vector2(PlanTheatre.RIDEAU_Z, PlanTheatre.SCENE_H)})
		"marbre": return _pierre("marbre", 0.25, Color(1.0, 0.82, 0.62), 0.5, 0.12, 1.06, 0.6, 0.22)
		"opus": return _pierre("opus", 0.285, Color(1.0, 0.93, 0.84), 1.6, 0.16, 1.30, 0.0, 0.25)
		"herbe": return _pierre("roche", 0.9, Color(0.36, 0.42, 0.16), 0.9, 0.0, 1.85)
		"galet": return _pierre("roche", 0.80, Color(0.86, 0.86, 0.72), 2.0, 0.0, 1.25, 0.0, 0.35)
		"ecorce": return _pierre("roche", 1.3, Color(0.66, 0.54, 0.44), 1.6, 0.02, 1.35, 0.0, 0.3)
		"bois_sombre": return _pierre("roche", 1.4, Color(0.42, 0.24, 0.16), 0.5, 0.10, 1.2)
		"sombre": return _pierre("roche", 0.6, Color(0.10, 0.07, 0.08), 0.3, 0.0, 0.8, 0.5)
		"enceinte": return _shader("metal", {"teinte": Color(0.17, 0.13, 0.15), "creux": Color(0.05, 0.04, 0.05), "eclat": 0.75})
		"aile_scene":
			_ailes = super(nom)
			return _ailes
		"gravure": return _shader("neon", {"image": load("res://textures/gravure.png")})
		"papillon_fond":
			_papillon = super(nom)
			return _papillon
		"etoffe_prune": return _shader("tissu", {"coeur": Color(0.26, 0.05, 0.24), "bord": Color(0.26, 0.05, 0.24), "travers": 0.02, "soie": 0.35, "gain": 0.95})
		"etoffe_brodee": return _shader("tissu", {"coeur": Color(0.44, 0.18, 0.34), "bord": Color(0.30, 0.08, 0.26), "travers": 0.03, "soie": 0.4, "gain": 0.95})
		"voile": return _shader("tissu", {"coeur": Color(0.98, 0.74, 0.54), "bord": Color(0.98, 0.70, 0.50), "travers": 0.20, "gain": 0.55, "soie": 0.05, "vent": 0.8})
		"pivoine": return _shader("tissu", {"coeur": Color(0.98, 0.84, 0.82), "bord": Color(1.0, 0.97, 0.98), "travers": 0.14, "gain": 1.6, "soie": 0.05})
		"petale_violet": return _shader("tissu", {"coeur": Color(0.30, 0.06, 0.44), "bord": Color(0.52, 0.18, 0.80), "travers": 0.07, "gain": 1.2})
		"etamine": return _shader("tissu", {"coeur": Color(1.0, 0.72, 0.20), "bord": Color(1.0, 0.62, 0.14), "travers": 0.35})
		"banniere": return _shader("etoffe", {"image": load("res://textures/banniere_theatre.png")})
		"flore": return _shader("feuillage", {"image": load("res://textures/feuillage_theatre.png"), "gain": 1.22, "teinte": Color(1.0, 0.94, 0.94), "brume": 0.0})
		"feuillage_lac": return _shader("feuillage", {"image": load("res://textures/feuillage_lac.png"), "gain": 1.35, "teinte": Color(0.94, 0.80, 1.0), "brume": 0.0})
		"verdure": return _shader("feuillage", {"image": load("res://textures/feuillage_lac.png"), "gain": 1.55, "teinte": Color(0.90, 0.92, 0.50), "brume": 0.10})
	return super(nom)


# --- Lumières de scène ---------------------------------------------------------------------------------------------------------------

func _faire_faisceaux() -> void:
	var haut: Array[Array] = []
	var hauts := PlanTheatre.projecteurs_haut()
	for i in hauts.size():
		var p := hauts[i]
		var bout := Vector3(p.x * 0.80 + 0.25 * sin(i * 2.1), 1.1, PlanTheatre.RIDEAU_Z + 1.2)
		haut.append([PackedVector3Array([PlanTheatre.en_scene(p), PlanTheatre.en_scene(p.lerp(bout, 0.5)), PlanTheatre.en_scene(bout)]), 0.05, 0.95, Color(1.0, 0.52, 0.17) * 0.80])
	var bas: Array[Array] = []
	for i in 8:
		var p := PlanTheatre.projecteur_bas(i) + Vector3(0, 0.16, 0.04)
		var bout := p + Vector3(0.35 * sin(i * 1.7), 2.1, -0.15)
		bas.append([PackedVector3Array([PlanTheatre.en_scene(p), PlanTheatre.en_scene(p.lerp(bout, 0.5)), PlanTheatre.en_scene(bout)]), 0.05, 0.85, (Color(1.0, 0.42, 0.14) if i in [1, 4, 6] else Color(0.62, 0.22, 1.0)) * 0.95])
	for liste: Array[Array] in [haut, bas]:
		var m := _shader("faisceau", {"bruit": _bruit})
		_faire_rubans(liste, m, AABB(Vector3(-6, 0, -14), Vector3(18, 8, 16)))
		_faisceaux.append(m)


## Un temps de la musique : les lumières bondissent, d'autant plus que le temps est fort (0 à 1).
func battre(force: float) -> void:
	_elan = maxf(_elan, force)


## La scène s'anime quand on y joue.
func animer_scene(oui: bool) -> void:
	_joue = oui


func _process(d: float) -> void:
	super(d)
	if _spectacle <= 0.0 and not _joue and _elan <= 0.0:
		return
	_spectacle = move_toward(_spectacle, 1.0 if _joue else 0.0, d * 0.8)
	_elan = move_toward(_elan, 0.0, d * 2.6)
	_faisceaux[0].set_shader_parameter("force", 1.0 + 0.25 * _spectacle + 0.9 * _elan)
	_faisceaux[1].set_shader_parameter("force", 1.0 + 0.40 * _spectacle + 1.1 * _elan)
	for m in _faisceaux:
		m.set_shader_parameter("danse", _spectacle)
	_ailes.set_shader_parameter("force", AILES + 0.10 * _spectacle + 0.26 * _elan)


func _faire_lumieres() -> void:
	var h: Array[Array] = []
	var en := func(x: float, y: float, z: float) -> Vector3: return PlanTheatre.en_scene(Vector3(x, y, z))
	h.append([en.call(0.4, 3.5, -2.8), 3.6, Color(1.0, 0.44, 0.16) * 0.34])
	h.append([en.call(0.0, 1.0, 0.0), 4.4, Color(1.0, 0.52, 0.20) * 0.12])
	h.append([en.call(0.0, 6.45, 0.8), 1.7, Color(1.0, 0.56, 0.18) * 0.34])
	for s: float in [-1.0, 1.0]:
		h.append([en.call(4.4 * s, 7.6, 0.9), 3.0, Color(1.0, 0.36, 0.42) * 0.10])
		h.append([en.call(6.1 * s, 1.7, 0.9), 1.5, Color(1.0, 0.56, 0.22) * 0.30])
	for i in 8:
		var p := PlanTheatre.projecteur_bas(i)
		h.append([en.call(p.x, p.y + 0.25, p.z + 0.2), 0.75, (Color(1.0, 0.48, 0.18) if i in [1, 4, 6] else Color(0.60, 0.24, 1.0)) * 0.42])
	for p in PlanTheatre.projecteurs_haut():
		h.append([en.call(p.x, p.y, p.z + 0.15), 0.55, Color(1.0, 0.62, 0.28) * 0.5])
	for j in PlanTheatre.JETS:
		h.append([Vector3(j.x, 0.35, j.y), 1.0 * j.w, Color(1.0, 0.66, 0.40) * 0.42])
	for c: Array in PlanTheatre.CASCADES:
		var a := deg_to_rad(c[5])
		h.append([Vector3(c[0] + sin(a), float(c[3]) + 0.25, c[1] + cos(a)), 1.0 + 0.4 * float(c[4]), Color(0.62, 0.30, 1.0) * 0.42])
	for l in PlanTheatre.LANTERNES:
		h.append([Vector3(l.x, PlanTheatre.terrain(Vector2(l.x, l.y)) + 0.34 * l.z, l.y), 1.25 * l.z, Color(1.0, 0.50, 0.16) * 0.26])
	h.append([Vector3(PlanTheatre.COLONNES[0].x + 0.8, PlanTheatre.COLONNES[0].z + 1.2, PlanTheatre.COLONNES[0].y + 0.9), 2.0, Color(1.0, 0.54, 0.20) * 0.30])
	for k in 5:                # l'or du couchant entre les troncs
		h.append([Vector3(-22.0 + 7.0 * k, 5.0 + 0.8 * k, -34.0), 11.0, Color(1.0, 0.44, 0.20) * 0.13])
	_faire_halos(h, ETENDUE)
