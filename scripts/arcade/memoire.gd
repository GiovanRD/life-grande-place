class_name Memoire
extends JeuEcran
## Les quatre ailes : un grand papillon joue une mélodie, une aile par note. Il faut la refaire ; elle s'allonge d'une note à chaque
## fois.

const NOTES: Array[int] = [12, 16, 19, 24]
const TONS: Array[Color] = [Color("ffb43a"), Color("ff5aa0"), Color("5ab8ff"), Color("6ae08a")]
const CENTRE := Vector2(320, 330)
## Haut, droite, bas, gauche : comme les flèches. Sur le papillon : aile haute gauche, haute droite, basse droite, basse gauche.
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const ANGLES: Array[float] = [-2.40, -0.74, 0.86, 2.28]

var suite: Array[int] = []
var ou := 0                                # où il en est de la refaire
var ecoute := true                         # le papillon joue
var _pas := -1
var _attente := 1.0
var _lueur: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _patience := 0.0
var _ailes: Array[PackedVector2Array] = []
var _claires: Array[Calque] = []
var _antenne := PackedVector2Array()


func _init() -> void:
	super()
	for i in 4:
		var a := PackedVector2Array()
		var haute := i < 2
		var s := -1.0 if i in [0, 3] else 1.0
		var brut: Array = [Vector2(12, -26), Vector2(60, -190), Vector2(190, -268), Vector2(268, -200), Vector2(236, -76), Vector2(96, -8)] if haute else [Vector2(14, 14), Vector2(110, 14), Vector2(212, 72), Vector2(196, 186), Vector2(104, 244), Vector2(36, 150)]
		for q: Vector2 in brut:
			a.append(CENTRE + Vector2(q.x * s, q.y))
		_ailes.append(adoucir(a, 12))
	for i in 4:                                              # d'abord les quatre ailes sombres, puis leurs doubles éclairés
		calque_derriere(_dessiner_aile.bind(i, false))
	for i in 4:
		_claires.append(calque_derriere(_dessiner_aile.bind(i, true)))
	for k in 11:
		_antenne.append(Vector2(4, -84).bezier_interpolate(Vector2(14, -122), Vector2(30, -146), Vector2(58, -150), k / 10.0))


func commencer() -> void:
	score = 0
	vies = 1
	suite.clear()
	_allonger()


func _allonger() -> void:
	suite.append(alea.randi() % 4)
	niveau = suite.size()
	ecoute = true
	_pas = -1
	_attente = 0.9
	ou = 0


func _duree() -> float:
	return maxf(0.62 - suite.size() * 0.022, 0.26)


func avancer(d: float) -> void:
	for i in 4:
		_lueur[i] = maxf(_lueur[i] - d * 2.6, 0.0)
	_attente -= d
	if ecoute:
		if _attente <= 0.0:
			_pas += 1
			if _pas >= suite.size():
				ecoute = false
				_patience = 0.0
				return
			_allumer(suite[_pas])
			_attente = _duree()
		return
	_patience += d
	if _attente > 0.0:
		return
	var choix := DIRS.find(glisse) if glisse != Vector2i.ZERO else -1
	if doigt_neuf:
		for i in 4:
			if Geometry2D.is_point_in_polygon(doigt, _ailes[i]):
				choix = i
	if choix >= 0:
		_patience = 0.0
		if choix == suite[ou]:
			_allumer(choix)
			ou += 1
			if ou >= suite.size():
				score = suite.size()
				dire(["Bien !", "Bravo !", "Magnifique !", "Quelle oreille !"][mini(score / 4, 3)], Vector2(320, 90), OR, 32)
				_allonger()
				_attente = 1.1
		else:
			_perdre()
	elif _patience > 9.0:
		_perdre()


func _allumer(i: int) -> void:
	_lueur[i] = 1.0
	note.emit(NOTES[i], 5.0)


func _perdre() -> void:
	vies = 0
	_lueur[suite[ou]] = 1.6
	bruit.emit("perdu", 0.0)
	dire("C'était celle-ci", CENTRE + Vector2.from_angle(ANGLES[suite[ou]]) * 180.0, CREME, 24)
	finir()


func dessiner_fond(c: Calque) -> void:
	c.rectangle(Rect2(Vector2.ZERO, format), Color("120824"))
	c.lueur(CENTRE, 420.0, Color(0.52, 0.20, 0.76, 0.40))


## Une aile, éclairée ; elle s'éteint en laissant voir la même, sombre, dessous.
func _dessiner_aile(c: Calque, i: int, claire: bool) -> void:
	var ton := TONS[i]
	var m := CENTRE + Vector2.from_angle(ANGLES[i]) * (175.0 if i < 2 else 150.0)
	c.forme(_ailes[i], ton.lightened(0.35) if claire else ton.darkened(0.55))
	c.lueur(m, 90.0, Color(ton.lightened(0.5), 0.9 if claire else 0.35))
	var bord := _ailes[i].duplicate()
	bord.append(bord[0])
	c.neon(bord, ton.lerp(Color.WHITE, 0.5) if claire else ton, 6.0 if claire else 3.0)
	for k in 3:
		var a := ANGLES[i] + (k - 1) * 0.26
		c.trait_(CENTRE + Vector2.from_angle(a) * 34.0, CENTRE + Vector2.from_angle(a) * (205.0 if k == 1 else 170.0), Color(ton.lightened(0.4), 0.35), 2.0)


func dessiner() -> void:
	for i in 4:
		_claires[i].modulate.a = clampf(_lueur[i], 0.0, 1.0)
	trait_(CENTRE + Vector2(0, -60), CENTRE + Vector2(0, 110), Color("ffe6b0"), 20.0)
	rond(CENTRE + Vector2(0, 110), 10.0, Color("ffe6b0"))
	rond(CENTRE + Vector2(0, -70), 17.0, Color("ffe6b0"))
	for s: float in [-1.0, 1.0]:
		for k in _antenne.size() - 1:
			trait_(CENTRE + _antenne[k] * Vector2(s, 1), CENTRE + _antenne[k + 1] * Vector2(s, 1), Color("ffe6b0"), 4.0)
		rond(CENTRE + _antenne[-1] * Vector2(s, 1), 5.0, Color("ffe6b0"))
	ecrire("Écoutez…" if ecoute else "À vous !", Vector2(320, 34), 30, Color(CREME, 0.9) if ecoute else OR)
	ecrire("%d note%s" % [suite.size(), "s" if suite.size() > 1 else ""], Vector2(320, 610), 22, Color(CREME, 0.75))
	for i in suite.size():
		if suite.size() <= 24:
			rond(Vector2(320 + (i - (suite.size() - 1) * 0.5) * 20.0, 582), 5.0, OR if not ecoute and i < ou else Color(1, 1, 1, 0.22))
