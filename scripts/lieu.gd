class_name Lieu
extends Node3D
## Un endroit du monde où l'on marche (la Grande Place, le Lac au papillon, l'Arcade LIFE, le Théâtre des Ailes, le Château LIFE, la Forêt de Vipéria, Psykoria). Le joueur, la foule, la danse et la carte
## lui demandent où est le sol, ce qui arrête les pas, où sont les bancs et par où passer. Un seul lieu est dans la
## scène à la fois : Jeu retire l'autre.
##
## Il sait aussi faire ce que les deux lieux ont en commun : charger leur décor, le ciel, le reflet, les papillons d'or.

## 0 : tout ; 1 et 2 : de moins en moins de détails, pour les machines qui peinent (voir Jeu).
static var allege := 0

## Les lieux du jeu et comment on en parle : son nom, « part … », « il est … », « Aller … ». « cache » : on n'y entre que par
## un portail de ce lieu-là ; il n'est pas dans la liste des promenades.
const LIEUX := {
	"place": {"nom": "Grande Place", "vers": "vers la Grande Place", "dans": "sur la place", "aller": "Aller à la Grande Place"},
	"lac": {"nom": "Lac au papillon", "vers": "vers le Lac au papillon", "dans": "au lac", "aller": "Aller au Lac au papillon"},
	"arcade": {"nom": "Arcade LIFE", "vers": "vers l'Arcade LIFE", "dans": "à l'arcade", "aller": "Aller à l'Arcade LIFE"},
	"theatre": {"nom": "Théâtre des Ailes", "vers": "vers le Théâtre des Ailes", "dans": "au théâtre", "aller": "Aller au Théâtre des Ailes"},
	"chateau": {"nom": "Château LIFE", "vers": "vers le Château LIFE", "dans": "au château", "aller": "Aller au Château LIFE"},
	"viperia": {"nom": "Forêt de Vipéria", "vers": "vers la Forêt de Vipéria", "dans": "dans la forêt", "aller": "Aller à la Forêt de Vipéria"},
	"psykoria": {"nom": "Psykoria", "vers": "vers Psykoria", "dans": "à Psykoria", "aller": "", "cache": "viperia"},
}

## L'air de certains lieux (les autres ont celui du couchant, écrit dans shaders/commun.gdshaderinc) : couleur du voile, puis
## où il commence (m), à quelle vitesse il épaissit, et le contraste.
const AIRS := {
	"viperia": {"air": Vector3(0.185, 0.178, 0.345), "air_loin": Vector3(5.0, 0.062, 0.34)},
	"psykoria": {"air": Vector3(0.150, 0.055, 0.260), "air_loin": Vector3(10.0, 0.028, 0.60)},
}
static var air := {}

const COUCHE_DECOR := 1        # vu par la caméra et par le reflet
const COUCHE_SANS_REFLET := 2  # sol, eau, petites choses

var id := ""
var titre := ""
var bienvenue := ""                        # « Bienvenue … »
## Vue d'arrivée.
var depart := Vector3.ZERO
var lacet := 0.0
var tangage := 0.0
var champ := 50.0
## Vue d'ouverture : la caméra du visuel, montrée un instant avant de rejoindre le joueur.
var ouverture := Transform3D.IDENTITY
var a_ouverture := false
## Bancs et sièges : x, z, orientation en degrés (0 : regarde vers +Z), hauteur du sol à cet endroit.
var bancs: Array[Vector4] = []
## Les numéros des bancs qui n'ont qu'une place (chaises, tabourets, trône) ; les autres en ont trois.
var seuls := {}
## Numéro d'un banc -> la caméra que l'on a quand on y est assis (« oeil », « cible »), si ce n'est pas celle de tous les jours.
var vues_des_sieges := {}
## Où l'on arrive quand on sort d'un autre lieu par sa porte : ce lieu -> x, z, orientation (degrés).
var arrivees := {}
## Ce qui arrête les pas : x, z, rayon.
var obstacles: Array[Vector3] = []
## Où danser : x, hauteur, z, rayon libre.
var pistes: Array[Vector4] = []
## Passages vers les autres lieux : nom du lieu -> x, hauteur, z, rayon.
var passages := {}
var promenades := {}
## Jusqu'à quelle distance le sol reflète les gens.
var reflet_des_gens := 12.0
## Hauteur de l'eau (ou du sol) où l'on voit le reflet.
var niveau_eau := 0.0
## Plus de 1 : les gens bougent moins souvent de loin (ici, ils sont nombreux à être proches).
var fige := false                          # la salle est photographiée (ArretSurImage) : le reflet attend
var repos_du_reflet := 0                   # quand la caméra ne bouge pas, le reflet n'est refait que toutes les … images ; 0 : pas de repos
var economie := 1.0

