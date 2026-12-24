class_name PeintreArcade
extends Peintre
## Dessine les images de l'Arcade LIFE : enseignes, papillon de néon, bornes (leurs écrans sont de vraies parties, photographiées), plateau
## du flipper, planche du panier, cible, rampe, glace, piste de quilles, cristaux et feuillages exotiques.

## nom -> [largeur, hauteur, facteur de lissage, fond transparent] (même sens que dans textures.gd)
const DESSINS := {
	"neon": [512, 512, 4, false], "enseigne_arcade": [1024, 384, 2, false], "enseigne_lots": [1024, 256, 2, false],
	"bornes": [1920, 1024, 2, false], "flippers": [1024, 1024, 2, false], "enseignes_jeux": [1024, 768, 2, false], "panier": [512, 384, 2, false],
	"decor_jeux": [1536, 1024, 2, false], "piste": [256, 1024, 2, false], "glace": [512, 1024, 2, false],
	"feuillage_exotique": [1024, 1024, 2, true], "cristaux": [512, 512, 2, true], "pions": [1024, 512, 4, true],
	"moquette": [1024, 1024, 2, false], "neons_salle": [1024, 1024, 2, false],
}
## Dans « neons_salle » : huit mots sur deux colonnes (512 x 128), puis huit dessins de 256.
const MOTS_NEON: Array[Array] = [["Flippers", "ffb43a"], ["Bowling", "6ad8ff"], ["Basket", "ff8a3a"], ["Danse", "ff5aa8"], ["Rétro", "8ff0a0"], ["Adresse", "c08aff"], ["Records", "ffcf6a"], ["Hockey", "7ad0ff"]]
const DESSINS_NEON: Array[String] = ["etoile", "lune", "manche", "eclair", "couronne", "note", "coeur", "fusee"]
## Dans « bornes », chaque jeu a sa colonne de 320 : l'écran (320), le fronton (128), le flanc (576).
const BORNES: Array[String] = ["glouton", "meteores", "cristaux", "chenille", "memoire", "danse"]
const TONS_BORNES := {"glouton": Color("ff6ab4"), "meteores": Color("6ac8ff"), "cristaux": Color("a06aff"), "chenille": Color("7ff0a8"), "memoire": Color("ffb43a"), "danse": Color("ff5aa8")}
## Dans « enseignes_jeux », deux colonnes de six.
const ENSEIGNES: Array[Array] = [["Le panier d'or", "ff8a3a"], ["La rampe aux lunes", "6ac8ff"], ["Chamboule-tout", "ff5a7a"], ["Fléchettes de lune", "c08aff"], ["Quilles de cristal", "6ad8ff"], ["Tape-champignons", "ff5a6a"],
	["La pince aux trésors", "ff7ac0"], ["Danse des néons", "ff5aa8"], ["Hockey des glaces", "7ad0ff"], ["Le Papillon d'or", "ffb43a"], ["Échangez vos tickets", "ffcf6a"], ["À deux !", "8ff0a0"]]

static var _polices := {}


func _draw() -> void:
	alea.seed = hash(sujet)
	match sujet:
		"neon": _neon()
		"enseigne_arcade": _enseigne_arcade()
		"enseigne_lots": _enseigne_lots()
		"bornes": _bornes()
		"flippers": _flippers()
		"enseignes_jeux": _enseignes_jeux()
		"panier": _panier()
		"decor_jeux": _decor_jeux()
		"piste": _piste()
		"glace": _glace()
		"feuillage_exotique": _feuillages()
		"cristaux": _cristaux()
		"pions": _pions()
		"moquette": _moquette()
		"neons_salle": _neons_salle()


# --- Lettres ----------------------------------------------------------------------------------------------------------------

## Les lettres sont peintes dans l'image : la police elle-même n'est pas dans le jeu.
static func police(nom: String) -> Font:
	if not _polices.has(nom):
		var f := FontFile.new()
		f.load_dynamic_font("C:/Windows/Fonts/" + nom)
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_polices[nom] = f
	return _polices[nom]


## Texte centré en `c` ; `h` : taille de la police.
func ecrire(t: String, c: Vector2, h: int, couleur: Color, nom := "georgiab.ttf", tourne := 0.0) -> void:
	var f := police(nom)
	var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x
	draw_set_transform(c, tourne)
	draw_string(f, Vector2(-l * 0.5, (f.get_ascent(h) - f.get_descent(h)) * 0.42), t, HORIZONTAL_ALIGNMENT_LEFT, -1, h, couleur)
	draw_set_transform(Vector2.ZERO)


func ecrire_neon(t: String, c: Vector2, h: int, nom: String, tourne := 0.0) -> void:
	var f := police(nom)
	var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x
	var o := Vector2(-l * 0.5, (f.get_ascent(h) - f.get_descent(h)) * 0.42)
	draw_set_transform(c, tourne)
	for g: Array in [[46, 0.05], [28, 0.08], [14, 0.16]]:
		draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, h, g[0], Color(1.0, 0.42, 0.08, g[1]))
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, h, 7, Color("c8741c"))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, h, Color("ffe39a"))
	draw_set_transform(Vector2.ZERO)


# --- Papillon au trait --------------------------------------------------------------------------------------------------------

## Les traits du papillon : contours des quatre ailes, nervures, bordure, antennes, corps.
func _traits(c: Vector2, r: float) -> Array[PackedVector2Array]:
	var t: Array[PackedVector2Array] = []
	for cote: float in [-1.0, 1.0]:
		for basse: bool in [true, false]:
			var pts := PackedVector2Array()
			for p: Vector2 in (AILE_BASSE if basse else AILE_HAUTE):
				pts.append(c + Vector2(p.x * cote, p.y) * r)
			var bord := lisse(pts, true, 8)
			var coeur := c + Vector2(0.06 * cote, 0.07 if basse else -0.01) * r
			var n := bord.size()
			var ferme := bord.duplicate()
			ferme.append(bord[0])
			t.append(ferme)
			var dedans := PackedVector2Array()
			for i in range(int(n * 0.22), int(n * 0.90)):
				dedans.append(coeur.lerp(bord[i], 0.78 + 0.035 * sin(i * TAU * 5.0 / n)))
			t.append(dedans)
			for k in range(1, 6):
				var i := int(n * (0.14 + 0.125 * k))
				var m := coeur.lerp(bord[i], 0.5) + (bord[i] - coeur).orthogonal() * 0.06 * cote
				t.append(lisse(PackedVector2Array([coeur, m, bord[i]]), false, 10))
		t.append(lisse(PackedVector2Array([c + Vector2(0.02 * cote, -0.10) * r, c + Vector2(0.10 * cote, -0.34) * r, c + Vector2(0.26 * cote, -0.46) * r]), false, 10))
	t.append(PackedVector2Array([c + Vector2(0, -0.10) * r, c + Vector2(0, 0.42) * r]))
	return t


func papillon_trait(c: Vector2, r: float, couleur: Color, large: float) -> void:
	for t in _traits(c, r):
		draw_polyline(t, couleur, large, true)
	draw_line(c + Vector2(0, -0.10) * r, c + Vector2(0, 0.38) * r, couleur, large * 2.6, true)


func papillon_neon(c: Vector2, r: float) -> void:
	for g: Array in [[0.16, 0.035], [0.10, 0.06], [0.055, 0.12], [0.034, 0.30]]:
		papillon_trait(c, r, Color(1.0, 0.36, 0.05, g[1]), r * float(g[0]))
	papillon_trait(c, r, Color("ff9a30"), r * 0.024)
	papillon_trait(c, r, Color("fff0b4"), r * 0.011)


func _neon() -> void:
	draw_rect(Rect2(0, 0, 2048, 2048), Color.BLACK)
	papillon_neon(Vector2(1024, 1040), 900.0)


# --- Enseignes ------------------------------------------------------------------------------------------------------------------

