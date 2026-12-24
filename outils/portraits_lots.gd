extends SceneTree
## Atelier : fait le portrait de chaque lot de l'arcade, de trois quarts, dans textures/lots.png (seize cases de 192).
##   outils\tester.ps1 -Script res://outils/portraits_lots.gd -Fenetre [-Suite "planche C:/image.jpg"]

const CASE := 192


func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	var o := OS.get_cmdline_user_args()
	var tout := Image.create(CASE * 4, CASE * 4, false, Image.FORMAT_RGBA8)
	var v := SubViewport.new()
	v.size = Vector2i.ONE * CASE * 2
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.86, 0.74, 0.92)
	env.environment.ambient_light_energy = 0.75
	v.add_child(env)
	for l: Array in [[Vector3(-42, 32, 0), Color(1.0, 0.92, 0.82), 1.15], [Vector3(-20, -110, 0), Color(1.0, 0.60, 0.80), 0.6]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_color = l[1]
		s.light_energy = l[2]
		v.add_child(s)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	cam.look_at_from_position(Vector3(0.35, 0.42, 1.6), Vector3.ZERO)
	for i in Lots.TOUS.size():
		var m := Lots.poser(i, true)
		v.add_child(m)
		var b := m.mesh.get_aabb()
		m.rotation.y = 0.28
		m.position = -(m.basis * b.get_center())
		cam.size = maxf(b.size.y * 1.10, maxf(b.size.x, b.size.z) * 1.12)
		for k in 3:
			await process_frame
		var im := v.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(CASE, CASE, Image.INTERPOLATE_LANCZOS)
		tout.blit_rect(im, Rect2i(0, 0, CASE, CASE), Vector2i(i % 4, i / 4) * CASE)
		m.free()
	tout.fix_alpha_edges()
	tout.save_png("res://textures/lots.png")
	if o.size() > 1 and o[0] == "planche":
		var fond := Image.create(tout.get_width(), tout.get_height(), false, Image.FORMAT_RGBA8)
		fond.fill(Color("3a1d4a"))
		fond.blend_rect(tout, Rect2i(Vector2i.ZERO, tout.get_size()), Vector2i.ZERO)
		fond.convert(Image.FORMAT_RGB8)
		fond.save_jpg(o[1], 0.92)
	print("portraits : ", Lots.TOUS.size())
	quit(0)
