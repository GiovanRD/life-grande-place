class_name LieuDeNuit
extends LieuEnBandes
## Ce que partagent la Forêt de Vipéria et Psykoria : les matières de leur nuit violette, les flammes, les lucioles, la lune et
## le voile des portails.

var etendue := AABB(Vector3(-70, -6, -70), Vector3(140, 50, 140))


func _creer(nom: String) -> ShaderMaterial:
	return creer_de_nuit(nom, _bruit) if nom in DE_NUIT else super(nom)


## Les matières de la nuit violette, communes aux deux lieux.
const DE_NUIT: Array[String] = ["humus", "pave", "pierre_usee", "pierre_ruine", "pierre_estrade", "ecorce", "ecorce_foret", "fonte", "trois_lunes", "signe", "cire", "laiton", "vitre_lampe", "amethyste", "champi_pied", "champi_chapeau", "champi_lames",
	"feuilles", "fleurs_nuit", "herbes", "lys", "etamine", "nenuphar", "lotus", "lierre_tige", "page", "cuir_prune", "cuir_brun", "fiole_violette", "fiole_verte", "fiole_bleue", "bois"]

static func _moussu(image: String, echelle: float, teinte: Color, reglages: Dictionary) -> ShaderMaterial:
	return _shader("moussu", {"image": load("res://textures/%s.png" % image), "relief": load("res://textures/%s_relief.png" % image), "tapis": load("res://textures/humus.png"), "echelle": echelle, "teinte": teinte}.merged(reglages, true))


