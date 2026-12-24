class_name Viperia
extends LieuDeNuit
## La Forêt de Vipéria : assemble le décor construit par outils/batir.gd (dossier decor_viperia/), l'eau noire de la mare, les
## cascades, la vapeur du chaudron, la lune, les lucioles, et dit où l'on peut marcher (PlanViperia.bandes).
##
## Le chaudron lui-même (ingrédients, effets) est joué par AuChaudron ; ici, on règle seulement sa couleur et son bouillon.

const ETENDUE := AABB(Vector3(-70, -6, -70), Vector3(140, 50, 140))

var vapeur: ShaderMaterial
var potion: ShaderMaterial


func _init() -> void:
	id = "viperia"
	titre = "Forêt de Vipéria"
	bienvenue = "dans la Forêt de Vipéria"
	depart = PlanViperia.JOUEUR_DEPART
	lacet = 0.0
	tangage = deg_to_rad(PlanViperia.CAMERA_TANGAGE)
	champ = PlanViperia.CAMERA_CHAMP
	ouverture = Transform3D(Basis.from_euler(Vector3(tangage, 0, 0)), PlanViperia.CAMERA_DEPART)
	a_ouverture = true
	reflet_des_gens = 9.0
	niveau_eau = PlanViperia.EAU
	etendue = ETENDUE
	var face := Vector2(sin(deg_to_rad(PlanViperia.PORTAIL_LACET)), cos(deg_to_rad(PlanViperia.PORTAIL_LACET)))
	var seuil := PlanViperia.PORTAIL + face * 0.25
	passages = {
		"place": Vector4(PlanViperia.PORTE_PLACE.x, 0.10, PlanViperia.PORTE_PLACE.y, 0.75),
		"psykoria": Vector4(seuil.x, PlanViperia.PORTAIL_H, seuil.y, 0.80),
	}
	var devant := PlanViperia.PORTAIL + face * 2.3
	arrivees = {
		"place": Vector3(PlanViperia.PORTE_PLACE.x + 0.45, PlanViperia.PORTE_PLACE.y - 2.0, PlanViperia.PORTE_PLACE_LACET - 180.0),
		"psykoria": Vector3(devant.x, devant.y, PlanViperia.PORTAIL_LACET - 180.0),
	}
	promenades = PlanViperia.PROMENADES
	bancs = PlanViperia.BANCS.duplicate()
	pistes = [Vector4(-0.85, 0.05, 8.3, 1.9), Vector4(-2.3, 0.0, -1.5, 1.2), Vector4(-12.6, 1.24, -4.7, 1.5), Vector4(2.2, 2.35, -10.3, 1.0)]
	_bandes = PlanViperia.bandes()
	_relever_obstacles()
	_tracer_routes(1.5)


func _relever_obstacles() -> void:
	obstacles.append(Vector3(0, 0, 0.92))                                   # le chaudron
	obstacles.append(Vector3(0.90, 0.26, 0.20))
	for c: Vector2 in [Vector2(-0.95, 0.42), Vector2(0.55, 0.86), Vector2(-1.16, 0.10), Vector2(0.68, -0.86)]:
		obstacles.append(Vector3(c.x, c.y, 0.16))
	for i in 4:
		var q := PlanViperia.PILIERS[i]
		obstacles.append(Vector3(q.x, q.y, 0.46))
	obstacles.append(Vector3(PlanViperia.ARBRE.x, PlanViperia.ARBRE.y, 1.0))
	obstacles.append(Vector3(PlanViperia.PIERRE_RUNIQUE.x, PlanViperia.PIERRE_RUNIQUE.y, 0.45))
	obstacles.append(Vector3(PlanViperia.GRIMOIRES.x, PlanViperia.GRIMOIRES.z, 0.62))
	for b in PlanViperia.BANCS:
		var axe := Vector2(cos(deg_to_rad(b.z)), -sin(deg_to_rad(b.z)))
		for k: float in [-0.55, 0.0, 0.55]:
			obstacles.append(Vector3(b.x + axe.x * k, b.y + axe.y * k, 0.30))
	for q: Array in [[PlanViperia.PORTE_PLACE, PlanViperia.PORTE_PLACE_LACET], [PlanViperia.PORTAIL, PlanViperia.PORTAIL_LACET]]:
		var axe := Vector2(cos(deg_to_rad(q[1])), -sin(deg_to_rad(q[1])))
		for k: float in [-1.28, 1.28]:
			obstacles.append(Vector3((q[0] as Vector2).x + axe.x * k, (q[0] as Vector2).y + axe.y * k, 0.44))


