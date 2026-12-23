class_name Envoutement
extends Node
## L'effet d'une potion sur quelqu'un : le joueur ou un ami. S'accroche à lui, le transforme, puis lui rend sa forme.

signal danse_forcee(nom: String, duree: float)             # à montrer aux amis

const TAILLES := {"geant": 2.35, "minuscule": 0.30}
## De combien la caméra descend derrière les petites bêtes (m).
const ABAISSE := {"grenouille": 0.66, "vipere": 0.62, "citrouille": 0.56, "champignon": 0.30, "papillon": 0.10}
const PASSAGE := 0.75                      # secondes pour prendre sa nouvelle forme, ou la quitter

var porteur: Node3D                        # Joueur ou JoueurDistant
var effet := ""
var reste := 0.0

var _perso: Personnage
var _force := 0.0                          # 0 : lui-même, 1 : tout l'effet
var _forme: Metamorphose
var _tete: GrosseTete
var _voile: ShaderMaterial
var _avant := Vector3.INF
var _vitesse := 0.0
var _t := 0.0


## Agrandit la tête, après toutes les animations.
class GrosseTete extends SkeletonModifier3D:
	var facteur := 1.0

	func _process_modification_with_delta(_delta: float) -> void:
		var s := get_skeleton()
		var i := s.find_bone("mixamorig_Head")
		if i >= 0:
			s.set_bone_pose_scale(i, Vector3.ONE * facteur)


## Celui que porte déjà cette personne, ou un nouveau.
static func sur(qui: Node3D) -> Envoutement:
	var e := qui.get_node_or_null("Envoutement") as Envoutement
	if e == null:
		e = Envoutement.new()
		e.name = "Envoutement"
		e.porteur = qui
		qui.add_child(e)
	return e


## Commence un effet (son nom dans Recettes) pour `duree` secondes ; il remplace le précédent.
func commencer(quoi: String, duree: float) -> void:
	if effet == quoi and _force > 0.0:
		reste = duree
		return
	_defaire()
	effet = quoi
	reste = duree
	_force = 0.0
	_nuage()
	_faire()


func _personne() -> Personnage:
	return porteur.get("perso") as Personnage


func _nuage() -> void:
	var p := _personne()
	if p and porteur.is_inside_tree() and (porteur as Node3D).is_visible_in_tree():
		var c := Color(0.16, 0.14, 0.17) if effet == "suie" else Color(0.80, 0.42, 1.0)
		porteur.add_child(Pouf.creer(porteur.global_position + Vector3(0, 0.95, 0), c, 1.15))


func _faire() -> void:
	_perso = _personne()
	if _perso == null or _perso.get_child_count() == 0:
		return
	_t = 0.0
	if effet in Metamorphose.FORMES:
		_perso.get_child(0).set("visible", false)
		_forme = Metamorphose.creer(effet)
		_perso.add_child(_forme)
	elif effet == "tete":
		_tete = GrosseTete.new()
		_perso.squelette.add_child(_tete)
	elif effet in ["fantome", "arcenciel", "lune", "suie"]:
		var bruit: Texture2D = load("res://textures/bruit_nuit.png")
		_voile = Lieu._shader({"fantome": "fantome", "suie": "suie"}.get(effet, "irise"), {"arcenciel": 1.0 if effet == "arcenciel" else 0.0, "bruit": bruit})
		for m: MeshInstance3D in _perso.get_child(0).find_children("*", "MeshInstance3D", true, false):
			if effet == "fantome":
				m.material_override = _voile
			else:
				m.material_overlay = _voile