static func creer_de_nuit(nom: String, bruit: Texture2D) -> ShaderMaterial:
	var feuilles := {"image": load("res://textures/feuillage_viperia.png"), "gain": 2.0, "teinte": Color(0.95, 0.95, 0.92), "garde": 0.6}
	match nom:
		"humus": return _moussu("humus", 0.34, Color(0.80, 0.78, 0.86), {"mousse": 0.0, "gain": 1.9, "force_relief": 1.0})
		"pave": return _moussu("pave_ancien", 0.27, Color(0.92, 0.82, 0.96), {"mousse": 0.22, "seuil": 1.05, "gain": 1.0, "mouille": 0.80, "force_relief": 1.1})
		"pierre_usee": return _moussu("pierre_usee", 0.62, Color(0.60, 0.56, 0.62), {"mousse": 1.0, "seuil": 0.56, "gain": 1.05, "mouille": 0.35})
		"pierre_estrade": return _moussu("pierre_usee", 0.62, Color(0.72, 0.62, 0.68), {"mousse": 0.55, "seuil": 1.02, "gain": 0.95, "mouille": 0.45, "force_relief": 1.4})
		"pierre_ruine": return _moussu("pierre_usee", 0.62, Color(0.95, 0.92, 0.84), {"mousse": 0.75, "seuil": 0.86, "gain": 1.75, "mouille": 0.10})
		"ecorce": return _moussu("ecorce", 0.95, Color(0.94, 0.94, 0.90), {"mousse": 0.9, "seuil": 0.66, "gain": 1.2, "force_relief": 1.3, "vert": Color(0.62, 0.62, 0.36)})
		"ecorce_foret": return _moussu("ecorce", 0.80, Color(0.86, 0.86, 0.94), {"mousse": 0.9, "seuil": 0.70, "gain": 2.1, "force_relief": 1.3})
		"bois": return _moussu("ecorce", 0.8, Color(0.9, 0.7, 0.6), {"mousse": 0.0, "gain": 1.3})
		"fonte": return _shader("fonte", {"image": load("res://textures/pierre_usee.png"), "relief": load("res://textures/pierre_usee_relief.png")})
		"trois_lunes": return _shader("signe", {"image": load("res://textures/trois_lunes.png"), "teinte": Color(0.92, 0.70, 0.74), "force": 0.62})
		"signe": return _shader("signe", {"image": load("res://textures/croissant.png"), "teinte": Color(0.92, 0.66, 1.0), "force": 0.85})
		"cire": return _shader("cire", {})
		"laiton": return _shader("metal", {"teinte": Color(0.74, 0.44, 0.22), "creux": Color(0.14, 0.06, 0.05), "eclat": 0.62})
		"vitre_lampe": return _shader("verre", {"image": _uni(), "bruit": bruit, "teinte": Color(1.0, 0.60, 0.30), "force": 0.52, "halo": 0.9})
		"amethyste": return _shader("amethyste", {"bruit": bruit})
		"champi_pied": return _shader("champignon", {"bruit": bruit, "teinte": Color(0.10, 0.62, 0.72), "clair": Color(0.62, 0.98, 1.0), "force": 0.78})
		"champi_chapeau": return _shader("champignon", {"bruit": bruit, "force": 1.0})
		"champi_lames": return _shader("champignon", {"bruit": bruit, "stries": 60.0, "force": 1.05})
		"feuilles": return _shader("feuillage", feuilles)
		"fleurs_nuit": return _shader("feuillage", feuilles.merged({"gain": 2.0, "teinte": Color(1.0, 0.92, 1.0), "garde": 0.0}, true))
		"herbes": return _shader("feuillage", feuilles.merged({"image": load("res://textures/herbes_viperia.png"), "gain": 2.1}, true))
		"lys": return _shader("tissu", {"coeur": Color(0.52, 0.12, 0.62), "bord": Color(0.96, 0.56, 1.0), "travers": 0.26, "gain": 1.2, "soie": 0.4, "vent": 0.4})
		"etamine": return _shader("tissu", {"coeur": Color(1.0, 0.80, 0.62), "bord": Color(1.0, 0.80, 0.45), "travers": 0.4})
		"lotus": return _shader("tissu", {"coeur": Color(0.60, 0.20, 0.80), "bord": Color(0.86, 0.46, 1.0), "travers": 0.20, "gain": 1.4})
		"nenuphar": return _shader("tissu", {"coeur": Color(0.24, 0.32, 0.22), "bord": Color(0.13, 0.19, 0.16), "travers": 0.02, "gain": 1.2, "creux": Color(0.40, 0.42, 0.40)})
		"lierre_tige": return _shader("tissu", {"coeur": Color(0.14, 0.19, 0.11), "bord": Color(0.14, 0.19, 0.11), "travers": 0.03, "gain": 1.2})
		"page": return _shader("tissu", {"coeur": Color(0.88, 0.74, 0.58), "bord": Color(0.88, 0.74, 0.58), "travers": 0.03, "soie": 0.0})
		"cuir_prune": return _shader("metal", {"teinte": Color(0.34, 0.12, 0.34), "creux": Color(0.10, 0.03, 0.11), "eclat": 0.55})
		"cuir_brun": return _shader("metal", {"teinte": Color(0.36, 0.19, 0.12), "creux": Color(0.11, 0.05, 0.04), "eclat": 0.55})
		"fiole_violette": return _shader("amethyste", {"bruit": bruit})
		"fiole_verte": return _shader("amethyste", {"bruit": bruit, "sombre": Color(0.04, 0.26, 0.16), "teinte": Color(0.20, 0.86, 0.42), "pointe": Color(0.85, 1.0, 0.80)})
		"fiole_bleue": return _shader("amethyste", {"bruit": bruit, "sombre": Color(0.04, 0.12, 0.42), "teinte": Color(0.18, 0.60, 1.0), "pointe": Color(0.80, 0.96, 1.0)})
	return null


# --- Flammes, lucioles, lune, portail --------------------------------------------------------------------------------------------------

## Des panneaux au même point, que le shader écarte face à la caméra : [position, taille, hasard, couleur].
static func _panneaux(liste: Array[Array], ou_: AABB, matiere: ShaderMaterial) -> MeshInstance3D:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for l in liste:
		var o := v.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(l[0])
			uv.append(q)
			uv2.append(Vector2(l[1], l[2]))
			c.append(l[3])
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	var e := MeshInstance3D.new()
	e.mesh = _en_maillage(v, uv, idx, uv2, c)
	e.material_override = matiere
	e.custom_aabb = ou_
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return e