func _enseigne_arcade() -> void:
	draw_rect(Rect2(0, 0, 2048, 768), Color("0c0607"))
	for g in 16:
		_ovale(Vector2(1024, 384), Vector2(980 - g * 56, 350 - g * 20), Color(0.42, 0.14, 0.05, 0.028))
	ecrire_neon("Arcade", Vector2(1030, 262), 262, "georgiaz.ttf")
	ecrire_neon("LIFE", Vector2(1030, 500), 236, "georgiab.ttf")
	for x: float in [-1.0, 1.0]:
		papillon_neon(Vector2(1024 + 640 * x, 470), 176.0)


func _enseigne_lots() -> void:
	draw_rect(Rect2(0, 0, 2048, 512), Color("0c0608"))
	for g in 14:
		_ovale(Vector2(900, 256), Vector2(860 - g * 56, 240 - g * 15), Color(0.42, 0.14, 0.05, 0.03))
	ecrire_neon("Les Lots", Vector2(760, 250), 300, "FRSCRIPT.TTF", -0.04)
	papillon_neon(Vector2(1330, 260), 215.0)


func _ovale(c: Vector2, r: Vector2, couleur: Color) -> void:
	var p := PackedVector2Array()
	for i in 96:
		p.append(c + Vector2(sin(TAU * i / 96.0) * r.x, cos(TAU * i / 96.0) * r.y))
	draw_colored_polygon(p, couleur)


# --- Outils des bornes ---------------------------------------------------------------------------------------------------------------

## Du haut vers le bas, d'une couleur à l'autre.
func _fondu(r: Rect2, haut: Color, bas: Color) -> void:
	draw_primitive([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)], [haut, haut, bas, bas], PackedVector2Array())


## Une lumière ronde qui s'éteint vers les bords.
func _halo(c: Vector2, r: float, couleur: Color, force := 0.5) -> void:
	for k in 24:
		draw_circle(c, r * (1.0 - k / 24.0), Color(couleur, force / 24.0 * 2.0), true, -1.0, true)


## Croissant de lune : un disque de rayon `r` mordu par un autre de rayon `r2`, décalé de `d` vers la droite.
static func croissant(c: Vector2, r: float, d: float, r2: float) -> PackedVector2Array:
	var x := (r * r - r2 * r2 + d * d) / (2.0 * d)
	var y := sqrt(maxf(r * r - x * x, 0.0))
	var a := atan2(y, x)
	var b := atan2(y, x - d)
	var p := PackedVector2Array()
	for k in 33:
		p.append(c + Vector2.from_angle(lerpf(a, TAU - a, k / 32.0)) * r)
	for k in range(1, 24):
		p.append(c + Vector2(d, 0) + Vector2.from_angle(lerpf(TAU - b, b, k / 24.0)) * r2)
	return p


## Un tube de néon : un halo, la couleur, puis le cœur presque blanc.
func _tube(p: PackedVector2Array, couleur: Color, l := 8.0) -> void:
	for g: Array in [[6.0, 0.05], [3.6, 0.09], [2.0, 0.22]]:
		draw_polyline(p, Color(couleur, g[1]), l * float(g[0]), true)
	draw_polyline(p, couleur, l, true)
	draw_polyline(p, couleur.lerp(Color.WHITE, 0.72), l * 0.42, true)


func _rond(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 65:
		p.append(c + Vector2(sin(TAU * i / 64.0), -cos(TAU * i / 64.0)) * r)
	return p


func _cadre(r: Rect2, coin: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 4:
		var c: Vector2 = [Vector2(r.end.x - coin, r.position.y + coin), r.end - Vector2.ONE * coin, Vector2(r.position.x + coin, r.end.y - coin), r.position + Vector2.ONE * coin][k]
		for i in 9:
			var a := PI * 0.5 * (k + i / 8.0)
			p.append(c + Vector2(sin(a), -cos(a)) * coin)
	p.append(p[0])
	return p


## Un mot en néon de cette couleur, réduit s'il est trop long pour `large`.
func _mot_neon(t: String, c: Vector2, h: int, couleur: Color, large: float, nom := "georgiaz.ttf") -> void:
	var f := police(nom)
	while f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x > large and h > 20:
		h -= 4
	var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x
	var o := c + Vector2(-l * 0.5, (f.get_ascent(h) - f.get_descent(h)) * 0.42)
	for g: Array in [[0.34, 0.06], [0.20, 0.10], [0.10, 0.22]]:
		draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, h, int(h * float(g[0])), Color(couleur, g[1]))
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, h, maxi(int(h * 0.055), 3), couleur.darkened(0.15))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, h, couleur.lerp(Color("fff6e4"), 0.78))


func _poussieres(r: Rect2, n: int) -> void:
	for i in n:
		var p := r.position + Vector2(alea.randf(), alea.randf()) * r.size
		draw_circle(p, alea.randf_range(1.0, 3.6), Color(1.0, 0.86, 0.94, alea.randf_range(0.2, 0.9)), true, -1.0, true)


func _ampoules(p: PackedVector2Array, pas: float, r: float) -> void:
	var reste := 0.0
	for i in range(1, p.size()):
		var l := p[i].distance_to(p[i - 1])
		while reste < l:
			var c := p[i - 1].lerp(p[i], reste / l)
			draw_circle(c, r * 2.4, Color(1.0, 0.6, 0.2, 0.16), true, -1.0, true)
			draw_circle(c, r, Color("ffe7a8"), true, -1.0, true)
			reste += pas
		reste -= l


# --- Les bornes ------------------------------------------------------------------------------------------------------------------------

## Une vraie partie, menée toute seule jusqu'à un beau moment.
static func partie(jeu: String) -> JeuEcran:
	var j := JeuEcran.creer(jeu)
	j.alea.seed = 5
	j.commencer()
	var duree: float = {"glouton": 11.0, "meteores": 5.0, "cristaux": 16.0, "chenille": 26.0, "memoire": 1.2, "danse": 14.0, "flipper": 4.2}[jeu]
	for i in int(duree * 60.0):
		var t := i / 60.0
		if j is Glouton:
			if i % 9 == 0:
				j.glisse = Glouton.DIRS[j.alea.randi() % 4]
		elif j is Meteores:
			j.axe = Vector2(sin(t * 1.3) * 0.6, cos(t * 0.9) * 0.6)
			j.feu = true
		elif j is Cristaux:
			var c := j as Cristaux
			c.feu_neuf = i % 40 == 0
			if not c.perles.is_empty():
				c.doigt = Vector2((c.perles[0][0] as Vector2).x + 20.0 * sin(t * 3.0), 600)
		elif j is Chenille:
			var c := j as Chenille
			var v := c.feuille - c.corps[0]
			j.glisse = Vector2i(signi(v.x), 0) if v.x != 0 and signi(v.x) != -c.dir.x else Vector2i(0, signi(v.y)) if v.y != 0 else Vector2i(0, 1 if c.corps[0].y < 9 else -1)
		elif j is DanseNeons:
			for f in (j as DanseNeons).fleches:
				if f["etat"] == 0 and absf(f["quand"] - (j as DanseNeons).temps) < 0.02:
					j.glisse = DanseNeons.DIRS[f["couloir"]]
		elif j is Flipper:
			j.feu = t < 0.9
			j.feu_neuf = i == 0
			j.gauche = fmod(t, 0.7) < 0.2
			j.droite = fmod(t + 0.35, 0.7) < 0.2
		j.faire_avancer(1.0 / 60.0)
		if j.termine:
			break
	if j is Memoire:
		(j as Memoire)._lueur = [0.95, 0.4, 0.4, 0.4]
	return j


func _poser(j: JeuEcran, r: Rect2) -> void:
	j.position = r.position
	j.size = r.size
	add_child(j)


func _bornes() -> void:
	draw_rect(Rect2(0, 0, 3840, 2048), Color("0d0618"))
	for i in BORNES.size():
		var jeu := BORNES[i]
		var ton: Color = TONS_BORNES[jeu]
		var x := i * 640.0
		_poser(partie(jeu), Rect2(x + 10, 10, 620, 620))
		# Le fronton.
		var r := Rect2(x, 640, 640, 256)
		_fondu(r, Color("3a1450"), Color("14061f"))
		_halo(r.get_center(), 250.0, ton, 0.22)
		_poussieres(r, 40)
		_mot_neon(JeuxArcade.JEUX[jeu]["nom"], r.get_center(), 104, ton, 540.0)
		_ampoules(_cadre(r.grow(-20.0), 26.0), 44.0, 6.0)
		_flanc(jeu, Rect2(x, 896, 640, 1152), ton)


