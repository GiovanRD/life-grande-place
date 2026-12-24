class_name Foule
extends Node3D
## Tous les habitants d'un lieu : ceux qui bavardent en cercle, ceux qui se reposent sur les bancs, les promeneurs et les
## couples qui valsent. Sur la place, les premiers sont placés exactement comme sur le visuel.
##
## La foule est la même chez tous les joueurs d'une partie (mêmes gens, mêmes numéros) : on peut dire « il danse avec le
## numéro 12 » sans rien envoyer d'autre.

const PRENOMS_F: Array[String] = ["Alba", "Céleste", "Inès", "Ludivine", "Maëlle", "Noémie", "Opaline", "Rosalie", "Selma", "Violette", "Ysée"]
const PRENOMS_H: Array[String] = ["Aymeric", "Basile", "Corentin", "Edgar", "Florian", "Gaspard", "Léandre", "Marius", "Octave", "Sacha", "Tristan"]
const PHRASES := {
	"place": [
		"Bonsoir ! La fontaine est superbe ce soir.",
		"Les papillons d'or portent chance, dit-on.",
		"Vous dansez ? La place est faite pour ça.",
		"D'ici, on voit le grand cristal s'allumer.",
		"Bienvenue chez les LIFE !",
		"J'attends mes amis près du banc.",
		"Avez-vous vu le lac, derrière l'arche fleurie ?",
		"L'Arcade LIFE est juste là, sous l'enseigne dorée.",
		"Des champignons ont poussé au pied de l'arche à la lune. La forêt de Vipéria n'est pas loin…",
		"Vous entendez ? On joue au Théâtre des Ailes, de l'autre côté du jardin.",
		"Les portes du palais sont ouvertes : on peut entrer au château, par le pont de marbre !",
		"Quelle élégance !",
		"Suivez les filets d'or, ils mènent à la fontaine.",
	],
	"lac": [
		"Le papillon géant s'illumine comme un vitrail, n'est-ce pas ?",
		"Le pont mène jusqu'au pied de la statue.",
		"On entend les jets d'eau jusqu'ici.",
		"J'aimerais bien monter dans l'une de ces barques.",
		"Le pavillon fleuri est l'endroit le plus doux du lac.",
		"Vous dansez ? Le rond de marbre est au bord de l'eau.",
		"Bienvenue au Lac au papillon !",
		"Le coucher de soleil ne finit jamais, ici.",
	],
	"arcade": [
		"Bienvenue à l'Arcade LIFE ! Tout est gratuit, il n'y a que des tickets à gagner.",
		"Au basket, le panier bouge à la fin… et tout vaut trois points !",
		"Il faut être deux pour le hockey : la glace est au bout de l'allée.",
		"La pince m'a donné un papillon de cristal, une fois. Une seule !",
		"Centrez bien la pince au-dessus du lot : il glissera moins.",
		"Vous avez vu le mur des records ? Mon nom y sera un jour.",
		"Au flipper, allumez L, I, F, E : les points doublent.",
		"Vos tickets s'échangent au comptoir des lots, sur la droite.",
	],
	"theatre": [
		"Chut… la valse commence.",
		"Montez sur scène ! Les musiciens prêtent volontiers leur instrument.",
		"À plusieurs, c'est tellement plus beau.",
		"Les ailes de vitrail s'allument à chaque temps, regardez.",
		"On entend la cascade entre deux morceaux.",
		"La harpe… je pourrais l'écouter jusqu'au matin.",
		"Il reste des coussins au troisième rang.",
		"Bienvenue au Théâtre des Ailes !",
	],
	"chateau": [
		"Bienvenue au Château LIFE !",
		"Le trône est libre… Osez vous y asseoir : la couronne choisira.",
		"La grande verrière raconte la naissance du premier papillon.",
		"Le banquet est servi, dans la salle de gauche.",
		"La bibliothèque garde dix mille livres. J'en suis au troisième.",
		"On dit que la couronne du trésor ne pèse presque rien.",
		"Le jardin d'hiver est derrière le trône : on y respire si bien.",
		"Ces armures… je jurerais que l'une d'elles m'a salué.",
		"La chambre royale est au bout de la nef, à gauche.",
		"Une danse sur le tapis rouge ? Volontiers.",
	],
	"viperia": [
		"Bienvenue dans la Forêt de Vipéria. Marchez doucement : elle écoute.",
		"Le chaudron ne dort jamais. Trois ingrédients, pas un de plus.",
		"À plusieurs, chacun jette le sien : on ne sait jamais ce qui en sort.",
		"La dernière personne qui a mélangé au hasard a sauté dans la mare en coassant.",
		"Les champignons de lune ne s'allument que pour ceux qui n'ont pas peur du noir.",
		"Derrière les ruines, un sentier mène au mur oublié. Et derrière le mur…",
		"D'en haut, près de la cascade, on voit fumer le chaudron.",
		"Suivez les lucioles, elles connaissent le chemin.",
	],
	"psykoria": [
		"Tu as trouvé le portail ? Alors tu es des nôtres.",
		"Psykoria n'est sur aucune carte. C'est pour ça qu'on y est bien.",
		"Regarde la spirale assez longtemps, et c'est elle qui te regarde.",
		"Ici, les maisons poussent. Il suffit de les arroser.",
		"La nuit ne finit jamais à Psykoria. Personne ne s'en plaint.",
	],
}
## Ceux qui ont un nom, et ce qu'ils disent.
const PAROLES := {
	"Barnabé": [
		"Chut… ils entendent tout, là-dessous.",
		"Dans le vert, c'est bien. En plein milieu, c'est du grand art.",
		"Le poisson bouge trop vite ? Une canne Héron, et il se calme.",
		"Les gros mordent mieux au vairon d'argent. Je ne vous ai rien dit.",
		"Au coin de la lune, l'eau est violette. Les poissons aussi, d'ailleurs.",
		"Trois « ! » ? Alors là, accrochez-vous.",
		"J'ai sorti un silure plus grand que moi. Enfin… presque sorti.",
		"Apportez-moi vos poissons : je les échange contre du bon matériel.",
	],
	"Ajjumma": [
		"Assieds-toi, j'ai fait à manger pour tout Psykoria.",
		"T'as une petite mine, toi. Un bol, et on n'en parle plus.",
		"Le secret du bouillon ? Surtout pas d'écaille de vipère.",
		"Ici, personne ne repart le ventre vide. Personne.",
		"Encore transformé en grenouille ? Essuie tes pattes avant d'entrer.",
	],
	"Nia": [
		"Bienvenue à Psykoria ! Fais comme chez toi.",
		"Les deux lanternes, là, ne s'éteignent jamais. On y veille.",
		"Ajjumma cuisine, moi je goûte. C'est une équipe.",
		"Le village est tout petit, mais on y rit beaucoup.",
		"Tu restes un peu ? Il y a de la place sur le banc.",
	],
	"Psk": [
		"Un psk ne se perd jamais. Il prend juste un autre chemin.",
		"Snaky ? Bien sûr qu'on connaît. Il y a toujours un tabouret libre ici.",
		"Tu n'as rien vu, le portail n'existe pas. On est d'accord ?",
		"Chut. La spirale tourne.",
		"On garde l'entrée. Enfin… surtout le banc près de l'entrée.",
	],
}
const REPLIQUES := {
	"bonjour": ["Bonsoir à vous !", "Bonjour ! Belle soirée, n'est-ce pas ?"],
	"salut": ["Salut !", "Oh, salut !"],
	"coucou": ["Coucou !"],
	"merci": ["Avec plaisir.", "Je vous en prie."],
	"danse": ["Invitez-moi donc !", "Une valse ? J'adore."],
	"life": ["LIFE un jour, LIFE toujours !"],
	"?": ["Bonne question… demandez à l'eau.", "Je me le demande aussi."],
}
const ROBES_VISUEL: Array[Color] = [Color("5e2490"), Color("3c2a78")]
const DUREE_BAL := 110.0                   # secondes de danse avant une révérence et une pause

