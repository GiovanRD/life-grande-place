class_name AuBord
extends Node
## Le joueur au bord du Lac au papillon : lui propose de pêcher quand il monte sur un ponton, l'y installe, mène sa partie
## (Lutte), donne ses gestes à voir (Pecheur) et ouvre l'écran (EcranPeche). Il fait aussi vivre les amis qui pêchent (Rivage) et
## Barnabé, le pêcheur du lac. Jeu le crée en arrivant au lac et le retire en partant.

const PROCHE := 1.0                        # au-delà du bord du ponton
const POCHE := 5                           # les appâts que Barnabé offre à qui n'a plus rien
const ANNONCES := Vector2(0.5, 132)        # sous la cible
const REVOIR := 1.7                        # secondes pour regarder partir celui qui s'échappe

var jeu: Jeu
var ecran: EcranPeche
var coin := -1                             # le ponton où il est, ou vers lequel il va
var place := 0
var installe := false
var lutte := Lutte.new()
var _appui := 0                             # l'heure du dernier appui sur le grand bouton
var pecheur: Pecheur                       # sa canne et ses gestes

var _amis := {}                            # numéro -> Pecheur
var _gene := 0.0
var _temps := 0.0
var _parole := 4.0
var _barnabe: Pecheur
var _b_suite := 3.0
var _b_coups := 0
var _alea := RandomNumberGenerator.new()


static func creer(j: Jeu) -> AuBord:
	var a := AuBord.new()
	a.jeu = j
	return a


func _ready() -> void:
	_alea.randomize()
	lutte.passe.connect(_passe)
	lutte.tirage.connect(_tire)
	lutte.decroche.connect(_decroche)
	jeu.rivage.bouge.connect(_ami_bouge)
	jeu.rivage.coup.connect(_ami_tire)
	jeu.rivage.prise.connect(_ami_prend)
	jeu.rivage.concours_change.connect(_rafraichir)
	jeu.rivage.recommence.connect(_raconter)
	for id: int in jeu.rivage.gens:
		_ami_bouge(id)
	var b := jeu.foule.pecheur
	if b:
		_barnabe = Pecheur.creer(b.modele, b.geste, 0, 1)
		_barnabe.bruit = func(nom: String, volume: float) -> void: _bruit_a(nom, volume, b.position)
		jeu.lieu.add_child(_barnabe)


func partir() -> void:
	quitter()
	jeu.interface.proposer("")
	jeu.rivage.bouge.disconnect(_ami_bouge)
	jeu.rivage.coup.disconnect(_ami_tire)
	jeu.rivage.prise.disconnect(_ami_prend)
	jeu.rivage.concours_change.disconnect(_rafraichir)
	jeu.rivage.recommence.disconnect(_raconter)
	for p: Pecheur in _amis.values():
		p.ranger()
	_amis.clear()


func occupe() -> bool:
	return coin >= 0


# --- Y aller, s'en éloigner ---------------------------------------------------------------------------------------------------------

static func ou(c: int, k: int) -> Vector3:
	return PlanLac.place_de_peche(c, PlanLac.PECHE_PLACES[k])


## Le ponton sous ses pieds, ou -1.
func _ponton() -> int:
	var p := jeu.joueur.position
	for i in PlanLac.PECHE.size():
		var q := PlanLac.peche(i).affine_inverse() * p
		if q.x > -PlanLac.PECHE_DEMI - PROCHE and q.x < PlanLac.PECHE_DEMI + PlanLac.PECHE[i].y + PROCHE and q.z > -PlanLac.PECHE_ARRIERE - PROCHE and q.z < PlanLac.PECHE_AVANCE:
			return i
	return -1


func _prise(c: int, k: int) -> bool:
	var p := ou(c, k)
	for a: JoueurDistant in jeu.amis.values():
		if a.visible and Vector2(a.position.x - p.x, a.position.z - p.z).length() < 0.7:
			return true
	for id: int in jeu.rivage.gens:                        # il y va peut-être encore à pied
		var g: Dictionary = jeu.rivage.gens[id]
		if id != jeu.reseau.moi() and g["coin"] == c and g["place"] == k:
			return true
	return false