## Le flanc : le jeu en grand, au trait de néon, et le papillon de LIFE au pied.
func _flanc(jeu: String, r: Rect2, ton: Color) -> void:
	_fondu(r, Color("4a1a66"), Color("12051e"))
	var c := r.position + Vector2(320, 430)
	for k in 9:                                   # des rayons qui partent du motif
		var a := TAU * k / 9.0 + 0.2
		var p := PackedVector2Array([c, c + Vector2(sin(a - 0.13), -cos(a - 0.13)) * 900.0, c + Vector2(sin(a + 0.13), -cos(a + 0.13)) * 900.0])
		var dedans := Geometry2D.intersect_polygons(p, PackedVector2Array([r.position, r.position + Vector2(640, 0), r.end, r.position + Vector2(0, 1152)]))
		for q in dedans:
			draw_colored_polygon(q, Color(ton, 0.10))
	_halo(c, 330.0, ton, 0.30)
	_poussieres(r, 90)
	match jeu:
		"glouton":
			for s: float in [-1.0, 1.0]:                       # une luciole : deux ailes, un ventre qui luit
				var aile := lisse(PackedVector2Array([c + Vector2(14 * s, -40), c + Vector2(120 * s, -170), c + Vector2(206 * s, -120), c + Vector2(150 * s, -20)]), true, 10)
				aile.append(aile[0])
				_tube(aile, ton, 10.0)
				_tube(lisse(PackedVector2Array([c + Vector2(20 * s, -128), c + Vector2(40 * s, -190), c + Vector2(84 * s, -214)]), false, 10), Color("fff0d0"), 7.0)
			_tube(_rond(c + Vector2(0, -92), 44.0), Color("fff0d0"), 10.0)
			_halo(c + Vector2(0, 70), 170.0, Color("ffcf6a"), 0.7)
			var ventre := lisse(PackedVector2Array([c + Vector2(0, -44), c + Vector2(66, 20), c + Vector2(50, 130), c + Vector2(0, 176), c + Vector2(-50, 130), c + Vector2(-66, 20)]), true, 10)
			ventre.append(ventre[0])
			_tube(ventre, Color("ffcf6a"), 13.0)
			for y: float in [26.0, 84.0]:
				_tube(PackedVector2Array([c + Vector2(-60, y), c + Vector2(0, y + 16), c + Vector2(60, y)]), Color("ffcf6a"), 7.0)
			for k in 5:
				_tube(_rond(c + Vector2(-196 + 98 * k, 264 + 16 * absf(k - 2)), 12.0), ton, 7.0)
		"meteores":
			_tube(PackedVector2Array([c + Vector2(0, -190), c + Vector2(118, 130), c + Vector2(0, 74), c + Vector2(-118, 130), c + Vector2(0, -190)]), Color("fff0d0"), 13.0)
			for q: Array in [[Vector2(-190, -220), 74.0], [Vector2(200, -120), 52.0], [Vector2(190, 210), 66.0]]:
				var p := PackedVector2Array()
				for i in 9:
					p.append(c + (q[0] as Vector2) + Vector2(sin(TAU * i / 8.0), cos(TAU * i / 8.0)) * float(q[1]) * (0.8 + 0.3 * float((i % 8) % 3) * 0.5))
				_tube(p, ton, 9.0)
		"cristaux":
			for j in 4:
				for i in 4 - j % 2:
					var q := c + Vector2((i - (3 - j % 2) * 0.5) * 124.0, -200 + j * 66.0)
					_tube(_cadre(Rect2(q - Vector2(54, 24), Vector2(108, 48)), 10.0), Cristaux.TONS[(i + j) % 6], 8.0)
			_tube(_rond(c + Vector2(40, 120), 24.0), Color("fff0d0"), 9.0)
			_tube(_cadre(Rect2(c + Vector2(-110, 206), Vector2(220, 34)), 16.0), ton, 11.0)
		"chenille":
			for i in 6:
				_tube(_rond(c + Vector2(-190 + i * 72, 60 * sin(i * 1.25)), 48.0), ton if i < 5 else Color("ffcf6a"), 10.0)
			_tube(PackedVector2Array([c + Vector2(176, -76), c + Vector2(204, -150)]), Color("ffcf6a"), 8.0)
			_tube(PackedVector2Array([c + Vector2(150, -80), c + Vector2(140, -156)]), Color("ffcf6a"), 8.0)
		"memoire":
			for k in 4:
				_tube(_rond(c + Vector2(sin(PI * 0.5 * k + 0.8), -cos(PI * 0.5 * k + 0.8)) * 126.0, 92.0), Memoire.TONS[k], 12.0)
		_:
			for k in 4:
				var a := PI * 0.5 * k
				var o := c + Vector2(sin(a), -cos(a)) * 140.0
				var p := PackedVector2Array()
				for q: Vector2 in [Vector2(0, -78), Vector2(70, -4), Vector2(28, -4), Vector2(28, 62), Vector2(-28, 62), Vector2(-28, -4), Vector2(-70, -4), Vector2(0, -78)]:
					p.append(o + q.rotated(a))
				_tube(p, DanseNeons.TONS[k], 10.0)
	papillon_neon(r.position + Vector2(320, 930), 150.0)


func _flippers() -> void:
	draw_rect(Rect2(0, 0, 2048, 2048), Color("0d0618"))
	_poser(partie("flipper"), Rect2(0, 0, 1120, 1920))
	var or_ := Color("ffb43a")
	var r := Rect2(1152, 0, 896, 840)                # la glace du fronton
	_fondu(r, Color("5a1c74"), Color("160722"))
	_halo(r.get_center() + Vector2(0, 90), 400.0, or_, 0.34)
	_poussieres(r, 160)
	papillon_neon(r.get_center() + Vector2(0, 120), 270.0)
	_mot_neon("Le Papillon d'or", r.position + Vector2(448, 140), 150, or_, 800.0)
	_ampoules(_cadre(r.grow(-26.0), 34.0), 58.0, 9.0)
	r = Rect2(1152, 880, 896, 400)                   # le flanc
	_fondu(r, Color("4a1a66"), Color("1a0828"))
	for k in 3:
		papillon_neon(r.position + Vector2(170 + 280 * k, 210), 104.0)
	_tube(PackedVector2Array([r.position + Vector2(0, 40), r.position + Vector2(896, 40)]), or_, 9.0)
	_tube(PackedVector2Array([r.position + Vector2(0, 360), r.position + Vector2(896, 360)]), Color("ff6ab4"), 9.0)
	r = Rect2(1152, 1320, 896, 360)                  # l'avant
	_fondu(r, Color("4a1a66"), Color("1a0828"))
	_mot_neon("LIFE", r.get_center(), 230, or_, 700.0, "georgiab.ttf")
	_tube(_cadre(r.grow(-24.0), 40.0), Color("ff6ab4"), 9.0)


# --- Les pions des jeux d'écran -----------------------------------------------------------------------------------------------------------

