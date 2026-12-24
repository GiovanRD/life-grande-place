class_name Chenille
extends JeuEcran
## La chenille : elle mange des feuilles et s'allonge. Toutes les dix feuilles, elle devient papillon : elle repart petite, et chaque
## feuille vaut un point de plus.

const N := 18
const PAS := 34.0
const MARGE := Vector2(14, 14)

var corps: Array[Vector2i] = []
var dir := Vector2i.RIGHT
var feuille := Vector2i(12, 9)
var fleur := Vector2i(-1, -1)              # vaut cinq feuilles, mais ne reste pas
var valeur := 1
var mangees := 0                           # depuis la dernière métamorphose
var _file: Array[Vector2i] = []            # les virages demandés, dans l'ordre
var _part := 0.0
var _pousse := 0
var _fleur_reste := 0.0
var _metamorphose := 0.0
var _pause := 1.2


func commencer() -> void:
	score = 0
	vies = 1
	corps.assign([Vector2i(6, 9), Vector2i(5, 9), Vector2i(4, 9), Vector2i(3, 9)])
	_nouvelle_feuille()


func _vite() -> float:
	return minf(6.0 + mangees * 0.16 + valeur * 0.7, 13.0)


func _case_libre() -> Vector2i:
	for essai in 200:
		var c := Vector2i(alea.randi_range(0, N - 1), alea.randi_range(0, N - 1))
		if not c in corps and c != feuille and c != fleur:
			return c
	return Vector2i(0, 0)


func _nouvelle_feuille() -> void:
	feuille = _case_libre()


func avancer(d: float) -> void:
	if glisse != Vector2i.ZERO:
		var derniere := _file[_file.size() - 1] if not _file.is_empty() else dir
		if glisse != derniere and glisse != -derniere and _file.size() < 3:
			_file.append(glisse)
	if _metamorphose > 0.0:
		_metamorphose -= d
		return
	if _pause > 0.0:
		_pause -= d
		return
	if _fleur_reste > 0.0:
		_fleur_reste -= d
		if _fleur_reste <= 0.0:
			fleur = Vector2i(-1, -1)
	_part += d * _vite()
	while _part >= 1.0:
		_part -= 1.0
		_un_pas()
		if termine or _metamorphose > 0.0:
			return


func _un_pas() -> void:
	if not _file.is_empty():
		dir = _file.pop_front()
	var suite := corps[0] + dir
	var queue := corps.slice(0, corps.size() - (1 if _pousse <= 0 else 0))
	if suite.x < 0 or suite.y < 0 or suite.x >= N or suite.y >= N or suite in queue:
		_part = 0.0
		vies = 0
		bruit.emit("perdu", 0.0)
		eclater(_centre(corps[0]), VERT, 30, 240.0, 6.0)
		finir()
		return
	corps.push_front(suite)
	if _pousse > 0:
		_pousse -= 1
	else:
		corps.pop_back()
	if suite == feuille:
		_pousse += 1
		mangees += 1
		score += valeur
		dire("+%d" % valeur, _centre(suite), VERT, 20)
		note.emit(12 + [0, 2, 4, 5, 7, 9, 11, 12, 14, 16][(mangees - 1) % 10], -2.0)
		eclater(_centre(suite), VERT, 7)
		_nouvelle_feuille()
		if mangees % 6 == 4:
			fleur = _case_libre()
			_fleur_reste = 6.5
		if mangees >= 10:
			_devenir_papillon()
	elif suite == fleur:
		fleur = Vector2i(-1, -1)
		_fleur_reste = 0.0
		score += valeur * 5
		dire("+%d" % (valeur * 5), _centre(suite), ROSE, 26)
		bruit.emit("bonus", 0.0)
		eclater(_centre(suite), ROSE, 16)


func _devenir_papillon() -> void:
	mangees = 0
	valeur += 1
	_metamorphose = 1.6
	_pousse = 0
	for c in corps:
		eclater(_centre(c), OR, 3, 110.0, 4.0)
	corps = corps.slice(0, 4)
	while corps.size() < 4:
		corps.append(corps[corps.size() - 1])
	dire("Métamorphose ! Feuilles x%d" % valeur, Vector2(320, 300), OR, 32)
	bruit.emit("gain", 0.0)