## La place libre la plus proche sur un ponton ; -1 s'il n'y en a plus.
func _plus_proche(c: int) -> int:
	var mieux := INF
	var choix := -1
	for k in PlanLac.PECHE_PLACES.size():
		var d := ou(c, k).distance_to(jeu.joueur.position)
		if d < mieux and not _prise(c, k):
			mieux = d
			choix = k
	return choix


## `partout` : même de loin (depuis le menu des interactions), au ponton le plus proche où il reste une place.
func jouer(partout := false) -> void:
	if occupe():
		if is_instance_valid(ecran) and not partout:       # la touche G sert aussi à pêcher
			ecran.action_principale()
		return
	var j := jeu.joueur
	if not j.libre or j.danse:
		return
	var c := _ponton()
	if c < 0 and not partout:
		return
	var ordre := range(PlanLac.PECHE.size())
	if c < 0:
		ordre.sort_custom(func(a: int, b: int) -> bool: return ou(a, 0).distance_to(j.position) < ou(b, 0).distance_to(j.position))
	else:
		ordre = [c]
	for i: int in ordre:
		var k := _plus_proche(i)
		if k >= 0:
			jeu.interface.proposer("")
			coin = i
			place = k
			var par := PackedVector3Array()
			if c < 0:                                          # par l'allée, puis droit sur le ponton
				par = jeu.lieu.itineraire(j.position, PlanLac.peche(i) * Vector3(PlanLac.PECHE_PLACES[k], PlanLac.ALLEE_H, -2.75))
			j.s_installer(ou(i, k), _angle(i), true, _vue(i, k), par)
			if partout and c < 0:
				jeu.interface.annoncer("En route vers %s." % (Poissons.COINS[i]["nom"] as String).to_lower())
			return
	jeu.interface.annoncer("Il n'y a plus de place sur ce ponton.")


static func _angle(c: int) -> float:
	return PlanLac.peche(c).basis.get_euler().y


## Deux joueurs partis vers la même place : le premier arrivé la garde ; à égalité, le plus ancien du salon.
func _ceder(delta: float) -> void:
	var j := jeu.joueur
	var ici := ou(coin, place)
	var arrive := Vector2(j.position.x - ici.x, j.position.z - ici.z).length() < 0.6
	var bouscule := false
	for id: int in jeu.amis:
		var a: JoueurDistant = jeu.amis[id]
		if a.visible and Vector2(a.position.x - ici.x, a.position.z - ici.z).length() < 0.6 and (not arrive or id < jeu.reseau.moi()):
			bouscule = true
	_gene = _gene + delta if bouscule and not lutte.en_cours() else 0.0
	if _gene < 0.4:
		return
	_gene = 0.0
	var k := _plus_proche(coin)
	if k < 0:
		quitter()
		jeu.interface.annoncer("Il n'y a plus de place sur ce ponton.")
		return
	place = k
	if j.assis:
		j.changer_de_place(ou(coin, k), _angle(coin), _vue(coin, k))
		_raconter()
	else:
		j.s_installer(ou(coin, k), _angle(coin), true, _vue(coin, k))


## Derrière lui, un peu à sa gauche : on voit le lac, sa ligne et la statue ; lui se tient dans la partie droite de l'écran.
func _vue(c: int, k: int) -> Dictionary:
	var g := jeu.joueur.grandeur
	var r := PlanLac.peche(c)
	var p := ou(c, k)
	var oeil := p - r.basis.z * (0.7 + 2.0 * g) + r.basis.x * 0.25 + Vector3(0, 0.55 + 1.30 * g, 0)
	return {"oeil": oeil, "cible": oeil + r.basis.z.rotated(Vector3.UP, deg_to_rad(14.0)) + Vector3(0, -0.17, 0)}


func _arriver() -> void:
	installe = true
	jeu.interface.a_table(true)
	jeu.interface.place_annonces = ANNONCES
	lutte.finir()
	pecheur = Pecheur.creer(jeu.joueur.perso, jeu.joueur.perso.geste, coin, CarnetDePeche.canne)
	pecheur.bruit = func(nom: String, volume: float) -> void: jeu.ambiance.bruit(nom, volume)
	jeu.lieu.add_child(pecheur)
	ecran = EcranPeche.creer(self)
	jeu.interface.accueillir(ecran)
	_raconter()
	if not CarnetDePeche.accueilli:
		CarnetDePeche.accueilli = true
		jeu.garder_bientot()
		var dit := "Prenez cette canne et dix appâts, je vous les prête de bon cœur. Lancez, attendez le « ! », et tirez dans le vert !"
		if coin == 0 and jeu.foule.pecheur:
			jeu.interface.bulle(jeu.foule.pecheur, dit, 2.05, 11.0)
		else:
			jeu.interface.noter("Barnabé", dit, Color("9fe8d0"))


