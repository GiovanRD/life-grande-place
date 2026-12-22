class_name PeintreCasino
extends Peintre
## Dessine les images du Casino LIFE : enseignes, papillon de néon, feutres des tables, cartes, roue de la fortune,
## cylindre de la roulette, symboles et façade des machines à sous, bouteilles, cristaux, feuillages exotiques.

## nom -> [largeur, hauteur, facteur de lissage, fond transparent] (même sens que dans textures.gd)
const DESSINS := {
	"neon": [512, 512, 4, false], "enseigne_casino": [1024, 384, 2, false], "enseigne_bar": [1024, 256, 2, false],
	"feutre_blackjack": [1024, 672, 2, false], "feutre_roulette": [1536, 1044, 2, false], "feutre_baccara": [1024, 628, 2, false],
	"feutre_des": [1536, 844, 2, false], "feutre_poker": [1024, 648, 2, false],
	"roue_fortune": [1024, 1024, 2, false], "cylindre": [1024, 1024, 2, false], "cartes": [1664, 900, 2, true],
	"symboles": [2048, 256, 2, true], "machine": [512, 1024, 2, false], "bouteilles": [1024, 256, 4, true],
	"feuillage_casino": [1024, 1024, 2, true], "cristaux": [512, 512, 2, true], "banniere_casino": [256, 768, 2, true],
}
const FEUTRE := Color("0f3a2a")
const FILET := Color("d9a545")

static var _polices := {}


func _draw() -> void:
	alea.seed = hash(sujet)
	match sujet:
		"neon": _neon()
		"enseigne_casino": _enseigne_casino()
		"enseigne_bar": _enseigne_bar()
		"feutre_blackjack": _feutre_blackjack()
		"feutre_roulette": _feutre_roulette()
		"feutre_baccara": _feutre_baccara()
		"feutre_des": _feutre_des()
		"feutre_poker": _feutre_poker()
		"roue_fortune": _roue()
		"cylindre": _cylindre()
		"cartes": _cartes()
		"symboles": _symboles()
		"machine": _machine()
		"bouteilles": _bouteilles()
		"feuillage_casino": _feuillages()
		"cristaux": _cristaux()
		"banniere_casino": _banniere_life()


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

func _enseigne_casino() -> void:
	draw_rect(Rect2(0, 0, 2048, 768), Color("0c0607"))
	for g in 16:
		_ovale(Vector2(1024, 384), Vector2(980 - g * 56, 350 - g * 20), Color(0.42, 0.14, 0.05, 0.028))
	ecrire_neon("Casino", Vector2(1030, 262), 262, "georgiaz.ttf")
	ecrire_neon("LIFE", Vector2(1030, 500), 236, "georgiab.ttf")
	for x: float in [-1.0, 1.0]:
		papillon_neon(Vector2(1024 + 640 * x, 470), 176.0)


func _enseigne_bar() -> void:
	draw_rect(Rect2(0, 0, 2048, 512), Color("0c0608"))
	for g in 14:
		_ovale(Vector2(900, 256), Vector2(860 - g * 56, 240 - g * 15), Color(0.42, 0.14, 0.05, 0.03))
	ecrire_neon("Bar", Vector2(620, 222), 330, "FRSCRIPT.TTF", -0.05)
	ecrire_neon("LIFE", Vector2(800, 402), 150, "georgiab.ttf")
	papillon_neon(Vector2(1180, 260), 215.0)


func _banniere_life() -> void:
	var l := 512.0
	var h := 1536.0
	var pointe := 1290.0
	for y in 40:
		var t := y / 40.0
		var tons := [Color("38123e"), Color("4a184a"), Color("571d50"), Color("431440"), Color("300c30")]
		var y0 := t * h
		var y1 := (t + 0.025) * h
		var m0 := l * 0.5 * clampf((y0 - pointe) / (h - pointe), 0.0, 1.0)
		var m1 := l * 0.5 * clampf((y1 - pointe) / (h - pointe), 0.0, 0.999)
		draw_primitive([Vector2(m0, y0), Vector2(l - m0, y0), Vector2(l - m1, y1), Vector2(m1, y1)], [_degrade(tons, t), _degrade(tons, t), _degrade(tons, t + 0.025), _degrade(tons, t + 0.025)], PackedVector2Array())
	for k: Array in [[20, 30.0], [52, 5.0]]:
		var d: float = k[0]
		trait_or(PackedVector2Array([Vector2(d, 0), Vector2(d, pointe - d * 0.4), Vector2(l * 0.5, h - d * 1.7), Vector2(l - d, pointe - d * 0.4), Vector2(l - d, 0)]), k[1])
	papillon_neon(Vector2(256, 560), 190.0)
	ecrire("LIFE", Vector2(256, 850), 132, Color("f2c878"), "georgia.ttf")