func _centre(c: Vector2i) -> Vector2:
	return MARGE + (Vector2(c) + Vector2.ONE * 0.5) * PAS


# --- L'image ------------------------------------------------------------------------------------------------------------------------------

func dessiner_fond(c: Calque) -> void:
	c.rectangle(Rect2(Vector2.ZERO, format), NUIT)
	for x in N:
		for y in N:
			c.rectangle(Rect2(MARGE + Vector2(x, y) * PAS, Vector2.ONE * PAS), Color("16301f") if (x + y) % 2 == 0 else Color("1a3a26"))
	c.lueur(Vector2(320, 320), 400.0, Color(1.0, 0.85, 0.45, 0.10))
	for k in 14:
		c.poser("fleur", MARGE + Vector2((k * 73) % 600, (k * 151) % 600), Vector2.ONE * 7.0, [ROSE, OR, VIOLET][k % 3].darkened(0.3))
	c.neon(PackedVector2Array([MARGE, MARGE + Vector2(N * PAS, 0), MARGE + Vector2.ONE * N * PAS, MARGE + Vector2(0, N * PAS), MARGE]), OR, 4.0)


func dessiner() -> void:
	var p := _centre(feuille) + Vector2(0, 2.0 * sin(t * 4.0))
	lueur(p, 27.0, Color(VERT, 0.5))
	poser("feuille", p, Vector2.ONE * 16.0, Color("6ae076"))
	if fleur.x >= 0 and (_fleur_reste > 2.0 or fmod(_fleur_reste, 0.3) < 0.2):
		lueur(_centre(fleur), 28.0, Color(ROSE, 0.5))
		poser("fleur", _centre(fleur), Vector2.ONE * 18.0, ROSE, t)
		rond(_centre(fleur), 5.5, OR)
	if _metamorphose > 0.0:
		var c := _centre(corps[0])
		var k := 1.0 - _metamorphose / 1.6
		lueur(c, 90.0 * k, Color(OR, 0.7 * (1.0 - k)))
		papillon(c + Vector2(0, -40.0 * k), 22.0 + 34.0 * k, -PI * 0.5, Color(OR, 1.0 - k * k), Color(ROSE, 1.0 - k * k), 0.6 + 0.4 * sin(t * 18.0))
	var glisse_ := _part if _pause <= 0.0 and not termine and _metamorphose <= 0.0 else 0.0
	for i in range(corps.size() - 1, -1, -1):
		var ici := _centre(corps[i])
		if i == 0:
			ici += Vector2(dir) * PAS * (glisse_ - 1.0) * 0.5
		elif i < corps.size():
			ici = ici.lerp(_centre(corps[i - 1]), glisse_ * 0.5)
		var r := 15.0 - 4.0 * float(i) / maxf(corps.size(), 6.0)
		var ton := Color("8ae05a") if i % 2 == 0 else Color("f6d24a")
		rond(ici, r + 2.0, Color(0, 0, 0, 0.35))
		rond(ici, r, ton.darkened(0.12))
		rond(ici + Vector2(-3, -4), r * 0.55, Color(ton.lightened(0.3), 0.7))
		if i == 0:
			var o := Vector2(dir).orthogonal()
			for s: float in [-1.0, 1.0]:
				rond(ici + o * s * 6.0 + Vector2(dir) * 5.0, 4.6, Color.WHITE)
				rond(ici + o * s * 6.0 + Vector2(dir) * 7.0, 2.4, NUIT)
				trait_(ici + o * s * 5.0 + Vector2(dir) * 8.0, ici + o * s * 10.0 + Vector2(dir) * 19.0, Color("f6d24a"), 2.0)
				rond(ici + o * s * 10.0 + Vector2(dir) * 19.0, 2.6, ROSE)
	if _pause > 0.0:
		ecrire("Prêt ?", Vector2(320, 230), 40, OR)
	ecrire("Feuilles x%d     encore %d avant le papillon" % [valeur, 10 - mangees], Vector2(320, 632), 15, Color(CREME, 0.8))
