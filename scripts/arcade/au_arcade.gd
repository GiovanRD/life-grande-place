class_name AuArcade
extends Node
## Le joueur à l'Arcade LIFE : lui propose la borne la plus proche, l'y installe, ouvre l'écran (EcranArcade, ou EcranVitrine au
## comptoir des lots), et donne ses gestes à voir. Il pose aussi dans la salle tout ce qui bouge (épreuves, pinces, table de hockey) et
## y rejoue les parties des amis. Jeu le crée en arrivant à l'arcade et le retire en partant.

const PROCHE := 1.25                       # de la place du joueur
const ANNONCES := Vector2(0.5, 26)         # tout en haut : l'image du jeu commence juste dessous
const COMPTOIR := Vector3(3.06, 0.0, 5.36)
const COMPTOIR_ANGLE := 1.62               # tourné vers les étagères
const TICKETS_HOCKEY := [4, 9, 15]         # perdu, gagné contre un habitant, gagné contre un ami


## Quelqu'un qui joue : ses gestes, et ce qu'il tient.
class Silhouette:
	var bras: Bras
	var tenu: Node3D
	var jeu := ""
	var borne := -1


var jeu: Jeu
var salle: SalleDeJeux
var ecran: Control
var borne := -1                            # celle où il est, ou vers laquelle il va
var place := 0
var au_comptoir := false
var installe := false
var epreuves := {}                         # borne -> Epreuve
var pinces := {}                           # borne -> Pince
var hockey: TableDeHockey

var _moi: Silhouette
var _amis := {}                            # numéro -> Silhouette
var _habitues: Array[Silhouette] = []
var _hockeyeur: Silhouette
var _habitant_joue := false
var _temps := 0.0
var _gene := 0.0
var _alea := RandomNumberGenerator.new()
var _match := false                        # un match était en cours : pour fêter sa fin une seule fois


static func creer(j: Jeu) -> AuArcade:
	var a := AuArcade.new()
	a.jeu = j
	a.salle = j.salle
	return a


func _ready() -> void:
	_alea.randomize()
	for i in PlanArcade.BORNES.size():
		var quoi: String = PlanArcade.BORNES[i][0]
		match JeuxArcade.genre(quoi):
			JeuxArcade.Genre.LANCER, JeuxArcade.Genre.TAPER:
				var e := Epreuve.creer(quoi)
				e.transform = PlanArcade.borne(i)
				e.bruit.connect(_bruit_a)
				jeu.lieu.add_child(e)
				epreuves[i] = e
			JeuxArcade.Genre.PINCE:
				var p := Pince.new()
				p.transform = PlanArcade.borne(i)
				p.bruit.connect(_bruit_a)
				jeu.lieu.add_child(p)
				p.remplir(salle.pinces[i])
				pinces[i] = p
			JeuxArcade.Genre.HOCKEY:
				hockey = TableDeHockey.new()
				hockey.transform = PlanArcade.borne(i)
				hockey.bruit.connect(_bruit_a)
				hockey.but.connect(salle.dire_but)
				jeu.lieu.add_child(hockey)
	salle.bouge.connect(_ami_bouge)
	salle.lance.connect(_ami_lance)
	salle.descend.connect(_ami_plonge)
	salle.pinces_changent.connect(_remplir)
	salle.hockey_change.connect(_hockey_change)
	salle.palet.connect(hockey.recevoir)
	salle.tableau_change.connect(_rafraichir)
	salle.recommence.connect(_raconter)
	palmares().lire = meilleurs
	palmares().moi = jeu.pseudo
	palmares().rafraichir()
	for id: int in salle.gens:
		_ami_bouge(id)
	for b: int in jeu.foule.a_l_arcade:                    # les habitués, à leur borne
		var h: Habitant = jeu.foule.a_l_arcade[b]
		_habitues.append(_silhouette(h.modele, h.geste, b, false))
	_hockey_change()


