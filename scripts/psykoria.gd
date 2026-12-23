class_name Psykoria
extends LieuDeNuit
## Psykoria, le village caché : on n'y entre que par le portail de la Forêt de Vipéria. Assemble le décor construit par
## outils/batir.gd (dossier decor_psykoria/), la spirale de lumière, la source, la vapeur de la cantine et le portail du retour.

const FUMEES: Array[int] = [0, 3]                  # les maisons où l'on a fait du feu


func _init() -> void:
	id = "psykoria"
	titre = "Psykoria"
	bienvenue = "à Psykoria"
	depart = PlanPsykoria.JOUEUR_DEPART
	lacet = 0.0
	tangage = deg_to_rad(1.0)
	champ = 50.0
	ouverture = Transform3D(Basis.from_euler(Vector3(deg_to_rad(PlanPsykoria.VUE_TANGAGE), deg_to_rad(PlanPsykoria.VUE_LACET), 0)), PlanPsykoria.VUE_DEPART)
	a_ouverture = true
	reflet_des_gens = 9.0
	niveau_eau = PlanPsykoria.EAU
	passages = {"viperia": Vector4(PlanPsykoria.PORTAIL.x, PlanPsykoria.PORTAIL_H, PlanPsykoria.PORTAIL.y, 0.80)}
	arrivees = {"viperia": Vector3(PlanPsykoria.JOUEUR_DEPART.x, PlanPsykoria.JOUEUR_DEPART.z, 0.0)}
	promenades = PlanPsykoria.PROMENADES
	bancs = PlanPsykoria.BANCS.duplicate()
	for x: float in [-0.85, 0.0, 0.85]:                                  # les tabourets de la cantine, tournés vers le comptoir
		var p := PlanPsykoria._de_la_cantine(Vector2(x, 0.82))
		seuls[bancs.size()] = true
		bancs.append(Vector4(p.x, p.y, PlanPsykoria.CANTINE_LACET + 180.0, 0.05))
	pistes = [Vector4(0, 0.06, 0, 2.6), Vector4(-1.6, 0.06, 1.2, 1.9), Vector4(1.8, 0.06, -1.0, 1.9), Vector4(0, 0.05, 11.6, 1.6)]
	_bandes = PlanPsykoria.bandes()
	_relever_obstacles()
	_tracer_routes(1.5)


func _relever_obstacles() -> void:
	for m in PlanPsykoria.MAISONS:
		obstacles.append(Vector3((m["ou"] as Vector2).x, (m["ou"] as Vector2).y, PlanPsykoria.MUR_R * float(m["t"]) + 0.12))
	for x in 7:                                                           # le comptoir
		var p := PlanPsykoria._de_la_cantine(Vector2(lerpf(-1.35, 1.35, x / 6.0), 0.0))
		obstacles.append(Vector3(p.x, p.y, 0.40))
	for i in bancs.size():
		var b := bancs[i]
		var axe := Vector2(cos(deg_to_rad(b.z)), -sin(deg_to_rad(b.z)))
		for k: float in ([0.0] if seuls.has(i) else [-0.55, 0.0, 0.55]):
			obstacles.append(Vector3(b.x + axe.x * k, b.y + axe.y * k, 0.20 if seuls.has(i) else 0.30))
	obstacles.append(Vector3(PlanPsykoria.ARBRES_ENLACES.x, PlanPsykoria.ARBRES_ENLACES.y, 1.25))
	for k: float in [-1.28, 1.28]:
		obstacles.append(Vector3(PlanPsykoria.PORTAIL.x + k, PlanPsykoria.PORTAIL.y, 0.44))