## De petites images blanches, que Calque teinte et pose ; leurs places sont dans Calque.CASES.
func _pions() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 4.0)
	draw_circle(_case("rond"), 56.0, Color.WHITE)
	draw_circle(_case("petit"), 12.0, Color.WHITE)
	draw_rect((Calque.CASES["plein"] as Rect2).grow(5.0), Color.WHITE)
	for k in 128:                                        # le tube et son halo, en travers ; puis un trait simple
		var y := k * 0.5
		var loin := absf(y + 0.25 - 32.0)
		draw_rect(Rect2(192, y, 32, 0.5), Color(1, 1, 1, 1.0 if loin < 7.2 else 0.58 * exp(-pow((loin - 7.2) / 9.5, 2.0))))
		if loin < 24.0:
			draw_rect(Rect2(224, y, 32, 0.5), Color.WHITE)
	for k in 32:
		draw_circle(_case("halo"), 31.0 * (1.0 - k / 32.0), Color(1, 1, 1, 0.045 + 0.0012 * k))
	_pion_papillon("", 256.0 * 0.5 / Calque.LARGE_AILES, true)
	_pion_papillon("_p", 64.0 * 0.5 / Calque.LARGE_AILES, false)
	var c := _case("cristal")
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -28), c + Vector2(20, 0), c + Vector2(0, 28), c + Vector2(-20, 0)]), Color(0.72, 0.72, 0.72))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -28), c + Vector2(7, 0), c + Vector2(0, 28), c + Vector2(-8, 0)]), Color.WHITE)
	c = _case("feuille")
	draw_colored_polygon(Calque.adoucir(PackedVector2Array([c + Vector2(-27, 19), c + Vector2(-9, -19), c + Vector2(27, -21), c + Vector2(11, 17)]), 12), Color(0.80, 0.80, 0.80))
	draw_colored_polygon(Calque.adoucir(PackedVector2Array([c + Vector2(-23, 15), c + Vector2(-8, -16), c + Vector2(24, -19)]), 12), Color(0.95, 0.95, 0.95))
	draw_line(c + Vector2(-26, 19), c + Vector2(20, -15), Color.WHITE, 3.0)
	c = _case("fantome")
	var dome := PackedVector2Array([c + Vector2(26, 14), c + Vector2(-26, 14)])
	for k in 25:
		dome.append(c + Vector2.from_angle(PI + PI * k / 24.0) * 26.0)
	draw_colored_polygon(dome, Color(0.75, 0.75, 0.75))
	draw_circle(c + Vector2(-6, -7), 14.0, Color(0.92, 0.92, 0.92))
	c = _case("fleur")
	var r := 64.0 / Calque.LARGE_FLEUR
	for k in 8:
		var p := c + Vector2.from_angle(TAU * k / 8.0) * r * 0.70
		draw_circle(p, r * 0.36, Color(0.70, 0.70, 0.70))
		draw_circle(p, r * 0.29, Color(0.86, 0.86, 0.86))
	draw_circle(c, r * 0.62, Color(0.80, 0.80, 0.80))
	draw_circle(c, r * 0.56, Color.WHITE)
	_pion_anneau(_case("anneau"), 46.0, 7.0)
	c = _case("bille")
	draw_circle(c, 28.0, Color("a9a4c4"))
	draw_circle(c + Vector2(-2, -3), 24.0, Color("cfcbe4"))
	draw_circle(c + Vector2(-5, -7), 17.0, Color("ecebff"))
	draw_circle(c + Vector2(-9, -11), 8.0, Color.WHITE)
	_pion_batte(Calque.CASES["batte"])
	_pion_brique(Calque.CASES["brique"], Calque.CASES["dure"])
	var f := PackedVector2Array()
	for q: Vector2 in [Vector2(1.0, 0), Vector2(0.05, -0.95), Vector2(0.05, -0.38), Vector2(-0.95, -0.38), Vector2(-0.95, 0.38), Vector2(0.05, 0.38), Vector2(0.05, 0.95)]:
		f.append(q * 54.0)
	draw_colored_polygon(_deplacer(f, _case("fleche")), Color(0.84, 0.84, 0.84))
	draw_colored_polygon(_deplacer(f, _case("fleche"), 0.72), Color.WHITE)
	f.append(f[0])
	f.append(f[1])
	draw_polyline(_deplacer(f, _case("fleche_bord")), Color.WHITE, 4.0)
	for k in 4:
		_pion_roche(k)
		_pion_haie(Calque.CASES["haie%d" % k])


func _case(nom: String) -> Vector2:
	return (Calque.CASES[nom] as Rect2).get_center()


static func _deplacer(p: PackedVector2Array, c: Vector2, t := 1.0) -> PackedVector2Array:
	return Transform2D(0.0, Vector2.ONE * t, 0.0, c) * p


## Ailes, ailes du dessous et corps d'un papillon ; `detail` : les nervures et les perles du bord.
func _pion_papillon(fin: String, r: float, detail: bool) -> void:
	for s: float in [-1.0, 1.0]:
		for basse: bool in [true, false]:
			var c := _case(("sous" if basse else "ailes") + fin)
			var brut := PackedVector2Array()
			for q: Vector2 in ([Vector2(0.06, 0.04), Vector2(0.66, 0.06), Vector2(0.72, 0.46), Vector2(0.40, 0.80), Vector2(0.14, 0.44)] if basse else [Vector2(0.04, -0.12), Vector2(0.34, -0.72), Vector2(0.86, -0.92), Vector2(1.02, -0.52), Vector2(0.78, -0.12), Vector2(0.10, 0.06)]):
				brut.append(Vector2(q.x * s, q.y) * r)
			var bord := Calque.adoucir(brut, 14)
			draw_colored_polygon(_deplacer(bord, c), Color(0.78, 0.78, 0.78) if detail else Color(0.90, 0.90, 0.90))
			var coeur := (Vector2(0.40, 0.32) if basse else Vector2(0.56, -0.44)) * Vector2(s, 1.0) * r
			var dedans := PackedVector2Array()
			for q in bord:
				dedans.append(coeur.lerp(q, 0.84))
			draw_colored_polygon(_deplacer(dedans, c), Color.WHITE)
			if detail:
				var pied := Vector2(0.08 * s, 0.10 if basse else -0.04) * r
				for k in 6:
					draw_line(c + pied, c + pied.lerp(bord[int(bord.size() * (0.16 + 0.115 * k))], 0.90), Color(0.74, 0.74, 0.74), 1.6, true)
				for k in 7:
					var q := bord[int(bord.size() * (0.24 + 0.075 * k))]
					draw_circle(c + coeur.lerp(q, 0.92), r * 0.020, Color.WHITE)
	var corps := _case("corps" + fin)
	var creme := Color("fff0cc")
	for s: float in [-1.0, 1.0]:
		draw_line(corps + Vector2(0, -0.34) * r, corps + Vector2(s * 0.22, -0.74) * r, creme, maxf(r * 0.045, 1.6), true)
		draw_circle(corps + Vector2(s * 0.22, -0.74) * r, maxf(r * 0.035, 1.4), creme)
	draw_line(corps + Vector2(0, -0.40) * r, corps + Vector2(0, 0.46) * r, creme, r * 0.16, true)
	draw_circle(corps + Vector2(0, 0.46) * r, r * 0.08, creme)
	draw_circle(corps + Vector2(0, -0.42) * r, r * 0.12, creme)


func _pion_anneau(c: Vector2, r: float, large: float) -> void:
	for k in 24:
		var l := large + 22.0 * (1.0 - k / 24.0)
		draw_arc(c, r, 0, TAU, 96, Color(1, 1, 1, 0.022), l)
	draw_arc(c, r, 0, TAU, 96, Color.WHITE, large, true)


## La batte du flipper, couchée vers la droite : son axe est à 20 points du bord, son bout 87 points plus loin.
func _pion_batte(r: Rect2) -> void:
	var a := r.position + Vector2(20, 32)
	var b := a + Vector2(87, 0)
	for q: Array in [[12.2, 6.8, "9a5514"], [10.6, 5.4, "ffb43a"], [6.6, 2.8, "ffe7a4"]]:
		var haut := Vector2(0, -1.0 if q[2] == "ffe7a4" else 0.0)
		draw_colored_polygon(PackedVector2Array([a + haut + Vector2(0, -q[0]), b + haut + Vector2(0, -q[1]), b + haut + Vector2(0, q[1]), a + haut + Vector2(0, q[0])]), Color(q[2] as String))
		draw_circle(a + haut, q[0], Color(q[2] as String))
		draw_circle(b + haut, q[1], Color(q[2] as String))
	draw_circle(a, 5.4, Color("7a3a10"))