## Rend sa forme au personnage, sans nuage.
func _defaire() -> void:
	if is_instance_valid(_perso):
		_perso.taille = 1.0
		_perso.get_child(0).set("visible", true)
		(_perso.get_child(0) as Node3D).position.y = 0.0
		for m: MeshInstance3D in _perso.get_child(0).find_children("*", "MeshInstance3D", true, false):
			if _voile and m.material_override == _voile:
				m.material_override = null
			if _voile and m.material_overlay == _voile:
				m.material_overlay = null
	if is_instance_valid(_forme):
		_forme.queue_free()
	if is_instance_valid(_tete):
		_tete.queue_free()
	_forme = null
	_tete = null
	_voile = null
	_perso = null
	if porteur is Joueur:
		var j := porteur as Joueur
		j.grandeur = 1.0
		j.pesanteur = 1.0
		j.abaisse = 0.0
		j.folie = 0.0
		j.vole = false
	else:
		(porteur as JoueurDistant).hauteur_du_nom = 2.10


func finir() -> void:
	_nuage()
	_defaire()
	effet = ""
	queue_free()
	name = "EnvoutementFini"


func _process(delta: float) -> void:
	if effet == "":
		return
	if _personne() != _perso or not is_instance_valid(_perso):      # il a changé de personnage entre-temps
		_defaire()
		_faire()
		if _perso == null:
			return
	reste -= delta
	_t += delta
	if reste <= 0.0:
		finir()
		return
	var but := smoothstep(0.0, PASSAGE, reste)
	_force = minf(_force + delta / PASSAGE, but)
	var f := _elan(_force)
	var ou := porteur.global_position
	if _avant.is_finite() and delta > 0.0:
		var v := Vector2(ou.x - _avant.x, ou.z - _avant.z).length() / delta
		_vitesse = lerpf(_vitesse, v if v < 9.0 else 0.0, 1.0 - exp(-delta * 10.0))
	_avant = ou
	if TAILLES.has(effet):
		var t := lerpf(1.0, TAILLES[effet], f)
		_perso.taille = maxf(t, 0.2)
		if porteur is Joueur:
			(porteur as Joueur).grandeur = lerpf(1.0, TAILLES[effet], smoothstep(0.0, 1.0, _force))
	if _forme:
		_forme.vitesse = _vitesse
		_forme.scale = Vector3.ONE * maxf(f, 0.05)
		if porteur is Joueur:
			(porteur as Joueur).abaisse = float(ABAISSE[effet]) * smoothstep(0.0, 1.0, _force)
		if effet == "papillon" and porteur is Joueur:
			(porteur as Joueur).pesanteur = 0.16
			(porteur as Joueur).vole = true
	if _tete:
		_tete.facteur = lerpf(1.0, 2.5, f)
	if _voile:
		_voile.set_shader_parameter("force", _force if effet != "fantome" else 1.0)
	if effet == "fantome":
		(_perso.get_child(0) as Node3D).position.y = (0.20 + 0.07 * sin(_t * 1.9)) * _force
	if effet == "lune" and porteur is Joueur:
		(porteur as Joueur).pesanteur = 0.14
	if effet == "danse":
		_danser()
	if porteur is JoueurDistant:
		(porteur as JoueurDistant).hauteur_du_nom = 2.10 * _perso.taille if _tete == null else 2.10 + 0.42 * _force
		if _forme:
			(porteur as JoueurDistant).hauteur_du_nom = 1.75


## Ses pieds n'en font qu'à leur tête : dès qu'il s'arrête, il danse.
func _danser() -> void:
	var j := porteur as Joueur
	if j == null:
		return                                             # un ami : son jeu nous dit quelle danse il fait
	j.folie = _force
	if j.danse or j.assis or j.en_route() or not j.libre or _perso.geste.geste != "" or j.commande() != Vector2.ZERO:
		return
	var toutes := Geste.DANSES.keys()
	var laquelle: String = toutes[randi() % toutes.size()]
	_perso.geste.jouer(laquelle, 4.0)
	danse_forcee.emit(laquelle, 4.0)


## De 0 à 1, en dépassant un peu : un effet de ressort.
static func _elan(x: float) -> float:
	var y := x - 1.0
	return 1.0 + 2.7 * y * y * y + 1.7 * y * y