# --- Feutres ------------------------------------------------------------------------------------------------------------------------

func _ovale(c: Vector2, r: Vector2, couleur: Color) -> void:
	draw_colored_polygon(_tour(c, r), couleur)


func _tour(c: Vector2, r: Vector2, n := 96, forme := 2.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(c + Vector2(signf(cos(a)) * pow(absf(cos(a)), 2.0 / forme) * r.x, signf(sin(a)) * pow(absf(sin(a)), 2.0 / forme) * r.y))
	return p


func _anneau(c: Vector2, r: Vector2, l: float, couleur := FILET, forme := 2.0) -> void:
	var p := _tour(c, r, 160, forme)
	p.append(p[0])
	draw_polyline(p, couleur, l, true)


## Le drap : un vert profond, plus clair au milieu, avec un grain fin.
func _drap(t: Vector2, ton := FEUTRE) -> void:
	draw_rect(Rect2(Vector2.ZERO, t), ton.darkened(0.35))
	for g in 22:
		_ovale(t * 0.5, t * (0.72 - g * 0.030), Color(ton.lightened(0.10), 0.075))
	for k in 9000:
		var p := Vector2(alea.randf() * t.x, alea.randf() * t.y)
		draw_line(p, p + Vector2.from_angle(alea.randf() * TAU) * 7.0, Color(1, 1, 1, 0.022) if k % 2 else Color(0, 0, 0, 0.07), 2.0)


## Emplacement d'une place : `d` en degrés autour de la table, comme dans le plan ; `t` est la part du rayon.
static func sur(d: float, t: float, taille: Vector2) -> Vector2:
	var a := deg_to_rad(d)
	return taille * 0.5 + Vector2(sin(a), cos(a)) * taille * 0.5 * t


func _places(jeu: String, taille: Vector2, t: float, r: float, signe := "") -> void:
	for table in PlanCasino.TABLES:
		if table["jeu"] != jeu:
			continue
		for d: float in table["places"]:
			var c := sur(d, t, taille)
			draw_arc(c, r, 0, TAU, 48, FILET, 5.0, true)
			draw_arc(c, r * 0.86, 0, TAU, 48, Color(FILET, 0.45), 2.5, true)
			if signe == "":
				papillon_trait(c + Vector2(0, r * 0.06), r * 0.52, Color(FILET, 0.75), 3.0)
			else:
				ecrire(signe, c, int(r * 0.6), Color(FILET, 0.9), "georgiab.ttf")


func _feutre_blackjack() -> void:
	var t := Vector2(2048, 1344)
	_drap(t)
	_anneau(t * 0.5, t * 0.5 * 0.86, 7.0)
	_anneau(t * 0.5, t * 0.5 * 0.50, 7.0)
	_anneau(t * 0.5, t * 0.5 * 0.48, 2.5, Color(FILET, 0.6))
	ecrire("BLACKJACK", t * 0.5 + Vector2(0, -78), 128, FILET, "georgiab.ttf")
	ecrire("LIFE", t * 0.5 + Vector2(0, 92), 168, FILET, "georgiab.ttf")
	_places("blackjack", t, 0.70, 84.0)
	ecrire("Le croupier reste à 17  -  Le blackjack paie 3 contre 2", t * 0.5 + Vector2(0, 440), 38, Color(FILET, 0.8), "georgiai.ttf")


## Tapis de roulette : la grille des numéros, dans le repère de la table (l'image couvre toute la table).
func _feutre_roulette() -> void:
	var t := Vector2(3072, 2088)
	_drap(t)
	_anneau(t * 0.5, t * 0.5 * 0.93, 8.0, FILET, 3.6)
	for case_ in Regles.CASES_ROULETTE:
		var r := case_roulette(case_)
		var q := Rect2(r.position * t, r.size * t)
		var fond := Color.TRANSPARENT
		if case_ == 0:
			fond = Color("1f7a44")
		elif case_ in Regles.ROUGES or case_ == Regles.ROUGE:
			fond = Color("a51f22")
		elif case_ <= 36 or case_ == Regles.NOIR:
			fond = Color("120d10")
		if fond.a > 0.0:
			draw_rect(q, fond)
		draw_rect(q, FILET, false, 6.0)
		var c := q.get_center()
		if case_ <= 36:
			ecrire(str(case_), c, 78 if case_ else 96, Color("fbeecb"), "georgiab.ttf")
		elif case_ == Regles.ROUGE or case_ == Regles.NOIR:
			papillon_trait(c + Vector2(0, 6), 74.0, Color("fbeecb"), 5.0)
		else:
			var nom: String = {Regles.PAIR: "PAIR", Regles.IMPAIR: "IMPAIR", Regles.MANQUE: "1 - 18", Regles.PASSE: "19 - 36", 43: "1re 12", 44: "2e 12", 45: "3e 12"}.get(case_, "2 : 1")
			ecrire(nom, c, 46 if case_ < 43 or case_ > 45 else 68, FILET, "georgiab.ttf")


## Une case du tapis de roulette, en part de l'image (0 à 1). Sert aussi à poser les jetons et à l'écran de jeu.
static func case_roulette(case_: int) -> Rect2:
	return DispositionTapis.roulette(case_)


func _feutre_baccara() -> void:
	var t := Vector2(2048, 1256)
	_drap(t, Color("3a1140"))
	_anneau(t * 0.5, t * 0.5 * 0.92, 7.0)
	for case_ in Regles.CASES_BACCARA:
		var r := DispositionTapis.baccara(case_)
		var q := Rect2(r.position * t, r.size * t)
		var ton: Color = [Color("2b4fa8"), Color("a51f22"), Color("1f7a44"), Color("243a78"), Color("7a1a20")][case_]
		draw_rect(q, Color(ton, 0.55))
		draw_rect(q, FILET, false, 6.0)
		ecrire(Regles.NOMS_BACCARA[case_].to_upper(), q.get_center() + Vector2(0, -18), [84, 84, 56, 38, 38][case_], Color("fbeecb"), "georgiab.ttf")
		ecrire(["1 : 1", "0,95 : 1", "8 : 1", "11 : 1", "11 : 1"][case_], q.get_center() + Vector2(0, [62, 62, 44, 34, 34][case_]), 40, FILET, "georgiai.ttf")
	for x: float in [0.335, 0.665]:
		draw_rect(Rect2(Vector2(x - 0.115, 0.115) * t, Vector2(0.23, 0.225) * t), Color(FILET, 0.8), false, 4.0)
	papillon_trait(Vector2(0.5, 0.235) * t, 92.0, FILET, 6.0)


func _feutre_des() -> void:
	var t := Vector2(3072, 1688)
	_drap(t, Color("12305c"))
	_anneau(t * 0.5, t * 0.5 * 0.94, 8.0)
	for case_ in Regles.CASES_DES:
		var r := DispositionTapis.des(case_)
		var q := Rect2(r.position * t, r.size * t)
		var ton := Color("0c1c38")
		if case_ < Regles.FACE:
			ton = [Color("8a1d2a"), Color("8a1d2a"), Color("5a2470"), Color("5a2470")][case_]
		elif case_ == Regles.TRIPLE:
			ton = Color("8a5a12")
		draw_rect(q, Color(ton, 0.8))
		draw_rect(q, FILET, false, 6.0)
		var c := q.get_center()
		if case_ >= Regles.FACE and case_ < Regles.TOTAL:
			de(c, minf(q.size.x, q.size.y) * 0.36, case_ - Regles.FACE + 1)
		elif case_ >= Regles.TOTAL and case_ < Regles.TRIPLE:
			ecrire(str(case_ - Regles.TOTAL + 4), c + Vector2(0, -24), 92, Color("fbeecb"), "georgiab.ttf")
			ecrire("x%d" % Regles.GAINS_TOTAUX[case_ - Regles.TOTAL], c + Vector2(0, 58), 44, FILET, "georgiai.ttf")
		else:
			ecrire(Regles.nom_case_des(case_).to_upper(), c + Vector2(0, -16), 84, Color("fbeecb"), "georgiab.ttf")
			ecrire({0: "4 à 10", 1: "11 à 17", 2: "x2", 3: "x2"}.get(case_, "x31"), c + Vector2(0, 60), 46, FILET, "georgiai.ttf")


## Une face de dé, d'or sur ivoire.
func de(c: Vector2, r: float, n: int) -> void:
	draw_colored_polygon(_tour(c, Vector2.ONE * r, 40, 6.0), Color("fbeecb"))
	var e := r * 0.52
	var points: Array = [[Vector2.ZERO], [Vector2(-1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
		[Vector2(-1, -1), Vector2(1, -1), Vector2.ZERO, Vector2(-1, 1), Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]][n - 1]
	for p: Vector2 in points:
		draw_circle(c + p * e, r * 0.17, Color("7a1a20"), true, -1.0, true)


func _feutre_poker() -> void:
	var t := Vector2(2048, 1296)
	_drap(t, Color("4a1030"))
	_anneau(t * 0.5, t * 0.5 * 0.88, 7.0)
	_anneau(t * 0.5, t * 0.5 * 0.86, 2.5, Color(FILET, 0.6))
	for i in 5:
		var c := Vector2(t.x * 0.5 + (i - 2) * 176.0, t.y * 0.46)
		draw_colored_polygon(_tour(c, Vector2(76, 106), 40, 8.0), Color(0, 0, 0, 0.18))
		var p := _tour(c, Vector2(76, 106), 40, 8.0)
		p.append(p[0])
		draw_polyline(p, Color(FILET, 0.85), 4.0, true)
	ecrire("POKER LIFE", Vector2(t.x * 0.5, t.y * 0.66), 104, FILET, "georgiab.ttf")
	papillon_trait(Vector2(t.x * 0.5, t.y * 0.80), 92.0, FILET, 6.0)


# --- Roue de la fortune et cylindre ---------------------------------------------------------------------------------------------------

func _secteur(c: Vector2, r0: float, r1: float, a0: float, a1: float, dedans: Color, dehors: Color) -> void:
	var n := 10
	for k in n:
		var u := lerpf(a0, a1, float(k) / n)
		var v := lerpf(a0, a1, float(k + 1) / n)
		draw_primitive([c + Vector2.from_angle(u) * r0, c + Vector2.from_angle(u) * r1, c + Vector2.from_angle(v) * r1, c + Vector2.from_angle(v) * r0], [dedans, dehors, dehors, dedans], PackedVector2Array())


const TONS_ROUE: Array[Color] = [Color("d6457e"), Color("6d35a8"), Color("e2762c"), Color("2c5fb4"), Color("f2b632")]


## Le secteur 0 est en haut ; les suivants tournent dans le sens des aiguilles d'une montre.
func _roue() -> void:
	var c := Vector2(1024, 1024)
	draw_circle(c, 1022, Color("3a1808"), true, -1.0, true)
	draw_circle(c, 1000, Color("e8aa45"), true, -1.0, true)
	draw_circle(c, 950, Color("5a2a0e"), true, -1.0, true)
	var n := Regles.SECTEURS.size()
	for i in n:
		var s := Regles.SECTEURS[i]
		var a := -PI * 0.5 + TAU * i / n
		var ton: Color = TONS_ROUE[s]
		_secteur(c, 250, 930, a - PI / n, a + PI / n, ton.darkened(0.25), ton.lightened(0.10))
	for i in n:
		var a := -PI * 0.5 + TAU * (i + 0.5) / n
		draw_line(c + Vector2.from_angle(a) * 250, c + Vector2.from_angle(a) * 936, Color("f4cc74"), 8.0, true)
	for i in n:
		var s := Regles.SECTEURS[i]
		var a := -PI * 0.5 + TAU * i / n
		var d := Vector2.from_angle(a)
		ecrire("x%d" % Regles.GAINS_ROUE[s], c + d * 800, 104 if s < 2 else 88, Color("fff2c8"), "georgiab.ttf", a + PI * 0.5)
		_signe_roue(s, c + d * 610, 62.0, a + PI * 0.5)
	draw_arc(c, 936, 0, TAU, 128, Color("ffe39a"), 12.0, true)
	for i in 48:
		draw_circle(c + Vector2.from_angle(TAU * i / 48.0) * 975, 15, Color("fff6d0"), true, -1.0, true)
	draw_circle(c, 262, Color("f4cc74"), true, -1.0, true)
	draw_circle(c, 240, Color("16080c"), true, -1.0, true)
	papillon_neon(c + Vector2(0, 14), 190.0)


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


func _signe_roue(s: int, c: Vector2, r: float, tourne: float) -> void:
	draw_set_transform(c, tourne)
	var blanc := Color("fff2c8")
	match s:
		0:
			for k in 6:
				draw_circle(Vector2.from_angle(TAU * k / 6.0) * r * 0.5, r * 0.34, blanc, true, -1.0, true)
			draw_circle(Vector2.ZERO, r * 0.26, Color("d6457e"), true, -1.0, true)
		1:
			draw_colored_polygon(croissant(Vector2.ZERO, r * 0.86, r * 0.46, r * 0.72), blanc)
		2:
			var p := PackedVector2Array()
			for k in 10:
				p.append(Vector2.from_angle(TAU * k / 10.0 - PI * 0.5) * r * (0.92 if k % 2 == 0 else 0.40))
			draw_colored_polygon(p, blanc)
		3:
			draw_colored_polygon(PackedVector2Array([Vector2(-0.8, 0.6) * r, Vector2(-0.95, -0.5) * r, Vector2(-0.4, 0.0) * r, Vector2(0, -0.8) * r, Vector2(0.4, 0.0) * r, Vector2(0.95, -0.5) * r, Vector2(0.8, 0.6) * r]), blanc)
		4:
			for cote: float in [-1.0, 1.0]:
				for brut: Array in [AILE_BASSE, AILE_HAUTE]:
					var p := PackedVector2Array()
					for q: Vector2 in brut:
						p.append(Vector2(q.x * cote, q.y) * r * 1.15)
					draw_colored_polygon(lisse(p, true, 6), Color("7a2a06"))
	draw_set_transform(Vector2.ZERO)


## Le cylindre vu de dessus : le numéro 0 est en haut (-Z dans le jeu), les autres dans le sens des aiguilles d'une montre.
func _cylindre() -> void:
	var c := Vector2(1024, 1024)
	draw_circle(c, 1024, Color("4a200e"), true, -1.0, true)
	for g in 12:
		draw_circle(c, 1010 - g * 9, Color("8a4a1c").lerp(Color("5a2810"), g / 12.0), true, -1.0, true)
	draw_circle(c, 860, Color("e2a94a"), true, -1.0, true)
	var n := 37
	for i in n:
		var v := Regles.CYLINDRE[i]
		var a := -PI * 0.5 + TAU * i / n
		var ton := Color("1c7a40") if v == 0 else (Color("b02226") if v in Regles.ROUGES else Color("140e12"))
		_secteur(c, 600, 846, a - PI / n, a + PI / n, ton, ton.lightened(0.05))
		_secteur(c, 470, 600, a - PI / n, a + PI / n, ton.darkened(0.45), ton.darkened(0.2))
	for i in n:
		var a := -PI * 0.5 + TAU * (i + 0.5) / n
		draw_line(c + Vector2.from_angle(a) * 470, c + Vector2.from_angle(a) * 850, Color("f0c468"), 7.0, true)
	for i in n:
		var a := -PI * 0.5 + TAU * i / n
		ecrire(str(Regles.CYLINDRE[i]), c + Vector2.from_angle(a) * 735, 92, Color("fff2d8"), "georgiab.ttf", a + PI * 0.5)
	draw_arc(c, 600, 0, TAU, 128, Color("f0c468"), 9.0, true)
	draw_circle(c, 470, Color("d89a40"), true, -1.0, true)
	for g in 14:
		draw_circle(c, 456 - g * 26, Color("5c2a10").lerp(Color("a8622a"), g / 14.0), true, -1.0, true)
	papillon_trait(c + Vector2(0, 20), 300, Color("f4cc74"), 13.0)


# --- Cartes ------------------------------------------------------------------------------------------------------------------------------

func enseigne_carte(k: int, c: Vector2, r: float, couleur: Color) -> void:
	match k:
		0, 1:
			var s := -1.0 if k == 0 else 1.0
			var p := PackedVector2Array([Vector2(0, 0.95), Vector2(-0.55, 0.32), Vector2(-0.88, -0.15), Vector2(-0.80, -0.58), Vector2(-0.44, -0.76), Vector2(-0.10, -0.60), Vector2(0, -0.38),
				Vector2(0.10, -0.60), Vector2(0.44, -0.76), Vector2(0.80, -0.58), Vector2(0.88, -0.15), Vector2(0.55, 0.32)])
			var q := PackedVector2Array()
			for v in p:
				q.append(c + Vector2(v.x, v.y * s) * r)
			var contour := PackedVector2Array()
			var doux := lisse(q, true, 5)
			contour.append(q[0])
			for i in range(3, doux.size() - 3):
				contour.append(doux[i])
			draw_colored_polygon(contour, couleur)
			if k == 0:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-0.08, 0.2) * r, c + Vector2(0.08, 0.2) * r, c + Vector2(0.32, 1.0) * r, c + Vector2(-0.32, 1.0) * r]), couleur)
		2: draw_colored_polygon(PackedVector2Array([c + Vector2(0, -1.0) * r, c + Vector2(0.70, 0) * r, c + Vector2(0, 1.0) * r, c + Vector2(-0.70, 0) * r]), couleur)
		3:
			for v: Vector2 in [Vector2(0, -0.48), Vector2(-0.46, 0.16), Vector2(0.46, 0.16)]:
				draw_circle(c + v * r, r * 0.42, couleur, true, -1.0, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.10, -0.1) * r, c + Vector2(0.10, -0.1) * r, c + Vector2(0.32, 1.0) * r, c + Vector2(-0.32, 1.0) * r]), couleur)


