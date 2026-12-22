class_name Foule
extends Node3D
## Tous les habitants de la place. Les premiers sont placés exactement comme sur le visuel : le couple à gauche, les
## quatre amis du banc, l'homme en costume et la dame en robe violette à droite.

const PRENOMS_F: Array[String] = ["Alba", "Céleste", "Inès", "Ludivine", "Maëlle", "Noémie", "Opaline", "Rosalie", "Selma", "Violette", "Ysée"]
const PRENOMS_H: Array[String] = ["Aymeric", "Basile", "Corentin", "Edgar", "Florian", "Gaspard", "Léandre", "Marius", "Octave", "Sacha", "Tristan"]
const PHRASES: Array[String] = [
	"Bonsoir ! La fontaine est superbe ce soir.",
	"Les papillons d'or portent chance, dit-on.",
	"Vous dansez ? La place est faite pour ça.",
	"D'ici, on voit le grand cristal s'allumer.",
	"Bienvenue chez les LIFE !",
	"J'attends mes amis près du banc.",
	"Le coucher de soleil ne finit jamais, ici.",
	"Avez-vous vu les cascades derrière les arches ?",
	"Quelle élégance !",
	"Suivez les filets d'or, ils mènent à la fontaine.",
]
const REPLIQUES := {
	"bonjour": ["Bonsoir à vous !", "Bonjour ! Belle soirée, n'est-ce pas ?"],
	"salut": ["Salut !", "Oh, salut !"],
	"coucou": ["Coucou !"],
	"merci": ["Avec plaisir.", "Je vous en prie."],
	"danse": ["Volontiers !", "Une valse ? J'adore."],
	"life": ["LIFE un jour, LIFE toujours !"],
	"?": ["Bonne question… demandez à la fontaine.", "Je me le demande aussi."],
}

var habitants: Array[Habitant] = []


func _ready() -> void:
	# Comme sur le visuel.
	_couple(Vector3(-13.35, 0, 6.8), Vector3(-12.75, 0, 6.7), 20.0, 0, 0, ROBES_VISUEL[0])
	_debout(Vector3(-9.6, 0, -4.6), false, 1, 120.0)
	_debout(Vector3(-9.0, 0, -4.9), true, 2, -60.0, Color("ecdcea"))
	_debout(Vector3(-6.9, 0, -8.6), true, 3, 60.0, ROBES_VISUEL[1])
	_debout(Vector3(4.55, 0, 6.5), false, 3, 15.0)
	_debout(Vector3(5.35, 0, 7.5), true, 0, -100.0, ROBES_VISUEL[0])
	habitants[habitants.size() - 1].partenaire = habitants[habitants.size() - 2]
	habitants[habitants.size() - 2].partenaire = habitants[habitants.size() - 1]
	var banc := Plan.BANCS[0]
	for k in 4:
		_assis(banc, lerpf(-0.78, 0.78, k / 3.0), k % 2 == 1, 10 + k)
	_assis(Plan.BANCS[4], -0.4, true, 21)
	_assis(Plan.BANCS[4], 0.4, false, 22)
	_assis(Plan.BANCS[7], 0.0, false, 24)
	# Un couple qui valse, deux qui se promènent, et des flâneurs.
	_valse(Vector3(9.2, 0, -1.2), 5)
	_promenade(_anneau(11.2, 0.0), true, 6, 0.75)
	_promenade(_anneau(14.6, 2.2), true, 8, 0.8)
	_promenade(_anneau(9.6, 4.0, -1.0), false, 11, 0.95)
	_promenade(_anneau(13.2, 5.0, -1.0), false, 14, 1.0)


const ROBES_VISUEL: Array[Color] = [Color("5e2490"), Color("3c2a78")]


func _ajouter(h: Habitant) -> Habitant:
	h.nom = (PRENOMS_F if h.femme else PRENOMS_H)[habitants.size() % 11]
	habitants.append(h)
	add_child(h)
	return h


func _debout(p: Vector3, femme: bool, graine: int, lacet: float, robe := Color(0, 0, 0, 0)) -> void:
	var h := Habitant.creer(femme, graine, robe)
	h.position = p
	h.rotation.y = deg_to_rad(lacet)
	_ajouter(h)


func _couple(a: Vector3, b: Vector3, lacet: float, gh: int, gf: int, robe: Color) -> void:
	_debout(a, false, gh, lacet)
	_debout(b, true, gf, lacet - 25.0, robe)
	var n := habitants.size()
	habitants[n - 1].partenaire = habitants[n - 2]
	habitants[n - 2].partenaire = habitants[n - 1]


func _assis(banc: Vector3, x: float, femme: bool, graine: int) -> void:
	var h := Habitant.creer(femme, graine)
	h.vie = Habitant.Vie.ASSIS
	var b := Basis(Vector3.UP, deg_to_rad(banc.z))
	h.position = Vector3(banc.x, 0, banc.y) + b * Vector3(x, 0, 0.06)
	h.rotation.y = deg_to_rad(banc.z)
	h.rayon = 0.3
	_ajouter(h)


func _valse(p: Vector3, graine: int) -> void:
	for k in 2:
		var h := Habitant.creer(k == 1, graine + k * 3)
		h.vie = Habitant.Vie.VALSE
		h.cote = float(k)
		h.position = p
		_ajouter(h)


func _promenade(chemin: PackedVector3Array, a_deux: bool, graine: int, allure: float) -> void:
	var premier: Habitant = null
	for k in (2 if a_deux else 1):
		var h := Habitant.creer(k == 1 or (not a_deux and graine % 2 == 1), graine + k)
		h.vie = Habitant.Vie.PROMENADE
		h.chemin = chemin
		h.allure = allure
		h.cote = 0.62 * k
		h.position = chemin[0]
		_ajouter(h)
		if k == 0:
			premier = h
		else:
			h.partenaire = premier
			premier.partenaire = h


## Une boucle autour de la fontaine, légèrement ovale pour éviter bancs et massifs.
func _anneau(r: float, depart: float, sens := 1.0) -> PackedVector3Array:
	var c := PackedVector3Array()
	for i in 24:
		var a := depart + sens * TAU * i / 24.0
		c.append(Vector3(sin(a) * minf(r, 11.8), 0, cos(a) * r * (0.92 if cos(a) < 0.0 else 1.0)))
	return c


## L'habitant le plus proche d'un point, à moins de `portee` mètres.
func proche(p: Vector3, portee := 3.2) -> Habitant:
	var gagnant: Habitant = null
	for h in habitants:
		var d := h.global_position.distance_to(p)
		if d < portee:
			portee = d
			gagnant = h
	return gagnant


## Réponse à un message écrit par le joueur.
static func repondre_a(texte: String) -> String:
	var t := texte.to_lower()
	for mot: String in REPLIQUES:
		if mot in t:
			return (REPLIQUES[mot] as Array).pick_random()
	return PHRASES.pick_random()
