class_name Flipper
extends JeuEcran
## Le Papillon d'or : un flipper. La bille rebondit sur trois fleurs, deux tremplins et les couloirs L I F E ; le papillon du milieu
## l'avale et la relance. La table est décrite par des segments et des ronds ; tout est calculé ici, plusieurs fois par image quand elle va vite.

const R := 9.0                             # la bille
const PENTE := 560.0                       # ce qui la fait descendre
const ARC := Vector2(210, 210)
const ARC_R := 196.0
const LANCEUR := Vector2(389, 652)
const LONG := 64.0                         # d'une batte
const PIVOTS: Array[Vector2] = [Vector2(118, 626), Vector2(268, 626)]
const FLEURS: Array[Vector2] = [Vector2(132, 250), Vector2(254, 250), Vector2(193, 338)]
const FLEUR_R := 25.0
const LETTRES: Array[Vector2] = [Vector2(82, 146), Vector2(156, 112), Vector2(230, 112), Vector2(304, 146)]
const COEUR := Vector2(193, 452)
const TREMPLINS: Array[Array] = [[Vector2(74, 482), Vector2(120, 584)], [Vector2(312, 482), Vector2(266, 584)]]
const CIBLES: Array[Vector2] = [Vector2(22, 392), Vector2(22, 424), Vector2(364, 392), Vector2(364, 424)]
const TONS_FLEURS: Array[Color] = [ROSE, VIOLET, BLEU]

var murs: Array[Array] = []                # [de, à, ressort]
var bille := LANCEUR
var vitesse := Vector2.ZERO
var battes: Array[float] = [0.0, 0.0]      # 0 baissée, 1 levée
var elan: Array[float] = [0.0, 0.0]        # leur vitesse
var charge := 0.0
var lancee := false                        # la bille a quitté le couloir du lanceur
var allumees := 0                          # les lettres, une par bit
var multiple := 1
var cibles := 0
var _coeur := 0.0                          # la bille est dans le papillon
var _rassasie := 0.0                       # … et il ne la reprend pas tout de suite
var _eclair: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]          # trois fleurs, deux tremplins
var _tenue: Array[bool] = [false, false]
var _sauve := 0.0                          # la bille perdue tout de suite est rendue
var _coince := 0.0
var _trace := PackedVector2Array()
var _pret := false                         # A a été enfoncé : on tire le lanceur
var _etat := -1                            # ce que montre le fond
var _cadres: Array[Rect2] = []             # autour de chaque mur, là où la bille peut le toucher


func _init() -> void:
	super()
	format = Vector2(420, 720)
	murs = [
		[Vector2(14, 210), Vector2(14, 566), 0.5], [Vector2(14, 566), Vector2(14, 720), 0.4],
		[Vector2(406, 210), Vector2(406, 720), 0.4], [Vector2(372, 196), Vector2(372, 720), 0.45],
		[Vector2(48, 520), Vector2(48, 577), 0.4], [Vector2(48, 577), Vector2(121, 618), 0.35],
		[Vector2(338, 520), Vector2(338, 577), 0.4], [Vector2(338, 577), Vector2(265, 618), 0.35],
		[Vector2(74, 482), Vector2(74, 552), 0.45], [Vector2(74, 552), Vector2(120, 584), 0.45],
		[Vector2(312, 482), Vector2(312, 552), 0.45], [Vector2(312, 552), Vector2(266, 584), 0.45],
		[Vector2(14, 296), Vector2(40, 330), 0.6], [Vector2(40, 330), Vector2(14, 368), 0.6],
		[Vector2(372, 296), Vector2(346, 330), 0.6], [Vector2(346, 330), Vector2(372, 368), 0.6],
		[Vector2(119, 104), Vector2(119, 152), 0.5], [Vector2(193, 88), Vector2(193, 136), 0.5], [Vector2(267, 104), Vector2(267, 152), 0.5],
	]
	for m in murs:
		_cadres.append(Rect2(m[0], Vector2.ZERO).expand(m[1]).grow(R))


func commencer() -> void:
	score = 0
	vies = 3
	multiple = 1
	allumees = 0
	cibles = 0
	_poser()


func _poser() -> void:
	bille = LANCEUR
	vitesse = Vector2.ZERO
	lancee = false
	charge = 0.0
	_coeur = 0.0
	_rassasie = 0.0
	_sauve = 8.0
	_pret = false
	_trace.clear()