## Treize colonnes (as à roi), quatre rangées (pique, cœur, carreau, trèfle), puis le dos.
func _cartes() -> void:
	var e := Vector2(256, 360)
	for k in 4:
		for r in 13:
			var o := Vector2(r, k) * e
			var c := o + e * 0.5
			draw_colored_polygon(_tour(c, e * 0.5 - Vector2(5, 5), 56, 14.0), Color("c9a46a"))
			draw_colored_polygon(_tour(c, e * 0.5 - Vector2(9, 9), 56, 14.0), Color("fdf6e6"))
			var ton := Color("b3161e") if k in [1, 2] else Color("171219")
			for s: float in [-1.0, 1.0]:
				var a := 0.0 if s < 0.0 else PI
				ecrire(Regles.RANGS[r], c + Vector2(80, 126) * s, 60 if r == 9 else 78, ton, "georgiab.ttf", a)
				enseigne_carte(k, c + Vector2(82, 66) * s, 23.0 if s < 0.0 else 23.0, ton)
			if r >= 10:                                   # figures : un papillon aux couleurs de la carte, couronné
				papillon(c + Vector2(0, 6), 88.0, true)
				ecrire(["Valet", "Dame", "Roi"][r - 10], c + Vector2(0, 88), 34, ton, "georgiai.ttf")
			else:
				enseigne_carte(k, c, 66.0 if r else 92.0, ton)
	var dos := Vector2(0, 4) * e + e * 0.5
	draw_colored_polygon(_tour(dos, e * 0.5 - Vector2(5, 5), 56, 14.0), Color("fdf0d0"))
	draw_colored_polygon(_tour(dos, e * 0.5 - Vector2(17, 17), 56, 14.0), Color("4a1458"))
	for i in 9:
		for j in 13:
			draw_circle(dos + Vector2(i - 4, j - 6) * 24.0, 3.0, Color(FILET, 0.5), true, -1.0, true)
	var bord := _tour(dos, e * 0.5 - Vector2(28, 28), 56, 14.0)
	bord.append(bord[0])
	draw_polyline(bord, FILET, 4.0, true)
	draw_circle(dos, 84, Color("4a1458"), true, -1.0, true)
	draw_arc(dos, 84, 0, TAU, 48, FILET, 4.0, true)
	papillon_trait(dos + Vector2(0, 6), 74.0, Color("f8cf7a"), 5.0)