var lieu: Lieu
var joueur: Node3D                         # celui que les habitants suivent des yeux
var habitants: Array[Habitant] = []
var a_l_arcade := {}                       # à l'arcade : borne -> l'habitué qui y joue
var hockeyeur: Habitant                   # … et celui qui attend un adversaire au bout de la glace
var gardiens: Array[Habitant] = []         # à Vipéria : ceux du chaudron
var pecheur: Habitant                      # au lac : Barnabé, au premier ponton
var musiciens := {}                        # au théâtre : numéro de l'instrument -> celui qui en joue

var _bals: Array[Dictionary] = []          # couples d'habitants : a, b, piste, danse, temps, graine


func _ready() -> void:
	if lieu.id == "arcade":
		_peupler_arcade()
	elif lieu.id == "lac":
		_peupler_lac()
	elif lieu.id == "theatre":
		_peupler_theatre()
	elif lieu.id == "chateau":
		_peupler_chateau()
	elif lieu.id == "viperia":
		_peupler_viperia()
	elif lieu.id == "psykoria":
		_peupler_psykoria()
	else:
		_peupler_place()
	for h in habitants:
		h.attention = joueur
	_mettre_les_capes()


# --- La Grande Place ------------------------------------------------------------------------------------------------------------

func _peupler_place() -> void:
	# Comme sur le visuel.
	_debout(Vector3(-13.35, 0, 6.8), false, 0, 48.0)
	_debout(Vector3(-12.70, 0, 6.95), true, 0, -58.0, ROBES_VISUEL[0])
	_en_groupe(2)
	_debout(Vector3(-9.75, 0, -4.5), false, 1, 118.0)
	_debout(Vector3(-8.85, 0, -4.95), true, 2, -62.0, Color("ecdcea"))
	_en_groupe(2)
	_debout(Vector3(-6.9, 0, -8.6), true, 3, 60.0, ROBES_VISUEL[1])
	_debout(Vector3(4.55, 0, 6.5), false, 3, 40.0)
	_debout(Vector3(5.35, 0, 7.35), true, 0, -142.0, ROBES_VISUEL[0])
	_en_groupe(2)
	for k in 4:
		_assis(0, lerpf(-0.78, 0.78, k / 3.0), k % 2 == 1, 10 + k)
	_en_groupe(4)
	_assis(4, -0.42, true, 21)
	_assis(4, 0.42, false, 22)
	_en_groupe(2)
	_assis(7, 0.0, false, 24)
	_cercle(Vector3(9.6, 0, 9.9), 0.72, 30.0, [true, false, true], 31)
	_bal(Vector4(9.75, 0, -1.4, 1.75), 5)
	_promenade(_anneau(7.75, 7.9, 0.4), true, 6, 0.75)
	_promenade(_anneau(12.5, 12.6, 2.2), true, 8, 0.8)
	_promenade(_anneau(7.6, 7.8, 4.0, -1.0), false, 11, 0.98)
	_promenade(_anneau(11.9, 14.6, 5.0, -1.0), false, 14, 1.25)


