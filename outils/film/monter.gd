extends SceneTree
## Atelier : assemble le film. Passe les images calculées par film.gd avec leurs fondus, leurs couleurs, les paroles, le
## titre et la bande-son ; Godot enregistre le tout.
##   tester.ps1 -Script res://outils/film/monter.gd -Fenetre -Taille 1600x800 -Cadence 30 -Film C:/dossier/film.ogv -Suite "C:/dossier/images"
## Pour essayer : -Suite "C:/images essai=C:/sortie 1.5 7.2 92.6" écrit seulement ces instants, en images.

const Scenario := preload("res://outils/film/scenario.gd")
const Bande := preload("res://outils/film/bande.gd")
## Ce qui relie un plan au précédent : ["fondu", secondes], ["paupieres"] ou ["blanc"].
const LIENS := {
	"pont": ["fondu", 0.5], "nef": ["blanc"], "descente": ["paupieres"], "visage": ["paupieres"], "chemin": ["fondu", 0.4], "adieu": ["paupieres"],
	"serre": ["fondu", 0.7], "tenue": ["fondu", 0.5], "cadeaux": ["paupieres"], "lettre": ["fondu", 0.4],
}
const OUVERTURE := "Il existe un soir qui ne finit pas."

var dossier := ""
var m: ShaderMaterial
var calque: Control
var t := 0.0
var _cache := {}                            # chemin -> ImageTexture
var _attente := {}                          # chemin -> numéro de tâche
var _pretes := {}                           # chemin -> Image
var _verrou := Mutex.new()
var _ecrite: SystemFont
var _titre: Control
var _papillon: Texture2D
var _lueur: Texture2D                       # sa lumière, floue, dessinée dessous
var _envol: Array[Dictionary] = []


func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	var a := OS.get_cmdline_user_args()
	dossier = a[0]
	_preparer()
	if a.size() > 1 and a[1].begins_with("essai="):
		var sortie := a[1].substr(6)
		DirAccess.make_dir_recursive_absolute(sortie)
		for s in a.slice(2):
			_montrer(float(s))
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%06.2f.jpg" % [sortie, float(s)], 0.92)
		quit(0)
		return
	var bande := Bande.new()
	root.add_child(bande)
	for i in roundi(Scenario.duree() * Scenario.IMAGES):
		var u := float(i) / Scenario.IMAGES
		_montrer(u)
		bande.avancer(u)
		await process_frame
	quit(0)


func _preparer() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var taille := Vector2(root.size)
	var fond := ColorRect.new()
	fond.size = taille
	m = ShaderMaterial.new()
	m.shader = load("res://outils/film/montage.gdshader")
	fond.material = m
	root.add_child(fond)
	_ecrite = SystemFont.new()
	_ecrite.font_names = ["Monotype Corsiva", "Segoe Script", "serif"]
	_dorer_le_papillon()
	var alea := RandomNumberGenerator.new()
	alea.seed = 21
	for k in 90:                                                # poussière d'or et papillons qui s'échappent de la lettre
		_envol.append({"x": alea.randf_range(-0.16, 0.16), "y": alea.randf_range(-0.30, 0.34), "vx": alea.randf_range(-0.34, 0.34), "vy": alea.randf_range(-0.50, -0.10),
			"r": alea.randf(), "t": alea.randf_range(0.0, 0.5), "p": alea.randf() * TAU, "ailes": k < 13})
	# Tout ce qui est écrit : dessiné par-dessus, à l'échelle d'une image de 768 lignes comme dans le jeu.
	calque = Control.new()
	calque.scale = Vector2.ONE * taille.y / 768.0
	calque.size = taille / calque.scale.x
	calque.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	calque.draw.connect(_ecrire)
	root.add_child(calque)
	_titre = Control.new()
	_titre.position = calque.size * 0.5
	_titre.scale = Vector2.ONE
	calque.add_child(_titre)
	_titre.add_child(Icone.creer("papillon", Vector2(0, -90), 150))
	var l := Cadre.texte("LIFE", 74, Cadre.DORE, true)
	l.position = Vector2(-300, -20)
	l.size = Vector2(600, 90)
	_titre.add_child(l)
	_titre.modulate.a = 0.0


# --- Les images ---------------------------------------------------------------------------------------------------------------------------------

func _chemin(plan: String, i: int) -> String:
	return "%s/%s/%04d.jpg" % [dossier, plan, clampi(i, 0, roundi(Scenario.PLANS[plan] * Scenario.IMAGES) - 1)]


func _lire(chemin: String) -> void:
	var im := Image.load_from_file(chemin)
	if im:
		im.generate_mipmaps()
	_verrou.lock()
	_pretes[chemin] = im
	_verrou.unlock()


func _demander(chemin: String) -> void:
	if not _cache.has(chemin) and not _attente.has(chemin):
		_attente[chemin] = WorkerThreadPool.add_task(_lire.bind(chemin))