# --- Machines à sous ------------------------------------------------------------------------------------------------------------------------

func _symboles() -> void:
	for i in 8:
		var c := Vector2(256 + 512 * i, 256)
		match Regles.SYMBOLES[i]:
			"papillon": papillon(c + Vector2(0, 14), 220.0, true)
			"sept":
				for g: Array in [[26, Color("6a0c10")], [14, Color("ffd46a")]]:
					draw_string_outline(police("georgiaz.ttf"), c + Vector2(-118, 128), "7", HORIZONTAL_ALIGNMENT_LEFT, -1, 420, g[0], g[1])
				draw_string(police("georgiaz.ttf"), c + Vector2(-118, 128), "7", HORIZONTAL_ALIGNMENT_LEFT, -1, 420, Color("e0222c"))
			"diamant":
				var h := PackedVector2Array([c + Vector2(-190, -60), c + Vector2(-110, -160), c + Vector2(110, -160), c + Vector2(190, -60), c + Vector2(0, 190)])
				eventail(h, c + Vector2(-20, -60), [[0.0, Color("f4feff")], [0.5, Color("8adcf6")], [1.0, Color("2a78c8")]])
				for q: Vector2 in [Vector2(-70, -60), Vector2(70, -60)]:
					draw_line(c + q, c + Vector2(0, 190), Color(1, 1, 1, 0.7), 6, true)
					draw_line(c + q, c + Vector2(q.x * 1.57, -160), Color(1, 1, 1, 0.7), 6, true)
				draw_line(c + Vector2(-190, -60), c + Vector2(190, -60), Color(1, 1, 1, 0.8), 6, true)
				h.append(h[0])
				draw_polyline(h, Color("1a4a88"), 12, true)
			"cloche":
				var p := lisse(PackedVector2Array([c + Vector2(0, -180), c + Vector2(80, -140), c + Vector2(116, -30), c + Vector2(130, 60), c + Vector2(186, 116), c + Vector2(-186, 116), c + Vector2(-130, 60), c + Vector2(-116, -30), c + Vector2(-80, -140)]), true, 8)
				eventail(p, c + Vector2(-40, -50), [[0.0, Color("fff0a8")], [0.6, Color("f4b434")], [1.0, Color("a8601a")]])
				draw_circle(c + Vector2(0, 150), 36, Color("c8791c"), true, -1.0, true)
				draw_line(c + Vector2(-176, 112), c + Vector2(176, 112), Color("8a4a12"), 14, true)
			"fleur": _fleur(c, 200, 0.2, Color("ffb4ea"), Color("b43aa8"), Color("ffd860"), 7)
			"cerise":
				for x: float in [-1.0, 1.0]:
					draw_polyline(lisse(PackedVector2Array([c + Vector2(20, -180), c + Vector2(50 * x, -80), c + Vector2(88 * x, 40)]), false, 10), Color("4c7a2a"), 14, true)
					eventail(_tour(c + Vector2(88 * x, 96), Vector2(92, 88), 40), c + Vector2(88 * x - 30, 62), [[0.0, Color("ff8a80")], [0.4, Color("e0222c")], [1.0, Color("7a0c18")]])
				_feuille(c + Vector2(20, -180), 170, 0.5, Color("8cc04a"), Color("2e5a20"))
			"lune":
				var p := croissant(c, 184.0, 92.0, 154.0)
				draw_colored_polygon(p, Color("d8c4ff"))
				eventail(p, c + Vector2(-130, 0), [[0.0, Color("fff8d8")], [0.6, Color("d8c4ff")], [1.0, Color("7a52c8")]])
				draw_circle(c + Vector2(70, -50), 20, Color("fff2c0"), true, -1.0, true)
				draw_circle(c + Vector2(96, 60), 12, Color("fff2c0"), true, -1.0, true)
			"barre":
				draw_colored_polygon(_tour(c, Vector2(220, 100), 40, 7.0), Color("f4c050"))
				draw_colored_polygon(_tour(c, Vector2(204, 84), 40, 7.0), Color("2a0e34"))
				ecrire("LIFE", c, 132, Color("ffdc80"), "georgiab.ttf")


