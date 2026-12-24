class_name Lutte
extends RefCounted
## Une partie de pêche, du lancer à la prise : seulement les règles, sans rien afficher (voir AuBord et EcranPeche).
##
## On lance, on attend, le poisson mord (« ! ») : il faut ferrer avant que la jauge se vide. Puis le poisson monte et descend
## le long d'une jauge ; on tire quand il passe dans la zone verte (Bien) ou en son milieu (Parfait). Chaque coup lui retire des
## forces. Un coup manqué peut décrocher un hameçon : le taux de fuite en dit la chance, et il monte à chaque erreur. Un coup réussi ne
## décroche jamais rien : qui tire toujours dans le vert prend son poisson et garde son appât. Trois hameçons perdus, et il s'en va avec.

signal passe(etape: int)
signal tirage(resultat: int, degats: int)
signal decroche(hamecons: int)

enum Etape {REPOS, LANCER, ATTENTE, TOUCHE, COMBAT, PRISE, PERDU}
enum Tir {RATE, BIEN, PARFAIT, RIEN}

const VOL := 1.25                          # secondes pour que l'appât touche l'eau
const ATTENTE_MIN := 1.8
const ATTENTE_MAX := 5.6
const PATIENCE: Array[float] = [2.0, 1.8, 1.6, 1.8]          # secondes pour ferrer, selon le rang
const ELAN := 0.45                         # après avoir ferré, le poisson ne bouge pas encore et un appui de trop ne compte pas
const PAUSE := 0.55                        # après un coup, le temps de le voir
const ZONE := 0.135                        # demi-hauteur de la zone verte, sur une jauge de 1
const PARFAIT := 0.034
const ALLERS := 4.0                        # sans rien faire pendant quatre allers, le coup est perdu
const FUITE: Array[float] = [15.0, 0.0, -4.0, 12.0]          # ce qu'ajoute chaque résultat (%), dans l'ordre de Tir
const FUITE_MAX := 80.0
const HAMECONS := 3

var etape := Etape.REPOS
var temps := 0.0                           # depuis le début de l'étape
var alea := RandomNumberGenerator.new()

var puissance := 5
var adresse := 1
var maitrise := 5

var espece := -1
var taille := 0.0
var trop_tard := false                     # perdu sans même avoir ferré
var relachee := false
var reste := 1.0                           # la jauge de la touche
var pv := 1
var pv_max := 1
var fuite := 0.0
var hamecons := HAMECONS
var position := 0.0                        # du poisson sur la jauge, 0 en bas
var centre := 0.5                          # de la zone verte
var vite := 1.0
var pause := 0.0
var dernier := -1                          # le résultat du dernier coup
var parfaits := 0

var _attente := 3.0
var _course := 0.0


func _init() -> void:
	alea.randomize()


## Lance la ligne : le poisson qui viendra est déjà choisi (voir Poissons.tirer).
func lancer(qualites: Array[int], prise: Dictionary) -> void:
	puissance = qualites[0]
	adresse = qualites[1]
	maitrise = qualites[2]
	espece = prise["espece"]
	taille = prise["taille"]
	trop_tard = false
	relachee = false
	parfaits = 0
	dernier = -1
	_attente = alea.randf_range(ATTENTE_MIN, ATTENTE_MAX)
	_aller(Etape.LANCER)


func _aller(e: Etape) -> void:
	etape = e
	temps = 0.0
	passe.emit(e)


func en_cours() -> bool:
	return etape in [Etape.LANCER, Etape.ATTENTE, Etape.TOUCHE, Etape.COMBAT]


## Le moment où l'on peut tirer.
func a_portee() -> bool:
	return etape == Etape.COMBAT and pause <= 0.0 and temps >= ELAN


func avancer(delta: float) -> void:
	temps += delta
	match etape:
		Etape.LANCER:
			if temps >= VOL:
				_aller(Etape.ATTENTE)
		Etape.ATTENTE:
			if temps >= _attente:
				reste = 1.0
				_aller(Etape.TOUCHE)
		Etape.TOUCHE:
			reste = maxf(1.0 - temps / PATIENCE[Poissons.TOUS[espece]["rang"]], 0.0)
			if reste <= 0.0:
				trop_tard = true
				_aller(Etape.PERDU)
		Etape.COMBAT:
			if temps < ELAN:
				return
			if pause > 0.0:
				pause -= delta
				if pause <= 0.0:
					_apres_le_coup()
				return
			_course += delta * vite
			position = pingpong(_course, 1.0)
			if _course - _depart >= ALLERS:
				_resoudre(Tir.RIEN)

var _depart := 0.0


## Le grand bouton : ferrer, puis tirer.
func agir() -> void:
	if etape == Etape.TOUCHE:
		var f := Poissons.TOUS[espece]
		pv_max = roundi(float(f["pv"]) * _corpulence())
		pv = pv_max
		hamecons = HAMECONS
		fuite = maxf(float(f["fuite"]) - maitrise * 0.01, 0.5)
		vite = float(f["vite"]) * clampf(1.0 - maitrise * 0.0042, 0.45, 1.0)
		position = 0.0
		_course = 0.0
		pause = 0.0
		_viser()
		_aller(Etape.COMBAT)
	elif a_portee():
		var ecart := absf(position - centre)
		_resoudre(Tir.PARFAIT if ecart <= PARFAIT else Tir.BIEN if ecart <= ZONE else Tir.RATE)


## Les plus grands de leur espèce résistent un peu plus longtemps.
func _corpulence() -> float:
	var b: Array = Poissons.TOUS[espece]["taille"]
	return lerpf(0.9, 1.15, clampf(inverse_lerp(b[0], b[1], taille), 0.0, 1.0)) if b[1] > b[0] else 1.0


## Laisse partir le poisson (l'appât est perdu).
func relacher() -> void:
	if etape in [Etape.TOUCHE, Etape.COMBAT]:
		relachee = true
		_aller(Etape.PERDU)
	elif etape in [Etape.LANCER, Etape.ATTENTE]:
		_aller(Etape.REPOS)


func finir() -> void:
	_aller(Etape.REPOS)


## Une nouvelle zone verte, à l'écart du poisson.
func _viser() -> void:
	_depart = _course
	for essai in 12:
		centre = alea.randf_range(0.20, 0.80)
		if absf(centre - position) > 0.26:
			return


static func degats_bien(p: int, m: int) -> int:
	return maxi(roundi(p + 0.025 * m - 0.5), 1)


static func degats_parfait(p: int, a: int, m: int) -> int:
	return maxi(roundi(1.5 * p + a / 6.0 + 0.0001 * a * m - 0.5), 1)


func _resoudre(r: Tir) -> void:
	dernier = r
	var d := 0
	if r == Tir.BIEN:
		d = degats_bien(puissance, maitrise)
	elif r == Tir.PARFAIT:
		d = degats_parfait(puissance, adresse, maitrise)
		parfaits += 1
	pv = maxi(pv - d, 0)
	pause = PAUSE
	fuite = clampf(fuite + FUITE[r], minf(fuite, 2.0), FUITE_MAX)
	tirage.emit(r, d)
	if r in [Tir.RATE, Tir.RIEN] and alea.randf() * 100.0 < fuite:
		hamecons -= 1
		decroche.emit(hamecons)


func _apres_le_coup() -> void:
	if pv <= 0:
		_aller(Etape.PRISE)
	elif hamecons <= 0:
		_aller(Etape.PERDU)
	else:
		_viser()