func quitter() -> void:
	if not occupe():
		return
	coin = -1
	lutte.etape = Lutte.Etape.REPOS
	if is_instance_valid(ecran):
		ecran.queue_free()
	ecran = null
	if is_instance_valid(pecheur):
		pecheur.ranger()
	pecheur = null
	if installe:
		installe = false
		jeu.rivage.partir()
		jeu.interface.a_table(false)
		jeu.interface.place_annonces = Vector2(0.5, 84)
	var j := jeu.joueur
	if j.en_route():
		j.arreter_promenade()
	if j.assis:
		j.se_lever()


# --- La partie ----------------------------------------------------------------------------------------------------------------------------

## Le grand bouton, selon le moment.
func agir() -> void:
	if not installe:
		return
	var maintenant := Time.get_ticks_msec()
	match lutte.etape:
		Lutte.Etape.REPOS:
			lancer()
		Lutte.Etape.TOUCHE, Lutte.Etape.COMBAT:
			lutte.agir()
		Lutte.Etape.PRISE:                                     # les derniers coups de poignet ne relancent pas la ligne sans le vouloir
			if lutte.temps > 1.2 and maintenant - _appui > 600:
				relancer()
	_appui = maintenant


## Une prise vient d'être montrée : on repart aussitôt.
func relancer() -> void:
	if lutte.etape == Lutte.Etape.PRISE:
		lutte.finir()
		lancer()


func lancer() -> void:
	if CarnetDePeche.reste_appat() <= 0:
		_plus_d_appat()
		return
	@warning_ignore("integer_division")
	lutte.lancer(CarnetDePeche.qualites(), Poissons.tirer(coin, CarnetDePeche.appat % 3, CarnetDePeche.appat / 3, _alea))


## Barnabé ne laisse personne sans rien.
func _plus_d_appat() -> void:
	if CarnetDePeche.total_appats() == 0 and jeu.pieces < Cannes.PRIX_APPAT * Cannes.PAR and CarnetDePeche.panier == [0, 0, 0]:
		CarnetDePeche.recevoir_appats(0, POCHE)
		jeu.garder_bientot()
		jeu.interface.annoncer("Barnabé vous offre %d vers luisants." % POCHE)
		_rafraichir()
	else:
		jeu.interface.annoncer("Vous n'avez plus d'appâts : passez au comptoir.")
		ecran.ouvrir("comptoir")


## Le bouton du haut : ranger sa canne, ou laisser filer le poisson.
func arreter() -> void:
	if lutte.en_cours():
		lutte.relacher()
	else:
		quitter()


func changer_canne(i: int) -> void:
	if CarnetDePeche.a_la_canne(i) and not lutte.en_cours():
		CarnetDePeche.canne = i
		pecheur.prendre(i)
		jeu.garder_bientot()
		_raconter()
		_rafraichir()


func choisir_appat(i: int) -> void:
	if not lutte.en_cours() and CarnetDePeche.appats[i] > 0:
		CarnetDePeche.appat = i
		jeu.garder_bientot()
		_rafraichir()


func _rafraichir() -> void:
	if is_instance_valid(ecran):
		ecran.rafraichir()


## Dit aux autres où il en est.
func _raconter() -> void:
	if not installe:
		return
	var connu := lutte.etape in [Lutte.Etape.TOUCHE, Lutte.Etape.COMBAT, Lutte.Etape.PRISE, Lutte.Etape.PERDU]
	jeu.rivage.dire(coin, place, lutte.etape, lutte.espece if connu else -1, lutte.taille if connu else 0.0, CarnetDePeche.canne)


func _passe(e: int) -> void:
	if not installe or not is_instance_valid(pecheur):
		return
	pecheur.montrer(e, lutte.espece if e >= Lutte.Etape.ATTENTE else -1, lutte.taille)
	_raconter()
	match e:
		Lutte.Etape.LANCER:
			jeu.ambiance.bruit("fouet", -4.0)
		Lutte.Etape.TOUCHE:
			jeu.ambiance.bruit("mord")
			if OS.has_feature("mobile"):
				Input.vibrate_handheld(60 * Poissons.marques(lutte.espece))
		Lutte.Etape.PRISE:
			_prendre()
		Lutte.Etape.PERDU:
			_perdre()
	if is_instance_valid(ecran):
		ecran.passer(e)