func _gagner(n: int, ou: Vector2, couleur := OR) -> void:
	score += n * multiple
	dire("+%d" % (n * multiple), ou, couleur, 18)


func avancer(d: float) -> void:
	for i in 5:
		_eclair[i] = maxf(_eclair[i] - d * 4.0, 0.0)
	if feu_neuf:
		_pret = true
	var au_depart := bille.x > 372.0 and bille.y > 600.0 and vitesse.length() < 60.0
	if au_depart and feu and _pret:
		charge = minf(charge + d * 0.95, 1.0)
	elif charge > 0.0:
		if au_depart:
			vitesse = Vector2(0, -lerpf(700.0, 1290.0, charge))
			bruit.emit("ressort", 0.0)
		charge = 0.0
		_pret = false
	for i in 2:
		var leve := gauche if i == 0 else droite
		if leve and not _tenue[i]:
			bruit.emit("batte", -4.0)
		_tenue[i] = leve
	if _coeur > 0.0:
		_coeur -= d
		bille = COEUR
		if _coeur <= 0.0:
			vitesse = Vector2(alea.randf_range(230.0, 330.0) * (1.0 if alea.randf() < 0.5 else -1.0), -430.0)       # de côté : la fleur du dessus la renverrait
			_rassasie = 6.0
			bruit.emit("ressort", -3.0)
	_rassasie = maxf(_rassasie - d, 0.0)
	if lancee:
		_sauve = maxf(_sauve - d, 0.0)
	# Jamais plus de 4 points à la fois, le tiers de la bille ou du bout d'une batte qui se lève.
	var vite := maxf(vitesse.length(), 1100.0 if battes[0] != float(_tenue[0]) or battes[1] != float(_tenue[1]) else 500.0)
	var pas := maxi(ceili(d * vite / 4.0), ceili(d / 0.005))
	for k in pas:
		_un_pas(d / pas)
	_trace.append(bille)
	if _trace.size() > 9:
		_trace.remove_at(0)
	# Une bille qui ne bouge plus nulle part : on la secoue un peu.
	_coince = _coince + d if vitesse.length() < 14.0 and not au_depart and _coeur <= 0.0 else 0.0
	if _coince > (4.0 if gauche or droite else 1.2):
		_coince = 0.0
		vitesse += Vector2(alea.randf_range(-120.0, 120.0), -220.0)
	if bille.y > 735.0:
		_perdre()


func _perdre() -> void:
	if _sauve > 0.0:
		_poser()
		_sauve = 0.0                                          # une seule fois par bille
		dire("Bille rendue !", Vector2(210, 560), VERT, 26)
		bruit.emit("bonus", 0.0)
		return
	vies -= 1
	bruit.emit("perdu", 0.0)
	multiple = 1
	allumees = 0
	if vies <= 0:
		finir()
	else:
		_poser()


static func angle_de(i: int, leve: float) -> float:
	var a := lerpf(deg_to_rad(27.0), deg_to_rad(-29.0), leve)
	return a if i == 0 else PI - a