var environnement: Environment
var reflet: SubViewport

var _camera_reflet: Camera3D
var _matieres := {}
var _bruit: Texture2D


static func creer(ou: String) -> Lieu:
	air = AIRS.get(ou, {})
	match ou:
		"lac": return Lac.new()
		"theatre": return Theatre.new()
		"arcade": return Arcade.new()
		"chateau": return Chateau.new()
		"viperia": return Viperia.new()
		"psykoria": return Psykoria.new()
	return Place.new()


# --- Ce que le joueur demande au lieu -------------------------------------------------------------------------------------

## Hauteur du sol sous un point.
func sol(_p: Vector2) -> float:
	return 0.0


## Ramène un point là où l'on peut marcher.
func borner(p: Vector2, _marge := 1.0) -> Vector2:
	return p


## La caméra ne doit pas aller là.
func gene(_p: Vector3) -> bool:
	return false


## Chemin à pied de `a` à `b`.
func itineraire(_a: Vector3, b: Vector3) -> PackedVector3Array:
	return PackedVector3Array([b])


## Ce point est-il dans une partie du lieu que l'on voit ? (Au château, les pièces cachées ne sont pas dessinées.)
func voit(_p: Vector3) -> bool:
	return true


## Peut-on envoyer le joueur ici depuis la carte ?
func atteignable(_p: Vector2) -> bool:
	return true


## Un endroit au hasard où poser un papillon d'or à attraper.
func un_coin(_alea: RandomNumberGenerator) -> Vector3:
	return Vector3(0, 1.2, 0)


## Repousse un point hors des obstacles, puis dans les limites.
func pousser(q: Vector2, taille: float) -> Vector2:
	for tour in 2:
		for o in obstacles:
			var d := q - Vector2(o.x, o.y)
			var r := o.z + taille
			if d.length_squared() < r * r:
				q = Vector2(o.x, o.y) + (d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN) * r
	return borner(q)


## Les danses en cours dans ce lieu.
var danses: Array[Duo] = []


## Installe une danse à deux ; elle se retire d'elle-même quand elle est finie.
func danser(d: Duo) -> void:
	danses.append(d)
	d.finie.connect(func() -> void: danses.erase(d))
	add_child(d)


## Où un couple qui se trouve en `p` peut tourner sans rien heurter : x, hauteur, z, rayon libre.
func piste_libre(p: Vector3) -> Vector4:
	var q := Vector2(p.x, p.z)
	for k in 16:
		for d in danses:
			q = _loin_de(q, d, 3.7)
		q = pousser(q, 2.1)
	if q.distance_to(Vector2(p.x, p.z)) < 3.5 and degage(q, 1.9) and _personne(q):
		return Vector4(q.x, sol(q), q.y, 2.2)
	var choix := pistes[0]
	var mieux := INF
	for z in pistes:
		var d := Vector2(z.x, z.z).distance_to(Vector2(p.x, p.z)) + (0.0 if _personne(Vector2(z.x, z.z)) else 60.0)
		if d < mieux:
			mieux = d
			choix = z
	return choix


func _personne(q: Vector2) -> bool:
	return danses.all(func(d: Duo) -> bool: return Vector2(d.position.x, d.position.z).distance_to(q) > 3.2)


static func _loin_de(q: Vector2, d: Duo, r: float) -> Vector2:
	var e := q - Vector2(d.position.x, d.position.z)
	return q if e.length() >= r else Vector2(d.position.x, d.position.z) + (e.normalized() if e.length() > 0.01 else Vector2.RIGHT) * r