func _tire(resultat: int, degats: int) -> void:
	if resultat != Lutte.Tir.RIEN:
		pecheur.tirer([0.35, 0.75, 1.0][resultat])
		jeu.ambiance.bruit("moulinet", -6.0)
	jeu.ambiance.bruit(["manque", "bien", "parfait", "manque"][resultat], -3.0)
	jeu.rivage.dire_coup(resultat)
	ecran.montrer_coup(resultat, degats)


func _decroche(reste: int) -> void:
	pecheur.secouer()
	ecran.perdre_hamecon(reste)


func _prendre() -> void:
	var e := lutte.espece
	var f := Poissons.TOUS[e]
	var r := CarnetDePeche.inscrire(e, lutte.taille)
	r["niveaux"] = CarnetDePeche.apprendre(f["exp"])
	r["butin"] = _butin(e)
	jeu.garder_bientot()
	jeu.ambiance.bruit("gain" if r["nouveau"] or r["record"] or e >= Poissons.VRAIS else "sortie_douce", -3.0)
	ecran.montrer_prise(e, lutte.taille, r)
	if r["niveaux"] > 0:
		jeu.interface.annoncer("Pêche : niveau %d !" % CarnetDePeche.niveau)


## Ce que contient un trésor.
func _butin(e: int) -> String:
	match e:
		Poissons.BOURSE:
			var n := _alea.randi_range(12, 30) * 10
			jeu.gagner(n)
			return "+ %d pièces" % n
		Poissons.COFFRET:
			var i := 6 + _alea.randi() % 3
			CarnetDePeche.recevoir_appats(i, 3)
			return "3 × %s" % Cannes.nom_appat(i % 3, 2)
		Poissons.PAPILLON:
			jeu.gagner(800)
			return "+ 800 pièces"
	return ""


func _perdre() -> void:
	CarnetDePeche.perdre_appat()
	jeu.garder_bientot()
	jeu.ambiance.bruit("manque", 0.0)


# --- Le comptoir de Barnabé -----------------------------------------------------------------------------------------------------------------

func acheter_appats(sorte: int) -> void:
	var prix := Cannes.PRIX_APPAT * Cannes.PAR
	if jeu.pieces >= prix:
		jeu.gagner(-prix)
		CarnetDePeche.recevoir_appats(sorte, Cannes.PAR)
		_servi()


func troquer_appats(sorte: int) -> void:
	if CarnetDePeche.payer(Cannes.TROC_APPAT):
		CarnetDePeche.recevoir_appats(3 + sorte, Cannes.PAR_TROC)
		_servi()


func prendre_canne(i: int) -> void:
	if CarnetDePeche.a_la_canne(i) or CarnetDePeche.manque_pour(i, jeu.pieces) != "":
		return
	var c := Cannes.CANNES[i]
	CarnetDePeche.payer(c["poissons"])
	jeu.gagner(-int(c["pieces"]))
	CarnetDePeche.cannes |= 1 << i
	changer_canne(i)
	jeu.interface.annoncer("%s : elle est à vous !" % c["nom"])
	jeu.ambiance.bruit("gain", -4.0)


func vendre(rang: int, combien: int) -> void:
	combien = mini(combien, CarnetDePeche.panier[rang])
	if combien > 0:
		CarnetDePeche.panier[rang] -= combien
		jeu.gagner(combien * Cannes.VENTE[rang])
		_servi()


func _servi() -> void:
	jeu.garder_bientot()
	jeu.ambiance.bruit("piece", -4.0)
	_rafraichir()