## Un cristal taillé, et le givre de ceux qu'il faut toucher deux fois.
func _pion_brique(ici: Rect2, dure: Rect2) -> void:
	var r := ici.grow(-6.0)
	var o := r.position
	var t := r.size
	draw_rect(r, Color(0.56, 0.56, 0.56))
	draw_colored_polygon(PackedVector2Array([o, o + Vector2(t.x, 0), o + Vector2(t.x * 0.80, t.y * 0.42), o + Vector2(t.x * 0.18, t.y * 0.42)]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([o, o + Vector2(t.x * 0.18, t.y * 0.42), o + Vector2(t.x * 0.18, t.y * 0.70), o + Vector2(0, t.y)]), Color(0.84, 0.84, 0.84))
	draw_colored_polygon(PackedVector2Array([o + Vector2(t.x, 0), o + t, o + Vector2(t.x * 0.80, t.y * 0.70), o + Vector2(t.x * 0.80, t.y * 0.42)]), Color(0.66, 0.66, 0.66))
	draw_rect(Rect2(o + t * Vector2(0.18, 0.42), t * Vector2(0.62, 0.28)), Color(0.80, 0.80, 0.80))
	r = dure.grow(-6.0)
	o = r.position
	draw_rect(r.grow(-2.0), Color(1, 1, 1, 0.9), false, 4.0)
	for k in 3:
		draw_line(o + Vector2(t.x * (0.16 + 0.27 * k), t.y * 0.86), o + Vector2(t.x * (0.34 + 0.27 * k), t.y * 0.14), Color(1, 1, 1, 0.55), 4.0)


## Un rocher du ciel à facettes, et le liseré clair qui en fait le tour.
func _pion_roche(k: int) -> void:
	var c := _case("roche%d" % k)
	var r := 64.0 / Calque.LARGE_ROCHE
	var n := [9, 10, 8, 11][k] as int
	var tour_ := PackedVector2Array()
	var coeur := PackedVector2Array()
	for i in n:
		var q := Vector2.from_angle(TAU * (i + alea.randf_range(-0.22, 0.22)) / n)
		tour_.append(q * r * alea.randf_range(0.84, 1.10))
		coeur.append(q * r * alea.randf_range(0.42, 0.58))
	var ferme := tour_.duplicate()
	ferme.append(tour_[0])
	ferme.append(tour_[1])
	for g in 10:
		draw_polyline(_deplacer(ferme, c), Color(1, 1, 1, 0.035), 4.0 + 14.0 * (1.0 - g / 10.0))
	for i in n:
		var j := (i + 1) % n
		var clair := 0.34 + 0.20 * maxf((tour_[i] + tour_[j]).normalized().dot(Vector2(-0.6, -0.8)), 0.0) + 0.06 * (i % 2)
		draw_colored_polygon(_deplacer(PackedVector2Array([tour_[i], tour_[j], coeur[j], coeur[i]]), c), Color(clair, clair, clair))
	draw_colored_polygon(_deplacer(coeur, c), Color(0.62, 0.62, 0.62))
	for i in n:
		draw_line(c + tour_[i], c + coeur[i], Color(0.72, 0.72, 0.72), 1.2, true)
	draw_polyline(_deplacer(ferme, c), Color.WHITE, 4.2, true)
	draw_polyline(_deplacer(ferme, _case("bord%d" % k)), Color.WHITE, 1.8, true)


## Un carré de haie vu de dessus : des feuilles, plus claires au milieu.
func _pion_haie(r: Rect2) -> void:
	var c := r.get_center()
	draw_rect(r.grow(-1.0), Color(0.42, 0.42, 0.42))
	for i in 90:
		var p := Vector2(alea.randf_range(-24.0, 24.0), alea.randf_range(-24.0, 24.0))
		var haut := 1.0 - maxf(absf(p.x), absf(p.y)) / 28.0
		var g := clampf(0.50 + 0.42 * haut + alea.randf_range(-0.12, 0.12), 0.45, 1.0)
		var a := Vector2.from_angle(alea.randf() * TAU)
		var o := a.orthogonal()
		draw_colored_polygon(Calque.adoucir(PackedVector2Array([c + p + a * 6.5, c + p + o * 3.4, c + p - a * 5.0, c + p - o * 3.4]), 4), Color(g, g, g))


func _enseignes_jeux() -> void:
	for i in ENSEIGNES.size():
		var r := Rect2(i % 2 * 1024, i / 2 * 256, 1024, 256)
		var ton := Color(ENSEIGNES[i][1])
		_fondu(r, Color("35124a"), Color("13051d"))
		_halo(r.get_center(), 330.0, ton, 0.20)
		_poussieres(r, 46)
		_mot_neon(ENSEIGNES[i][0], r.get_center() + Vector2(0, -2), 128, ton, 820.0)
		_tube(_cadre(r.grow(-20.0), 36.0), Color("ffb43a"), 6.0)
		for x: float in [-1.0, 1.0]:
			_ampoules(PackedVector2Array([r.get_center() + Vector2(448 * x, -46), r.get_center() + Vector2(448 * x, 60)]), 46.0, 8.0)


# --- Les stands ---------------------------------------------------------------------------------------------------------------------------

## La planche du panier : 1,12 m sur 0,84 m ; le cercle est à 16 cm du bas.
func _panier() -> void:
	var r := Rect2(0, 0, 1024, 768)
	_fondu(r, Color("5a2478"), Color("241034"))
	_halo(Vector2(512, 330), 420.0, Color("ff8a3a"), 0.30)
	papillon_neon(Vector2(512, 250), 190.0)
	_tube(_cadre(Rect2(342, 330, 340, 250), 6.0), Color("fff0d8"), 13.0)
	_tube(_cadre(r.grow(-24.0), 30.0), Color("ffb43a"), 14.0)
	for x: float in [90.0, 934.0]:
		_ampoules(PackedVector2Array([Vector2(x, 110), Vector2(x, 670)]), 80.0, 10.0)


## Six images de 512 : 0 la cible, 1 la rampe aux lunes, 2 le pré aux champignons, 3 le fond de la pince, 4 le tapis de danse,
## 5 un panneau au papillon.
func _decor_jeux() -> void:
	draw_rect(Rect2(0, 0, 3072, 2048), Color("12051e"))
	_dessiner_cible(Rect2(0, 0, 1024, 1024))
	_dessiner_rampe(Rect2(1024, 0, 1024, 1024))
	_dessiner_pre(Rect2(2048, 0, 1024, 1024))
	var r := Rect2(0, 1024, 1024, 1024)
	_fondu(r, Color("2a1f7a"), Color("d0508e"))
	_halo(r.position + Vector2(512, 700), 460.0, Color("ffb46a"), 0.4)
	_poussieres(Rect2(r.position, Vector2(1024, 620)), 130)
	papillon_neon(r.position + Vector2(512, 420), 250.0)
	for k in 7:
		_ovale(r.position + Vector2(80 + k * 150, 1010), Vector2(130, 90 + 30 * (k % 2)), Color("7a2a78"))
		_ovale(r.position + Vector2(10 + k * 160, 1060), Vector2(120, 100), Color("4a1a58"))
	_dessiner_tapis(Rect2(1024, 1024, 1024, 1024))
	r = Rect2(2048, 1024, 1024, 1024)
	_fondu(r, Color("4a1a66"), Color("1a0828"))
	_halo(r.get_center(), 460.0, Color("ff6ab4"), 0.20)
	papillon_neon(r.get_center(), 320.0)
	_tube(_cadre(r.grow(-40.0), 90.0), Color("ffb43a"), 11.0)
	_tube(_cadre(r.grow(-74.0), 70.0), Color("ff6ab4"), 7.0)


## 0,72 m de côté, comme Flechettes.RAYONS le veut.
func _dessiner_cible(r: Rect2) -> void:
	var c := r.get_center()
	var e := 1024.0 / 0.72
	draw_circle(c, 0.352 * e, Color("e0a040"), true, -1.0, true)
	draw_circle(c, 0.338 * e, Color("1c0a2a"), true, -1.0, true)
	var tons := [Color("2c1040"), Color("6a2a9a"), Color("c04a90"), Color("f08a4a"), Color("ffe08a")]
	for k in 5:
		var i := 4 - k
		var ray := Flechettes.RAYONS[i] * e
		draw_circle(c, ray, tons[k], true, -1.0, true)
		if k < 4:
			for s in 16:                              # un secteur sur deux, plus clair
				if s % 2 == 0:
					var p := PackedVector2Array([c])
					for q in 7:
						var a := TAU * (s + q / 6.0) / 16.0
						p.append(c + Vector2(sin(a), -cos(a)) * ray)
					draw_colored_polygon(p, Color(1, 1, 1, 0.09))
		draw_arc(c, ray, 0, TAU, 96, Color("ffd884"), 5.0, true)
	for k in 4:
		var ray := (Flechettes.RAYONS[k + 1] + Flechettes.RAYONS[k]) * 0.5 * e
		ecrire(str(Flechettes.POINTS[k + 1]), c + Vector2(0, -ray), [44, 50, 58, 62][k], Color("fff2dc"))
	draw_colored_polygon(_lune(c, Flechettes.RAYONS[0] * e * 0.72), Color("a8481c"))


## Un croissant, les pointes à droite.
func _lune(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 33:
		var a := lerpf(0.62, TAU - 0.62, i / 32.0)
		p.append(c + Vector2(cos(a), sin(a)) * r)
	var d := r * 0.42
	var fin := p[32] - (c + Vector2(d, 0))
	var de := p[0] - (c + Vector2(d, 0))
	var a1 := fin.angle()
	var a0 := de.angle()
	if a1 < 0.0:
		a1 += TAU
	for i in 25:
		var a := lerpf(a1, a0, i / 24.0)
		p.append(c + Vector2(d, 0) + Vector2(cos(a), sin(a)) * lerpf(fin.length(), de.length(), i / 24.0))
	return p


## La cible de la rampe, vue de face : Rampe.LARGE de large, du bord bas au bord haut.
func _dessiner_rampe(r: Rect2) -> void:
	_fondu(r, Color("1a1a5a"), Color("5a2478"))
	_poussieres(r, 120)
	var haut := Rampe.BAS.distance_to(Rampe.HAUT)
	var e := Vector2(r.size.x / Rampe.LARGE, r.size.y / haut)
	var lunes := Rampe.LUNES.duplicate()
	lunes.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z > b.z)
	for l: Vector4 in lunes:
		var c := r.position + Vector2(r.size.x * 0.5 + l.x * e.x, r.size.y * (1.0 - l.y))
		var ton: Color = {100: Color("ffcf6a"), 50: Color("ff6ab4"), 40: Color("c08aff"), 30: Color("6ac8ff")}.get(int(l.w), Color("7ff0a8"))
		for k in 12:
			_ovale(c, Vector2(l.z * e.x, l.z * e.y) * (1.5 - k * 0.04), Color(ton, 0.05))
		_ovale(c, Vector2(l.z * e.x, l.z * e.y), Color("0a0412") if l.w > 20.0 else Color(0.05, 0.02, 0.10, 0.6))
		var bord := PackedVector2Array()
		for i in 65:
			bord.append(c + Vector2(sin(TAU * i / 64.0) * l.z * e.x, cos(TAU * i / 64.0) * l.z * e.y))
		_tube(bord, ton, 9.0)
		ecrire(str(int(l.w)), c + Vector2(0, l.z * e.y - 44.0 if l.w <= 50.0 else l.z * e.y + 40.0), 46, Color("fff2dc"))


## Le dessus du jeu : x de -0,60 à 0,60 ; z de -0,50 (en haut) à 0,46.
func _dessiner_pre(r: Rect2) -> void:
	_fondu(r, Color("1c5a3a"), Color("3a8a3a"))
	for i in 420:
		var p := r.position + Vector2(alea.randf(), alea.randf()) * r.size
		draw_line(p, p + Vector2(alea.randf_range(-7, 7), alea.randf_range(-26, -12)), Color(0.55, 0.85, 0.40, 0.35), 3.0, true)
	for i in 34:
		_fleur(r.position + Vector2(alea.randf(), alea.randf()) * r.size, alea.randf_range(12, 22), alea.randf() * TAU, [Color("ffd0ea"), Color("fff0c0"), Color("d0c0ff")][i % 3], Color("e070b0"), Color("ffcf6a"))
	var e := Vector2(r.size.x / 1.20, r.size.y / 0.96)
	for k in 9:
		var t := Champignons.trou(k)
		var c := r.position + Vector2((t.x + 0.60) * e.x, (t.z + 0.50) * e.y)
		_ovale(c, Vector2(0.142 * e.x, 0.142 * e.y), Color("5a3418"))
		_ovale(c, Vector2(0.128 * e.x, 0.128 * e.y), Color("8a5428"))
		_ovale(c, Vector2(0.114 * e.x, 0.114 * e.y), Color("0c0408"))


func _dessiner_tapis(r: Rect2) -> void:
	_fondu(r, Color("241034"), Color("160722"))
	var pas := 1024.0 / 3.0
	for j in 3:
		for i in 3:
			var c := r.position + Vector2(i + 0.5, j + 0.5) * pas
			var case_ := Rect2(c - Vector2.ONE * (pas * 0.5 - 14.0), Vector2.ONE * (pas - 28.0))
			var k := -1
			match Vector2i(i, j):
				Vector2i(1, 0): k = 2
				Vector2i(2, 1): k = 3
				Vector2i(1, 2): k = 1
				Vector2i(0, 1): k = 0
			if k < 0:
				if i == 1 and j == 1:
					papillon_neon(c, 116.0)
				else:
					_tube(_cadre(case_, 34.0), Color("7a4aa8"), 5.0)
				continue
			var ton := DanseNeons.TONS[k]
			_halo(c, 150.0, ton, 0.5)
			_tube(_cadre(case_, 34.0), ton, 9.0)
			var p := PackedVector2Array()
			for q: Vector2 in [Vector2(0, -92), Vector2(84, -4), Vector2(34, -4), Vector2(34, 78), Vector2(-34, 78), Vector2(-34, -4), Vector2(-84, -4)]:
				p.append(c + q.rotated([-PI * 0.5, PI, 0.0, PI * 0.5][k]))
			draw_colored_polygon(p, Color(ton.lerp(Color.WHITE, 0.35), 0.95))


## La piste de quilles : 1,06 m sur 8,95 m ; le lancer en bas.
func _piste() -> void:
	var e := 2048.0 / 8.95
	for i in 12:
		var x := i * 512.0 / 12.0
		var y := -alea.randf() * 300.0
		while y < 2048.0:
			var h := alea.randf_range(260, 520)
			var ton := Color("c8743c").lerp(Color("8a3f2c"), alea.randf())
			draw_rect(Rect2(x, y, 512.0 / 12.0, h), ton)
			for k in 7:
				var dx := alea.randf() * 40.0
				draw_line(Vector2(x + dx, y), Vector2(x + dx + alea.randf_range(-5, 5), y + h), Color(ton.darkened(0.35), 0.4), 1.6)
			draw_rect(Rect2(x, y, 512.0 / 12.0, h), Color("4a1c18", 0.8), false, 2.0)
			y += h
	for k in 7:                                       # les flèches de visée, en pointe
		var c := Vector2(256 + (k - 3) * 66.0, 2048.0 - (3.9 - absf(k - 3) * 0.24) * e)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -44), c + Vector2(17, 20), c + Vector2(-17, 20)]), Color("ffd884"))
	draw_rect(Rect2(0, 2048.0 - 0.52 * e, 512, 9), Color("ffcf6a"))
	for k in 5:
		draw_circle(Vector2(256 + (k - 2) * 84.0, 2048.0 - 1.5 * e), 9.0, Color("ffd884"), true, -1.0, true)
	draw_set_transform(Vector2(256, 2048.0 - 5.9 * e), 0.0, Vector2(1.0, 0.5))
	papillon_trait(Vector2.ZERO, 190.0, Color(1.0, 0.80, 0.42, 0.8), 7.0)
	draw_set_transform(Vector2.ZERO)