func _texture(chemin: String) -> ImageTexture:
	if not _cache.has(chemin):
		_demander(chemin)
		WorkerThreadPool.wait_for_task_completion(_attente[chemin])
		_attente.erase(chemin)
		_verrou.lock()
		var im: Image = _pretes[chemin]
		_pretes.erase(chemin)
		_verrou.unlock()
		if im == null:
			print("il manque ", chemin)
			im = Image.create(8, 4, true, Image.FORMAT_RGB8)
		_cache[chemin] = ImageTexture.create_from_image(im)
		while _cache.size() > 6:
			_cache.erase(_cache.keys()[0])
	return _cache[chemin]


func _montrer(u: float) -> void:
	t = u
	var noms: Array = Scenario.PLANS.keys()
	var k := 0
	while k < noms.size() - 1 and t >= Scenario.debut(noms[k + 1]) - 0.0001:
		k += 1
	var plan: String = noms[k]
	var local := t - Scenario.debut(plan)
	var i := int(floorf(local * Scenario.IMAGES + 0.001))
	for j in range(1, 7):                                       # les suivantes se préparent pendant ce temps
		if i + j >= 0 and i + j < roundi(Scenario.PLANS[plan] * Scenario.IMAGES):
			_demander(_chemin(plan, i + j))
	m.set_shader_parameter("ici", _texture(_chemin(plan, i)))
	# Le lien avec le plan d'avant et celui d'après.
	var melange := 1.0
	var ferme := 0.0
	var blanc := 0.0
	var lien: Array = LIENS.get(plan, [""])
	if lien[0] == "fondu" and local < lien[1]:
		melange = smoothstep(0.0, 1.0, (local + 1.0 / Scenario.IMAGES) / (float(lien[1]) + 1.0 / Scenario.IMAGES))
		m.set_shader_parameter("avant", _texture(_chemin(noms[k - 1], 100000)))
	elif lien[0] == "paupieres":
		ferme = 1.0 - smoothstep(0.02, 0.36, local)
	elif lien[0] == "blanc":
		blanc = pow(1.0 - smoothstep(0.0, 1.5, local), 1.5)
	if k + 1 < noms.size():
		var reste := Scenario.debut(noms[k + 1]) - t
		var suivant: String = LIENS[noms[k + 1]][0]
		if suivant == "paupieres":
			ferme = maxf(ferme, 1.0 - smoothstep(0.0, 0.20, reste))
		elif suivant == "blanc":
			blanc = maxf(blanc, pow(1.0 - smoothstep(0.0, 1.15, reste), 2.0))
	# Le réveil : les paupières s'entrouvrent, se referment, puis s'ouvrent pour de bon.
	if plan == "eveil":
		var o := 0.42 * smoothstep(0.0, 0.45, local) * smoothstep(0.95, 0.60, local) + smoothstep(0.90, 1.9, local)
		ferme = maxf(ferme, 1.0 - clampf(o, 0.0, 1.0))
		m.set_shader_parameter("trouble", 3.4 * (1.0 - smoothstep(0.4, 2.2, local)))
	else:
		m.set_shader_parameter("trouble", 0.0)
	var fige := maxf(t - Scenario.arret(), 0.0)
	m.set_shader_parameter("melange", melange)
	m.set_shader_parameter("ferme", ferme)
	m.set_shader_parameter("blanc", blanc)
	m.set_shader_parameter("noir", 1.0 if t < Scenario.NOIR else 0.0)
	m.set_shader_parameter("fige", fige)
	m.set_shader_parameter("zoom", 1.0 + 0.035 * (1.0 - exp(-fige * 1.1)))
	var ti := smoothstep(1.75, 2.75, fige)
	m.set_shader_parameter("titre", ti)
	_titre.modulate.a = smoothstep(2.1, 3.0, fige)
	_titre.scale = Vector2.ONE * (0.94 + 0.06 * smoothstep(2.1, 3.6, fige))
	calque.queue_redraw()


# --- Ce qui est écrit ---------------------------------------------------------------------------------------------------------------------------

func _ecrire() -> void:
	var c := calque.size * 0.5
	if t < Scenario.NOIR:
		var a := smoothstep(0.35, 1.15, t) * smoothstep(2.95, 2.35, t)
		_ligne(_ecrite, OUVERTURE, 46, c + Vector2(0, 14), Color(0.97, 0.86, 0.66, a))
		return
	for plan: String in Scenario.DITS:
		var local := t - Scenario.debut(plan)
		for d: Array in Scenario.DITS[plan]:
			if local > d[0] - 0.05 and local < d[1] + 0.35:
				_parole(d[2], local - float(d[0]), float(d[1]) - float(d[0]))
	var fige := t - Scenario.arret()
	if fige > 0.0:
		_dessiner_envol(fige, c)