# --- Image par image ------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_vivre_barnabe(delta)
	for id: int in jeu.rivage.gens:                        # son personnage est arrivé après la nouvelle qu'il pêche
		if not _amis.has(id) and jeu.amis.has(id):
			_ami_bouge(id)
	var j := jeu.joueur
	if occupe():
		_ceder(delta)
	if occupe():
		if installe:
			if not j.a_table():
				quitter()
			else:
				lutte.avancer(minf(delta, 0.1))
				if lutte.etape == Lutte.Etape.PERDU and lutte.temps > REVOIR:
					lutte.finir()
		elif j.a_table():
			_arriver()
		elif not j.en_route():
			quitter()
		return
	_temps -= delta
	if _temps > 0.0:
		return
	_temps = 0.15
	var c := _ponton() if j.libre and j.danse == null and not j.assis and jeu.accueil == null else -1
	jeu.interface.proposer("Pêcher ici  (G)" if c >= 0 else "")
	_parole -= 0.15
	var b := jeu.foule.pecheur
	if c == 0 and b and _parole <= 0.0:
		_parole = 24.0
		jeu.interface.bulle(b, jeu.foule.phrase(b), 2.05, 7.0)


## Barnabé pêche pour de bon, à son rythme, sans jamais s'arrêter.
func _vivre_barnabe(delta: float) -> void:
	if not is_instance_valid(_barnabe):
		return
	_b_suite -= delta
	if _b_suite > 0.0:
		return
	match _barnabe.etape:
		Lutte.Etape.REPOS:
			_barnabe.montrer(Lutte.Etape.LANCER)
			_b_suite = Lutte.VOL
		Lutte.Etape.LANCER:
			_barnabe.montrer(Lutte.Etape.ATTENTE, _alea.randi() % 6, 30.0)
			_b_suite = _alea.randf_range(7.0, 15.0)
		Lutte.Etape.ATTENTE:
			_barnabe.montrer(Lutte.Etape.TOUCHE, _barnabe.espece, _barnabe.taille)
			_b_suite = 0.9
		Lutte.Etape.TOUCHE:
			_barnabe.montrer(Lutte.Etape.COMBAT, _barnabe.espece, _barnabe.taille)
			_b_coups = _alea.randi_range(3, 6)
			_b_suite = 1.0
		Lutte.Etape.COMBAT:
			_b_coups -= 1
			if _b_coups > 0:
				_barnabe.tirer(0.7)
				_b_suite = _alea.randf_range(0.8, 1.3)
			else:
				_barnabe.montrer(Lutte.Etape.PRISE, _barnabe.espece, _barnabe.taille)
				_b_suite = 5.0
		_:
			_barnabe.montrer(Lutte.Etape.REPOS)
			_b_suite = _alea.randf_range(2.0, 4.0)


# --- Les amis -------------------------------------------------------------------------------------------------------------------------------

func _bruit_a(nom: String, volume: float, p: Vector3) -> void:
	var d := p.distance_to(jeu.joueur.position)
	if d < 14.0:
		jeu.ambiance.bruit(nom, volume - 4.0 - d)


func _ami_bouge(id: int) -> void:
	if id == jeu.reseau.moi():
		return
	var a: JoueurDistant = jeu.amis.get(id)
	var p: Pecheur = _amis.get(id)
	if a == null or not jeu.rivage.gens.has(id):
		if is_instance_valid(p):
			p.ranger()
		_amis.erase(id)
		return
	var g: Dictionary = jeu.rivage.gens[id]
	if not is_instance_valid(p) or p.qui != a.perso:
		if is_instance_valid(p):
			p.queue_free()
		p = Pecheur.creer(a.perso, a.perso.geste, g["coin"], g["canne"])
		p.bruit = func(nom: String, volume: float) -> void: _bruit_a(nom, volume, a.position)
		jeu.lieu.add_child(p)
		_amis[id] = p
	p.prendre(g["canne"])
	p.montrer(g["etape"], g["espece"], g["taille"], clampf(jeu.reseau.heure() - g["quand"], 0.0, 30.0))


func _ami_tire(id: int, resultat: int) -> void:
	var p: Pecheur = _amis.get(id)
	if is_instance_valid(p) and resultat != Lutte.Tir.RIEN:
		p.tirer([0.35, 0.75, 1.0][resultat])


func _ami_prend(id: int, espece: int, taille: float) -> void:
	if id != jeu.reseau.moi() and jeu.amis.has(id):
		var dit: String = "a pêché : " + Poissons.TOUS[espece]["nom"]
		if espece < Poissons.VRAIS:
			dit += ", %s !" % Poissons.mesures(espece, taille)
		jeu.interface.noter(jeu.amis[id].pseudo, dit, Color("9fe8d0"))
