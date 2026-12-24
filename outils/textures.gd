extends SceneTree
## Atelier : peint toutes les textures du jeu dans textures/ (aucune image ne vient d'ailleurs).
##   outils\tester.ps1 -Script res://outils/textures.gd -Fenetre [-Suite "aile ciel"]      # tout, ou celles nommées

const DOSSIER := "res://textures/"
## nom -> [largeur, hauteur, facteur de lissage, fond transparent]
const DESSINS := {
	"aile": [2048, 1024, 2, false], "vitrail": [512, 1024, 2, false], "papillon": [512, 512, 4, true],
	"banniere": [256, 1024, 2, true], "rosace": [1024, 512, 2, true], "feuillage": [1024, 1024, 2, true],
	"fleche": [256, 1024, 2, false], "icones": [512, 512, 2, true], "piece": [128, 128, 8, true],
	"statue_haute": [1024, 768, 2, false], "statue_basse": [768, 768, 2, false], "lanterne": [256, 256, 2, false], "feuillage_lac": [1024, 1024, 2, true],
}
const VUES: Array[String] = ["place", "lac", "arcade", "theatre"]
const PORTRAITS: Array[String] = ["yuston", "niham", "seigneur", "miss_tea"]
const CALCULS := {
	"dalles": [2048, 2048], "marbre": [1024, 1024], "roche": [512, 512], "ciel": [4096, 1024],
	"ciel_lac": [4096, 1024], "planches": [1024, 1024], "verrieres": [1024, 512],
	"marbre_noir": [2048, 2048], "opus": [2048, 2048], "travertin": [1024, 1024], "ciel_theatre": [4096, 1024], "damas": [1024, 1024], "voute": [1024, 1024], "onyx": [1024, 512],
	"dallage": [2048, 2048], "marbre_veine": [1024, 1024], "parquet": [1024, 1024], "globe": [512, 256],
	"ciel_viperia": [4096, 1024], "ciel_psykoria": [4096, 1024], "ecorce": [1024, 1024], "humus": [1024, 1024], "pave_ancien": [1024, 1024], "pierre_usee": [1024, 1024],
}
const SANS_RELIEF: Array[String] = ["ciel", "ciel_viperia", "ciel_psykoria", "ciel_lac", "ciel_theatre", "verrieres", "damas", "voute", "onyx", "dallage", "globe", "marbre_veine"]


func _initialize() -> void:
	_peindre.call_deferred()


func _peindre() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER)
	var voulues := OS.get_cmdline_user_args()
	if voulues.is_empty() or "bruit" in voulues:
		_bruit()
	var dessins := DESSINS.merged(PeintreArcade.DESSINS).merged(PeintreTheatre.IMAGES).merged(PeintreChateau.TOILES).merged(PeintreViperia.IMAGES).merged(PeintrePsykoria.IMAGES)
	for nom: String in dessins:
		if voulues.is_empty() or nom in voulues or ("arcade" in voulues and nom in PeintreArcade.DESSINS) or ("theatre" in voulues and nom in PeintreTheatre.IMAGES) or ("chateau" in voulues and nom in PeintreChateau.TOILES) or ("viperia" in voulues and nom in PeintreViperia.IMAGES) or ("psykoria" in voulues and nom in PeintrePsykoria.IMAGES):
			var d: Array = dessins[nom]
			var p: Peintre = PeintrePsykoria.new() if nom in PeintrePsykoria.IMAGES else PeintreViperia.new() if nom in PeintreViperia.IMAGES else PeintreChateau.new() if nom in PeintreChateau.TOILES else PeintreTheatre.new() if nom in PeintreTheatre.IMAGES else PeintreArcade.new() if nom in PeintreArcade.DESSINS else (PeintreLac.new() if nom in PeintreLac.SUJETS else Peintre.new())
			p.sujet = nom
			var im := await _photo(p, Vector2i(d[0], d[1]) * d[2], d[3])
			im.resize(d[0], d[1], Image.INTERPOLATE_LANCZOS)
			if d[3]:
				_rendre_opaque(im, nom == "pions")
			_garder(im, nom)
	for nom: String in CALCULS:
		if voulues.is_empty() or nom in voulues or ("chateau" in voulues and nom in ["dallage", "parquet", "globe", "marbre_veine"]) or ("viperia" in voulues and nom in ["ciel_viperia", "ecorce", "humus", "pave_ancien", "pierre_usee"]) or ("psykoria" in voulues and nom == "ciel_psykoria"):
			var taille := Vector2i(CALCULS[nom][0], CALCULS[nom][1])
			_garder(await _calcul(nom, taille, null), nom)
			if nom not in SANS_RELIEF:
				_garder(await _calcul("relief", taille, ImageTexture.create_from_image(Image.load_from_file(DOSSIER + nom + ".png"))), nom + "_relief")
	if voulues.is_empty() or "soie" in voulues or "chateau" in voulues:              # la soie des murs du château
		_garder(await _calcul("teinture", Vector2i(1024, 1024), _image(DOSSIER + "damas.png")), "damas_prune")
	if voulues.is_empty() or "seuil" in voulues or "chateau" in voulues:             # ce que l'on voit par la porte du château, depuis la place
		var vue := Image.load_from_file(ProjectSettings.globalize_path("res://outils/tableaux/seuil.jpg"))
		vue.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
		_garder(vue, "seuil")
	if voulues.is_empty() or "tableaux" in voulues or "chateau" in voulues:          # quatre vues du jeu, peintes à l'huile
		var mur := Image.create(2048, 1152, false, Image.FORMAT_RGBA8)
		for i in VUES.size():
			var toile := await _calcul("tableau", Vector2i(1024, 576), _image("res://outils/tableaux/%s.jpg" % VUES[i]))
			mur.blit_rect(toile, Rect2i(0, 0, 1024, 576), Vector2i(i % 2 * 1024, i / 2 * 576))
		_garder(mur, "tableaux")
	for nom in PORTRAITS:
		if voulues.is_empty() or "portraits" in voulues:
			var v := _studio(nom)
			for i in 6:
				await process_frame
			var im := v.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(256, 256, Image.INTERPOLATE_LANCZOS)
			_garder(im, "portrait_" + nom)
			v.free()
	quit(0)