func degage(q: Vector2, rayon: float) -> bool:
	for o in obstacles:
		if q.distance_to(Vector2(o.x, o.y)) < o.z + rayon:
			return false
	return borner(q, 1.0 + rayon).distance_to(q) < 0.05


# --- Matières et décor ---------------------------------------------------------------------------------------------------------

static func _shader(nom: String, reglages: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % nom)
	for r: String in air:
		m.set_shader_parameter(r, air[r])
	for r: String in reglages:
		m.set_shader_parameter(r, reglages[r])
	return m


func _pierre(image: String, echelle: float, teinte: Color, relief := 0.6, lustre := 0.1, gain := 1.0, doux := 0.0, blanc := 0.0) -> ShaderMaterial:
	return _shader("pierre", {"image": load("res://textures/%s.png" % image), "relief": load("res://textures/%s_relief.png" % image),
		"echelle": echelle, "teinte": teinte, "force_relief": relief, "lustre": lustre, "gain": gain, "doux": doux, "blanc": blanc})


func _matiere(nom: String) -> ShaderMaterial:
	if not _matieres.has(nom):
		_matieres[nom] = _creer(nom)
	return _matieres[nom]


## Les matières communes ; chaque lieu ajoute les siennes.
func _creer(nom: String) -> ShaderMaterial:
	match nom:
		"marbre": return _pierre("marbre", 0.25, Color(1.0, 0.98, 0.96), 0.5, 0.1, 1.06, 0.6, 0.55)
		"bois": return _pierre("roche", 1.4, Color(1.0, 0.72, 0.46), 0.5, 0.15, 1.7, 0.2)
		"ecorce": return _pierre("roche", 1.1, Color(0.46, 0.34, 0.40), 1.0, 0.05)
		"or": return _shader("metal", {})
		"bronze": return _shader("metal", {"teinte": Color(0.50, 0.33, 0.24), "creux": Color(0.09, 0.05, 0.08), "eclat": 0.48})
		"vitre_lampe": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.54, 0.28), "force": 1.05, "halo": 0.9})
		"lueur": return _shader("lueur", {})
		"noir": return _pierre("marbre_noir", 0.24, Color(1.0, 0.90, 0.92), 0.2, 0.42, 1.55)
		"laque": return _shader("metal", {"teinte": Color(0.66, 0.17, 0.07), "creux": Color(0.16, 0.03, 0.02), "eclat": 0.80})
		"laiton": return _shader("metal", {"teinte": Color(1.0, 0.70, 0.32), "creux": Color(0.42, 0.18, 0.06), "eclat": 0.95})
		"velours_rouge": return _shader("tissu", {"coeur": Color(0.50, 0.075, 0.05), "bord": Color(0.50, 0.075, 0.05), "travers": 0.03, "soie": 0.6, "gain": 0.85})
		"lumiere": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.62, 0.30), "force": 1.55, "halo": 0.0})
		"lueur_ambre": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.50, 0.18), "force": 0.62, "halo": 0.9, "coeur": Vector2(0.5, 0.75)})
		"enseigne_arcade", "enseigne_lots", "enseigne_theatre", "enseigne_chateau": return _imprime(nom, {"lueur": 1.08, "gain": 0.05})
		"neon": return _shader("neon", {"image": load("res://textures/neon.png")})
		"lanterne": return _shader("verre", {"image": load("res://textures/lanterne.png"), "bruit": _bruit, "force": 0.95, "coeur": Vector2(0.5, 0.52), "halo": 0.34})
		# Celles du théâtre servent aussi à son entrée, sur la Grande Place.
		"pierre_doree": return _pierre("travertin", 0.40, Color(1.0, 0.86, 0.68), 1.1, 0.08, 1.0, 0.0, 0.35)
		"fer": return _shader("metal", {"teinte": Color(0.42, 0.25, 0.13), "creux": Color(0.10, 0.05, 0.035), "eclat": 0.62})
		"or_vieux": return _shader("metal", {"teinte": Color(0.90, 0.54, 0.22), "creux": Color(0.26, 0.10, 0.04), "eclat": 0.82})
		"ruban": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.44, 0.13), "force": 1.15, "halo": 0.0})
		"moucharabieh": return _shader("verre", {"image": load("res://textures/moucharabieh.png"), "bruit": _bruit, "force": 1.02, "coeur": Vector2(0.5, 0.70), "halo": 0.45})
		"rideau_prune": return _shader("tissu", {"coeur": Color(0.34, 0.05, 0.27), "bord": Color(0.38, 0.055, 0.32), "travers": 0.02, "gain": 0.95, "soie": 0.40, "creux": Color(0.16, 0.04, 0.14)})
		"aile_scene": return _shader("verre", {"image": load("res://textures/aile_scene.png"), "bruit": _bruit, "force": 0.84, "coeur": Vector2(0.52, 0.42), "halo": 0.25})
		"papillon_fond": return _shader("neon", {"image": load("res://textures/papillon_fond.png")})
		# Celles du château, pour sa porte et son pont.
		"marbre_lisse": return _shader("pierre", {"image": load("res://textures/marbre_veine.png"), "relief": load("res://textures/marbre_relief.png"), "echelle": 0.42, "teinte": Color(1.0, 0.93, 0.86), "force_relief": 0.0, "lustre": 0.20, "gain": 1.10, "blanc": 0.45})
		"marbre_prune": return _pierre("marbre_noir", 0.24, Color(1.0, 0.52, 0.74), 0.2, 0.40, 2.3)
		"soierie": return _imprime("damas_prune", {"echelle": 0.62, "gain": 1.25, "lueur": 0.05, "lustre": 0.10, "teinte": Color(0.74, 0.90, 1.18)})
		"semis": return _imprime("semis", {"gain": 0.75, "lueur": 0.16, "lustre": 0.06})
		"blason": return _imprime("blason", {"gain": 0.95, "lueur": 0.16, "trou": 1.0})
		"cierge": return _shader("verre", {"image": _uni(), "bruit": _bruit, "teinte": Color(1.0, 0.86, 0.66), "force": 0.92, "halo": 0.0})
		"papillon_or": return _shader("neon", {"image": load("res://textures/neon.png")})
		"exotique": return _shader("feuillage", {"image": load("res://textures/feuillage_exotique.png"), "gain": 1.75, "teinte": Color(0.82, 1.0, 0.50), "brume": 0.0})
		"fleurs": return _shader("feuillage", {"image": load("res://textures/feuillage_exotique.png"), "gain": 1.15, "teinte": Color(1.0, 0.92, 1.0), "brume": 0.0})
		"seuil": return _shader("seuil", {"image": load("res://textures/seuil.png")})
	push_error("Matière inconnue : " + nom)
	return null


