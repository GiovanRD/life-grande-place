extends SceneTree
## Atelier : fait le portrait de chaque poisson et de chaque trésor du lac, de profil, dans textures/poissons.png.
##   outils\tester.ps1 -Script res://outils/poissons.gd -Fenetre
## « planche C:/image.jpg » en plus : la même chose sur un fond, pour les regarder.

func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	var o := OS.get_cmdline_user_args()
	var case := ModelePoisson.PORTRAIT
	var lignes := ceili(Poissons.TOUS.size() / float(ModelePoisson.COLONNES))
	var tout := Image.create(case.x * ModelePoisson.COLONNES, case.y * lignes, false, Image.FORMAT_RGBA8)
	var v := SubViewport.new()
	v.size = case * 2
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
	for l: Array in [[Vector3(-35, 60, 0), Color(1.0, 0.90, 0.78), 1.25], [Vector3(30, 130, 0), Color(1.0, 0.60, 0.80), 0.5]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_color = l[1]
		s.light_energy = l[2]
		v.add_child(s)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	cam.look_at_from_position(Vector3(3.0, 0.55, 0.35), Vector3.ZERO)
	for i in Poissons.TOUS.size():
		var m := ModelePoisson.creer(i)
		if i >= Poissons.VRAIS:
			m.rotation.y = PI * 0.5 if i == Poissons.PAPILLON else 0.5
		v.add_child(m)
		var b := m.mesh.get_aabb()
		m.position = -(m.basis * b.get_center())
		cam.size = maxf(maxf(b.size.y, 0.2) * 1.12, (b.size.z if i < Poissons.VRAIS else maxf(b.size.x, b.size.z)) * float(case.y) / case.x * 1.10)
		if i >= Poissons.VRAIS:
			cam.size *= 1.25
		for k in 3:
			await process_frame
		var im := v.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(case.x, case.y, Image.INTERPOLATE_LANCZOS)
		tout.blit_rect(im, Rect2i(Vector2i.ZERO, case), Vector2i(i % ModelePoisson.COLONNES, i / ModelePoisson.COLONNES) * case)
		m.free()
	tout.fix_alpha_edges()
	tout.save_png("res://textures/poissons.png")
	if o.size() > 1 and o[0] == "planche":
		var fond := Image.create(tout.get_width(), tout.get_height(), false, Image.FORMAT_RGBA8)
		fond.fill(Color("3a1d4a"))
		fond.blend_rect(tout, Rect2i(Vector2i.ZERO, tout.get_size()), Vector2i.ZERO)
		fond.convert(Image.FORMAT_RGB8)
		fond.save_jpg(o[1], 0.92)
	print("portraits : ", Poissons.TOUS.size())
	quit(0)
