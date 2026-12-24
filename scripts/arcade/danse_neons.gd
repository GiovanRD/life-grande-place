class_name DanseNeons
extends JeuEcran
## Danse des néons : quatre couloirs de flèches qui montent vers la ligne d'or, sur un air de fête écrit pour l'occasion. Chaque flèche
## réussie joue sa note : c'est le joueur qui fait la mélodie.

const TEMPS := 0.44                        # d'un temps, en secondes
const MONTE := 1.55                        # secondes qu'une flèche met à monter
const LIGNE := 96.0
const COULOIR := 112.0
const GAUCHE_X := 56.0
const DIRS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT]
const TONS: Array[Color] = [Color("ff6ab4"), Color("6ac8ff"), Color("ffcf6a"), Color("a06aff")]
const PARFAIT := 0.065
const BIEN := 0.135
## L'air, en demi-temps : une note (en demi-tons), ou null. Quatre phrases de seize demi-temps.
const PHRASES: Array[Array] = [
	[12, null, 16, null, 19, null, 16, null, 17, null, 21, null, 19, null, null, null],
	[12, null, 16, 17, 19, null, 24, null, 23, null, 21, 19, 17, null, null, null],
	[9, null, 12, null, 17, null, 16, 14, 16, null, 12, null, 7, null, 11, 12],
	[21, 19, 17, 16, 14, null, 19, null, 16, 14, 12, 11, 12, null, null, null],
	[24, null, 23, 24, 21, null, 19, null, 21, null, 17, 19, 16, null, 12, null],
]
const ORDRE: Array[int] = [0, 1, 0, 1, 2, 3, 2, 4, 1, 3, 4, 3]
const BASSES: Array[int] = [-12, -5, -7, -5]

var fleches: Array[Dictionary] = []        # {quand, couloir, note, etat} ; etat : 0 à venir, 1 réussie, 2 manquée
var temps := -2.4
var serie := 0
var plus_longue := 0
var reussies := 0
var _lueur: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _basse := -4
var _fin := 0.0
var _suivante := 0
var _entrain := 1.0                        # la salle s'emballe ou s'ennuie


func _init() -> void:
	super()
	format = Vector2(560, 640)


func commencer() -> void:
	score = 0
	vies = 1
	var avant := -1
	var couloir := 0
	for m in ORDRE.size():
		var p: Array = PHRASES[ORDRE[m]]
		for i in p.size():
			if p[i] == null or (m < 2 and i % 2 == 1):
				continue
			var n: int = p[i]
			if avant >= 0:                                         # la mélodie monte : on va vers la droite
				couloir = posmod(couloir + (1 if n > avant else (-1 if n < avant else 0)), 4)
			avant = n
			var quand := (m * 16 + i) * TEMPS * 0.5
			fleches.append({"quand": quand, "couloir": couloir, "note": n, "etat": 0})
			if m >= 6 and i % 8 == 0:                               # à la fin, des accords de deux flèches
				fleches.append({"quand": quand, "couloir": (couloir + 2) % 4, "note": n - 5, "etat": 0})
			_fin = quand


func multiplicateur() -> int:
	@warning_ignore("integer_division")
	return 1 + mini(serie / 10, 3)


func avancer(d: float) -> void:
	temps += d
	for i in 4:
		_lueur[i] = maxf(_lueur[i] - d * 4.0, 0.0)
	# La basse et la batterie, sans fin.
	while temps >= _basse * TEMPS * 0.5:
		if _basse >= 0 and temps < _fin + 1.0:
			if _basse % 4 == 0:
				@warning_ignore("integer_division")
				note.emit(BASSES[(_basse / 16) % 4], -3.0)
				bruit.emit("tambour", -9.0)
			elif _basse % 4 == 2:
				bruit.emit("claque", -14.0)
		elif _basse < 0 and _basse % 2 == 0:
			bruit.emit("claque", -8.0)
		_basse += 1
	if glisse != Vector2i.ZERO:
		_frapper(DIRS.find(glisse))
	while _suivante < fleches.size() and temps > float(fleches[_suivante]["quand"]) + BIEN:
		var f := fleches[_suivante]
		if f["etat"] == 0:
			f["etat"] = 2
			serie = 0
			_entrain = maxf(_entrain - 0.06, 0.0)
		_suivante += 1
	if temps > _fin + 1.6:
		dire("%d %% de flèches réussies" % roundi(100.0 * reussies / fleches.size()), Vector2(280, 300), OR, 28)
		finir()


