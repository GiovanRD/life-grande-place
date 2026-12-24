class_name JoueurDistant
extends Node3D
## Un autre joueur du salon, tel que son jeu le décrit quinze fois par seconde : on l'affiche avec un léger retard pour
## que ses pas restent fluides. Quand il danse à deux, c'est Duo qui le place.

const RETARD := 0.16                   # secondes
const TAILLE_ETAT := 7                 # x, y, z, orientation, vitesse, hauteur du saut, ce qu'il fait
const FAIT_UN_GESTE := 1
const ASSIS := 2

var id := 0
var pseudo := ""
var lieu_id := ""
var perso: Personnage
var danse: Duo
var ici := false:                      # il est dans le même lieu que nous
	set(v):
		ici = v
		_montrer()

var _suite: Array[Array] = []          # [heure, place, orientation, vitesse, hauteur, ce qu'il fait]
var _nom: Label3D
var _geste_depuis := 0.0
var _cache := false
var hauteur_du_nom := 2.10             # une potion de Vipéria le grandit ou le rapetisse (voir Envoutement)


static func creer(id_: int, fiche: Dictionary) -> JoueurDistant:
	var j := JoueurDistant.new()
	j.id = id_
	j.name = "Joueur_%d" % id_
	j.presenter(fiche)
	return j


## Son nom, son personnage et le lieu où il se trouve (déjà vérifiés par Reseau).
func presenter(fiche: Dictionary) -> void:
	pseudo = fiche["pseudo"]
	if lieu_id != fiche["lieu"]:
		lieu_id = fiche["lieu"]
		_suite.clear()
	if perso == null or perso.id != fiche["perso"]:
		var angle := perso.rotation.y if perso else PI
		if perso:
			perso.free()
		perso = Personnage.creer(fiche["perso"])
		perso.rotation.y = angle
		add_child(perso)
	perso.porter(Lots.numero(fiche.get("lot", "")))
	if _nom == null:
		_nom = Label3D.new()
		_nom.font = Cadre.police()
		_nom.font_size = 44
		_nom.outline_size = 14
		_nom.pixel_size = 0.0030
		_nom.modulate = Cadre.DORE
		_nom.outline_modulate = Color(0.10, 0.04, 0.16, 0.9)
		_nom.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_nom.shaded = false
		_nom.layers = Lieu.COUCHE_SANS_REFLET
		_nom.position.y = 2.10
		add_child(_nom)
	_nom.text = pseudo


func _ready() -> void:
	_montrer()


func _montrer() -> void:
	visible = ici and not _suite.is_empty()
	if perso:
		perso.process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED


## Reçoit un état (nombres déjà vérifiés).
func recevoir(v: PackedFloat32Array) -> void:
	var place := Vector3(v[0], v[1], v[2])
	var premier := _suite.is_empty()
	_suite.append([_heure(), place, v[3], v[4], v[5], int(v[6])])
	if _suite.size() > 12:
		_suite.pop_front()
	if premier:
		position = place
		perso.rotation.y = v[3]
		_montrer()
		if visible and is_inside_tree():
			perso.replacer()


static func _heure() -> float:
	return Time.get_ticks_usec() / 1000000.0


func faire(geste: String, duree: float) -> void:
	if geste == "":
		perso.geste.arreter()
	else:
		perso.geste.jouer(geste, duree)
		_geste_depuis = _heure()


func est_assis() -> bool:
	return not _suite.is_empty() and int(_suite[_suite.size() - 1][5]) == ASSIS


## Il bouche la vue : on ne le dessine pas cette fois-ci (à redire à chaque image).
func cacher() -> void:
	_cache = true


func _process(delta: float) -> void:
	perso.visible = not _cache
	_nom.visible = danse == null and not _cache
	_nom.position.y = hauteur_du_nom
	_cache = false
	if not visible or danse or _suite.is_empty():
		return
	var t := _heure() - RETARD
	var a: Array = _suite[0]
	var b: Array = _suite[_suite.size() - 1]
	for i in _suite.size() - 1:
		if _suite[i + 1][0] >= t:
			a = _suite[i]
			b = _suite[i + 1]
			break
		a = _suite[i + 1]
	var f := clampf((t - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0) if b[0] > a[0] else 1.0
	var place := (a[1] as Vector3).lerp(b[1], f)
	var saut := position.distance_to(place) > 5.0
	var k := 1.0 - exp(-delta * 14.0)
	position = place if saut else position.lerp(place, k)
	perso.rotation.y = lerp_angle(perso.rotation.y, lerp_angle(a[2], b[2], f), k)
	var haut := lerpf(a[4], b[4], f)
	if haut > 0.02 and perso.position.y <= 0.0:
		perso.sauter()
	perso.position.y = haut
	perso.ombre_au_sol(haut)
	if saut:
		perso.replacer()
	var fait: int = b[5]
	if fait & ASSIS:
		if perso.geste.geste != "assis":
			perso.geste.jouer("assis")
	elif perso.geste.geste != "" and not (fait & FAIT_UN_GESTE) and _heure() - _geste_depuis > 0.8:
		perso.geste.arreter()
	perso.avancer_a(lerpf(a[3], b[3], f))


# --- Danse à deux (voir Duo) ---------------------------------------------------------------------------------------------------------

func commencer_danse(d: Duo) -> void:
	danse = d
	perso.position = Vector3.ZERO
	perso.ombre_au_sol(0.0)
	d.finie.connect(func() -> void: danse = null)


func corps_danse() -> Node3D:
	return perso


func geste_danse() -> Geste:
	return perso.geste


func marcher_danse(vitesse: float) -> void:
	perso.avancer_a(vitesse)
