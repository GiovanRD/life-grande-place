class_name Epreuve
extends Node3D
## Une épreuve d'adresse de l'arcade, posée dans la salle : ce que partagent le panier, la rampe, le chamboule-tout, les fléchettes, les
## quilles et le tape-champignons. On lui dit `lancer(visee, force)` ; elle fait voler l'objet, compte les points et finit la partie.
## Les amis qui regardent ont la même, qui rejoue les mêmes lancers.
##
## Repère : celui de la borne, l'avant vers +Z. `visee` va de -1 (à gauche) à 1 (à droite), `force` de 0 à 1.

signal bruit(nom: String, volume: float, ou: Vector3)
signal marque(points: int, ou: Vector3, mot: String)
signal change                              # le score, le temps ou les essais
signal fini

const PESANTEUR := 9.8

var jeu := ""
var en_partie := false
var score := 0
var reste := 0.0                           # secondes, si l'épreuve est minutée
var essais := 0                            # objets qui restent, sinon
var t := 0.0
var alea := RandomNumberGenerator.new()

var _lances := 0
var _depuis := 9.0


static func creer(quel: String) -> Epreuve:
	var e: Epreuve
	match quel:
		"panier": e = Panier.new()
		"rampe": e = Rampe.new()
		"boites": e = Boites.new()
		"flechettes": e = Flechettes.new()
		"quilles": e = Quilles.new()
		_: e = Champignons.new()
	e.jeu = quel
	e.name = quel.capitalize()
	return e


func _ready() -> void:
	alea.randomize()
	monter()


# --- Ce que chaque épreuve décrit --------------------------------------------------------------------------------------------------

func monter() -> void:                     # fabrique ses objets
	pass


func preparer() -> void:                   # une partie commence
	pass


func partir(_visee: float, _force: float) -> void:                    # l'objet quitte la main
	pass


func avancer(_d: float) -> void:
	pass


## La force qui fait mouche, pour la zone verte de la jauge.
func ideale() -> float:
	return 0.70


## Le début du trajet, en pointillé, quand on vise.
func apercu(_visee: float, _force: float) -> PackedVector3Array:
	return []


## Encore des objets en l'air : on attend avant de finir.
func en_vol() -> bool:
	return false


func cadence() -> float:                   # secondes entre deux lancers
	return 0.6


# --- La partie ----------------------------------------------------------------------------------------------------------------------------

func commencer() -> void:
	var j := JeuxArcade.fiche(jeu)
	score = 0
	_lances = 0
	reste = j.get("duree", 0.0)
	essais = j.get("essais", 0)
	en_partie = true
	preparer()
	change.emit()


func arreter() -> void:
	en_partie = false


func pret() -> bool:
	return en_partie and _depuis > cadence() and (reste > 0.0 or essais > 0)


## Lance ; les amis reçoivent la même graine, donc le même vol.
func lancer(visee: float, force: float, graine: int) -> void:
	alea.seed = graine
	_depuis = 0.0
	_lances += 1
	if essais > 0:
		essais -= 1
	partir(clampf(visee, -1.5, 1.5), clampf(force, 0.0, 1.3))
	change.emit()


func gagner(points: int, ou: Vector3, mot := "") -> void:
	if en_partie:
		score = maxi(score + points, 0)
		change.emit()
	marque.emit(points, global_transform * ou, mot)


func sonner(nom: String, volume: float, ou: Vector3) -> void:
	bruit.emit(nom, volume, global_transform * ou)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	t += delta
	_depuis += delta
	if en_partie and reste > 0.0:
		var avant := ceili(reste)
		reste = maxf(reste - delta, 0.0)
		if ceili(reste) != avant:
			change.emit()
	avancer(delta)
	var minutee: bool = JeuxArcade.fiche(jeu).has("duree")
	if en_partie and not en_vol() and (reste <= 0.0 if minutee else essais <= 0 and _depuis > 0.5):
		en_partie = false
		fini.emit()


# --- De quoi fabriquer ---------------------------------------------------------------------------------------------------------------------

## Les petites pièces des jeux ne se dessinent que de près, et jamais dans le marbre : il y en a des dizaines dans la salle.
static func discret(m: MeshInstance3D, portee: float) -> MeshInstance3D:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = Lieu.COUCHE_SANS_REFLET
	m.visibility_range_end = portee
	return m


func objet(maille: Mesh, matiere: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = maille
	m.material_override = matiere
	add_child(m)
	return discret(m, 13.0)


static var _verni: ShaderMaterial

## La matière des objets vernis : quilles, boîtes, maillets…
static func verni() -> ShaderMaterial:
	if _verni == null:
		_verni = ShaderMaterial.new()
		_verni.shader = load("res://shaders/jouet.gdshader")
		_verni.set_shader_parameter("poil", 0.0)
	return _verni


## `sorte` : 0 le ballon de basket, 1 la boule de la rampe, 2 la boule des quilles, 3 la balle du chamboule-tout.
static func boule(r: float, sorte: int) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 24
	s.rings = 12
	var m := MeshInstance3D.new()
	m.mesh = s
	m.material_override = Lieu._shader("ballon", {"sorte": sorte, "rayon": r})
	return discret(m, 9.0)


## La vitesse qui mène de `a` à `b` en `duree` secondes.
static func jet(a: Vector3, b: Vector3, duree: float) -> Vector3:
	return (b - a) / duree + Vector3(0, PESANTEUR * duree * 0.5, 0)


## Les premiers points d'un vol parti de `a` à la vitesse `v`.
static func vol(a: Vector3, v: Vector3, duree: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in 12:
		var t := duree * (i + 1) / 12.0
		r.append(a + v * t - Vector3(0, PESANTEUR * t * t * 0.5, 0))
	return r


## Une visée ou une force presque juste devient juste : le doigt n'est pas une règle.
static func arrondir(x: float, tolere: float) -> float:
	return 0.0 if absf(x) < tolere else x - signf(x) * tolere


## Roule de `v` pendant `d` secondes : tourne l'objet autour du bon axe.
static func rouler(m: Node3D, v: Vector3, r: float, d: float) -> void:
	var axe := Vector3.UP.cross(v)
	if axe.length_squared() > 0.0001:
		m.basis = (Basis(axe.normalized(), v.length() * d / r) * m.basis).orthonormalized()