## Une boucle ovale autour de la fontaine.
func _anneau(rx: float, rz: float, depart: float, sens := 1.0) -> PackedVector3Array:
	var c := PackedVector3Array()
	for i in 40:
		var a := depart + sens * TAU * i / 40.0
		c.append(Vector3(sin(a) * rx, 0, cos(a) * rz * (0.94 if cos(a) < 0.0 else 1.0)))
	return c


# --- Le Lac au papillon -----------------------------------------------------------------------------------------------------------

func _peupler_lac() -> void:
	var p := PlanLac.PISTE
	_bal(lieu.pistes[1], 5)
	_bal(Vector4(0, PlanLac.ILE_H, PlanLac.ILE_ALLEE, 1.3), 9)
	# Ceux qui regardent danser.
	_debout(_ici(p + Vector2(2.6, 3.1)), true, 2, -140.0, ROBES_VISUEL[0])
	_debout(_ici(p + Vector2(3.35, 2.5)), false, 3, -122.0)
	_en_groupe(2)
	_cercle(_ici(PlanLac.sur_la_rive(deg_to_rad(-15.5), PlanLac.ALLEE_RECUL + 0.35)), 0.70, 80.0, [true, false, true], 17)
	# Sur les banquettes des deux autres pavillons (celui du visuel reste libre).
	for k: Array in [[6, false, 12], [7, true, 13], [8, true, 14], [11, true, 21], [12, false, 22]]:
		_assis(k[0], 0.0, k[1], k[2])
		if k[0] in [8, 12]:
			_en_groupe(3 if k[0] == 8 else 2)
	# Devant la statue, au bord du pont.
	_debout(Vector3(5.6, PlanLac.ILE_H, 4.0), false, 1, -122.0)
	_debout(Vector3(5.0, PlanLac.ILE_H, 4.75), true, 5, -138.0)
	_en_groupe(2)
	var allee := _allee()
	_promenade(allee, true, 6, 0.75, 0.965)
	_promenade(allee, false, 11, 0.95, 0.10)
	_promenade(allee, true, 8, 0.8, 0.80)
	allee.reverse()
	_promenade(allee, false, 14, 1.2, 0.90)
	_promenade(allee, true, 26, 0.8, 0.30)
	_promenade(_aller_retour(), true, 28, 0.78, 0.35)
	pecheur = _debout(PlanLac.place_de_peche(0, PlanLac.PECHE_GARDIEN), false, 9, rad_to_deg(PlanLac.peche(0).basis.get_euler().y), Color("4a3524"))
	pecheur.nom = "Barnabé"
	ChapeauDePaille.mettre(pecheur)