func partir() -> void:
	quitter()
	jeu.interface.proposer("")
	salle.bouge.disconnect(_ami_bouge)
	salle.lance.disconnect(_ami_lance)
	salle.descend.disconnect(_ami_plonge)
	salle.pinces_changent.disconnect(_remplir)
	salle.hockey_change.disconnect(_hockey_change)
	salle.palet.disconnect(hockey.recevoir)
	salle.tableau_change.disconnect(_rafraichir)
	salle.recommence.disconnect(_raconter)
	for s: Silhouette in _amis.values() + _habitues:
		_effacer(s)
	_effacer(_hockeyeur)
	_amis.clear()


func occupe() -> bool:
	return borne >= 0 or au_comptoir


func le_jeu() -> String:
	return PlanArcade.BORNES[borne][0] if borne >= 0 else ""


# --- Y aller, s'en éloigner -----------------------------------------------------------------------------------------------------------------

func _prise(b: int, k: int) -> bool:
	if jeu.foule.a_l_arcade.has(b):
		return true
	var g := salle.occupant(b, k)
	if g != 0 and g != jeu.reseau.moi():
		return true
	var p := JeuxArcade.place(b, k)
	for a: JoueurDistant in jeu.amis.values():
		if a.visible and Vector2(a.position.x - p.x, a.position.z - p.z).length() < 0.45:
			return true
	return false


## La place libre de cette borne ; -1 s'il n'y en a plus.
func _libre(b: int) -> int:
	for k in (JeuxArcade.fiche(PlanArcade.BORNES[b][0])["places"] as Array).size():
		if not _prise(b, k):
			return k
	return -1


## La borne la plus proche où il reste une place : [borne, place], ou [-1, 0].
func _plus_proche(portee: float) -> Array:
	var r := [-1, 0]
	for b in PlanArcade.BORNES.size():
		for k in (JeuxArcade.fiche(PlanArcade.BORNES[b][0])["places"] as Array).size():
			var p := JeuxArcade.place(b, k)
			var d := Vector2(p.x - jeu.joueur.position.x, p.z - jeu.joueur.position.z).length()
			if d < portee:
				var l := _libre(b)
				if l >= 0:
					portee = d
					r = [b, l]
	return r


func _pres_du_comptoir() -> bool:
	var p := Vector2(jeu.joueur.position.x, jeu.joueur.position.z)
	return p.x > 1.7 and p.x < 4.2 and p.y > 2.9 and p.y < 8.6


## `partout` : depuis le menu des interactions ; on va alors à la borne la plus proche, où qu'elle soit.
func jouer(partout := false) -> void:
	if occupe():
		if is_instance_valid(ecran) and not partout:
			ecran.action_principale()
		return
	var j := jeu.joueur
	if not j.libre or j.danse:
		return
	var b := _plus_proche(40.0 if partout else PROCHE)
	if b[0] < 0 or (partout and _pres_du_comptoir() and _plus_proche(PROCHE)[0] < 0):
		if _pres_du_comptoir():
			aller_au_comptoir()
		return
	aller_a(b[0], b[1])


## Depuis la liste des jeux : la borne de ce jeu, où qu'elle soit.
func choisir(quoi: String) -> void:
	if occupe() or not jeu.joueur.libre or jeu.joueur.danse or not JeuxArcade.JEUX.has(quoi):
		return
	for b in PlanArcade.BORNES.size():
		if PlanArcade.BORNES[b][0] == quoi and _libre(b) >= 0:
			aller_a(b, _libre(b))
			return
	jeu.interface.annoncer("Quelqu'un y joue déjà : attendez un peu, ou choisissez un autre jeu.")