## Façade d'une machine : fronton au papillon, écran (les rouleaux du jeu passent devant), bandeau, ventre violet.
func _machine() -> void:
	draw_rect(Rect2(0, 0, 1024, 2048), Color("140a16"))
	for g in 14:                                            # fronton
		draw_rect(Rect2(60 + g * 14, 50 + g * 10, 904 - g * 28, 380 - g * 20), Color("2c0c46").lerp(Color("8a34a8"), g / 14.0))
	draw_rect(Rect2(60, 50, 904, 380), Color("f0b24a"), false, 16)
	papillon_neon(Vector2(512, 240), 230.0)
	for g in 18:                                            # écran
		draw_rect(Rect2(76 + g * 8, 500 + g * 8, 872 - g * 16, 560 - g * 16), Color("2a1660").lerp(Color("6a48c8"), g / 18.0))
	draw_rect(Rect2(76, 500, 872, 560), Color("f0b24a"), false, 16)
	draw_rect(Rect2(76, 1110, 872, 120), Color("3a0c1c"))
	draw_rect(Rect2(76, 1110, 872, 120), Color("f0b24a"), false, 10)
	ecrire("JACKPOT LIFE", Vector2(512, 1170), 84, Color("ffdc80"), "georgiab.ttf")
	for g in 20:                                            # ventre
		draw_rect(Rect2(76 + g * 10, 1420 + g * 7, 872 - g * 20, 540 - g * 14), Color("3c1050").lerp(Color("7c2c8c"), g / 20.0))
	draw_rect(Rect2(76, 1420, 872, 540), Color("f0b24a"), false, 14)
	papillon_neon(Vector2(512, 1700), 230.0)
	for x in 5:                                             # boutons du pupitre
		draw_circle(Vector2(212 + x * 150, 1325), 46, Color("f0b24a"), true, -1.0, true)
		draw_circle(Vector2(212 + x * 150, 1325), 36, [Color("e03a3a"), Color("f2a02c"), Color("f6e08a"), Color("8a5ad8"), Color("3aa0d8")][x], true, -1.0, true)