func _ici(p: Vector2) -> Vector3:
	return Vector3(p.x, lieu.sol(p), p.y)


## Le tour du lac, sur l'allée.
func _allee() -> PackedVector3Array:
	var c := PackedVector3Array()
	for i in 96:
		var p := PlanLac.sur_la_rive(TAU * i / 96.0, PlanLac.ALLEE_RECUL - 0.35)
		c.append(Vector3(p.x, PlanLac.ALLEE_H, p.y))
	return c


## Le pont, un tour de l'île, et retour.
func _aller_retour() -> PackedVector3Array:
	var c := PackedVector3Array()
	for i in 17:
		var t := 1.0 - i / 16.0
		var p := PlanLac.PONT_A.lerp(PlanLac.PONT_B, t)
		c.append(Vector3(p.x, PlanLac.pont(t), p.y + 0.35))
	c.append(Vector3(10.2, PlanLac.ILE_H, -5.6))
	for i in 31:
		var a := deg_to_rad(114.0 + 330.0 * i / 30.0)
		c.append(Vector3(sin(a) * 6.75, PlanLac.ILE_H, cos(a) * 6.75))
	c.append(Vector3(10.2, PlanLac.ILE_H, -6.4))
	for i in 17:
		var t := i / 16.0
		var p := PlanLac.PONT_A.lerp(PlanLac.PONT_B, t)
		c.append(Vector3(p.x, PlanLac.pont(t), p.y - 0.35))
	return c


# --- L'Arcade LIFE -----------------------------------------------------------------------------------------------------------------

func _peupler_arcade() -> void:
	# Au comptoir des lots : la marchande, et quelqu'un qui hésite devant la vitrine.
	_debout(Vector3(5.05, 0, 5.9), false, 3, -92.0, Color("3a0c1c"))
	_debout(Vector3(2.95, 0, 7.75), true, 22, 84.0)
	# Les habitués, à leur borne : le même jeu reste libre un peu plus loin.
	for x: Array in [[5, false, 12, Color("3a0c1c")], [14, true, 4, Color("6a1430")], [18, false, 21, Color(0, 0, 0, 0)], [40, true, 31, Color(0, 0, 0, 0)]]:
		a_l_arcade[x[0]] = _debout(JeuxArcade.place(x[0], 0), x[1], x[2], rad_to_deg(JeuxArcade.angle(x[0], 0)), x[3])
	hockeyeur = _debout(JeuxArcade.a_cote_du_hockey(), false, 25, JeuxArcade.GUET, Color("16406a"))
	# Ils regardent les autres jouer.
	_debout(Vector3(-1.95, 0, 9.35), true, 13, -84.0)
	_debout(Vector3(5.75, 0, -5.75), false, 14, 62.0)
	_debout(Vector3(-0.42, 0, -10.75), true, 2, 74.0, ROBES_VISUEL[0])
	_debout(Vector3(0.44, 0, -10.55), false, 1, -106.0)
	_en_groupe(2)
	# Sur le canapé, face au bowling.
	_assis(0, 0.0, false, 12)
	_assis(1, 0.0, true, 15)
	_en_groupe(2)
	var tour := PackedVector3Array()
	for p: Vector2 in [Vector2(1.5, 12.2), Vector2(1.7, 9.6), Vector2(1.5, 7.0), Vector2(1.3, 4.4), Vector2(1.2, 1.6), Vector2(1.1, -1.2), Vector2(0.6, -3.0), Vector2(-0.4, -3.3), Vector2(-1.0, -2.0), Vector2(-1.1, 0.6), Vector2(-1.1, 3.4), Vector2(-1.0, 6.2), Vector2(-0.9, 9.0), Vector2(-1.2, 11.6), Vector2(-1.6, 13.6), Vector2(-0.6, 15.2), Vector2(0.9, 14.4)]:
		tour.append(Vector3(p.x, 0, p.y))
	_promenade(tour, true, 6, 0.72, 0.30)
	tour.reverse()
	_promenade(tour, false, 14, 0.9, 0.75)


