extends SceneTree
## L'icône de l'application pour téléphone (1024 x 1024, sans transparence : Apple l'exige). À lancer dans une fenêtre :
##   outils\tester.ps1 -Script res://outils/publication/icone.gd -Fenetre -Taille 512x512

const COTE := 1024


func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(COTE, COTE)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	_halo(v, Vector2(512, 470), 900.0, Color("7a2a86"), Color("1c0a2c"))
	_halo(v, Vector2(512, 430), 520.0, Color(1.0, 0.62, 0.22, 0.75), Color(1.0, 0.45, 0.35, 0.0))
	var i := (load("res://textures/papillon.png") as Texture2D).get_image()
	if i.is_compressed():
		i.decompress()
	i.clear_mipmaps()
	i.convert(Image.FORMAT_RGBA8)
	i.fix_alpha_edges()
	i.resize(900, 900, Image.INTERPOLATE_LANCZOS)
	var p := TextureRect.new()
	p.texture = ImageTexture.create_from_image(i)
	p.position = Vector2(62, -2)
	p.modulate = Color(1.12, 1.10, 1.06)
	v.add_child(p)
	var l := Cadre.texte("LIFE", 196, Color("ffe2ab"), true)
	l.position = Vector2(0, 716)
	l.size = Vector2(COTE, 230)
	v.add_child(l)
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_png("res://outils/publication/icone_iphone.png")
	quit(0)


## Une lumière ronde.
func _halo(parent: Node, centre: Vector2, rayon: float, dedans: Color, dehors: Color) -> void:
	var g := Gradient.new()
	g.set_color(0, dedans)
	g.set_color(1, dehors)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.width = COTE
	t.height = COTE
	t.fill_from = centre / COTE
	t.fill_to = (centre + Vector2(rayon, 0)) / COTE
	var r := TextureRect.new()
	r.texture = t
	r.size = Vector2(COTE, COTE)
	parent.add_child(r)