## Le joueur appuie sur un couloir.
func _frapper(k: int) -> void:
	_lueur[k] = 1.0
	var mieux: Dictionary = {}
	var ecart := BIEN
	for i in range(_suivante, mini(_suivante + 8, fleches.size())):
		var f := fleches[i]
		var e := absf(float(f["quand"]) - temps)
		if f["etat"] == 0 and f["couloir"] == k and e < ecart:
			ecart = e
			mieux = f
	if mieux.is_empty():
		serie = 0
		return
	mieux["etat"] = 1
	reussies += 1
	serie += 1
	plus_longue = maxi(plus_longue, serie)
	_entrain = minf(_entrain + 0.03, 1.0)
	var parfait := ecart < PARFAIT
	score += (100 if parfait else 50) * multiplicateur()
	note.emit(mieux["note"], 4.0)
	var p := Vector2(GAUCHE_X + COULOIR * (k + 0.5), LIGNE)
	dire("Parfait !" if parfait else "Bien", p + Vector2(0, 44), OR if parfait else CREME, 20)
	eclater(p, TONS[k], 12 if parfait else 6, 200.0, 5.0)


func _fleche(c: Vector2, r: float, k: int, couleur: Color) -> void:
	var a := Vector2(DIRS[k]).angle()
	var demi := Vector2.ONE * r * 64.0 / 54.0
	poser("fleche", c, demi, couleur, a)
	poser("fleche_bord", c, demi, Color(couleur.lerp(Color.WHITE, 0.6), couleur.a), a)


func dessiner_fond(c: Calque) -> void:
	c.rectangle(Rect2(Vector2.ZERO, format), NUIT)
	for k in 4:
		c.rectangle(Rect2(GAUCHE_X + COULOIR * k + 3, 0, COULOIR - 6, 640), Color(TONS[k], 0.05))
	for k in 5:
		c.rectangle(Rect2(GAUCHE_X + COULOIR * k - 0.75, 0, 1.5, 640), Color(VIOLET, 0.35))


func dessiner() -> void:
	var bat := 1.0 - fposmod(temps / TEMPS, 1.0)
	for k in 6:                                                 # des faisceaux qui balancent
		var a := PI * 0.5 + 0.5 * sin(t * 0.7 + k * 1.1)
		poser("halo", Vector2(280 + (k - 2.5) * 90.0, -20) + Vector2.from_angle(a) * 330.0, Vector2(430.0, 62.0), Color(TONS[k % 4], (0.12 + 0.20 * bat) * _entrain), a)
	for k in 4:
		if _lueur[k] > 0.0:
			rectangle(Rect2(GAUCHE_X + COULOIR * k + 3, 0, COULOIR - 6, 640), Color(TONS[k], 0.16 * _lueur[k]))
	neon(PackedVector2Array([Vector2(GAUCHE_X - 10, LIGNE), Vector2(GAUCHE_X + COULOIR * 4 + 10, LIGNE)]), OR, 3.0 + 2.0 * bat)
	for k in 4:
		_fleche(Vector2(GAUCHE_X + COULOIR * (k + 0.5), LIGNE), 35.0 + 5.0 * _lueur[k], k, Color(TONS[k].darkened(0.55 - 0.5 * _lueur[k]), 0.85))
	for i in range(_suivante - mini(_suivante, 6), fleches.size()):
		var f := fleches[i]
		var y := LIGNE + (float(f["quand"]) - temps) / MONTE * 560.0
		if y > 700.0:
			break
		if f["etat"] == 1 or y < -40.0:
			continue
		_fleche(Vector2(GAUCHE_X + COULOIR * (f["couloir"] + 0.5), y), 33.0, f["couloir"], TONS[f["couloir"]] if f["etat"] == 0 else Color(0.5, 0.4, 0.6, 0.35))
	if serie >= 5:
		ecrire("%d" % serie, Vector2(280, 330), 64, Color(OR, 0.32))
	if multiplicateur() > 1:
		ecrire("x%d" % multiplicateur(), Vector2(280, 390), 34, Color(ROSE, 0.55))
	if temps < 0.0:
		ecrire(str(ceili(-temps / 0.8)), Vector2(280, 300), 90, OR)
	rectangle(Rect2(0, 632, 560.0 * clampf(temps / _fin, 0.0, 1.0), 8), OR)