# --- Le Théâtre des Ailes ---------------------------------------------------------------------------------------------------------------

const TENUES: Array[Color] = [Color("3a1230"), Color("3a1230"), Color("3a1230"), Color("3a1230"), Color("7a1f4c"), Color("5e2490"), Color("ecd8d2"), Color("b06a2a")]

func _peupler_theatre() -> void:
	# L'orchestre.
	for i in Instruments.TOUS.size():
		var f := Instruments.TOUS[i]
		var t := Instruments.pose(i)
		var h := _debout(t.origin, f["femme"], f["graine"], rad_to_deg(Instruments.lacet(t)), TENUES[i])
		h.rayon = 0.3
		musiciens[i] = h
	# Le public, par petits groupes : rang, angle sur les gradins, femme ou homme.
	for groupe: Array in [[[0, -40.0, false, 12], [0, -49.0, true, 13]], [[1, -28.0, true, 21], [1, -36.0, false, 22], [1, -44.0, true, 15]], [[0, -92.0, true, 26], [0, -101.0, false, 27]], [[2, -88.0, false, 24], [2, -95.0, true, 31]], [[3, -52.0, true, 34], [3, -57.5, false, 35]], [[4, -30.0, false, 41]]]:
		for g: Array in groupe:
			_assis(_siege(g[0], g[1]), 0.0, g[2], g[3])
		if groupe.size() > 1:
			_en_groupe(groupe.size())
	# Près du portail, et devant les bassins.
	_cercle(Vector3(-4.75, 0, 22.9), 0.66, 20.0, [true, false, true], 17)
	_debout(Vector3(-4.9, 0, -5.6), true, 2, -28.0, ROBES_VISUEL[0])
	_debout(Vector3(-5.55, 0, -5.1), false, 3, -62.0)
	_en_groupe(2)
	var tour := PackedVector3Array()                               # le long du premier rang, aller et retour
	for k in 24:
		var p := PlanTheatre.polaire(lerpf(32.0, -116.0, k / 23.0), 5.30)
		tour.append(Vector3(p.x, 0, p.y))
	for k in 24:
		var p := PlanTheatre.polaire(lerpf(-116.0, 32.0, k / 23.0), 4.75)
		tour.append(Vector3(p.x, 0, p.y))
	_promenade(tour, true, 6, 0.70, 0.30)
	var haut := PackedVector3Array()                              # et tout en haut des gradins
	for k in 32:
		var a := lerpf(-78.0, -120.0, k / 15.0 if k < 16 else (31 - k) / 15.0)
		var r := PlanTheatre.TERRASSE_R + (0.28 if k < 16 else -0.28)
		var p := PlanTheatre.polaire(a, r)
		haut.append(Vector3(p.x, PlanTheatre.gradin(a, PlanTheatre.TERRASSE_R), p.y))
	_promenade(haut, false, 14, 0.8, 0.20)


## Le siège le plus proche de cet angle, sur ce rang.
func _siege(rang: int, angle: float) -> int:
	var p := PlanTheatre.polaire(angle, PlanTheatre.rang_r(rang) + 0.12)
	var mieux := 0
	for i in lieu.bancs.size():
		if Vector2(lieu.bancs[i].x, lieu.bancs[i].y).distance_to(p) < Vector2(lieu.bancs[mieux].x, lieu.bancs[mieux].y).distance_to(p):
			mieux = i
	return mieux


## Le public applaudit, chacun à sa manière et pas tout à fait en même temps.
func applaudir(duree: float) -> void:
	for h in habitants:
		if h in musiciens.values() or h.vie == Habitant.Vie.PROMENADE or danse(h):
			continue
		get_tree().create_timer(randf_range(0.05, 0.9)).timeout.connect(func() -> void:
			if is_instance_valid(h):
				h.geste.jouer("applaudir_assis" if h.vie == Habitant.Vie.ASSIS else "applaudir", duree * randf_range(0.7, 1.0)))


