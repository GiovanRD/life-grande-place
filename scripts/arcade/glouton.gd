class_name Glouton
extends JeuEcran
## Luciole gourmande : un jardin à la française vu de haut. La luciole en mange tout le pollen, poursuivie par quatre ombres ; une
## grande fleur les rend peureuses un moment. Les allées sont trois carrés l'un dans l'autre, reliés par des passages.

const N := 19
const PAS := 32.0
const MARGE := Vector2(16, 16)
const MILIEU := Vector2i(9, 9)
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const COINS: Array[Vector2i] = [Vector2i(17, 1), Vector2i(1, 1), Vector2i(17, 17), Vector2i(1, 17)]
const TONS: Array[Color] = [Color("ff5a7a"), Color("c07aff"), Color("5ac8ff"), Color("ffa04a")]

var pollen := {}                           # case -> 1, ou 2 pour une grande fleur
var moi := Vector2i(9, 14)
var dir := Vector2i.ZERO
var voulue := Vector2i.ZERO
var part := 0.0                            # chemin fait vers la case suivante
var face := 0.0
var ombres: Array[Dictionary] = []
var peur := 0.0
var _chaine := 0
var _pause := 1.4
var _mort := 0.0
var _cadeau := Vector2i(-1, -1)
var _cadeau_reste := 0.0
var _manges := 0
var _niveau_du_fond := 0


## Les allées : trois carrés, et ce qui les relie.
static func libre(c: Vector2i) -> bool:
	var a := absi(c.x - MILIEU.x)
	var b := absi(c.y - MILIEU.y)
	if a > 8 or b > 8:
		return b == 0 and (a == 9 or a == 10)                         # les portes des deux côtés
	var m := maxi(a, b)
	if m in [8, 5, 2]:
		return true
	if m < 2:
		return false
	return a == 0 or b == 0 or (a == 5 and b > 5) or (b == 5 and a > 5) or (a == 2 and b < 5) or (b == 2 and a < 5)


func commencer() -> void:
	score = 0
	vies = 3
	niveau = 1
	_semer()


func _semer() -> void:
	pollen.clear()
	for x in range(1, N - 1):
		for y in range(1, N - 1):
			var c := Vector2i(x, y)
			if libre(c):
				pollen[c] = 1
	for c in COINS:
		pollen[c] = 2
	_manges = 0
	_cadeau_reste = 0.0
	_placer()


func _placer() -> void:
	moi = Vector2i(9, 14)
	pollen.erase(moi)
	dir = Vector2i.ZERO
	voulue = Vector2i.ZERO
	part = 0.0
	peur = 0.0
	_pause = 1.4
	ombres.clear()
	for i in 4:
		ombres.append({"c": MILIEU, "d": Vector2i.UP, "part": 0.0, "dehors": false, "attend": 0.6 + i * 2.6, "yeux": false})


func _place(c: Vector2i, d: Vector2i, p: float) -> Vector2:
	return MARGE + (Vector2(c) + Vector2.ONE * 0.5 + Vector2(d) * p) * PAS


static func _boucler(c: Vector2i) -> Vector2i:
	return Vector2i(N if c.x < -1 else (-1 if c.x > N else c.x), c.y)


func avancer(d: float) -> void:
	if glisse != Vector2i.ZERO:
		voulue = glisse
	if _mort > 0.0:
		_mort -= d
		if _mort <= 0.0:
			if vies <= 0:
				finir()
			else:
				_placer()
		return
	if _pause > 0.0:
		_pause -= d
		return
	_bouger_la_luciole(d)
	peur = maxf(peur - d, 0.0)
	if _cadeau_reste > 0.0:
		_cadeau_reste -= d
		if moi == _cadeau:
			_cadeau_reste = 0.0
			var gain := 100 * mini(niveau + 1, 10)
			score += gain
			dire("+%d" % gain, _place(moi, dir, part), VERT)
			bruit.emit("bonus", 0.0)
	for o in ombres:
		_bouger_une_ombre(o, d)
	_se_toucher()
	if pollen.is_empty() and _mort <= 0.0:
		niveau += 1
		score += 500
		dire("Jardin suivant !", Vector2(320, 300), OR, 34)
		bruit.emit("gain", 0.0)
		_semer()


