extends SceneTree
## Atelier du film : peint la lettre de bienvenue et le relief des pièces.
##   tester.ps1 -Script res://outils/film/peindre.gd -Fenetre -Taille 320x180      -> modeles/lettre.png, piece_relief.png

const D := "res://outils/film/modeles/"
const PARCHEMIN := """shader_type canvas_item;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
void fragment() {
	float a = texture(bruit, UV * vec2(1.3, 1.8)).r * 0.6 + texture(bruit, UV * vec2(4.1, 5.7)).g * 0.4;
	float fibres = texture(bruit, UV * vec2(3.0, 42.0)).r * 0.5 + texture(bruit, UV * vec2(30.0, 4.0)).g * 0.5;
	vec3 c = mix(vec3(0.99, 0.94, 0.83), vec3(0.92, 0.82, 0.64), smoothstep(0.35, 0.75, a));
	c *= 0.965 + 0.07 * fibres;
	vec2 d = min(UV, 1.0 - UV) * vec2(1.0, 1.4);
	c *= mix(vec3(0.72, 0.52, 0.36), vec3(1.0), smoothstep(-0.01, 0.10, min(d.x, d.y) + 0.03 * a));
	COLOR = vec4(c, 1.0);
}"""


func _initialize() -> void:
	_t.call_deferred()


func _police(nom: String) -> SystemFont:
	var s := SystemFont.new()
	s.font_names = PackedStringArray([nom])
	s.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return s


func _ecrire(v: Node, texte: String, y: float, taille: int, police: Font, couleur: Color, large := 1400.0) -> void:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_override("font", police)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(large, taille * 1.4)
	v.add_child(l)


func _cadre(v: Node, marge: float, epais: float, coin: float, taille: Vector2, couleur: Color) -> void:
	var l := Line2D.new()
	var p := PackedVector2Array()
	for q: Array in [[Vector2(marge, marge), 1.0, 1.0], [Vector2(taille.x - marge, marge), -1.0, 1.0], [Vector2(taille.x - marge, taille.y - marge), -1.0, -1.0], [Vector2(marge, taille.y - marge), 1.0, -1.0]]:
		var c: Vector2 = q[0]
		var arc := PackedVector2Array()
		for i in 13:                                             # coins rentrants, comme un menu de fête
			var a := PI * 0.5 * i / 12.0
			arc.append(c + Vector2(cos(a) * q[1], sin(a) * q[2]) * coin)
		if q[1] * q[2] > 0.0:
			arc.reverse()
		p.append_array(arc)
	l.points = p
	l.closed = true
	l.width = epais
	l.default_color = couleur
	l.antialiased = true
	v.add_child(l)


func _photo(v: SubViewport, nom: String) -> void:
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	for k in 3:
		await process_frame
	var im := v.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_png(D + nom + ".png")
	print(nom, " : ", im.get_size())