# --- Le Château LIFE ----------------------------------------------------------------------------------------------------------------------

const LIVREE := Color("3a1048")                # celle des gardes et des serviteurs

func _peupler_chateau() -> void:
	# Les gardes, au pied du trône, et celui du trésor.
	for c: float in [-1.0, 1.0]:
		_debout(Vector3(c * 3.95, 0, -17.9), false, 1 if c > 0.0 else 3, 0.0, LIVREE)
	_debout(Vector3(13.2, 0, -17.0), false, 2, -148.0, LIVREE)
	# La cour, dans la nef : le milieu reste libre, on voit le trône depuis la porte.
	_cercle(Vector3(3.35, 0, -12.2), 0.68, 20.0, [true, false, true], 17)
	_debout(Vector3(-3.75, 0, -3.3), false, 0, 128.0)
	_debout(Vector3(-3.05, 0, -3.85), true, 2, -52.0, ROBES_VISUEL[0])
	_en_groupe(2)
	_debout(Vector3(-3.5, 0, -13.4), true, 5, 62.0, Color("ecdcea"))
	_debout(Vector3(-2.75, 0, -13.0), false, 6, -118.0)
	_en_groupe(2)
	_bal(Vector4(3.0, 0, -5.4, 1.25), 5)
	# L'accueil, dans le grand hall.
	_debout(Vector3(-2.55, 0, 8.4), true, 3, 25.0, LIVREE)
	_cercle(Vector3(4.2, 0, 15.1), 0.66, 80.0, [false, true], 31)
	# Le banquet : quatre convives, les bouts de table restent aux joueurs.
	for k: Array in [[4, true, 12], [5, false, 13], [6, false, 24], [9, true, 26]]:
		_assis(k[0], 0.0, k[1], k[2])
	_en_groupe(4)
	_debout(Vector3(-15.3, 0, 17.35), false, 5, 170.0, LIVREE)
	# La bibliothèque, la chambre et le jardin d'hiver.
	_assis(16, 0.0, false, 22)
	_assis(19, 0.0, true, 34)
	_debout(Vector3(18.6, 0, 17.55), true, 4, 8.0, Color("2f5f7c"))
	_assis(25, 0.0, true, 21)
	_assis(28, -0.42, true, 15)
	_assis(28, 0.42, false, 35)
	_en_groupe(2)
	var allee := PackedVector3Array()                              # le tour de la fontaine
	for i in 32:
		var a := TAU * i / 32.0
		allee.append(Vector3(PlanChateau.FONTAINE.x + sin(a) * 3.35, 0, PlanChateau.FONTAINE.y + cos(a) * 3.35))
	_promenade(allee, true, 28, 0.72, 0.15)
	# Ceux qui font le tour de la nef : par un bas-côté, puis le long du tapis.
	for c: float in [-1.0, 1.0]:
		var tour := PackedVector3Array()
		for p: Vector2 in [Vector2(6.65, 1.6), Vector2(6.75, -3.0), Vector2(6.75, -8.0), Vector2(6.75, -13.0), Vector2(6.5, -16.4), Vector2(5.3, -17.0), Vector2(3.2, -16.2), Vector2(1.75, -14.4), Vector2(1.45, -10.0), Vector2(1.35, -5.0), Vector2(1.45, -0.6), Vector2(2.6, 1.7), Vector2(5.0, 2.4)]:
			tour.append(Vector3(c * p.x, 0, p.y))
		_promenade(tour, c < 0.0, 6 if c < 0.0 else 14, 0.75 if c < 0.0 else 0.95, 0.10 if c < 0.0 else 0.55)


## La cour salue qui vient de monter sur le trône.
func honorer(p: Vector3) -> void:
	for h in habitants:
		if h.vie == Habitant.Vie.DEBOUT and not danse(h) and PlanChateau.piece(Vector2(h.position.x, h.position.z)) == "trone":
			h.honorer(p)


# --- La Forêt de Vipéria ------------------------------------------------------------------------------------------------------------------

const NUIT := Color("1d1430")                  # le vêtement sous les capes
const CAPES: Array[Color] = [Color("2c1a4a"), Color("241536"), Color("3a1a44"), Color("1a2440")]
const FIL := Color("d8a860")

