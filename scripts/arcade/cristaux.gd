class_name Cristaux
extends JeuEcran
## Casse-cristaux : une perle, une raquette et un vitrail à briser. Chaque niveau a son dessin (un papillon, une couronne, un cœur,
## une fleur) ; certains cristaux lâchent un cadeau.

const COLONNES := 12
const RANGS := 9
const BRIQUE := Vector2(50, 24)
const HAUT := 70.0
const RAQUETTE_Y := 596.0
const R := 7.5
const TONS: Array[Color] = [Color("ff6ab4"), Color("ffcf6a"), Color("a06aff"), Color("6ac8ff"), Color("7ff0a8"), Color("ff9a4a")]
## Un chiffre par cristal : sa couleur ; un point : rien ; un 9 : du cristal dur, à toucher deux fois.
const DESSINS: Array[Array] = [
	["00........00", "0220....0220", "02330990332 ", "002339933200", ".0023993200.", "...009900...", ".0022992200.", "022209902220", ".00..99..00."],
	["1..1.11.1..1", "11.11..11.11", "111111111111", "151115511151", "111111111111", "999999999999", "101010101010", "111111111111", "............"],
	["..00....00..", ".0550..0550.", "055550055550", "055555555550", ".0555555550.", "..05555550..", "...055550...", "....0550....", ".....00....."],
	["...22..22...", "..244224 2..", ".24422442 2.", "..22999922..", ".2299119922.", "..22999922..", ".242222442 .", "..22.33.22..", "....333....."],
]

var raquette := 320.0
var large := 96.0
var perles: Array[Array] = []              # [place, vitesse]
var briques := {}                          # case -> [couleur, solidité]
var cadeaux: Array[Array] = []             # [place, sorte]
var collee := true
var _lente := 0.0
var _elargie := 0.0
var _brille := {}
var _serie := 0


func commencer() -> void:
	score = 0
	vies = 3
	niveau = 0
	_poser_le_vitrail()


func _poser_le_vitrail() -> void:
	niveau += 1
	briques.clear()
	var d: Array = DESSINS[(niveau - 1) % DESSINS.size()]
	for y in RANGS:
		var ligne: String = d[y]
		for x in COLONNES:
			var s := ligne[x] if x < ligne.length() else "."
			if s.is_valid_int():
				var n := int(s)
				briques[Vector2i(x, y)] = [5 if n == 9 else n, 2 if n == 9 or (niveau > DESSINS.size() and (x + y) % 3 == 0) else 1]
	fond_change()
	_servir()


func _servir() -> void:
	perles = [[Vector2(raquette, RAQUETTE_Y - R - 8.0), Vector2.ZERO]]
	collee = true
	cadeaux.clear()
	_lente = 0.0
	_elargie = 0.0


func _vite() -> float:
	return minf(330.0 + niveau * 26.0, 520.0) * (0.68 if _lente > 0.0 else 1.0)


func avancer(d: float) -> void:
	if doigt != Vector2.INF:
		raquette = lerpf(raquette, doigt.x, 1.0 - exp(-d * 26.0))
	else:
		raquette += axe.x * d * 560.0
	_lente = maxf(_lente - d, 0.0)
	_elargie = maxf(_elargie - d, 0.0)
	large = lerpf(large, 148.0 if _elargie > 0.0 else 96.0, 1.0 - exp(-d * 8.0))
	raquette = clampf(raquette, 20.0 + large * 0.5, 620.0 - large * 0.5)
	if collee:
		perles[0][0] = Vector2(raquette, RAQUETTE_Y - R - 8.0)
		if feu_neuf:
			collee = false
			perles[0][1] = Vector2.from_angle(-PI * 0.5 + alea.randf_range(-0.35, 0.35)) * _vite()
			bruit.emit("ressort", -4.0)
		return
	for p in perles:
		var pas := maxi(ceili(_vite() * d / 5.0), 1)
		for k in pas:
			_un_pas(p, d / pas)
	perles = perles.filter(func(p: Array) -> bool: return p[0].y < 660.0)
	for c in cadeaux:
		c[0].y += 150.0 * d
		if absf(c[0].y - RAQUETTE_Y) < 16.0 and absf(c[0].x - raquette) < large * 0.5 + 12.0:
			_recevoir(c[1])
			c[0].y = 900.0
	cadeaux = cadeaux.filter(func(c: Array) -> bool: return c[0].y < 670.0)
	for q: Vector2i in _brille.keys():
		_brille[q] -= d * 5.0
		if _brille[q] <= 0.0:
			_brille.erase(q)
	if perles.is_empty():
		vies -= 1
		bruit.emit("perdu", 0.0)
		if vies <= 0:
			finir()
		else:
			_servir()
	elif briques.is_empty():
		score += 300
		dire("Vitrail suivant !", Vector2(320, 340), OR, 36)
		bruit.emit("gain", 0.0)
		_poser_le_vitrail()