## Une image de textures/ posée sur un objet (voir shaders/imprime.gdshader).
func _imprime(image: String, reglages: Dictionary) -> ShaderMaterial:
	return _shader("imprime", reglages.merged({"image": load("res://textures/%s.png" % image)}))


## Un verre lisse, sans dessin (lanternes).
static func _uni() -> Texture2D:
	var i := Image.create(4, 4, false, Image.FORMAT_RGB8)
	i.fill(Color(1.0, 0.93, 0.82))
	return ImageTexture.create_from_image(i)


## Charge tous les maillages d'un dossier (section-matiere.res). `sans_reflet` : ceux que l'eau n'a pas à refléter.
func _charger(dossier: String, sans_reflet: Array[String], etendue: AABB) -> Dictionary:
	var poses := {}
	for fichier in ResourceLoader.list_directory(dossier):
		if not fichier.ends_with(".res") or fichier == "lumiere_sol.res":
			continue
		var nom := fichier.get_basename()
		var m := MeshInstance3D.new()
		m.name = nom.replace("-", "_")
		m.mesh = load(dossier + fichier)
		m.material_override = _matiere("lueur" if nom == "lueurs" else _nom_matiere(nom.get_slice("-", 1), nom.get_slice("-", 0)))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nom in sans_reflet:
			m.layers = COUCHE_SANS_REFLET
		if nom == "lueurs":
			m.custom_aabb = etendue
		add_child(m)
		poses[nom] = m
	return poses