func gene(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	for m in PlanPsykoria.MAISONS:
		var d := q.distance_to(m["ou"])
		var t: float = m["t"]
		if d < PlanPsykoria.MUR_R * t + 0.25 or (d < 2.75 * t and p.y > float(m["murs"]) * t - 0.35):
			return true
	return p.y < maxf(PlanPsykoria.terrain(q), PlanPsykoria.EAU) + 0.30


func un_coin(alea: RandomNumberGenerator) -> Vector3:
	for essai in 30:
		var b := _bandes[alea.randi() % _bandes.size()]
		var pts: PackedVector3Array = b["points"]
		var p := pts[alea.randi() % pts.size()] + Vector3(alea.randf_range(-0.6, 0.6), 0, alea.randf_range(-0.6, 0.6))
		if p.distance_to(depart) > 4.0:
			return p + Vector3(0, alea.randf_range(1.0, 1.4), 0)
	return Vector3(0, 1.2, 0)


# --- Décor -------------------------------------------------------------------------------------------------------------------------

func _ready() -> void:
	_bruit = load("res://textures/bruit_nuit.png")
	_faire_reflet()
	_faire_ciel("ciel_psykoria", Color(0.46, 0.36, 0.66), 0.70, [
		[Vector3(3.0, 3.1, -9.0), Color(0.86, 0.74, 1.0), 1.10],
		[Vector3(-3.0, 2.6, 6.0), Color(0.98, 0.60, 0.86), 0.62]])
	_charger("res://decor_psykoria/", ["sol-humus", "feuillage-herbes", "fleurs-lys", "sol-pave"], etendue)
	_faire_lune(PlanPsykoria.vers_lune(), 7.5)
	var eau := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = PlanPsykoria.ETANG_R * 2.5
	eau.mesh = plan
	eau.name = "Source"
	eau.position = Vector3(PlanPsykoria.ETANG.x, PlanPsykoria.EAU, PlanPsykoria.ETANG.y)
	eau.layers = COUCHE_SANS_REFLET
	eau.material_override = _shader("mare", {"bruit": _bruit, "reflet": reflet.get_texture(), "remous": 0.6})
	add_child(eau)
	_cascade(Vector3(PlanPsykoria.SOURCE.x, 0.50, PlanPsykoria.SOURCE.z - 0.02), 0.46, 0.62, 0.0, _shader("chute_nuit", {"bruit": _bruit, "hauteur": 0.62}))
	var feux: Array[Vector4] = []
	for b in ChantierPsykoriaPlaces.bougies():
		feux.append(Vector4(b.x, b.y + b.w - 0.015, b.z, 0.062))
	_faire_flammes(feux)
	_faire_lucioles(PlanPsykoria.lucioles(), [Color(1.0, 0.62, 0.16), Color(0.25, 0.95, 1.0), Color(1.0, 0.36, 0.85)] as Array[Color])
	_faire_portail(Transform3D(Basis(Vector3.UP, PI), Vector3(PlanPsykoria.PORTAIL.x, PlanPsykoria.PORTAIL_H, PlanPsykoria.PORTAIL.y)))
	var marmite := PlanPsykoria._de_la_cantine(Vector2(-0.72, -0.06))
	_faire_fumee(Vector3(marmite.x, 1.38, marmite.y), Vector2(0.34, 0.95), Color(1.0, 0.78, 0.62), 0.42)
	for i in FUMEES:
		var m := PlanPsykoria.MAISONS[i]
		var c := ChantierPsykoriaPlaces.cheminee(m)
		_faire_fumee(c, Vector2(0.62, 2.4), m["lueur"], 0.34)
	_faire_lumieres()


func _faire_fumee(ou: Vector3, taille: Vector2, teinte: Color, force: float) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in 9:
		for i in 5:
			v.append(ou)
			uv.append(Vector2(i * 0.5 - 1.0, j / 8.0))
			uv2.append(taille)
	for j in 8:
		for i in 4:
			var o := j * 5 + i
			idx.append_array([o, o + 1, o + 6, o, o + 6, o + 5])
	var e := MeshInstance3D.new()
	e.mesh = _en_maillage(v, uv, idx, uv2)
	e.material_override = _shader("fumee", {"bruit": _bruit, "teinte": teinte, "clair": teinte.lerp(Color.WHITE, 0.6), "force": force})
	e.custom_aabb = AABB(ou - Vector3(1.5, 0.2, 1.5), Vector3(3, 4, 3))
	add_child(e)


func _faire_lumieres() -> void:
	var h: Array[Array] = []
	h.append([Vector3(0, 0.35, 0), 4.6, Color(0.62, 0.26, 1.0) * 0.16])
	for m in PlanPsykoria.MAISONS:
		var q := PlanPsykoria.seuil(m)
		h.append([Vector3(q.x, 1.5, q.y), 2.0, Color(1.0, 0.52, 0.20) * 0.20])
		h.append([Vector3((m["ou"] as Vector2).x, float(m["murs"]) * float(m["t"]) + 0.6, (m["ou"] as Vector2).y), 3.6 * float(m["t"]), (m["lueur"] as Color) * 0.13])
	for g: Array in PlanPsykoria.GEANTS:
		h.append([Vector3(g[0], PlanPsykoria.terrain(Vector2(g[0], g[1])) + float(g[2]) * 0.9, g[1]), float(g[3]) * 0.95, (Color(0.12, 0.75, 0.85) if g[4] == 0 else Color(0.95, 0.24, 0.72)) * 0.15])
	h.append([Vector3(PlanPsykoria.CANTINE.x, 1.6, PlanPsykoria.CANTINE.y), 2.3, Color(1.0, 0.48, 0.22) * 0.22])
	h.append([Vector3(-1.22, 2.98, -12.8), 1.5, Color(1.0, 0.36, 0.80) * 0.26])
	h.append([Vector3(1.22, 2.98, -12.8), 1.5, Color(0.20, 0.88, 1.0) * 0.26])
	h.append([Vector3(PlanPsykoria.PORTAIL.x, 1.6, PlanPsykoria.PORTAIL.y), 2.6, Color(0.74, 0.26, 1.0) * 0.26])
	h.append([Vector3(-9.0, 5.0, -26.0), 11.0, Color(0.20, 0.46, 0.85) * 0.18])
	h.append([Vector3(9.0, 6.0, -26.0), 11.0, Color(0.70, 0.24, 0.85) * 0.20])
	_faire_halos(h, etendue)


# --- Matières ------------------------------------------------------------------------------------------------------------------------

func _nom_matiere(nom: String, section: String) -> String:
	if nom == "ecorce" and section not in ["arbres", "cantine"]:
		return "ecorce_foret"
	return "pierre_ruine" if nom == "pierre_usee" and section == "porte" else nom


func _creer(nom: String) -> ShaderMaterial:
	match nom:
		"spirale": return _shader("spirale", {"image": load("res://textures/pave_ancien.png"), "bruit": _bruit})
		"mur_champi": return _moussu("pierre_usee", 0.34, Color(0.92, 0.76, 0.86), {"mousse": 0.35, "seuil": 1.05, "gain": 2.1, "force_relief": 0.6})
		"chapeau_rose": return _shader("chapeau", {"bruit": _bruit, "sombre": Color(0.34, 0.04, 0.26), "vif": Color(1.0, 0.30, 0.72)})
		"chapeau_bleu": return _shader("chapeau", {"bruit": _bruit, "sombre": Color(0.03, 0.20, 0.34), "vif": Color(0.16, 0.86, 1.0)})
		"chapeau_or": return _shader("chapeau", {"bruit": _bruit, "sombre": Color(0.36, 0.12, 0.04), "vif": Color(1.0, 0.62, 0.18)})
		"chapeau_violet": return _shader("chapeau", {"bruit": _bruit, "sombre": Color(0.14, 0.05, 0.36), "vif": Color(0.66, 0.38, 1.0)})
		"lames_rose": return _lames(Color(0.86, 0.16, 0.58), Color(1.0, 0.74, 0.92))
		"lames_bleu": return _lames(Color(0.06, 0.62, 0.80), Color(0.70, 1.0, 1.0))
		"lames_or": return _lames(Color(0.90, 0.42, 0.12), Color(1.0, 0.86, 0.62))
		"lames_violet": return _lames(Color(0.46, 0.22, 0.90), Color(0.88, 0.76, 1.0))
		"rosee_pied": return _shader("champignon", {"bruit": _bruit, "teinte": Color(0.66, 0.14, 0.52), "clair": Color(1.0, 0.70, 0.94), "force": 0.72})
		"rosee_chapeau": return _shader("champignon", {"bruit": _bruit, "teinte": Color(0.92, 0.20, 0.66), "clair": Color(1.0, 0.78, 0.96), "force": 0.95})
		"rosee_lames": return _shader("champignon", {"bruit": _bruit, "teinte": Color(0.92, 0.20, 0.66), "clair": Color(1.0, 0.80, 0.96), "stries": 60.0, "force": 1.0})
		"vitre_rose": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.40, 0.80), "force": 0.72, "halo": 0.9})
		"vitre_bleue": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(0.30, 0.88, 1.0), "force": 0.72, "halo": 0.9})
		"lampion_rouge": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.30, 0.14), "force": 0.80, "halo": 0.7})
		"porte": return _moussu("ecorce", 1.5, Color(0.78, 0.44, 0.40), {"mousse": 0.0, "gain": 1.9})
		"planche": return _moussu("ecorce", 1.1, Color(0.92, 0.62, 0.48), {"mousse": 0.0, "gain": 1.8})
		"toile_rouge": return _shader("tissu", {"coeur": Color(0.62, 0.08, 0.20), "bord": Color(0.62, 0.08, 0.20), "travers": 0.20, "gain": 1.3, "soie": 0.3})
		"toile_creme": return _shader("tissu", {"coeur": Color(0.94, 0.80, 0.68), "bord": Color(0.94, 0.80, 0.68), "travers": 0.20, "gain": 1.2, "soie": 0.3})
		"faience": return _shader("metal", {"teinte": Color(0.90, 0.92, 1.0), "creux": Color(0.26, 0.24, 0.42), "eclat": 0.75})
		"bouillon": return _shader("tissu", {"coeur": Color(1.0, 0.58, 0.22), "bord": Color(0.86, 0.36, 0.10), "travers": 0.25, "gain": 1.2})
		"enseigne_ajjumma", "plaque_ajju_nia": return _imprime(nom, {"lueur": 0.62, "gain": 0.9})
		"fleurs_bleues": return _shader("feuillage", {"image": load("res://textures/feuillage_viperia.png"), "gain": 2.2, "teinte": Color(0.30, 2.30, 1.40), "garde": 0.0})
		"fleurs_roses": return _shader("feuillage", {"image": load("res://textures/feuillage_viperia.png"), "gain": 2.3, "teinte": Color(1.75, 0.92, 1.05), "garde": 0.0})
		"geant_bleu": return _shader("chapeau", {"bruit": _bruit, "sombre": Color(0.02, 0.30, 0.42), "vif": Color(0.18, 0.88, 0.95), "lueur": 0.62})
		"geant_rose": return _shader("chapeau", {"bruit": _bruit, "sombre": Color(0.42, 0.05, 0.32), "vif": Color(1.0, 0.36, 0.76), "lueur": 0.62})
	return super(nom)


func _lames(teinte: Color, clair: Color) -> ShaderMaterial:
	return _shader("champignon", {"bruit": _bruit, "teinte": teinte, "clair": clair, "stries": 48.0, "force": 0.82})
