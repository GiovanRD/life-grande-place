class_name JeuEcran
extends Calque
## Un jeu d'écran de l'Arcade LIFE : ce que partagent le flipper, le labyrinthe, les étoiles, les cristaux, la chenille, les quatre
## ailes et la danse. Chacun dit comment il avance (`avancer`) et se dessine (`dessiner`) sur une image de `format` points, agrandie à
## la taille de l'écran ; ce qui ne bouge pas va dans `dessiner_fond`, qui n'est refait que si `fond_change` est appelé.
## EcranArcade lui donne les commandes, au doigt ou au clavier.

signal bruit(nom: String, volume: float)
signal note(demi_tons: int, volume: float)
signal fini

const FOND := Color("170a28")
const NUIT := Color("0d0618")
const VIOLET := Color("a06aff")
const BLEU := Color("6ac8ff")
const VERT := Color("7ff0a8")

var fond: Calque                           # le décor du jeu
var score := 0
var vies := 3
var termine := false
var niveau := 1
var t := 0.0
var alea := RandomNumberGenerator.new()

# --- Les commandes, remplies par EcranArcade -------------------------------------------------------------------------------------
var axe := Vector2.ZERO                    # vers la droite et vers le bas, de -1 à 1
var feu := false                           # A est enfoncé
var feu_neuf := false                      # … depuis cette image
var gauche := false                        # moitié gauche de l'écran, ou flèche gauche
var droite := false
var glisse := Vector2i.ZERO                # la dernière direction demandée d'un glissement ou d'une flèche
var doigt := Vector2.INF                   # où est le doigt, dans l'image ; à l'infini s'il est levé
var doigt_neuf := false

var _mots: Array[Array] = []               # [texte, place, couleur, âge, taille]
var _eclats: Array[Array] = []             # [place, vitesse, couleur, âge, durée, taille]


static func creer(jeu: String) -> JeuEcran:
	var j: JeuEcran
	match jeu:
		"flipper": j = Flipper.new()
		"glouton": j = Glouton.new()
		"meteores": j = Meteores.new()
		"cristaux": j = Cristaux.new()
		"chenille": j = Chenille.new()
		"memoire": j = Memoire.new()
		_: j = DanseNeons.new()
	j.alea.randomize()
	j.commencer()
	return j


func _init() -> void:
	super()
	clip_contents = true
	fond = calque_derriere(func(c: Calque) -> void: dessiner_fond(c))


func _ready() -> void:
	for c in get_children():
		(c as Calque).format = format
		(c as Calque).queue_redraw()


## Le décor a changé (nouveau niveau, cristal brisé…) : il sera redessiné, une fois.
func fond_change() -> void:
	fond.queue_redraw()


## Remet tout à zéro : une partie commence.
func commencer() -> void:
	pass


func avancer(_d: float) -> void:
	pass


## Ce qui ne bouge pas, posé sur `c`.
func dessiner_fond(_c: Calque) -> void:
	pass


func dessiner() -> void:
	pass


## Une image de plus ; les longues attentes sont découpées.
func faire_avancer(d: float) -> void:
	d = minf(d, 0.1)
	t += d
	if not termine:
		avancer(d)
	for i in range(_mots.size() - 1, -1, -1):
		_mots[i][3] += d
		if _mots[i][3] >= 1.0:
			_mots.remove_at(i)
	for i in range(_eclats.size() - 1, -1, -1):
		var e := _eclats[i]
		e[0] += e[1] * d
		e[1] *= 1.0 - 1.8 * d
		e[3] += d
		if e[3] >= e[4]:
			_eclats.remove_at(i)
	feu_neuf = false
	doigt_neuf = false
	glisse = Vector2i.ZERO
	queue_redraw()


func finir() -> void:
	if not termine:
		termine = true
		fini.emit()


func _draw() -> void:
	_cadrer()
	dessiner()
	for p in _eclats:
		var k: float = 1.0 - p[3] / p[4]
		rond(p[0], p[5] * k, Color(p[2], k))
	for m in _mots:
		var k: float = m[3]
		ecrire(m[0], m[1] + Vector2(0, -34.0 * k), m[4], Color(m[2], 1.0 - smoothstep(0.55, 1.0, k)))


## Du point de l'écran (dans ce contrôle) à celui de l'image.
func vers_image(p: Vector2) -> Vector2:
	var e := minf(size.x / format.x, size.y / format.y)
	return (p - (size - format * e) * 0.5) / e


# --- De quoi dessiner et fêter ------------------------------------------------------------------------------------------------------

func dire(texte: String, ou: Vector2, couleur := OR, taille := 24) -> void:
	_mots.append([texte, ou, couleur, 0.0, taille])


func eclater(ou: Vector2, couleur: Color, combien := 10, vite := 160.0, gros := 4.0) -> void:
	if _eclats.size() > 90:
		return
	for i in combien:
		_eclats.append([ou, Vector2.from_angle(alea.randf() * TAU) * vite * alea.randf_range(0.3, 1.0), couleur, 0.0, alea.randf_range(0.35, 0.8), gros * alea.randf_range(0.5, 1.2)])