func _nom_matiere(nom: String, _section: String) -> String:
	return nom


# --- Ciel et lumière des personnages ---------------------------------------------------------------------------------------------

## Le ciel peint ; `lampes` : [d'où vient la lumière, couleur, force]. Le décor a sa lumière cuite : elles n'éclairent que
## les personnages.
func _faire_ciel(image: String, ambiance: Color, force: float, lampes: Array[Array]) -> void:
	environnement = Environment.new()
	var ciel := Sky.new()
	ciel.sky_material = _shader("ciel", {"image": load("res://textures/%s.png" % image), "decalage": 0.0})
	ciel.radiance_size = Sky.RADIANCE_SIZE_32
	ciel.process_mode = Sky.PROCESS_MODE_QUALITY
	environnement.background_mode = Environment.BG_SKY
	environnement.sky = ciel
	environnement.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environnement.ambient_light_color = ambiance
	environnement.ambient_light_energy = force
	environnement.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environnement.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = environnement
	add_child(we)
	for l in lampes:
		var d := DirectionalLight3D.new()
		d.look_at_from_position(l[0], Vector3.ZERO)
		d.light_color = l[1]
		d.light_energy = l[2]
		add_child(d)


# --- Reflet -----------------------------------------------------------------------------------------------------------------------------

func _faire_reflet() -> void:
	reflet = SubViewport.new()
	reflet.name = "Reflet"
	reflet.size = Vector2i(512, 256)
	reflet.render_target_update_mode = SubViewport.UPDATE_ONCE
	reflet.positional_shadow_atlas_size = 0
	add_child(reflet)
	_camera_reflet = Camera3D.new()
	_camera_reflet.cull_mask = COUCHE_DECOR
	reflet.add_child(_camera_reflet)