## La glace du hockey : 1,10 m sur 2,36 m.
func _glace() -> void:
	draw_rect(Rect2(0, 0, 1024, 2048), Color("a8dcf6"))
	_halo(Vector2(512, 1024), 900.0, Color("ffffff"), 0.5)
	for i in 90:                                      # les rayures des patins
		var p := Vector2(alea.randf() * 1024, alea.randf() * 2048)
		var a := alea.randf() * TAU
		draw_arc(p + Vector2(sin(a), cos(a)) * 300.0, 300.0, -a - 0.4, -a + 0.3, 14, Color(1, 1, 1, alea.randf_range(0.10, 0.40)), alea.randf_range(1.0, 3.0), true)
	var e := 1024.0 / 1.10
	draw_rect(Rect2(0, 1024 - 9, 1024, 18), Color("ff4a8a"))
	for y: float in [0.62, 1.74]:
		draw_rect(Rect2(0, y * e - 7, 1024, 14), Color("5a62e0"))
	draw_arc(Vector2(512, 1024), 0.235 * e, 0, TAU, 90, Color("ff4a8a"), 14.0, true)
	papillon_trait(Vector2(512, 1024), 0.20 * e, Color("e0862a"), 8.0)
	for y: float in [0.0, 2048.0]:
		draw_circle(Vector2(512, y), TableDeHockey.CAGE * e * 1.25, Color(0.42, 0.55, 1.0, 0.42), true, -1.0, true)
		draw_arc(Vector2(512, y), TableDeHockey.CAGE * e * 1.25, 0, TAU, 90, Color("ff4a8a"), 10.0, true)
	for x: float in [250.0, 774.0]:
		for y: float in [420.0, 1628.0]:
			draw_arc(Vector2(x, y), 96.0, 0, TAU, 64, Color("ff4a8a"), 9.0, true)
			draw_circle(Vector2(x, y), 15.0, Color("ff4a8a"), true, -1.0, true)