func _un_pas(d: float) -> void:
	for i in 2:
		var avant := battes[i]
		battes[i] = move_toward(battes[i], 1.0 if _tenue[i] else 0.0, d * (17.0 if _tenue[i] else 9.0))
		elan[i] = (battes[i] - avant) / d
	if _coeur > 0.0:
		return
	vitesse.y += PENTE * d
	vitesse = vitesse.limit_length(1500.0)
	bille += vitesse * d
	if not lancee and bille.x < 366.0:
		lancee = true
	# Le haut de la table est un arc.
	if bille.y < ARC.y:
		var c := bille - ARC
		if c.length() > ARC_R - R:
			var n := -c.normalized()
			bille = ARC - n * (ARC_R - R)
			_rebondir(n, 0.25)
	for i in _cadres.size():
		if _cadres[i].has_point(bille):
			var m := murs[i]
			_contre(m[0], m[1], m[2])
	if lancee:                                              # le couloir du lanceur se referme derrière elle
		_contre(Vector2(372, 196), Vector2(404, 172), 0.4)
	else:
		if bille.y > LANCEUR.y:
			bille.y = LANCEUR.y
			vitesse.y = minf(vitesse.y, 0.0)
	for i in FLEURS.size():
		var c := bille - FLEURS[i]
		if c.length() < FLEUR_R + R:
			var n := c.normalized() if c.length() > 0.01 else Vector2.UP
			bille = FLEURS[i] + n * (FLEUR_R + R)
			vitesse = vitesse.bounce(n) * 0.5 + n * 390.0
			_eclair[i] = 1.0
			_gagner(100, FLEURS[i] + Vector2(0, -20), TONS_FLEURS[i])
			bruit.emit("fleur", 0.0)
	for i in 2:
		var a: Vector2 = TREMPLINS[i][0]
		var b: Vector2 = TREMPLINS[i][1]
		var p := Geometry2D.get_closest_point_to_segment(bille, a, b)
		var c := bille - p
		if c.length() < R and c.length() > 0.001:
			var n := c.normalized()
			bille = p + n * R
			if vitesse.dot(n) < -40.0:
				vitesse = vitesse.bounce(n) * 0.4 + n * 380.0
				_eclair[3 + i] = 1.0
				_gagner(30, p, CREME)
				bruit.emit("fleur", -5.0)
			elif vitesse.dot(n) < 0.0:
				vitesse = vitesse.slide(n)
	for i in LETTRES.size():
		if not allumees & (1 << i) and bille.distance_to(LETTRES[i]) < 22.0 and lancee:
			allumees |= 1 << i
			_gagner(250, LETTRES[i], OR)
			note.emit([12, 16, 19, 24][i], 0.0)
			if allumees == 15:
				allumees = 0
				multiple = mini(multiple * 2, 8)
				dire("LIFE ! Points x%d" % multiple, Vector2(193, 200), OR, 30)
				bruit.emit("gain", 0.0)
	for i in CIBLES.size():
		if bille.distance_to(CIBLES[i]) < 19.0 and not cibles & (1 << i):
			cibles |= 1 << i
			_gagner(200, CIBLES[i], VERT)
			bruit.emit("bonus", -5.0)
			if cibles == 15:
				cibles = 0
				_gagner(2000, Vector2(193, 400), VERT)
	if bille.distance_to(COEUR) < 15.0 and lancee and _coeur <= 0.0 and _rassasie <= 0.0 and vitesse.length() < 900.0:
		_coeur = 0.75
		vitesse = Vector2.ZERO
		_gagner(1000, COEUR, OR)
		eclater(COEUR, OR, 22)
		bruit.emit("bonus", 2.0)
	for i in 2:
		_batte(i)


func _rebondir(n: Vector2, ressort: float) -> void:
	var v := vitesse.dot(n)
	if v < 0.0:
		vitesse -= n * v * (1.0 + (ressort if v < -50.0 else 0.0))


func _contre(a: Vector2, b: Vector2, ressort: float) -> void:
	var p := Geometry2D.get_closest_point_to_segment(bille, a, b)
	var c := bille - p
	var l := c.length()
	if l < R and l > 0.001:
		bille = p + c / l * R
		_rebondir(c / l, ressort)


## Une batte est un bâton rond, plus fin au bout ; levée, elle pousse la bille de toute sa vitesse.
func _batte(i: int) -> void:
	var a := angle_de(i, battes[i])
	var axe_ := Vector2.from_angle(a)
	var p := Geometry2D.get_closest_point_to_segment(bille, PIVOTS[i], PIVOTS[i] + axe_ * LONG)
	var loin := p.distance_to(PIVOTS[i])
	var gros := lerpf(9.0, 5.0, loin / LONG)
	var c := bille - p
	var l := c.length()
	if l >= gros + R or l < 0.001:
		return
	var n := c / l
	bille = p + n * (gros + R)
	var tourne := deg_to_rad(-56.0) * elan[i] * (1.0 if i == 0 else -1.0)
	var pousse := Vector2(-axe_.y, axe_.x) * tourne * loin
	var v := (vitesse - pousse).dot(n)
	if v < 0.0:
		vitesse -= n * v * (1.0 + (0.42 if absf(elan[i]) < 0.5 else 0.25))


# --- L'image ------------------------------------------------------------------------------------------------------------------------------