## La caméra du reflet : la même, retournée sous le sol. (Le sol lit son image tête en bas.)
func _process(_d: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null or _camera_reflet == null or fige:
		return
	var t := c.global_transform
	_immobile = _immobile + 1 if t.is_equal_approx(_vu_de) else 0
	_vu_de = t
	var rythme: int = repos_du_reflet if repos_du_reflet > 0 and _immobile > 8 else [2, 3, 5][allege]
	if Engine.get_process_frames() % rythme != 0:
		return
	var avant := -t.basis.z
	var dessous := Vector3(t.origin.x, minf(2.0 * niveau_eau - t.origin.y, -0.05), t.origin.z)
	_camera_reflet.look_at_from_position(dessous, dessous + Vector3(avant.x, -avant.y, avant.z), Vector3.UP)
	_camera_reflet.fov = c.fov
	_camera_reflet.near = c.near
	_camera_reflet.far = 170.0
	reflet.render_target_update_mode = SubViewport.UPDATE_ONCE


var _vu_de := Transform3D.IDENTITY
var _immobile := 0


func taille_reflet(hauteur: int) -> void:
	var v := get_viewport().get_visible_rect().size
	reflet.size = Vector2i(maxi(int(hauteur * v.x / maxf(v.y, 1.0)), 2), hauteur)


# --- Petits maillages --------------------------------------------------------------------------------------------------------------------

static func _en_maillage(v: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array, uv2 := PackedVector2Array(), couleurs := PackedColorArray(), n := PackedVector3Array()) -> ArrayMesh:
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = v
	if not uv.is_empty():
		t[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		t[Mesh.ARRAY_TEX_UV2] = uv2
	if not couleurs.is_empty():
		t[Mesh.ARRAY_COLOR] = couleurs
	if not n.is_empty():
		t[Mesh.ARRAY_NORMAL] = n
	t[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return m


## Grands halos doux : [position, taille, couleur].
func _faire_halos(halos: Array[Array], etendue: AABB) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for h in halos:
		var o := v.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(h[0])
			uv.append(q)
			uv2.append(Vector2(h[1], fmod(o * 0.0618, 1.0)))
			c.append(h[2])
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	var e := MeshInstance3D.new()
	e.mesh = _en_maillage(v, uv, idx, uv2, c)
	e.material_override = _shader("brume", {})
	e.custom_aabb = etendue
	add_child(e)


## Des rubans qui font face à la caméra (jets d'eau, faisceaux) : [points, demi-largeur au départ, à l'arrivée, couleur].
## La matière lit UV.x en travers, UV.y le long, UV2 (demi-largeur, hasard) et NORMAL, la direction du ruban.
func _faire_rubans(rubans: Array[Array], matiere: ShaderMaterial, etendue: AABB) -> MeshInstance3D:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for r in rubans:
		var points: PackedVector3Array = r[0]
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
				uv2.append(Vector2(lerpf(r[1], r[2], t), h))
				c.append(r[3])
			if i > 0:
				var o := debut + i * 2
				idx.append_array([o - 2, o - 1, o + 1, o - 2, o + 1, o])
	var e := MeshInstance3D.new()
	e.mesh = _en_maillage(v, uv, idx, uv2, c, n)
	e.material_override = matiere
	e.custom_aabb = etendue
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(e)
	return e


## Un jet d'eau droit : un cœur dense et deux voiles.
static func jet_droit(p: Vector3, h: float, force: float, gros := 1.0) -> Array[Array]:
	var pts := PackedVector3Array()
	for i in 9:
		pts.append(p + Vector3(0, h * i / 8.0, 0))
	return [[pts, 0.50 * gros, 0.16 * gros, Color(force, 0, 0)], [pts, 1.75 * gros, 0.14 * gros, Color(0.55 * force, 0, 0)], [pts, 1.15 * gros, 0.12 * gros, Color(0.55 * force, 0, 0)]]


## Une chute d'eau : deux nappes de `largeur` qui tombent de `p` sur `hauteur` mètres.
func _cascade(p: Vector3, largeur: float, hauteur: float, angle: float, m: ShaderMaterial) -> void:
	for couche in 2:
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		var nc := 8
		var nh := 8
		for j in nh + 1:
			var t := float(j) / nh
			for i in nc + 1:
				var x := (float(i) / nc - 0.5) * largeur * (1.0 - 0.12 * couche)
				v.append(Vector3(x, -hauteur * t, 0.35 * couche + 0.9 * sqrt(t) + 0.12 * sin(i * 1.9 + couche * 2.0)))
				uv.append(Vector2(x + couche * 3.7 + p.x, t))
		for j in nh:
			for i in nc:
				var k := j * (nc + 1) + i
				idx.append_array([k, k + 1, k + nc + 2, k, k + nc + 2, k + nc + 1])
		var e := MeshInstance3D.new()
		e.mesh = _en_maillage(v, uv, idx)
		e.material_override = m
		e.position = p
		e.rotation.y = angle
		add_child(e)


## Une grille plate de deux moitiés, pour que les ailes se plient au milieu.
static func maillage_papillon() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for x in 3:
		for y in 2:
			v.append(Vector3(x - 1, 0.95 - y * 2.0, 0) * 0.5)
			uv.append(Vector2(x * 0.5, y))
	return _en_maillage(v, uv, PackedInt32Array([0, 2, 1, 1, 2, 3, 2, 4, 3, 3, 4, 5]))


## Papillons d'or posés dans le décor : [position, envergure, lacet, tangage].
func _faire_papillons(liste: Array[Array]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = maillage_papillon()
	mm.instance_count = liste.size()
	for i in liste.size():
		var p := liste[i]
		var b := Basis.from_euler(Vector3(deg_to_rad(p[3]), deg_to_rad(p[2]), 0)).scaled(Vector3.ONE * p[1])
		mm.set_instance_transform(i, Transform3D(b, p[0]))
		mm.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), 0, 0))
	var e := MultiMeshInstance3D.new()
	e.name = "PapillonsOr"
	e.multimesh = mm
	e.material_override = _shader("papillon", {"image": load("res://textures/papillon.png"), "amplitude": 0.10, "repos": 0.30, "force": 1.0})
	add_child(e)