## Une parole de Niham : son nom, puis les mots, qui apparaissent l'un après l'autre.
func _parole(texte: String, u: float, duree: float) -> void:
	var lignes := texte.split("\n")
	var bas := calque.size.y - 62.0
	var fin := 1.0 - smoothstep(duree, duree + 0.35, u)
	var taille := 31
	var f := Cadre.police()
	var y := bas - (lignes.size() - 1) * 40.0
	_ligne(f, "NIHAM", 16, Vector2(calque.size.x * 0.5, y - 36.0), Color(Cadre.DORE, smoothstep(0.0, 0.3, u) * fin), 5.0)
	var rang := 0
	for l in lignes:
		var large := f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		var x := calque.size.x * 0.5 - large * 0.5
		for mot in l.split(" "):
			var a := smoothstep(0.0, 0.28, u - rang * 0.085) * fin
			_mot(f, mot, taille, Vector2(x, y), Color(Cadre.CREME, a))
			x += f.get_string_size(mot + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
			rang += 1
		y += 40.0


func _mot(f: Font, s: String, taille: int, p: Vector2, c: Color) -> void:
	for o: Array in [[7, 0.16], [4, 0.28], [2, 0.45]]:               # une ombre douce, pour lire sur toutes les images
		calque.draw_string_outline(f, p + Vector2(0, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, o[0] * 2, Color(0.09, 0.02, 0.11, float(o[1]) * c.a))
	calque.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, c)


func _ligne(f: Font, s: String, taille: int, centre: Vector2, c: Color, espace := 0.0) -> void:
	if c.a <= 0.0:
		return
	if espace == 0.0:
		var g := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		_mot(f, s, taille, centre - Vector2(g * 0.5, 0), c)
		return
	var large := -espace
	for k in s.length():
		large += f.get_string_size(s[k], HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x + espace
	var x := centre.x - large * 0.5
	for k in s.length():
		_mot(f, s[k], taille, Vector2(x, centre.y), c)
		x += f.get_string_size(s[k], HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x + espace


## Le papillon du jeu, en plus lumineux, avec ses réductions (sans elles, il grésille quand il est petit).
func _dorer_le_papillon() -> void:
	var i := (load("res://textures/papillon.png") as Texture2D).get_image()
	if i.is_compressed():
		i.decompress()
	i.clear_mipmaps()
	i.convert(Image.FORMAT_RGBA8)
	i.fix_alpha_edges()
	i.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	var l := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var c := i.get_pixel(x, y)
			l.set_pixel(x, y, Color(1.0, 0.66, 0.24, c.a))
			i.set_pixel(x, y, Color(minf(c.r * 1.12 + 0.12, 1.0), minf(c.g * 1.35 + 0.12, 1.0), minf(c.b * 1.3 + 0.08, 1.0), c.a))
	i.generate_mipmaps()
	_papillon = ImageTexture.create_from_image(i)
	l.resize(14, 14, Image.INTERPOLATE_LANCZOS)
	l.resize(128, 128, Image.INTERPOLATE_CUBIC)
	_lueur = ImageTexture.create_from_image(l)


## Quand l'image s'arrête, la lettre laisse partir des papillons et de la poussière d'or.
func _dessiner_envol(fige: float, c: Vector2) -> void:
	var h := calque.size.y
	for e in _envol:
		var u: float = fige - float(e.t)
		if u <= 0.0:
			continue
		var p := c + Vector2(e.x + e.vx * (1.0 - exp(-u * 0.9)) + 0.02 * sin(u * 2.3 + e.p), e.y + e.vy * (1.0 - exp(-u * 0.8)) + 0.012 * sin(u * 3.1 + e.p)) * h
		var a := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(3.0, 4.1, u) * 0.6)
		if e.ailes:
			var g := lerpf(34.0, 82.0, e.r)
			var bat := 0.25 + 0.75 * absf(sin(u * 9.0 + e.p))
			calque.draw_set_transform(p, float(e.vx) * 1.4, Vector2(bat, 1.0))
			calque.draw_texture_rect(_lueur, Rect2(-g * 0.9, -g * 0.9, g * 1.8, g * 1.8), false, Color(1, 1, 1, 0.42 * a))
			calque.draw_texture_rect(_papillon, Rect2(-g * 0.5, -g * 0.5, g, g), false, Color(1, 1, 1, a))
			calque.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			var scintille := 0.55 + 0.45 * sin(u * 6.0 + float(e.p) * 3.0)
			var r := lerpf(1.2, 3.6, e.r)
			calque.draw_circle(p, r * 3.0, Color(1.0, 0.72, 0.35, 0.10 * a * scintille))
			calque.draw_circle(p, r, Color(1.0, 0.88, 0.62, 0.85 * a * scintille))