func _t() -> void:
	if "aile" in OS.get_cmdline_user_args():
		_aile()
		quit(0)
		return
	# --- La lettre
	var v := SubViewport.new()
	v.size = Vector2i(1400, 1960)
	root.add_child(v)
	var fond := ColorRect.new()
	fond.size = Vector2(1400, 1960)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = PARCHEMIN
	m.set_shader_parameter("bruit", load("res://textures/bruit.png"))
	fond.material = m
	v.add_child(fond)
	var or_ := Color("b8813a")
	_cadre(v, 74, 9, 96, Vector2(1400, 1960), or_)
	_cadre(v, 100, 3, 92, Vector2(1400, 1960), or_)
	var pap := TextureRect.new()
	pap.texture = load("res://textures/papillon.png")
	pap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pap.size = Vector2(430, 360)
	pap.position = Vector2(485, 150)
	v.add_child(pap)
	var belle := _police("Monotype Corsiva")
	var encre := Color("3c1546")
	_ecrire(v, "Bienvenue", 500, 268, belle, encre)
	_ecrire(v, "chez les LIFE", 770, 176, belle, encre)
	var filet := Line2D.new()
	filet.points = PackedVector2Array([Vector2(440, 1052), Vector2(960, 1052)])
	filet.width = 4
	filet.default_color = or_
	v.add_child(filet)
	var y := 1090.0
	for ligne: String in ["Cette tenue est la tienne,", "ces pièces aussi.", "Le reste, nous le vivrons", "ensemble."]:
		_ecrire(v, ligne, y, 112, belle, encre)
		y += 128.0
	_ecrire(v, "Les LIFE", 1600, 124, belle, Color("8a4a1c"))
	await _photo(v, "lettre")
	# --- Le relief d'une pièce : clair = haut
	var w := SubViewport.new()
	w.size = Vector2i(1024, 1024)
	root.add_child(w)
	var noir := ColorRect.new()
	noir.size = Vector2(1024, 1024)
	noir.color = Color(0.30, 0.30, 0.30)
	w.add_child(noir)
	for q: Array in [[486.0, 44.0, 0.95], [432.0, 7.0, 0.62]]:
		var l := Line2D.new()
		var p := PackedVector2Array()
		for i in 129:
			p.append(Vector2(512, 512) + Vector2.from_angle(TAU * i / 128.0) * float(q[0]))
		l.points = p
		l.width = q[1]
		l.default_color = Color(q[2], q[2], q[2])
		w.add_child(l)
	for i in 56:
		var b := Polygon2D.new()
		var p := PackedVector2Array()
		for k in 12:
			p.append(Vector2.from_angle(TAU * k / 12.0) * 9.0)
		b.polygon = p
		b.position = Vector2(512, 512) + Vector2.from_angle(TAU * i / 56.0) * 450.0
		b.color = Color(0.85, 0.85, 0.85)
		w.add_child(b)
	var pp := TextureRect.new()
	pp.texture = load("res://textures/papillon.png")
	pp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pp.size = Vector2(690, 560)
	pp.position = Vector2(167, 175)
	var g := ShaderMaterial.new()
	g.shader = Shader.new()
	g.shader.code = "shader_type canvas_item; void fragment() { vec4 t = texture(TEXTURE, UV); float h = 0.55 + 0.45 * smoothstep(0.05, 0.75, dot(t.rgb, vec3(0.4, 0.5, 0.1))); COLOR = vec4(vec3(h), smoothstep(0.3, 0.7, t.a)); }"
	pp.material = g
	w.add_child(pp)
	_ecrire(w, "LIFE", 690, 190, _police("Palatino Linotype"), Color(0.95, 0.95, 0.95), 1024.0)
	await _photo(w, "piece_relief")
	_aile()
	quit(0)


func _aile() -> void:
	# --- L'aile de vitrail, sans son fond : on remplit de vide depuis les bords, jusqu'au cerne d'or.
	var a := (load("res://textures/aile_scene.png") as Texture2D).get_image()
	if a.is_compressed():
		a.decompress()
	a.clear_mipmaps()
	a.convert(Image.FORMAT_RGBA8)
	var t := a.get_size()
	var vu := PackedByteArray()
	vu.resize(t.x * t.y)
	var pile := PackedInt32Array()
	for x in t.x:
		pile.append_array([x, (t.y - 1) * t.x + x])
	for y in t.y:
		pile.append_array([y * t.x, y * t.x + t.x - 1])
	var n := 0
	while not pile.is_empty():
		var i := pile[pile.size() - 1]
		pile.resize(pile.size() - 1)
		if vu[i]:
			continue
		var x := i % t.x
		var y := i / t.x
		var c := a.get_pixel(x, y)
		if c.r > 0.62 and c.g > 0.40:
			continue
		vu[i] = 1
		n += 1
		a.set_pixel(x, y, Color(0.80, 0.50, 0.20, 0.0))
		if x > 0: pile.append(i - 1)
		if x < t.x - 1: pile.append(i + 1)
		if y > 0: pile.append(i - t.x)
		if y < t.y - 1: pile.append(i + t.x)
	a.save_png(D + "aile.png")
	print("aile : ", t, ", fond ", 100 * n / (t.x * t.y), " %")
