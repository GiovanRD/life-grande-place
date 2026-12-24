class_name Meteores
extends JeuEcran
## Pluie d'étoiles : un vaisseau-papillon au milieu de rochers du ciel. Les gros se cassent en deux moyens, puis en deux petits. Ce
## qui sort d'un côté rentre de l'autre.

const RAYONS: Array[float] = [46.0, 27.0, 15.0]
const POINTS: Array[int] = [20, 50, 100]
const TONS: Array[Color] = [Color("a06aff"), Color("ff6ab4"), Color("6ac8ff")]

var lui := Vector2(320, 320)
var vitesse := Vector2.ZERO
var angle := -PI * 0.5
var rochers: Array[Dictionary] = []
var tirs: Array[Array] = []                # [place, vitesse, reste]
var cristaux: Array[Array] = []            # [place, vitesse, reste]
var bouclier := 2.5
var _recharge := 0.0
var _attente := 0.0                        # après avoir été touché
var _vague := 0.0
var _etoiles := PackedVector3Array()


func commencer() -> void:
	score = 0
	vies = 3
	niveau = 0
	for i in 70:
		_etoiles.append(Vector3(alea.randf() * 640.0, alea.randf() * 640.0, alea.randf_range(0.5, 1.8)))
	_vague_suivante()


func _vague_suivante() -> void:
	niveau += 1
	for i in mini(3 + niveau, 9):
		var p := lui + Vector2.from_angle(alea.randf() * TAU) * alea.randf_range(210.0, 320.0)
		_rocher(p.posmod(640.0), 0)
	bouclier = maxf(bouclier, 2.0)


func _rocher(p: Vector2, taille: int) -> void:
	var k := alea.randi() % 4
	rochers.append({"p": p, "v": Vector2.from_angle(alea.randf() * TAU) * alea.randf_range(26.0, 52.0) * (1.0 + taille * 0.65) * (1.0 + niveau * 0.06), "a": alea.randf() * TAU, "w": alea.randf_range(-1.1, 1.1), "taille": taille, "roche": "roche%d" % k, "bord": "bord%d" % k, "ton": TONS[alea.randi() % 3]})


## Le plus court chemin de a à b, en passant s'il le faut par les bords.
static func _ecart(a: Vector2, b: Vector2) -> Vector2:
	var d := b - a
	return Vector2(wrapf(d.x, -320.0, 320.0), wrapf(d.y, -320.0, 320.0))


func avancer(d: float) -> void:
	_recharge -= d
	bouclier = maxf(bouclier - d, 0.0)
	if _attente > 0.0:
		_attente -= d
		if _attente <= 0.0:
			if vies <= 0:
				finir()
				return
			lui = Vector2(320, 320)
			vitesse = Vector2.ZERO
			bouclier = 3.0
	else:
		if axe.length() > 0.15:
			angle = rotate_toward(angle, axe.angle(), d * 7.5)
			vitesse += Vector2.from_angle(angle) * axe.length() * 330.0 * d
		vitesse = (vitesse * (1.0 - 0.85 * d)).limit_length(270.0)
		lui = (lui + vitesse * d).posmod(640.0)
		if feu and _recharge <= 0.0 and tirs.size() < 9:
			_recharge = 0.17
			tirs.append([lui + Vector2.from_angle(angle) * 18.0, Vector2.from_angle(angle) * 520.0 + vitesse * 0.4, 0.95])
			bruit.emit("laser", -6.0)
	for s in tirs:
		s[0] = ((s[0] as Vector2) + s[1] * d).posmod(640.0)
		s[2] -= d
	for c in cristaux:
		c[0] = ((c[0] as Vector2) + c[1] * d).posmod(640.0)
		c[2] -= d
		if _attente <= 0.0 and _ecart(c[0], lui).length() < 28.0:
			c[2] = 0.0
			bouclier = maxf(bouclier, 6.0)
			score += 150
			dire("Bouclier !", lui, VERT)
			bruit.emit("bonus", 0.0)
	cristaux = cristaux.filter(func(c: Array) -> bool: return c[2] > 0.0)
	for r in rochers:
		r["p"] = ((r["p"] as Vector2) + r["v"] * d).posmod(640.0)
		r["a"] += float(r["w"]) * d
	_chocs()
	tirs = tirs.filter(func(s: Array) -> bool: return s[2] > 0.0)
	if rochers.is_empty():
		_vague += d
		if _vague > 1.2:
			_vague = 0.0
			score += 100 * niveau
			dire("Vague %d" % (niveau + 1), Vector2(320, 260), OR, 36)
			bruit.emit("gain", -4.0)
			_vague_suivante()