func aller_a(b: int, k: int) -> void:
	jeu.interface.proposer("")
	borne = b
	place = k
	var p := JeuxArcade.place(b, k)
	var par := PackedVector3Array()
	if jeu.joueur.position.distance_to(p) > PROCHE + 0.3:
		par = jeu.lieu.itineraire(jeu.joueur.position, p)
	jeu.joueur.s_installer(p, JeuxArcade.angle(b, k), true, _vue(b, k), par)
	if le_jeu() == "hockey":
		_hockey_change()                                   # l'habitant s'écarte


func aller_au_comptoir() -> void:
	jeu.interface.proposer("")
	au_comptoir = true
	var par := PackedVector3Array()
	if jeu.joueur.position.distance_to(COMPTOIR) > 1.6:
		par = jeu.lieu.itineraire(jeu.joueur.position, COMPTOIR)
	jeu.joueur.s_installer(COMPTOIR, COMPTOIR_ANGLE, true, {"oeil": Vector3(1.05, 1.78, 6.45), "cible": Vector3(3.5, 1.42, 6.17), "fixe": true}, par)


func _vue(b: int, k: int) -> Dictionary:
	var v := JeuxArcade.vue(b, k)
	v["fixe"] = true
	return v


## Deux joueurs partis vers la même place : le premier arrivé la garde ; à égalité, le plus ancien du salon.
func _ceder(delta: float) -> void:
	if borne < 0:
		return
	var j := jeu.joueur
	var ici := JeuxArcade.place(borne, place)
	var arrive := Vector2(j.position.x - ici.x, j.position.z - ici.z).length() < 0.5
	var bouscule := false
	for id: int in jeu.amis:
		var a: JoueurDistant = jeu.amis[id]
		if a.visible and Vector2(a.position.x - ici.x, a.position.z - ici.z).length() < 0.4 and (not arrive or id < jeu.reseau.moi()):
			bouscule = true
	_gene = _gene + delta if bouscule else 0.0
	if _gene < 0.4:
		return
	_gene = 0.0
	var b := borne
	var k := _libre(b)
	quitter()
	if k >= 0:
		aller_a(b, k)
	else:
		jeu.interface.annoncer("Quelqu'un vient de prendre cette place.")


func _arriver() -> void:
	installe = true
	jeu.interface.a_table(true)
	jeu.interface.place_annonces = ANNONCES
	if au_comptoir:
		ecran = EcranVitrine.creer(self)
	else:
		_moi = _silhouette(jeu.joueur.perso, jeu.joueur.perso.geste, borne, true)
		ecran = EcranArcade.creer(self)
	jeu.interface.accueillir(ecran)
	_raconter()
	if not Vitrine.accueilli:
		Vitrine.accueilli = true
		jeu.garder_bientot()
		jeu.interface.noter("Arcade LIFE", "Chaque partie rapporte des tickets. Trois parties de pince vous sont offertes : bonne chance !", Color("9fe8d0"))


func quitter() -> void:
	if not occupe():
		return
	if epreuves.has(borne):
		epreuves[borne].arreter()
	if pinces.has(borne):
		pinces[borne].vers = Vector2.ZERO
	borne = -1
	au_comptoir = false
	if is_instance_valid(ecran):
		ecran.queue_free()
	ecran = null
	_effacer(_moi)
	_moi = null
	if installe:
		installe = false
		salle.partir()
		jeu.interface.a_table(false)
		jeu.interface.place_annonces = Vector2(0.5, 84)
	var j := jeu.joueur
	if j.en_route():
		j.arreter_promenade()
	if j.assis:
		j.se_lever()


func _raconter() -> void:
	if installe and borne >= 0:
		salle.dire(borne, place, 0)


func palmares() -> Palmares:
	return (jeu.lieu as Arcade).palmares


func _rafraichir() -> void:
	palmares().moi = jeu.pseudo
	palmares().rafraichir()
	if is_instance_valid(ecran):
		ecran.rafraichir()


# --- La partie ------------------------------------------------------------------------------------------------------------------------------

func epreuve() -> Epreuve:
	return epreuves.get(borne)