func _bouger_la_luciole(d: float) -> void:
	if dir == Vector2i.ZERO:
		if voulue != Vector2i.ZERO and libre(moi + voulue):
			dir = voulue
		else:
			return
	if voulue == -dir and voulue != Vector2i.ZERO:         # demi-tour : tout de suite
		moi = _boucler(moi + dir)
		dir = voulue
		part = 1.0 - part
	part += d * minf(6.4 + niveau * 0.25, 8.4)
	face = lerp_angle(face, Vector2(dir).angle(), 1.0 - exp(-d * 18.0))
	while part >= 1.0:
		part -= 1.0
		moi = _boucler(moi + dir)
		_manger()
		if voulue != Vector2i.ZERO and libre(moi + voulue):
			dir = voulue
		if not libre(moi + dir):
			dir = Vector2i.ZERO
			part = 0.0
			return


func _manger() -> void:
	if not pollen.has(moi):
		return
	var fleur: bool = pollen[moi] == 2
	pollen.erase(moi)
	_manges += 1
	score += 50 if fleur else 10
	if fleur:
		peur = maxf(7.5 - niveau * 0.7, 2.5)
		_chaine = 0
		for o in ombres:
			if o["dehors"] and not o["yeux"]:
				var c: Vector2i = o["c"] + o["d"]
				o["c"] = c
				o["d"] = -(o["d"] as Vector2i)
				o["part"] = 1.0 - float(o["part"])
		bruit.emit("bonus", 0.0)
		eclater(_place(moi, dir, 0), ROSE, 14)
	else:
		note.emit([12, 16][_manges % 2], -11.0)
	if _manges in [55, 120]:
		_cadeau = Vector2i(9, 11) if moi != Vector2i(9, 11) else Vector2i(9, 7)
		_cadeau_reste = 9.0


## À chaque croisement, une ombre choisit la case qui la rapproche de son but ; elle ne fait pas demi-tour.
func _bouger_une_ombre(o: Dictionary, d: float) -> void:
	var i := ombres.find(o)
	if not o["dehors"]:
		o["attend"] -= d
		if o["attend"] > 0.0:
			return
		o["dehors"] = true
		o["c"] = MILIEU
		o["d"] = DIRS[i]
		o["part"] = 0.0
	var vite := (5.3 + niveau * 0.32) if not o["yeux"] else 13.0
	if peur > 0.0 and not o["yeux"]:
		vite *= 0.58
	o["part"] += d * minf(vite, 13.0)
	while o["part"] >= 1.0:
		o["part"] -= 1.0
		o["c"] = _boucler(o["c"] + o["d"])
		if o["yeux"] and o["c"] == MILIEU:
			o["yeux"] = false
			o["dehors"] = false
			o["attend"] = 1.2
			o["part"] = 0.0
			return
		o["d"] = _choisir(o, i)


func _choisir(o: Dictionary, i: int) -> Vector2i:
	var c: Vector2i = o["c"]
	var bons: Array[Vector2i] = []
	for q in DIRS:
		var suite := c + q
		var chez_soi := suite == MILIEU or maxi(absi(suite.x - MILIEU.x), absi(suite.y - MILIEU.y)) == 1 and (suite.x == MILIEU.x or suite.y == MILIEU.y)
		if q != -(o["d"] as Vector2i) and (libre(suite) or (o["yeux"] or maxi(absi(c.x - MILIEU.x), absi(c.y - MILIEU.y)) < 2) and chez_soi):
			bons.append(q)
	if bons.is_empty():
		return -(o["d"] as Vector2i)
	if peur > 0.0 and not o["yeux"]:
		return bons[alea.randi() % bons.size()]
	var but := MILIEU
	if not o["yeux"]:
		var en_ronde := fmod(t, 27.0) < 6.0                          # de temps en temps, chacune retourne dans son coin
		match i:
			0: but = moi
			1: but = moi + dir * 4
			2: but = moi if Vector2(c - moi).length() > 6.0 else COINS[2]
			3: but = moi if alea.randf() < 0.6 else Vector2i(alea.randi_range(1, 17), alea.randi_range(1, 17))
		if en_ronde:
			but = COINS[i]
	var mieux := bons[0]
	for q in bons:
		if (c + q - but).length_squared() < (c + mieux - but).length_squared():
			mieux = q
	return mieux


func _se_toucher() -> void:
	var p := _place(moi, dir, part)
	for o in ombres:
		if o["yeux"] or not o["dehors"] or _place(o["c"], o["d"], o["part"]).distance_to(p) > PAS * 0.62:
			continue
		if peur > 0.0:
			o["yeux"] = true
			_chaine += 1
			var gain := 100 * (1 << mini(_chaine, 4))
			score += gain
			dire(str(gain), p, BLEU, 26)
			bruit.emit("bonus", 2.0)
			eclater(p, TONS[ombres.find(o)], 16)
		else:
			vies -= 1
			_mort = 1.5
			bruit.emit("perdu", 0.0)
			eclater(p, OR, 34, 240.0, 6.0)
			return


# --- L'image ------------------------------------------------------------------------------------------------------------------------------