func gene(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	if q.length() < 0.95 and p.y < 1.35:
		return true
	if q.distance_to(PlanViperia.ARBRE) < 1.25:
		return true
	var h := maxf(PlanViperia.terrain(q), PlanViperia.EAU)
	return p.y < h + 0.30


func un_coin(alea: RandomNumberGenerator) -> Vector3:
	for essai in 30:
		var b := _bandes[alea.randi() % _bandes.size()]
		if b["nom"] in ["estrade", "gue", "escalier"]:
			continue
		var pts: PackedVector3Array = b["points"]
		var p := pts[alea.randi() % pts.size()]
		if p.distance_to(depart) > 4.0 and Vector2(p.x, p.z).length() > 1.2:
			return p + Vector3(alea.randf_range(-0.5, 0.5), alea.randf_range(1.0, 1.4), alea.randf_range(-0.5, 0.5))
	return Vector3(-5.0, 2.2, -5.9)


# --- Décor -------------------------------------------------------------------------------------------------------------------------

func _ready() -> void:
	_bruit = load("res://textures/bruit_nuit.png")
	_faire_reflet()
	_faire_ciel("ciel_viperia", Color(0.40, 0.36, 0.62), 0.66, [
		[Vector3(3.4, 3.1, -9.4), Color(0.74, 0.68, 1.0), 0.95],
		[Vector3(-3.0, 2.6, 6.0), Color(0.86, 0.50, 0.92), 0.42]])
	_charger("res://decor_viperia/", ["sol-humus", "nenuphars-nenuphar", "devant-lys", "devant-herbes", "devant-feuilles", "devant-fleurs_nuit", "fleurs-lys", "feuillage-herbes"], ETENDUE)
	_faire_lune(PlanViperia.vers_lune(), 4.7)
	for m: Array in [["Mare", PlanViperia.EAU, Rect2(-3.5, -9.0, 17.0, 15.0), 1.0], ["Bassin", PlanViperia.EAU_HAUTE, Rect2(1.6, -13.4, 9.0, 5.2), 1.6]]:
		var eau := MeshInstance3D.new()
		var plan := PlaneMesh.new()
		var r: Rect2 = m[2]
		plan.size = r.size
		eau.mesh = plan
		eau.name = m[0]
		eau.position = Vector3(r.get_center().x, m[1], r.get_center().y)
		eau.layers = COUCHE_SANS_REFLET
		eau.material_override = _shader("mare", {"bruit": _bruit, "reflet": reflet.get_texture(), "remous": m[3]})
		add_child(eau)
	for c: Array in PlanViperia.CASCADES:
		var chute := _shader("chute_nuit", {"bruit": _bruit, "hauteur": float(c[2]) - float(c[3])})
		_cascade(Vector3(c[0], c[2], c[1]), c[4], float(c[2]) - float(c[3]), deg_to_rad(c[5]), chute)
	_faire_chaudron()
	var flammes: Array[Vector4] = []
	for b: Array in PlanViperia.BOUGIES:
		flammes.append(Vector4(b[0], float(b[1]) + float(b[3]) - 0.015, b[2], 0.062))
	for b in PlanViperia.autres_bougies():
		flammes.append(Vector4(b.x, b.y + b.w - 0.015, b.z, 0.062))
	flammes.append(Vector4(PlanViperia.GRIMOIRES.x - 0.42, 0.685, PlanViperia.GRIMOIRES.z + 0.12, 0.055))
	for l: Array in PlanViperia.LANTERNES:
		var p: Vector3 = l[0]
		flammes.append(Vector4(p.x, p.y - float(l[2]) - float(l[1]) * 0.82, p.z, 0.15 * float(l[1])))
	_faire_flammes(flammes)
	_faire_lucioles(PlanViperia.lucioles())
	add_child(fenetre(Transform3D(Basis(Vector3.UP, deg_to_rad(PlanViperia.PORTE_PLACE_LACET)), Vector3(PlanViperia.PORTE_PLACE.x, 0.10, PlanViperia.PORTE_PLACE.y)), "apercu_place", Color(1.0, 0.56, 0.62)))
	_faire_portail(Transform3D(Basis(Vector3.UP, deg_to_rad(PlanViperia.PORTAIL_LACET)), Vector3(PlanViperia.PORTAIL.x, PlanViperia.PORTAIL_H, PlanViperia.PORTAIL.y)))
	_faire_lumieres()


## La potion et sa vapeur. AuChaudron change leur couleur et leur bouillon.
func _faire_chaudron() -> void:
	potion = _shader("potion", {"bruit": _bruit})
	var disque := MeshInstance3D.new()
	disque.name = "Potion"
	disque.mesh = _un_disque(0.545, 40)
	disque.position = Vector3(0, PlanViperia.POTION_H, 0)
	disque.material_override = potion
	add_child(disque)
	vapeur = _shader("fumee", {"bruit": _bruit})
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in 9:
		for i in 5:
			v.append(Vector3(0, PlanViperia.POTION_H, 0))
			uv.append(Vector2(i * 0.5 - 1.0, j / 8.0))
			uv2.append(Vector2(0.78, 1.55))
	for j in 8:
		for i in 4:
			var o := j * 5 + i
			idx.append_array([o, o + 1, o + 6, o, o + 6, o + 5])
	var e := MeshInstance3D.new()
	e.name = "Vapeur"
	e.mesh = _en_maillage(v, uv, idx, uv2)
	e.material_override = vapeur
	e.custom_aabb = AABB(Vector3(-1.2, 0.5, -1.2), Vector3(2.4, 3, 2.4))
	add_child(e)


func _faire_lumieres() -> void:
	var h: Array[Array] = []
	h.append([Vector3(0, 1.45, 0), 1.5, Color(0.72, 0.24, 1.0) * 0.34])
	h.append([Vector3(0, 0.40, 0), 1.7, Color(1.0, 0.30, 0.46) * 0.20])
	for k in 5:
		var a := TAU * k / 5.0
		h.append([Vector3(sin(a) * 1.5, 0.40, cos(a) * 1.5), 0.85, Color(0.95, 0.40, 0.90) * 0.13])
	for l: Array in PlanViperia.LANTERNES:
		var p: Vector3 = l[0]
		h.append([p - Vector3(0, float(l[2]) + float(l[1]) * 0.6, 0), 1.3 * float(l[1]) + 0.3, Color(1.0, 0.50, 0.16) * 0.22])
	for c: Array in PlanViperia.CASCADES:            # l'écume au pied des chutes, et la brume mauve derrière
		h.append([Vector3(c[0], float(c[3]) + 0.3, float(c[1]) + 1.0), 0.75 * float(c[4]), Color(0.50, 0.50, 0.95) * 0.20])
	h.append([Vector3(9.4, 6.5, -21.0), 9.0, Color(0.60, 0.30, 0.90) * 0.26])
	h.append([Vector3(2.0, 4.5, -24.0), 8.5, Color(0.42, 0.20, 0.80) * 0.24])
	h.append([Vector3(-6.0, 3.0, -17.0), 7.0, Color(0.34, 0.16, 0.72) * 0.20])
	h.append([Vector3(4.0, 0.6, -5.5), 4.0, Color(0.36, 0.20, 0.74) * 0.10])
	h.append([Vector3(-9.0, 2.2, -8.5), 3.4, Color(0.34, 0.16, 0.72) * 0.16])
	h.append([Vector3(PlanViperia.PORTAIL.x, 2.7, PlanViperia.PORTAIL.y), 2.6, Color(0.74, 0.26, 1.0) * 0.30])
	for c in PlanViperia.CHAMPIGNONS:
		if c.w > 0.30:
			h.append([Vector3(c.x, maxf(PlanViperia.sol(Vector2(c.x, c.y), _bandes), 0.0) + c.z, c.y), c.w * 1.5, Color(0.12, 0.75, 0.85) * 0.20])
	_faire_halos(h, ETENDUE)


# --- Matières ------------------------------------------------------------------------------------------------------------------------

func _nom_matiere(nom: String, section: String) -> String:
	if nom == "pierre_usee" and section in ["ruines", "porte", "portail"]:
		return "pierre_ruine"
	if nom == "ecorce" and section != "arbre":
		return "ecorce_foret"
	if nom == "pierre_usee" and section in ["pave", "bougies", "chaudron"]:
		return "pierre_estrade"
	return nom