func pince() -> Pince:
	return pinces.get(borne)


## Le joueur jette l'objet.
func lancer(visee: float, force: float) -> void:
	var e := epreuve()
	if e == null or not e.pret():
		return
	var graine := _alea.randi() & 0x3fffffff
	if e is Flechettes:
		graine = Flechettes.avec_tremblement(graine, (e as Flechettes).tremble())
	e.lancer(visee, force, graine)
	salle.dire_lancer(clampf(visee, -1.9, 1.9), clampf(force, 0.0, 1.9), graine)
	_moi.bras.jeter()
	jeu.ambiance.bruit("souffle_court", -9.0)


func taper(k: int) -> void:
	var e := epreuve() as Champignons
	if e == null or not e.en_partie:
		return
	var graine := _alea.randi() & 0x3fffffff
	e.lancer(Champignons.en_visee(k), 1.0, graine)
	salle.dire_lancer(Champignons.en_visee(k), 1.0, graine)
	_moi.bras.frapper(e.global_transform * (Champignons.trou(k) + Vector3(0, 0.18, 0)))


func armer(force: float) -> void:
	if _moi:
		_moi.bras.arme = force


func plonger() -> bool:
	var p := pince()
	if p == null or not p.libre():
		return false
	if not Vitrine.payer_la_pince():
		return false
	var r := p.plonger()
	salle.dire_pince(p.place.x, p.place.y, r[0], r[1])
	jeu.garder_bientot()
	return true


## Une partie est finie : tickets, record, panneau des scores. Renvoie {tickets, record, avant}.
func finir(quoi: String, score: int, tickets := -1) -> Dictionary:
	var avant := Vitrine.record(quoi)
	var gagnes := tickets if tickets >= 0 else JeuxArcade.tickets(quoi, score)
	Vitrine.gagner(gagnes)
	var record := score > 0 and Vitrine.noter(quoi, score, jeu.pseudo)
	if score > 0:
		salle.dire_fin(quoi, score)
		_rafraichir()
	jeu.garder_bientot()
	jeu.ambiance.bruit("gain" if record or gagnes >= 15 else "bonus", -3.0)
	return {"tickets": gagnes, "record": record and avant > 0, "avant": avant}


## Un lot de plus dans la vitrine : la pince les compte.
func noter_les_lots() -> void:
	Vitrine.noter("pince", Vitrine.combien_de_lots(), jeu.pseudo)
	salle.dire_fin("pince", Vitrine.combien_de_lots())
	_rafraichir()


## Le panneau d'un jeu : ses propres parties et, dans un salon, les meilleures de chacun.
func meilleurs(quoi: String) -> Array:
	return Vitrine.classer(Vitrine.palmares.get(quoi, []), salle.tableau.get(quoi, []) if jeu.reseau.en_salon() else [], quoi in JeuxArcade.TOTAUX)


# --- Le comptoir ------------------------------------------------------------------------------------------------------------------------------

func echanger(lot: int) -> void:
	var prix := Lots.PRIX[Lots.TOUS[lot]["rang"]]
	if Vitrine.tickets < prix:
		return
	Vitrine.gagner(-prix)
	var nouveau := Vitrine.recevoir(lot)
	jeu.garder_bientot()
	jeu.ambiance.bruit("gain" if nouveau else "bonus", -4.0)
	jeu.interface.annoncer("%s : à vous !" % Lots.TOUS[lot]["nom"])
	_rafraichir()


func porter(lot: int) -> void:
	Vitrine.porte = -1 if Vitrine.porte == lot else lot
	jeu.porter_un_lot()
	jeu.garder_bientot()
	jeu.ambiance.bruit("filet", -4.0)
	_rafraichir()