func dessiner_fond(c: Calque) -> void:
	c.rectangle(Rect2(Vector2.ZERO, format), Color("0e1a1c").lerp(Color("1c0d2b"), 0.5 + 0.5 * sin(niveau * 1.7)))
	c.lueur(Vector2(320, 320), 430.0, Color(0.95, 0.72, 0.36, 0.10))
	var haie := [Color("3c9a5c"), Color("35869a"), Color("9a4a9a"), Color("b0743a")][(niveau - 1) % 4] as Color
	for x in N:
		for y in N:
			var q := Vector2i(x, y)
			if libre(q) or q == MILIEU:
				continue
			var m := MARGE + (Vector2(q) + Vector2.ONE * 0.5) * PAS
			c.poser("haie%d" % ((x * 5 + y * 3) % 4), m, Vector2.ONE * PAS * 0.52, haie)
			if (x * 7 + y * 13) % 5 == 0:
				var f := m + Vector2(((x * 5) % 9) - 4, ((y * 5) % 9) - 4)
				c.poser("fleur", f, Vector2.ONE * 7.0, [ROSE, OR, VIOLET][(x + y) % 3])
	# Le liseré de lumière au bord des allées.
	for x in N:
		for y in N:
			var q := Vector2i(x, y)
			if not libre(q):
				continue
			for d in DIRS:
				var v := q + d
				if libre(v) or v.x < 0 or v.y < 0 or v.x >= N or v.y >= N:
					continue
				var m := MARGE + (Vector2(q) + Vector2.ONE * 0.5 + Vector2(d) * 0.5) * PAS
				var o := Vector2(d).orthogonal() * PAS * 0.5
				c.trait_(m - o, m + o, Color(haie.lightened(0.45), 0.60), 2.0)
	var coeur := _place(MILIEU, Vector2i.ZERO, 0)
	c.rond(coeur, 13.0, Color("2a1240"))
	c.rond_neon(coeur, 13.0, VIOLET)


func dessiner() -> void:
	if niveau != _niveau_du_fond:
		_niveau_du_fond = niveau
		fond_change()
	var demi := MARGE + Vector2.ONE * PAS * 0.5
	for c: Vector2i in pollen:
		var p := demi + Vector2(c) * PAS
		if pollen[c] == 1:
			rond(p, 3.4, Color("ffe9a8"))
		else:
			var r := 11.5 + 1.6 * sin(t * 5.0)
			lueur(p, r * 2.0, Color(ROSE, 0.5))
			poser("fleur", p, Vector2.ONE * r, ROSE, t * 0.6)
			rond(p, r * 0.36, OR)
	if _cadeau_reste > 0.0:
		var p := _place(_cadeau, Vector2i.ZERO, 0)
		lueur(p, 26.0, Color(VERT, 0.5))
		poser("cristal", p, Vector2.ONE * 14.0, VERT)
	for i in ombres.size():
		_dessiner_ombre(ombres[i], TONS[i], i)
	if _mort <= 0.0:
		var p := _place(moi, dir, part)
		lueur(p, 40.0, Color(1.0, 0.82, 0.36, 0.55))
		papillon(p, 17.0, face, OR, Color("ff9a4a"), 0.62 + 0.38 * sin(t * 26.0))
	if _pause > 0.0:
		ecrire("Prêt ?", Vector2(320, 226), 40, OR)
	montrer_vies(Vector2(34, 14), maxi(vies - 1, 0))


## Une goutte de nuit, sa traîne qui ondule, et deux yeux qui montrent où elle va.
func _dessiner_ombre(o: Dictionary, ton: Color, i: int) -> void:
	var p := _place(o["c"], o["d"], o["part"]) if o["dehors"] else _place(MILIEU, Vector2i.ZERO, 0) + Vector2(0, 3.0 * sin(t * 4.0 + i))
	if not o["yeux"]:
		var c := ton
		if peur > 0.0 and o["dehors"]:
			c = Color("4a5aff") if peur > 2.0 or fmod(peur, 0.4) < 0.2 else CREME
		lueur(p, 27.0, Color(c, 0.45))
		for k in 4:
			rond(p + Vector2(-9.6 + 6.4 * k, 7.6 + 2.6 * sin(t * 11.0 + k * 2.1)), 3.5, c.darkened(0.25))
		poser("fantome", p, Vector2.ONE * 16.0, c)
	var regard := Vector2(o["d"]) * 2.4
	for s: float in [-4.8, 4.8]:
		rond(p + Vector2(s, -2.5), 3.9, Color.WHITE)
		rond(p + Vector2(s, -2.5) + regard, 2.0, Color("201030"))