func _chocs() -> void:
	for r: Dictionary in rochers.duplicate():
		var rayon: float = RAYONS[r["taille"]]
		var casse := false
		for s in tirs:
			if s[2] > 0.0 and _ecart(s[0], r["p"]).length() < rayon + 3.0:
				s[2] = 0.0
				casse = true
				break
		if not casse and _attente <= 0.0 and _ecart(lui, r["p"]).length() < rayon + 11.0:
			casse = true
			if bouclier <= 0.0:
				vies -= 1
				_attente = 1.6
				bruit.emit("perdu", 0.0)
				eclater(lui, OR, 40, 260.0, 6.0)
			else:
				vitesse = -_ecart(lui, r["p"]).normalized() * 140.0
		if casse:
			_casser(r)


func _casser(r: Dictionary) -> void:
	rochers.erase(r)
	var n: int = r["taille"]
	score += POINTS[n]
	dire(str(POINTS[n]), r["p"], CREME, 18)
	bruit.emit("boum", -4.0 - n * 3.0)
	eclater(r["p"], r["ton"], 14 - n * 3, 190.0, 5.0)
	if n < 2:
		_rocher(r["p"], n + 1)
		_rocher(r["p"], n + 1)
	elif alea.randf() < 0.06 and cristaux.is_empty():
		cristaux.append([r["p"], (r["v"] as Vector2) * 0.3, 8.0])


# --- L'image ------------------------------------------------------------------------------------------------------------------------------

func dessiner_fond(c: Calque) -> void:
	c.rectangle(Rect2(Vector2.ZERO, format), Color("0b0720"))
	for k in 4:
		c.lueur(Vector2(120 + k * 140, 210 + 150 * sin(k * 2.2)), 210.0 - k * 14.0, Color([VIOLET, ROSE, VIOLET, BLEU][k], 0.16))
	for i in _etoiles.size():
		if i % 3:
			c.rond(Vector2(_etoiles[i].x, _etoiles[i].y), _etoiles[i].z, Color(1, 0.94, 0.86, 0.35 + 0.4 * fmod(i * 0.37, 1.0)))


func dessiner() -> void:
	for i in range(0, _etoiles.size(), 3):                    # une étoile sur trois scintille
		var e := _etoiles[i]
		rond(Vector2(e.x, e.y), e.z * 1.15, Color(1, 0.94, 0.86, 0.45 + 0.4 * sin(t * 1.5 + e.x)))
	for r in rochers:
		var p: Vector2 = r["p"]
		var bord: float = RAYONS[r["taille"]] * LARGE_ROCHE
		_dessiner_rocher(r, p, bord)
		# Celui qui passe un bord se voit des deux côtés.
		var x := 640.0 if p.x < bord else (-640.0 if p.x > 640.0 - bord else 0.0)
		var y := 640.0 if p.y < bord else (-640.0 if p.y > 640.0 - bord else 0.0)
		if x != 0.0:
			_dessiner_rocher(r, p + Vector2(x, 0), bord)
		if y != 0.0:
			_dessiner_rocher(r, p + Vector2(0, y), bord)
		if x != 0.0 and y != 0.0:
			_dessiner_rocher(r, p + Vector2(x, y), bord)
	for c in cristaux:
		var h := 15.0 + 2.0 * sin(t * 6.0)
		lueur(c[0], h * 2.0, Color(VERT, 0.5))
		poser("cristal", c[0], Vector2.ONE * h, VERT)
	for s in tirs:
		var q: Vector2 = s[0]
		var w: Vector2 = (s[1] as Vector2).normalized() * 11.0
		neon(PackedVector2Array([q - w, q]), OR, 3.4)
	if _attente <= 0.0:
		if axe.length() > 0.15:
			for k in 3:
				rond(lui - Vector2.from_angle(angle) * (17.0 + k * 7.0 + 3.0 * sin(t * 40.0 + k)), 5.5 - k * 1.4, Color([OR, Color("ff9a4a"), ROSE][k], 0.8 - k * 0.2))
		papillon(lui, 21.0, angle, Color("ffd97a"), ROSE, 0.80 + 0.12 * sin(t * 9.0))
		if bouclier > 0.0 and (bouclier > 1.2 or fmod(bouclier, 0.24) < 0.12):
			rond_neon(lui, 30.0, VERT)
	ecrire("Vague %d" % niveau, Vector2(570, 22), 20, Color(CREME, 0.7))
	montrer_vies(Vector2(26, 22), maxi(vies - 1, 0))


func _dessiner_rocher(r: Dictionary, p: Vector2, demi: float) -> void:
	var c: Color = r["ton"]
	poser(r["roche"], p, Vector2.ONE * demi, c, r["a"])
	poser(r["bord"], p, Vector2.ONE * demi, Color(c.lerp(Color.WHITE, 0.65), 0.9), r["a"])