func _un_pas(p: Array, d: float) -> void:
	var v: Vector2 = p[1]
	var avant: Vector2 = p[0]
	var ici := avant + v * d
	if ici.x < 20.0 + R or ici.x > 620.0 - R:
		v.x = absf(v.x) * (1.0 if ici.x < 320.0 else -1.0)
		ici.x = clampf(ici.x, 20.0 + R, 620.0 - R)
		bruit.emit("rebond", -12.0)
	if ici.y < 44.0 + R:
		v.y = absf(v.y)
		ici.y = 44.0 + R
		bruit.emit("rebond", -12.0)
	if v.y > 0.0 and ici.y > RAQUETTE_Y - R - 8.0 and avant.y <= RAQUETTE_Y and absf(ici.x - raquette) < large * 0.5 + R:
		v = Vector2.from_angle(-PI * 0.5 + clampf((ici.x - raquette) / (large * 0.5), -1.0, 1.0) * 1.05)
		ici.y = RAQUETTE_Y - R - 8.0
		_serie = 0
		note.emit(7, -8.0)
	var c := Vector2i(floori((ici.x - 20.0) / BRIQUE.x), floori((ici.y - HAUT) / BRIQUE.y))
	for q: Vector2i in [c, c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, 1), c + Vector2i(0, -1)]:
		if not briques.has(q):
			continue
		var r := Rect2(Vector2(20, HAUT) + Vector2(q) * BRIQUE, BRIQUE)
		var pres := ici.clamp(r.position, r.end)
		if pres.distance_to(ici) >= R:
			continue
		if avant.x + R <= r.position.x + 1.0 or avant.x - R >= r.end.x - 1.0:
			v.x = -v.x
		else:
			v.y = -v.y
		ici = avant
		_toucher(q, r.get_center())
		break
	# Jamais tout à fait à l'horizontale : elle finirait par ne plus descendre.
	v = v.normalized()
	if absf(v.y) < 0.18:
		v.y = 0.18 * (1.0 if v.y >= 0.0 else -1.0)
	p[0] = ici
	p[1] = v.normalized() * _vite()


func _toucher(q: Vector2i, ou: Vector2) -> void:
	var b: Array = briques[q]
	b[1] -= 1
	fond_change()
	if b[1] > 0:
		_brille[q] = 1.0
		bruit.emit("cristal", -8.0)
		return
	briques.erase(q)
	_serie += 1
	var gain := 10 * mini(_serie, 10)
	score += gain
	eclater(ou, TONS[b[0]], 9, 150.0, 5.0)
	note.emit(12 + [0, 2, 4, 7, 9, 12, 14, 16, 19, 21][mini(_serie - 1, 9)], -5.0)
	if alea.randf() < 0.11:
		cadeaux.append([ou, alea.randi_range(0, 2)])


func _recevoir(sorte: int) -> void:
	score += 50
	bruit.emit("bonus", 0.0)
	match sorte:
		0:
			_elargie = 14.0
			dire("Raquette large", Vector2(raquette, 560), VERT)
		1:
			_lente = 9.0
			dire("Perle lente", Vector2(raquette, 560), BLEU)
		2:
			dire("Trois perles !", Vector2(raquette, 560), ROSE)
			var p: Array = perles[0] if not perles.is_empty() else [Vector2(raquette, 560), Vector2.UP]
			for s: float in [-0.4, 0.4]:
				perles.append([p[0], (p[1] as Vector2).rotated(s)])


# --- L'image ------------------------------------------------------------------------------------------------------------------------------

func dessiner_fond(c: Calque) -> void:
	c.rectangle(Rect2(Vector2.ZERO, format), Color("140a26"))
	c.lueur(Vector2(320, 300), 420.0, Color(0.52, 0.20, 0.72, 0.36))
	c.neon(PackedVector2Array([Vector2(16, 650), Vector2(16, 40), Vector2(624, 40), Vector2(624, 650)]), OR, 4.0)
	for q: Vector2i in briques:
		var ici := Vector2(20, HAUT) + (Vector2(q) + Vector2.ONE * 0.5) * BRIQUE
		var ton: Color = TONS[briques[q][0]]
		c.poser("brique", ici, BRIQUE * 0.55, ton.lerp(Color("e8f4ff"), 0.45) if briques[q][1] > 1 else ton)
		if briques[q][1] > 1:
			c.poser("dure", ici, BRIQUE * 0.55, Color(1, 1, 1, 0.8))
	c.ecrire("Vitrail %d" % niveau, Vector2(560, 20), 18, Color(CREME, 0.7))


func dessiner() -> void:
	for q: Vector2i in _brille:
		poser("brique", Vector2(20, HAUT) + (Vector2(q) + Vector2.ONE * 0.5) * BRIQUE, BRIQUE * 0.55, Color(1, 1, 1, _brille[q] * 0.8))
	for c in cadeaux:
		var p: Vector2 = c[0]
		var ton: Color = [VERT, BLEU, ROSE][c[1]]
		lueur(p, 24.0, Color(ton, 0.6))
		rond(p, 12.0, ton)
		ecrire(["↔", "~", "3"][c[1]], p, 18, NUIT)
	var g := Rect2(raquette - large * 0.5, RAQUETTE_Y - 8.0, large, 15.0)
	rectangle(g.grow(5.0), Color(OR, 0.16))
	rectangle(g, Color("c8741c"))
	rectangle(Rect2(g.position, Vector2(g.size.x, 6)), Color("ffe39a"))
	for s: float in [-1.0, 1.0]:
		papillon(Vector2(raquette + s * large * 0.5, RAQUETTE_Y), 13.0, -PI * 0.5, ROSE, VIOLET, 0.8)
	for p in perles:
		lueur(p[0], R * 3.0, Color(1, 0.80, 0.94, 0.55))
		poser("bille", p[0], Vector2.ONE * R * 32.0 / 28.0, Color(1.0, 0.94, 0.97))
	if collee:
		ecrire("Touchez A pour lancer la perle", Vector2(320, 470), 24, Color(CREME, 0.65 + 0.35 * sin(t * 5.0)))
	montrer_vies(Vector2(36, 20), maxi(vies - 1, 0))
