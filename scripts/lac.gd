class_name Lac
extends LieuEnBandes
## Le Lac au papillon : assemble le décor construit par outils/batir.gd (dossier decor_lac/), son eau, ses jets
## illuminés, ses barques qui se balancent, et dit où l'on peut marcher (PlanLac.bandes).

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
	passages = {"place": Vector4(PlanLac.PORTAIL.x, PlanLac.ALLEE_H, PlanLac.PORTAIL.y, 0.8), "viperia": Vector4(PlanLac.VIPERIA.x, PlanLac.ALLEE_H, PlanLac.VIPERIA.y, 0.7)}
	arrivees = {"viperia": Vector3(-22.9, 27.0, PlanLac.VIPERIA_LACET - 180.0)}      # dos à l'arche, face au lac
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
	for i in PlanLac.PECHE.size():                        # l'enseigne de chaque ponton, le tonneau et les caisses du premier
		var repere := PlanLac.peche(i)
		var g := PlanLac.PECHE_DEMI + PlanLac.PECHE[i].y
		var gros: Array[Vector3] = [Vector3(-PlanLac.PECHE_DEMI - 0.30, 0.35 - PlanLac.PECHE_ARRIERE, 0.16)]
		if i == 0:
			gros.append_array([Vector3(g - 0.42, -1.25, 0.30), Vector3(g - 1.10, -1.35, 0.42)])
		for o in gros:
			var q := repere * Vector3(o.x, 0, o.y)
			obstacles.append(Vector3(q.x, q.z, o.z))
	for x: float in [-1.28, 1.28]:                        # l'arche à la lune
		var a := deg_to_rad(PlanLac.VIPERIA_LACET)
		obstacles.append(Vector3(PlanLac.VIPERIA.x + cos(a) * x, PlanLac.VIPERIA.y - sin(a) * x, 0.36))


# --- Où l'on marche ----------------------------------------------------------------------------------------------------------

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


## Dans un pavillon, on tourne autour de la table.
func _route_de(b: Dictionary) -> PackedVector3Array:
	if b["nom"] != "pavillon":
		return b["points"]
	var c: Vector3 = b["points"][0]
	var pts := PackedVector3Array()
	var v := PlanLac.PAVILLONS[0]
	for q in PlanLac.PAVILLONS:
		if Vector2(q.x, q.y).distance_to(Vector2(c.x, c.z)) < 0.1:
			v = q
	var face := deg_to_rad(v.w)
	for a: float in [180.0, 120.0, 60.0, 0.0]:
		pts.append(c + Vector3(sin(face + deg_to_rad(a)), 0, cos(face + deg_to_rad(a))) * 1.35)
	pts.append(c + Vector3(sin(face), 0, cos(face)) * (v.z - 0.4))
	return pts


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
	add_child(LieuDeNuit.fenetre(Transform3D(Basis(Vector3.UP, deg_to_rad(PlanLac.VIPERIA_LACET)), Vector3(PlanLac.VIPERIA.x, PlanLac.ALLEE_H, PlanLac.VIPERIA.y)), "apercu_viperia", Color(0.72, 0.38, 1.0), 1.25))
	_faire_lumieres()
	_ecrire_enseignes()


## Sous le poisson d'or de chaque ponton : son nom et le niveau conseillé, lisibles depuis l'allée.
func _ecrire_enseignes() -> void:
	for i in PlanLac.PECHE.size():
		var l := Label3D.new()
		l.text = "%s\nniveau %d" % [Poissons.COINS[i]["nom"], Poissons.COINS[i]["niveau"]]
		l.font = Cadre.police()
		l.font_size = 40
		l.line_spacing = -6.0
		l.outline_size = 10
		l.pixel_size = 0.00185
		l.modulate = Color("ffe2ac")
		l.outline_modulate = Color(0.16, 0.06, 0.10, 0.9)
		l.shaded = false
		l.double_sided = false
		l.layers = COUCHE_SANS_REFLET
		l.visibility_range_end = 22.0
		l.transform = PlanLac.peche(i) * Transform3D(Basis(Vector3.UP, PI), Vector3(-PlanLac.PECHE_DEMI + 0.34, PlanLac.PECHE_H + 1.31, 0.35 - PlanLac.PECHE_ARRIERE - 0.032))
		add_child(l)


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
	var de_nuit := LieuDeNuit.creer_de_nuit(nom, _bruit)      # l'arche à la lune vient de la forêt
	if de_nuit and nom in ["herbes", "feuilles"]:
		de_nuit.set_shader_parameter("gain", 1.3)
	return de_nuit if de_nuit else super(nom)


# --- Jets d'eau ---------------------------------------------------------------------------------------------------------------------

func _faire_jets() -> void:
	var r: Array[Array] = []
	for s: float in [-1.0, 1.0]:
		r.append_array(jet_droit(Vector3(8.6 * s, 0.0, -5.0), 9.9, 1.0))
		r.append_array(jet_droit(Vector3(10.5 * s, 0.0, 0.6), 7.2, 1.0))
		r.append_array(jet_droit(Vector3(6.4 * s, 0.0, -8.2), 7.0, 0.6))
		for k in 9:            # gerbes en arc, de l'îlot vers le large
			var a := deg_to_rad(lerpf(38.0, 142.0, k / 8.0))
			var d := Vector3(sin(a) * s, 0, cos(a))
			var de := d * 7.9 + Vector3(0, 0.9, 0)
			var vers := d * (12.0 + 0.5 * sin(k * 2.0))
			var pts := PackedVector3Array()
			for i in 15:
				var t := i / 14.0
				pts.append(de.lerp(vers, t) + Vector3(0, (3.5 + 0.5 * cos(k * 1.7)) * 4.0 * t * (1.0 - t), 0))
			r.append([pts, 0.14, 0.42, Color(1, 0, 0)])
	for k in 13:               # rideau de jets sous le corps du papillon
		var a := TAU * k / 13.0
		var pts := PackedVector3Array()
		var h := 3.4 + 0.8 * sin(k * 2.3)
		for i in 7:
			pts.append(Vector3(sin(a) * (1.9 + 0.3 * i / 6.0), 1.75 + h * i / 6.0, cos(a) * (1.9 + 0.3 * i / 6.0)))
		r.append([pts, 0.26, 0.09, Color(0.85, 0, 0)])
	_faire_rubans(r, _shader("jet", {"bruit": _bruit, "force": 0.78}), AABB(Vector3(-16, -1, -16), Vector3(32, 13, 32))).name = "Jets"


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
	h.append([Vector3(PlanLac.VIPERIA.x, 2.1, PlanLac.VIPERIA.y), 2.6, Color(0.70, 0.30, 1.0) * 0.26])
	for p in PlanLac.PAPILLONS:
		h.append([(p[0] as Vector3) + Vector3(0, 0, 0.15), p[1] * 0.75, Color(1.0, 0.50, 0.14) * 0.36])
	for p in PlanLac.PAVILLONS:
		h.append([Vector3(p.x, 3.1, p.y), 3.4, Color(1.0, 0.48, 0.16) * 0.16])
	for k in 5:               # la brume dorée de l'horizon, sous le château
		h.append([Vector3(lerpf(20.0, 66.0, k / 4.0), 9.0 + 2.0 * k, -72.0), 15.0, Color(1.0, 0.46, 0.22) * 0.10])
	_faire_halos(h, AABB(Vector3(-40, -2, -90), Vector3(130, 40, 140)))