# --- Bar ------------------------------------------------------------------------------------------------------------------------------------------

func _bouteilles() -> void:
	var tons := [Color("a05af0"), Color("e8952a"), Color("58b45a"), Color("e04a8a"), Color("f2d060"), Color("5ab4e8"), Color("e05a2a"), Color("d8e8f0")]
	for i in 8:
		var x := 256.0 + 512.0 * i
		var ton: Color = tons[i]
		var l := [120.0, 104.0, 134.0, 98.0, 124.0, 110.0, 140.0, 100.0][i] as float
		var ep := [470.0, 560.0, 430.0, 600.0, 500.0, 540.0, 400.0, 620.0][i] as float       # hauteur de l'épaule
		var p := lisse(PackedVector2Array([Vector2(x - l, 1010), Vector2(x - l, 1000 - ep * 0.5), Vector2(x - l * 0.92, 1000 - ep), Vector2(x - 40, 900 - ep), Vector2(x - 34, 150), Vector2(x + 34, 150),
			Vector2(x + 40, 900 - ep), Vector2(x + l * 0.92, 1000 - ep), Vector2(x + l, 1000 - ep * 0.5), Vector2(x + l, 1010)]), true, 6)
		eventail(p, Vector2(x, 1000 - ep * 0.45), [[0.0, ton.lightened(0.65)], [0.45, ton.lightened(0.2)], [1.0, ton.darkened(0.5)]])
		draw_rect(Rect2(x - 40, 70, 80, 120), Color("e2b050"))
		draw_rect(Rect2(x - l * 0.86, 1000 - ep * 0.68, l * 1.72, ep * 0.36), Color("f6e6c0"))
		papillon_trait(Vector2(x, 1000 - ep * 0.50), l * 0.62, Color("8a3a0c"), 6.0)
		draw_line(Vector2(x - l * 0.66, 960), Vector2(x - l * 0.66, 1010 - ep * 0.95), Color(1, 1, 1, 0.55), 14, true)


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