func _peupler_viperia() -> void:
	# Les trois gardiens, derrière le chaudron, comme sur la seconde image.
	for k: Array in [[-1.15, -2.40, true, 0, 26.0], [-0.12, -2.72, false, 3, 3.0], [0.86, -2.42, true, 2, -20.0]]:
		var h := _debout(Vector3(k[0], 0, k[1]), k[2], k[3], k[4], NUIT)
		h.rayon = 0.32
		gardiens.append(h)
	_en_groupe(3)
	# Près des ruines, au belvédère, et sur un banc de la clairière.
	_debout(_ici(Vector2(-5.55, -6.35)), false, 1, 130.0, NUIT)
	_debout(_ici(Vector2(-4.75, -6.75)), true, 5, -52.0, NUIT)
	_en_groupe(2)
	_debout(_ici(Vector2(2.75, -9.75)), true, 3, -150.0, NUIT)
	_assis(0, 0.0, false, 24)
	_assis(3, -0.35, true, 26)
	# Celui qui veille près du mur sait très bien ce qu'il y a derrière.
	_debout(_ici(Vector2(-12.1, -3.35)), false, 2, -150.0, NUIT)


# --- Psykoria -----------------------------------------------------------------------------------------------------------------------------

func _peupler_psykoria() -> void:
	for f: Dictionary in PlanPsykoria.GENS:
		if f.has("banc"):
			_assis(f["banc"], 0.0, f["femme"], f["graine"])
		else:
			_debout(_ici(f["ou"]), f["femme"], f["graine"], f["lacet"], NUIT)
		if f.has("nom"):
			habitants[-1].nom = f["nom"]


## Ceux de la nuit portent la cape : à appeler une fois qu'ils sont là.
func _mettre_les_capes() -> void:
	if lieu.id not in ["viperia", "psykoria"]:
		return
	for i in habitants.size():
		var h := habitants[i]
		if h.vie != Habitant.Vie.DEBOUT or h.nom == "Ajjumma":
			continue
		if h.nom == "Psk":
			Cape.mettre(h, Color("15121c"), Color("3fd08a"), i % 2 == 0)
		elif h.nom == "Nia":
			Cape.mettre(h, Color("3a1c5c"), Color("7fe6e0"), true)
		else:
			Cape.mettre(h, CAPES[i % CAPES.size()], FIL, h not in gardiens and i % 2 == 1)


## Le chaudron vient de déborder : on applaudit, ou l'on se tient la tête.
func reagir(rate: bool) -> void:
	for h in gardiens:
		get_tree().create_timer(randf_range(0.5, 1.3)).timeout.connect(func() -> void:
			if is_instance_valid(h) and not danse(h):
				h.geste.jouer("reflechir" if rate else "applaudir", randf_range(2.2, 3.4)))


## Un conseil pour une recette que l'on n'a pas encore trouvée.
static func indice() -> String:
	var a_trouver: Array = range(Recettes.RECETTES.size()).filter(func(i: int) -> bool: return not Recettes.connue(i))
	if a_trouver.is_empty():
		return "Tu sais tout, maintenant. C'est à nous de t'appeler maître."
	return Recettes.RECETTES[a_trouver.pick_random()]["indice"]


# --- Placer quelqu'un ---------------------------------------------------------------------------------------------------------------

func _ajouter(h: Habitant) -> Habitant:
	h.nom = (PRENOMS_F if h.femme else PRENOMS_H)[habitants.size() % 11]
	h.lieu = lieu
	habitants.append(h)
	add_child(h)
	return h


func _debout(p: Vector3, femme: bool, graine: int, lacet: float, robe := Color(0, 0, 0, 0)) -> Habitant:
	var h := Habitant.creer(femme, graine, robe)
	h.position = p
	h.rotation.y = deg_to_rad(lacet)
	return _ajouter(h)


## Les `n` derniers arrivés bavardent ensemble.
func _en_groupe(n: int) -> void:
	var g := habitants.slice(-n)
	for h in g:
		h.groupe.assign(g)
		h.partenaire = g[(g.find(h) + 1) % n]


## Un cercle de gens qui bavardent, pas tout à fait régulier.
func _cercle(centre: Vector3, r: float, lacet: float, femmes: Array[bool], graine: int) -> void:
	for i in femmes.size():
		var a := deg_to_rad(lacet) + TAU * (i + 0.12 * sin(graine + i * 2.7)) / femmes.size()
		var p := centre + Vector3(sin(a), 0, cos(a)) * r * (1.0 + 0.1 * cos(graine + i))
		_debout(p, femmes[i], graine + i, rad_to_deg(a) + 180.0)
	_en_groupe(femmes.size())