func dessiner_fond(c: Calque) -> void:
	c.rectangle(Rect2(Vector2.ZERO, format), NUIT)
	var table := PackedVector2Array()
	for k in 49:
		table.append(ARC + Vector2.from_angle(PI + PI * k / 48.0) * ARC_R)
	table.append_array([Vector2(406, 720), Vector2(14, 720)])
	c.forme(table, Color("2a1046"))
	c.lueur(Vector2(193, 330), 250.0, Color(0.72, 0.26, 0.86, 0.42))
	c.lueur(Vector2(193, 640), 190.0, Color(1.0, 0.45, 0.30, 0.16))
	c.papillon(Vector2(193, 372), 168.0, -PI * 0.5, Color(0.62, 0.30, 0.95, 0.24), Color(1.0, 0.42, 0.70, 0.22), 1.0)
	table.append(table[0])
	c.neon(table, OR, 4.0)
	for i in range(3, murs.size()):
		c.trait_(murs[i][0], murs[i][1], Color(VIOLET, 0.25), 11.0)
		c.trait_(murs[i][0], murs[i][1], Color("d9b6ff"), 4.0)
		c.rond(murs[i][0], 2.0, Color("d9b6ff"))
		c.rond(murs[i][1], 2.0, Color("d9b6ff"))
	for i in LETTRES.size():
		var la := bool(allumees & (1 << i))
		c.rond(LETTRES[i], 15.0, Color(OR, 0.9) if la else Color(0.32, 0.16, 0.44))
		c.rond_neon(LETTRES[i], 15.0, OR if la else VIOLET)
		c.ecrire("LIFE"[i], LETTRES[i], 20, Color("5a2408") if la else Color(CREME, 0.6))
	for q in TREMPLINS:
		c.forme(PackedVector2Array([q[0], q[1], Vector2((q[0] as Vector2).x, 552)]), Color("5a1f86"))
	for i in CIBLES.size():
		c.rectangle(Rect2(CIBLES[i] - Vector2(5, 13), Vector2(10, 26)), VERT if cibles & (1 << i) else Color("2f6a58"))
	c.rond(COEUR, 20.0, Color("120622"))
	c.ecrire("x%d" % multiple, Vector2(193, 520), 30, Color(OR, 0.9 if multiple > 1 else 0.35))
	for i in maxi(vies - 1, 0):
		c.poser("bille", Vector2(28 + i * 20, 24), Vector2.ONE * 8.0, Color.WHITE)


func dessiner() -> void:
	var etat := allumees | cibles << 4 | multiple << 8 | vies << 14
	if etat != _etat:                                       # une lettre, une cible, une bille de moins : le fond est refait
		_etat = etat
		fond_change()
	for i in FLEURS.size():
		var r := FLEUR_R * (1.0 + 0.14 * _eclair[i])
		var ton := TONS_FLEURS[i].lerp(Color.WHITE, _eclair[i] * 0.6)
		lueur(FLEURS[i], r * 2.0, Color(ton, 0.35 + 0.5 * _eclair[i]))
		poser("fleur", FLEURS[i], Vector2.ONE * r * LARGE_FLEUR * 1.06, ton, t * 0.3 + 0.01)
		rond(FLEURS[i], r * 0.36, OR)
	for i in 2:
		neon(PackedVector2Array(TREMPLINS[i]), ROSE.lerp(Color.WHITE, _eclair[3 + i]), 4.0 + 2.0 * _eclair[3 + i])
	rond_neon(COEUR, 20.0, OR.lerp(ROSE, 0.5 + 0.5 * sin(t * 4.0)))
	papillon(COEUR, 13.0, -PI * 0.5, OR, ROSE, 0.7 + 0.3 * sin(t * 6.0))
	for i in 2:
		var a := Vector2.from_angle(angle_de(i, battes[i]))
		poser("batte", PIVOTS[i] + a * 44.0 * LONG / 87.0, Vector2(64, 32) * LONG / 87.0, Color.WHITE, a.angle())
	# Le lanceur.
	var bas := LANCEUR.y + R + 2.0 + charge * 34.0
	for k in 6:
		rectangle(Rect2(380, lerpf(bas + 4.0, 716.0, k / 5.0) - 1.0, 18, 2), Color("c9a4ec"))
	rectangle(Rect2(379, bas, 20, 5), OR)
	if charge > 0.0:
		rectangle(Rect2(410, 700.0 - 140.0 * charge, 6, 140.0 * charge), Color(VERT.lerp(ROSE, charge), 0.95))
	for k in _trace.size():
		rond(_trace[k], R * k / _trace.size() * 0.8, Color(1.0, 0.86, 0.60, 0.14))
	if _coeur <= 0.0:
		poser("bille", bille, Vector2.ONE * R * 32.0 / 28.0, Color.WHITE)
	if not lancee and charge <= 0.0 and vitesse.length() < 10.0:
		ecrire("Maintenez A, puis relâchez", Vector2(193, 398), 20, Color(CREME, 0.65 + 0.35 * sin(t * 5.0)))
