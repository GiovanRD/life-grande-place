class_name Telephone
extends Node
## Ce qu'un téléphone a de particulier : l'encoche et les coins ronds, qui cachent les bords de l'écran, et le clavier, qui
## monte par-dessus le jeu. Quand on écrit, l'écran remonte juste assez pour que l'on voie ce que l'on tape.
## Sur ordinateur, ce nœud ne fait rien ; `essai` y imite un téléphone pour les vérifications.

const LIGNES := 860.0                      # hauteur de l'image 3D : plus fine, on ne le voit pas sur un petit écran

static var essai := Vector3.ZERO           # marge à gauche, marge à droite, hauteur du clavier (en unités de l'écran)

var _couche: CanvasLayer                   # celle que l'on a remontée
var _monte := 0.0


static func est_la() -> bool:
	return OS.has_feature("mobile") or essai != Vector3.ZERO


## Ce que l'encoche et les coins ronds prennent à gauche et à droite.
static func marges(vue: Vector2) -> Vector2:
	if essai != Vector3.ZERO:
		return Vector2(essai.x, essai.y)
	var ecran := Vector2(DisplayServer.screen_get_size())
	if not OS.has_feature("mobile") or ecran.x <= 0.0 or ecran.y <= 0.0:
		return Vector2.ZERO
	var sur := DisplayServer.get_display_safe_area()
	return Vector2(maxf(sur.position.x, 0.0), maxf(ecran.x - sur.end.x, 0.0)) / ecran.x * vue.x


## La hauteur que le clavier recouvre, zéro s'il est rangé.
static func clavier(vue: Vector2) -> float:
	if essai.z > 0.0:
		return essai.z
	var ecran := Vector2(DisplayServer.screen_get_size())
	if not OS.has_feature("mobile") or ecran.y <= 0.0:
		return 0.0
	return DisplayServer.virtual_keyboard_get_height() / ecran.y * vue.y


## La finesse de l'image 3D : un téléphone a trois fois plus de points qu'il n'en faut.
static func finesse(fenetre: Vector2) -> float:
	return clampf(LIGNES / maxf(fenetre.y, 1.0), 0.5, 1.0) if est_la() else 1.0


func _process(delta: float) -> void:
	if not est_la():
		return
	var vue := get_viewport().get_visible_rect().size
	var champ := get_viewport().gui_get_focus_owner() as LineEdit
	var but := 0.0
	if champ:
		var h := clavier(vue)
		if h > 0.0:
			but = maxf(champ.get_global_rect().end.y + 22.0 - (vue.y - h), 0.0)
		var c := champ.get_canvas_layer_node()
		if c != _couche:
			_reposer()
			_couche = c
	_monte = lerpf(_monte, but, 1.0 - exp(-delta * 14.0))
	if absf(_monte - but) < 0.5:
		_monte = but
	if is_instance_valid(_couche):
		_couche.offset.y = -_monte


func _reposer() -> void:
	if is_instance_valid(_couche):
		_couche.offset.y = 0.0
	_couche = null
	_monte = 0.0


## Toucher ailleurs que dans le champ range le clavier.
func _input(e: InputEvent) -> void:
	var t := e as InputEventScreenTouch
	if t == null or not t.pressed or not est_la():
		return
	var champ := get_viewport().gui_get_focus_owner() as LineEdit
	if champ and not champ.get_global_rect().grow(8.0).has_point(t.position + Vector2(0, _monte)):
		champ.release_focus.call_deferred()