# --- Image par image -----------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	for id: int in salle.gens:                             # son personnage est arrivé après la nouvelle qu'il joue
		if not _amis.has(id) and jeu.amis.has(id):
			_ami_bouge(id)
	for s: Silhouette in _amis.values() + _habitues:
		_tenir(s)
	_vivre_hockey()
	var j := jeu.joueur
	if occupe():
		_ceder(delta)
	if occupe():
		if installe:
			if not j.a_table():
				quitter()
			elif _moi:
				_tenir(_moi)
		elif j.a_table():
			_arriver()
		elif not j.en_route():
			quitter()
		return
	_temps -= delta
	if _temps > 0.0:
		return
	_temps = 0.15
	var dit := ""
	if j.libre and j.danse == null and not j.assis and jeu.accueil == null:
		var b := _plus_proche(PROCHE)
		if b[0] >= 0:
			dit = "Jouer : %s  (G)" % JeuxArcade.fiche(PlanArcade.BORNES[b[0]][0])["nom"]
		elif _pres_du_comptoir():
			dit = "Voir les lots  (G)"
	jeu.interface.proposer(dit)


func _bruit_a(nom: String, volume: float, p: Vector3) -> void:
	var d := p.distance_to(jeu.joueur.position)
	if d < 13.0:
		jeu.ambiance.bruit(nom, volume - maxf(d - 3.0, 0.0) * 1.8)


# --- Les gestes de chacun ------------------------------------------------------------------------------------------------------------------

func _silhouette(corps: Node3D, geste: Geste, b: int, a_moi: bool) -> Silhouette:
	var s := Silhouette.new()
	s.jeu = PlanArcade.BORNES[b][0]
	s.borne = b
	s.bras = Bras.creer(corps, geste, Bras.style_de(s.jeu))
	add_child(s.bras)
	match s.jeu:
		"panier": s.tenu = Epreuve.boule(Panier.BALLON, 0)
		"rampe": s.tenu = Epreuve.boule(Rampe.R, 1)
		"quilles": s.tenu = Epreuve.boule(Quilles.R, 2)
		"boites": s.tenu = Epreuve.boule(Boites.R, 3)
		"flechettes", "taupes":
			var m := MeshInstance3D.new()
			m.mesh = Flechettes.dard() if s.jeu == "flechettes" else Champignons.maillet()
			m.material_override = Epreuve.verni()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.tenu = m
	if s.tenu:
		s.tenu.visible = false
		jeu.lieu.add_child(s.tenu)
	if a_moi and epreuves.has(b):
		s.bras.recharge()
	return s


func _effacer(s: Silhouette) -> void:
	if s == null:
		return
	if is_instance_valid(s.bras):
		s.bras.ranger()
	if is_instance_valid(s.tenu):
		s.tenu.queue_free()


## Ce qu'il tient suit sa main.
func _tenir(s: Silhouette) -> void:
	if not is_instance_valid(s.tenu) or not is_instance_valid(s.bras) or not is_instance_valid(s.bras.qui):
		return
	var b := s.bras
	var corps := b.qui.global_basis.orthonormalized()
	s.tenu.visible = b.qui.is_visible_in_tree() and (s.jeu == "taupes" or b.recharge())
	if s == _moi and s.jeu in ["quilles", "boites"] and epreuve() and not epreuve().pret():
		s.tenu.visible = false
	var p := b.main()
	match s.jeu:
		"panier":
			p += corps * Vector3(0.07, 0.05, 0.05)
		"rampe", "boites":
			p += corps * Vector3(0.02, 0.02, 0.05)
		"quilles":
			p += corps * Vector3(0.06, 0.0, 0.07)
		"flechettes":
			s.tenu.global_transform = Transform3D(corps * Basis(Vector3.UP, PI), p + corps * Vector3(0.02, 0.03, 0.07))
			return
		"taupes":
			var k := clampf(1.0 - absf(b._coup - 0.10) / 0.14, 0.0, 1.0)
			s.tenu.global_transform = Transform3D(corps * Basis(Vector3.RIGHT, lerpf(0.35, 1.45, k)), p + corps * Vector3(0.02, 0.0, 0.05))
			return
	s.tenu.global_transform = Transform3D(corps, p)