## Un petit studio photo : le visage d'un membre de LIFE, pour la carte de profil.
func _studio(qui: String) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(512, 512)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("55306e")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.80, 0.66, 0.84)
	env.environment.ambient_light_energy = 0.9
	v.add_child(env)
	var cle := DirectionalLight3D.new()
	cle.look_at_from_position(Vector3(1.4, 2.0, 2.6), Vector3.ZERO)
	cle.light_color = Color(1.0, 0.86, 0.72)
	cle.light_energy = 1.0
	v.add_child(cle)
	var p := Personnage.creer(qui)
	v.add_child(p)
	p.anime.pause()
	p.anime.seek(0.0, true)
	var cam := Camera3D.new()
	cam.fov = 20.0
	v.add_child(cam)
	var i := p.squelette.find_bone("mixamorig_Head")
	var tete := p.squelette.get_bone_global_pose(i).origin
	var face := (p.squelette.get_bone_global_pose(i).basis * p.squelette.get_bone_global_rest(i).basis.inverse() * Vector3.BACK)
	face = Vector3(face.x, 0, face.z).normalized()
	cam.look_at_from_position(tete + face * 1.45 + Vector3(0.12, 0.10, 0), tete + Vector3(0, 0.055, 0))
	return v


func _calcul(nom: String, taille: Vector2i, source: Texture2D) -> Image:
	var r := ColorRect.new()
	r.size = taille
	var m := ShaderMaterial.new()
	m.shader = load("res://outils/atelier_%s.gdshader" % nom)
	if source:
		m.set_shader_parameter("source", source)
	r.material = m
	return await _photo(r, taille, true)


func _image(chemin: String) -> ImageTexture:
	return ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(chemin)))


func _photo(contenu: CanvasItem, taille: Vector2i, transparent: bool) -> Image:
	var v := SubViewport.new()
	v.size = taille
	v.transparent_bg = transparent
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	v.add_child(contenu)
	root.add_child(v)
	for i in 3:
		await process_frame
	var im := v.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	v.queue_free()
	return im


func _garder(im: Image, nom: String) -> void:
	im.save_png(DOSSIER + nom + ".png")
	print(nom, " ", im.get_size())


## Le fond transparent est noir : on défait le mélange, puis on étale la couleur sous les bords (pas de liseré noir).
func _rendre_opaque(im: Image, blanc := false) -> void:
	if blanc:                                          # des pions que le jeu teinte : leurs bords doivent rester de la même couleur
		for y in im.get_height():
			for x in im.get_width():
				var c := im.get_pixel(x, y)
				if c.a > 0.004 and c.a < 0.996:
					im.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
	im.fix_alpha_edges()


## Quatre bruits qui se raccordent : R grandes taches, V moyennes, B fines, A cellules.
func _bruit() -> void:
	var canaux: Array[Image] = []
	for k in 4:
		var n := FastNoiseLite.new()
		n.seed = 7 + k
		n.noise_type = FastNoiseLite.TYPE_CELLULAR if k == 3 else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = [0.012, 0.03, 0.08, 0.03][k]
		n.fractal_octaves = [4, 4, 3, 2][k]
		canaux.append(n.get_seamless_image(256, 256))
	var im := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			im.set_pixel(x, y, Color(canaux[0].get_pixel(x, y).r, canaux[1].get_pixel(x, y).r, canaux[2].get_pixel(x, y).r, canaux[3].get_pixel(x, y).r))
	_garder(im, "bruit")