func _faire_flammes(liste: Array[Vector4]) -> void:
	var l: Array[Array] = []
	for i in liste.size():
		l.append([Vector3(liste[i].x, liste[i].y, liste[i].z), liste[i].w, fmod(i * 0.618, 1.0), Color.WHITE])
	add_child(_panneaux(l, etendue, _shader("flamme", {})))


func _faire_lucioles(liste: Array[Vector3], teintes: Array[Color] = [Color(1.0, 0.62, 0.16)]) -> void:
	var l: Array[Array] = []
	for i in liste.size():
		var h := fmod(i * 0.618, 1.0)
		l.append([liste[i], lerpf(0.045, 0.13, h * h * h), h, teintes[i % teintes.size()] * lerpf(0.7, 1.15, h)])
	add_child(_panneaux(l, etendue, _shader("lucioles", {})))


## `diametre` en degrés.
func _faire_lune(vers: Vector3, diametre: float) -> void:
	var e := MeshInstance3D.new()
	e.name = "Lune"
	var d := 330.0
	var r := d * tan(deg_to_rad(diametre * 0.5)) / 0.30
	e.mesh = _en_maillage(PackedVector3Array([Vector3(-r, -r, 0), Vector3(r, -r, 0), Vector3(r, r, 0), Vector3(-r, r, 0)]), PackedVector2Array([Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]), PackedInt32Array([0, 2, 1, 0, 3, 2]))
	e.material_override = _shader("lune", {"bruit": load("res://textures/bruit_nuit.png")})
	e.look_at_from_position(vers * d, Vector3.ZERO)
	e.extra_cull_margin = 200.0
	add_child(e)


## Le tourbillon d'un passage, dans l'arche (voir ChantierViperia.arche_de_lune) posée en `ou`.
func _faire_portail(ou: Transform3D) -> MeshInstance3D:
	var e := voile(ou, _shader("portail", {"bruit": load("res://textures/bruit_nuit.png")}))
	add_child(e)
	return e


## À travers l'arche posée en `ou`, on aperçoit un autre lieu (images découpées par outils/apercus.gd).
static func fenetre(ou: Transform3D, image: String, lisere: Color, clarte := 1.0) -> MeshInstance3D:
	return voile(ou, _shader("apercu", {"image": load("res://textures/%s.png" % image), "bruit": load("res://textures/bruit_nuit.png"), "lisere": lisere, "clarte": clarte}))


static func voile(ou: Transform3D, matiere: ShaderMaterial, large := 1.0, haut := 2.10) -> MeshInstance3D:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var centre := Vector2(0, 1.55)
	v.append(Vector3(0, centre.y, 0))
	uv.append(Vector2.ZERO)
	var bord: Array[Vector2] = [Vector2(-large, -0.05), Vector2(-large * 0.5, -0.05), Vector2(0, -0.05), Vector2(large * 0.5, -0.05), Vector2(large, -0.05), Vector2(large, haut * 0.5)]
	for k in 17:
		bord.append(Vector2(cos(PI * k / 16.0) * large, haut + sin(PI * k / 16.0) * large))
	bord.append(Vector2(-large, haut * 0.5))
	for i in bord.size():
		v.append(Vector3(bord[i].x, bord[i].y, 0))
		uv.append((bord[i] - centre) / 1.55)
		idx.append_array([0, 1 + i, 1 + (i + 1) % bord.size()])
	var e := MeshInstance3D.new()
	e.name = "Portail"
	e.mesh = _en_maillage(v, uv, idx)
	e.material_override = matiere
	e.transform = ou
	return e


static func _un_disque(r: float, n: int) -> ArrayMesh:
	var v := PackedVector3Array([Vector3.ZERO])
	var uv := PackedVector2Array([Vector2.ZERO])
	var idx := PackedInt32Array()
	for i in n:
		var a := TAU * i / n
		v.append(Vector3(sin(a), 0, cos(a)) * r)
		uv.append(Vector2(sin(a), cos(a)))
		idx.append_array([0, 1 + (i + 1) % n, 1 + i])
	return _en_maillage(v, uv, idx)