## Perles de cristal enfilées, éclairées de l'intérieur.
func _cristaux() -> void:
	for i in 16:
		var x := 32.0 + 64.0 * i
		draw_line(Vector2(x, 0), Vector2(x, 1024), Color("e8902a"), 8)
		for k in 14:
			var y := (k + 0.5 * (i % 2) + 0.25) * 1024.0 / 14.0
			var r := 25.0 if k % 3 else 29.0
			var p := PackedVector2Array([Vector2(x, y - r * 1.35), Vector2(x + r, y), Vector2(x, y + r * 1.35), Vector2(x - r, y)])
			eventail(p, Vector2(x - 5, y - 8), [[0.0, Color("fffbe8")], [0.5, Color("ffd684")], [1.0, Color("d87a1c")]])


# --- Feuillages exotiques -----------------------------------------------------------------------------------------------------------------------------

## 0 : grande feuille lisse ; 1 : palme ; 2 : fleur rose et ses feuilles ; 3 : lierre retombant.
func _feuillages() -> void:
	_grande_feuille(Vector2(512, 1000))
	_palme(Vector2(1536, 1010))
	_fleurs_roses(Vector2(512, 1536))
	_lierre(Vector2(1536, 1536))


func _grande_feuille(pied: Vector2) -> void:
	var n := 30
	var axe := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		axe.append(pied + Vector2(90.0 * sin(t * 2.2) - 30.0 * t, -970.0 * t))
	for cote: float in [-1.0, 1.0]:
		for i in range(5, n):
			var t := float(i) / n
			var u := float(i + 1) / n
			var l0 := 330.0 * pow(sin(PI * pow(clampf((t - 0.16) / 0.84, 0.0, 1.0), 0.75)), 0.8)
			var l1 := 330.0 * pow(sin(PI * pow(clampf((u - 0.16) / 0.84, 0.0, 1.0), 0.75)), 0.8)
			var clair := Color("6f9a3a").lerp(Color("c0b04a"), 0.5 * t + (0.25 if cote > 0.0 else 0.0))
			var sombre := Color("16331c").lerp(Color("4a5a20"), 0.6 * t)
			var strie := 0.86 + 0.14 * float(i % 2)
			draw_primitive([axe[i], axe[i] + Vector2(cote * l0, -l0 * 0.42), axe[i + 1] + Vector2(cote * l1, -l1 * 0.42), axe[i + 1]], [clair * strie, sombre * strie, sombre * strie, clair * strie], PackedVector2Array())
			draw_line(axe[i], axe[i] + Vector2(cote * l0 * 0.96, -l0 * 0.42), Color(0.72, 0.76, 0.36, 0.30), 4, true)
	draw_polyline(axe, Color("a8a850"), 15, true)


func _palme(pied: Vector2) -> void:
	for f in 5:
		var penche := (f - 2) * 0.46
		var axe := PackedVector2Array()
		var p := pied
		for i in 26:
			axe.append(p)
			p += Vector2.from_angle(-PI * 0.5 + penche * (0.35 + 1.5 * i / 25.0)) * (37.0 if f == 2 else 33.0)
		draw_polyline(axe, Color("5c5a26"), 9, true)
		for i in range(4, 26):
			var t := i / 25.0
			var long := 210.0 * pow(sin(PI * (0.12 + 0.86 * t)), 0.7) + 20.0
			var dir := (axe[i] - axe[i - 1]).angle()
			for cote: float in [-1.0, 1.0]:
				var ton := Color("5c8436").lerp(Color("c8b04a"), alea.randf() * 0.55)
				_feuille(axe[i], long, dir + cote * (0.95 - 0.35 * t), ton, Color("1c3a1c"))


func _fleurs_roses(c: Vector2) -> void:
	for k in 34:
		var a := alea.randf() * TAU
		var d := alea.randf_range(40, 250)
		_feuille(c + Vector2(cos(a), sin(a)) * d, alea.randf_range(150, 240), a + alea.randf_range(-0.5, 0.5), Color("6a8a36").lerp(Color("aaa040"), alea.randf() * 0.5), Color("14301a"))
	for f: Array in [[Vector2(-190, -120), 175.0], [Vector2(170, -190), 160.0], [Vector2(40, 130), 200.0], [Vector2(-240, 210), 130.0], [Vector2(290, 120), 135.0]]:
		_fleur(c + f[0], f[1], alea.randf() * TAU, Color("ffb8ee"), Color("b446ac"), Color("ffcf4a"), 8)


func _lierre(c: Vector2) -> void:
	for passe in 3:
		for k in [70, 80, 70][passe]:
			var x := alea.randf_range(-1.0, 1.0)
			var bas := 470.0 - 330.0 * pow(absf(x), 1.3) + 60.0 * sin(x * 17.0)
			var y := lerpf(-480.0, bas, pow(alea.randf(), 0.9))
			var lum := alea.randf() * (0.25 + 0.3 * passe)
			_feuille(c + Vector2(x * 470.0, y), alea.randf_range(74, 122), PI * 0.5 + alea.randf_range(-1.1, 1.1), Color("3c5c28").lerp(Color("c0ac48"), lum), Color("0e2414").lerp(Color("4a5220"), lum))


# --- La salle -------------------------------------------------------------------------------------------------------------------------------

const TONS_FLUO: Array[Color] = [Color("ff4fa8"), Color("3fc8ff"), Color("ffc23a"), Color("9a5cff"), Color("4ff0a0"), Color("ff7a3a")]