func _assis(numero: int, x: float, femme: bool, graine: int) -> void:
	var banc := lieu.bancs[numero]
	var h := Habitant.creer(femme, graine)
	h.vie = Habitant.Vie.ASSIS
	h.position = Vector3(banc.x, banc.w, banc.y) + Basis(Vector3.UP, deg_to_rad(banc.z)) * Vector3(x, 0, 0.06)
	h.rotation.y = deg_to_rad(banc.z)
	h.rayon = 0.3
	_ajouter(h)


## Des promeneurs sur une boucle ; `ou` : où ils en sont au départ, de 0 à 1.
func _promenade(chemin: PackedVector3Array, a_deux: bool, graine: int, allure: float, ou := 0.0) -> void:
	for k in (2 if a_deux else 1):
		var h := Habitant.creer(k == 1 or (not a_deux and graine % 2 == 1), graine + k)
		h.vie = Habitant.Vie.PROMENADE
		h.chemin = chemin
		h.allure = allure
		h.cote = 0.62 * k
		h.position = chemin[int(ou * chemin.size()) % chemin.size()]
		h.debut = ou
		_ajouter(h)
	if a_deux:
		var n := habitants.size()
		habitants[n - 1].partenaire = habitants[n - 2]
		habitants[n - 2].partenaire = habitants[n - 1]


# --- Les couples qui valsent -----------------------------------------------------------------------------------------------------------

func _bal(piste: Vector4, graine: int) -> void:
	var c := Vector3(piste.x, piste.y, piste.z)
	var couple: Array[Habitant] = []
	for k in 2:
		var h := Habitant.creer(k == 1, graine + k * 3)
		h.vie = Habitant.Vie.DANSE
		h.position = c + Vector3(0, 0, 0.6 * (2 * k - 1))
		h.rotation.y = PI * k
		couple.append(_ajouter(h))
	couple[0].partenaire = couple[1]
	couple[1].partenaire = couple[0]
	_bals.append({"a": couple[0], "b": couple[1], "piste": piste, "danse": null, "temps": 0.0, "graine": graine * 101})


func _process(delta: float) -> void:
	for b in _bals:
		b["temps"] -= delta
		if b["temps"] > 0.0:
			continue
		if b["danse"] == null:
			_lancer(b)
		else:
			b["temps"] = INF
			(b["danse"] as Duo).arreter()


func _lancer(b: Dictionary) -> void:
	var z: Vector4 = b["piste"]
	b["graine"] += 1
	var d := Duo.creer(lieu, b["a"], b["b"], Vector3(z.x, z.y, z.z), (b["a"] as Node3D).rotation.y, b["graine"], z.w)
	d.finie.connect(func() -> void:
		b["danse"] = null
		b["temps"] = 7.0)
	b["danse"] = d
	b["temps"] = DUREE_BAL + float(b["graine"] % 5) * 9.0
	lieu.danser(d)


## Danse-t-il déjà ?
func danse(h: Habitant) -> bool:
	return h.geste.mene() or h.vie == Habitant.Vie.DANSE


# --- Paroles ---------------------------------------------------------------------------------------------------------------------------

## L'habitant le plus proche d'un point, à moins de `portee` mètres.
func proche(p: Vector3, portee := 3.2) -> Habitant:
	var gagnant: Habitant = null
	for h in habitants:
		var d := h.global_position.distance_to(p)
		if d < portee:
			portee = d
			gagnant = h
	return gagnant


## Ce que dit quelqu'un ; ceux qui ont un nom ont leurs propres phrases.
func phrase(h: Habitant = null) -> String:
	if h and PAROLES.has(h.nom):
		return (PAROLES[h.nom] as Array).pick_random()
	if h in gardiens and randf() < 0.65:
		return indice()
	return (PHRASES[lieu.id] as Array).pick_random()


## Réponse à un message écrit par le joueur.
func repondre_a(texte: String, h: Habitant = null) -> String:
	var t := texte.to_lower()
	for mot: String in REPLIQUES:
		if mot in t:
			return (REPLIQUES[mot] as Array).pick_random()
	return phrase(h)
