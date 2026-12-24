class_name ArretSurImage
extends CanvasLayer
## Pendant un jeu d'écran, la caméra ne bouge pas et l'image du jeu couvre presque tout : la salle derrière est donc photographiée une
## fois, puis la carte graphique cesse de la redessiner. Toute sa force va au jeu. La photo est refaite si la caméra bouge ou si la
## fenêtre change de taille ; la salle se remet à vivre dès que ce nœud s'en va.

var _de: Camera3D                          # la caméra du joueur
var _lieu: Lieu
var _vue: SubViewport
var _camera: Camera3D
var _image: TextureRect
var _ou := Transform3D.IDENTITY            # d'où la photo a été prise
var _taille := Vector2i.ZERO
var _en_cours := false


static func creer(camera: Camera3D, lieu: Lieu) -> ArretSurImage:
	var a := ArretSurImage.new()
	a._de = camera
	a._lieu = lieu
	return a


func _init() -> void:
	layer = 0                                                  # sous l'interface
	_vue = SubViewport.new()
	_vue.msaa_3d = Viewport.MSAA_4X
	_vue.positional_shadow_atlas_size = 0
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_camera = Camera3D.new()
	_vue.add_child(_camera)
	add_child(_vue)
	_image = TextureRect.new()
	_image.set_anchors_preset(Control.PRESET_FULL_RECT)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_SCALE
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.visible = false
	add_child(_image)


func _process(_d: float) -> void:
	if _en_cours or not is_instance_valid(_de):
		return
	if not _image.visible or _taille != _grandeur() or not _ou.is_equal_approx(_de.global_transform):
		_photographier()


func _grandeur() -> Vector2i:
	var v := get_viewport()
	return Vector2i(Vector2(v.get("size") as Vector2i) * v.scaling_3d_scale).maxi(2)


func _photographier() -> void:
	_en_cours = true
	_ou = _de.global_transform
	_taille = _grandeur()
	_vue.world_3d = _de.get_world_3d()
	_vue.size = _taille
	_camera.global_transform = _ou
	_camera.fov = _de.fov
	_camera.near = _de.near
	_camera.far = _de.far
	_camera.cull_mask = _de.cull_mask
	_camera.keep_aspect = _de.keep_aspect
	_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	_image.texture = _vue.get_texture()
	_image.visible = true
	_arreter(true)
	_en_cours = false


func _arreter(oui: bool) -> void:
	get_viewport().disable_3d = oui
	if is_instance_valid(_lieu):
		_lieu.fige = oui


func _exit_tree() -> void:
	_arreter(false)