## La moquette fluo, comme dans les vieilles salles de jeux : papillons, étoiles, lunes et serpentins de néon sur fond de nuit. Elle se
## répète sans couture : ce qui dépasse d'un bord revient par l'autre.
func _moquette() -> void:
	const T := 2048.0
	draw_rect(Rect2(0, 0, T, T), Color("140726"))
	for i in 26:                                       # des nuages de couleur, à peine visibles
		var c := Vector2(alea.randf(), alea.randf()) * T
		var r := alea.randf_range(200, 420)
		var ton: Color = [Color("4a1a8a"), Color("7a1a6a"), Color("1a2a8a")][i % 3]
		for d in _voisins(c, r):
			_halo(d, r, ton, 0.16)
	for i in 420:
		var c := Vector2(alea.randf(), alea.randf()) * T
		var ton := TONS_FLUO[alea.randi() % 6]
		for d in _voisins(c, 9.0):
			draw_circle(d, alea.randf_range(2.5, 6.5), Color(ton, 0.75), true, -1.0, true)
	var n := 6
	for j in n:
		for i in n:
			var c := (Vector2(i + 0.5 + (0.5 if j % 2 == 1 else 0.0), j + 0.5) + Vector2(alea.randf_range(-0.16, 0.16), alea.randf_range(-0.16, 0.16))) * T / n
			c.x = fposmod(c.x, T)
			var quoi := (i * 5 + j * 7 + (i * j) % 3) % 8
			var ton := TONS_FLUO[(i * 2 + j * 3 + (j / 2)) % 6]
			var a := alea.randf() * TAU
			var r := alea.randf_range(105, 140)
			for d in _voisins(c, r * 1.5):
				_motif_fluo(quoi, d, r, a, ton)


## La place d'un motif, et celles où il revient de l'autre côté de l'image.
func _voisins(c: Vector2, r: float) -> Array[Vector2]:
	var v: Array[Vector2] = []
	for x: float in [-2048.0, 0.0, 2048.0]:
		for y: float in [-2048.0, 0.0, 2048.0]:
			var d := c + Vector2(x, y)
			if d.x > -r and d.x < 2048.0 + r and d.y > -r and d.y < 2048.0 + r:
				v.append(d)
	return v


func _motif_fluo(quoi: int, c: Vector2, r: float, a: float, ton: Color) -> void:
	draw_set_transform(c, a)
	match quoi:
		0, 1:
			for g: Array in [[0.17, 0.08], [0.09, 0.20]]:
				papillon_trait(Vector2.ZERO, r * 1.15, Color(ton, g[1]), r * float(g[0]))
			papillon_trait(Vector2.ZERO, r * 1.15, ton, r * 0.050)
			papillon_trait(Vector2.ZERO, r * 1.15, ton.lerp(Color.WHITE, 0.6), r * 0.020)
		2:
			_tube(_etoile_neon(r * 0.95), ton, 11.0)
		3:
			var l := croissant(Vector2.ZERO, r * 0.85, r * 0.42, r * 0.72)
			l.append(l[0])
			_tube(l, ton, 11.0)
		4:
			_tube(_rond(Vector2.ZERO, r * 0.62), ton, 11.0)
			_tube(_rond(Vector2.ZERO, r * 0.30), ton.lerp(Color("ffc23a"), 0.6), 8.0)
		5:
			var p := PackedVector2Array()
			for i in 49:
				var t := i / 48.0
				p.append(Vector2((t - 0.5) * r * 2.5, sin(t * TAU * 1.75) * r * 0.32))
			_tube(p, ton, 12.0)
		6:
			var p := PackedVector2Array()
			for i in 6:
				p.append(Vector2((i / 5.0 - 0.5) * r * 2.1, r * 0.34 * (1.0 if i % 2 else -1.0)))
			_tube(p, ton, 12.0)
		_:
			var p := PackedVector2Array()
			for i in 4:
				p.append(Vector2(0, -r * 0.72).rotated(TAU * i / 3.0))
			_tube(p, ton, 11.0)
	draw_set_transform(Vector2.ZERO)


func _etoile_neon(r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 11:
		p.append(Vector2(0, -r * (1.0 if i % 2 == 0 else 0.44)).rotated(PI * i / 5.0))
	return p


## Les enseignes de la salle, en tubes de néon sur fond noir (le noir ne se voit pas).
func _neons_salle() -> void:
	draw_rect(Rect2(0, 0, 2048, 2048), Color.BLACK)
	for i in MOTS_NEON.size():
		_mot_neon(MOTS_NEON[i][0], Vector2(512 + 1024 * (i % 2), 128 + 256 * (i / 2)), 222, Color(MOTS_NEON[i][1]), 920.0, "FRSCRIPT.TTF")
	for i in DESSINS_NEON.size():
		draw_set_transform(Vector2(256 + 512 * (i % 4), 1280 + 512 * (i / 4)))
		_dessin_neon(DESSINS_NEON[i])
	draw_set_transform(Vector2.ZERO)


func _dessin_neon(quoi: String) -> void:
	match quoi:
		"etoile":
			_tube(_etoile_neon(190.0), Color("ffc23a"), 13.0)
			_tube(_etoile_neon(104.0), Color("ff4fa8"), 8.0)
		"lune":
			var l := croissant(Vector2(-10, 0), 180.0, 84.0, 150.0)
			l.append(l[0])
			_tube(l, Color("6ac8ff"), 13.0)
			var e := _etoile_neon(46.0)
			for i in e.size():
				e[i] += Vector2(76, -30)
			_tube(e, Color("ffc23a"), 7.0)
		"manche":
			_tube(_cadre(Rect2(-150, 80, 300, 96), 34.0), Color("a06aff"), 12.0)
			_tube(PackedVector2Array([Vector2(-40, 78), Vector2(-40, -70)]), Color("ffd89a"), 14.0)
			_tube(_deplacer(_rond(Vector2.ZERO, 58.0), Vector2(-40, -128)), Color("ff4f6a"), 13.0)
			_tube(_deplacer(_rond(Vector2.ZERO, 26.0), Vector2(78, 128)), Color("4ff0a0"), 9.0)
		"eclair":
			_tube(PackedVector2Array([Vector2(40, -190), Vector2(-96, 26), Vector2(-8, 26), Vector2(-46, 190), Vector2(104, -40), Vector2(10, -40), Vector2(40, -190)]), Color("ffe04a"), 13.0)
		"couronne":
			_tube(PackedVector2Array([Vector2(-150, 110), Vector2(-176, -86), Vector2(-78, 6), Vector2(0, -138), Vector2(78, 6), Vector2(176, -86), Vector2(150, 110), Vector2(-150, 110)]), Color("ffc23a"), 13.0)
			for x: float in [-176.0, 0.0, 176.0]:
				_tube(_deplacer(_rond(Vector2.ZERO, 16.0), Vector2(x, -112.0 if x != 0.0 else -166.0)), Color("ff4fa8"), 7.0)
		"note":
			_tube(PackedVector2Array([Vector2(-70, 110), Vector2(-70, -130), Vector2(110, -166), Vector2(110, 74)]), Color("ff4fa8"), 13.0)
			for q: Vector2 in [Vector2(-112, 116), Vector2(68, 80)]:
				_tube(_deplacer(_rond(Vector2.ZERO, 42.0), q), Color("ff4fa8"), 12.0)
		"coeur":
			for q: Array in [[1.0, Color("ff4f6a"), 13.0], [0.56, Color("ffc23a"), 8.0]]:
				var p := PackedVector2Array()
				for i in 49:
					var a := TAU * i / 48.0
					p.append(Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * 11.0 * float(q[0]))
				_tube(p, q[1], q[2])
		"fusee":
			var p := PackedVector2Array()
			for i in 13:
				var t := i / 12.0
				p.append(Vector2(sin(PI * pow(t, 0.8)) * 66.0, lerpf(-186.0, 90.0, t)))
			for i in 13:
				p.append(Vector2(-p[12 - i].x, p[12 - i].y))
			_tube(p, Color("6ac8ff"), 13.0)
			_tube(_deplacer(_rond(Vector2.ZERO, 26.0), Vector2(0, -60)), Color("ffc23a"), 9.0)
			for x: float in [-1.0, 1.0]:
				_tube(PackedVector2Array([Vector2(52 * x, 20), Vector2(110 * x, 118), Vector2(30 * x, 88)]), Color("ff4fa8"), 11.0)
			_tube(PackedVector2Array([Vector2(-26, 118), Vector2(0, 190), Vector2(26, 118)]), Color("ff8a3a"), 11.0)