# --- Le hockey ------------------------------------------------------------------------------------------------------------------------------

func _hockey_change() -> void:
	var f := salle.hockey
	var camp := salle.mon_camp() if installe and le_jeu() == "hockey" else -1
	hockey.regler(f, camp, salle.match_en_cours())
	if is_instance_valid(ecran) and le_jeu() == "hockey":
		ecran.hockey_change()
	var h := jeu.foule.hockeyeur                           # l'habitant n'est à l'autre bout que si l'on joue avec lui
	if h == null:
		return
	var joue: bool = f["habitant"] and not (borne >= 0 and le_jeu() == "hockey" and place == 1)
	var p := JeuxArcade.place(PlanArcade.ou_est("hockey"), 1) if joue else JeuxArcade.a_cote_du_hockey()
	if h.position.distance_to(p) > 0.2:
		h.demenager(p, 0.0 if joue else deg_to_rad(JeuxArcade.GUET))
	_habitant_joue = joue
	if not joue and _hockeyeur:
		_effacer(_hockeyeur)
		_hockeyeur = null


func _vivre_hockey() -> void:
	if hockey.camp >= 0:
		var v := hockey.paquet()
		if not v.is_empty():
			salle.envoyer_palet(v)
	if _moi and le_jeu() == "hockey":
		_moi.bras.cible = hockey.main(place)
	var h := jeu.foule.hockeyeur
	if _habitant_joue and _hockeyeur == null and h and h.position.distance_to(JeuxArcade.place(PlanArcade.ou_est("hockey"), 1)) < 0.25:
		_hockeyeur = _silhouette(h.modele, h.geste, PlanArcade.ou_est("hockey"), false)       # il est arrivé : il prend son maillet
	if _hockeyeur and is_instance_valid(_hockeyeur.bras):
		_hockeyeur.bras.cible = hockey.main(1)
	for id: int in _amis:
		var s: Silhouette = _amis[id]
		if s.jeu == "hockey" and salle.gens.has(id):
			s.bras.cible = hockey.main(salle.gens[id]["place"])


# --- Les amis -------------------------------------------------------------------------------------------------------------------------------

func _ami_bouge(id: int) -> void:
	if id == jeu.reseau.moi():
		return
	var a: JoueurDistant = jeu.amis.get(id)
	var s: Silhouette = _amis.get(id)
	if a == null or not salle.gens.has(id):
		_effacer(s)
		_amis.erase(id)
		return
	var g: Dictionary = salle.gens[id]
	if s == null or not is_instance_valid(s.bras) or s.bras.qui != a.perso or s.borne != g["borne"]:
		_effacer(s)
		_amis[id] = _silhouette(a.perso, a.perso.geste, g["borne"], false)


func _ami_lance(id: int, visee: float, force: float, graine: int) -> void:
	if not salle.gens.has(id) or not epreuves.has(salle.gens[id]["borne"]):
		return
	var e: Epreuve = epreuves[salle.gens[id]["borne"]]
	e.lancer(visee, force, graine)
	var s: Silhouette = _amis.get(id)
	if s and is_instance_valid(s.bras):
		if e is Champignons:
			s.bras.frapper(e.global_transform * (Champignons.trou(clampi(roundi((visee + 1.0) * 4.0), 0, 8)) + Vector3(0, 0.18, 0)))
		else:
			s.bras.jeter()


func _ami_plonge(id: int, x: float, z: float, lequel: int, prise: bool) -> void:
	if salle.gens.has(id) and pinces.has(salle.gens[id]["borne"]):
		pinces[salle.gens[id]["borne"]].rejouer(x, z, lequel, prise)


func _remplir(b: int) -> void:
	if pinces.has(b):
		pinces[b].remplir(salle.pinces[b])
