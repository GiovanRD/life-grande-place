class_name AuTheatre
extends Node
## Le joueur au Théâtre des Ailes : lui propose l'instrument le plus proche, l'y conduit, ouvre l'écran pour jouer et fait
## vivre l'orchestre. Jeu le crée en arrivant au théâtre et le retire en partant. Les règles sont dans Concert.

const PROCHE := 1.55                       # à quelle distance d'un musicien on propose de prendre sa place

var jeu: Jeu
var orchestre: Orchestre
var ecran: EcranConcert
var instrument := -1                       # celui qu'on tient, ou vers lequel on va
var installe := false
var du_public := false                     # la caméra est dans les gradins

var _choix := -1
var _temps := 0.0
var _demande := 0.0                        # secondes d'attente de la réponse de l'hôte


static func creer(j: Jeu) -> AuTheatre:
	var a := AuTheatre.new()
	a.jeu = j
	return a


func _ready() -> void:
	orchestre = Orchestre.creer(jeu)
	add_child(orchestre)
	jeu.concert.change.connect(_change)
	jeu.concert.refus.connect(_refuse)
	jeu.reseau.non.connect(_non)


## On s'en va : on pose l'instrument.
func partir() -> void:
	quitter(false)
	orchestre.partir()
	jeu.interface.proposer("")
	jeu.concert.change.disconnect(_change)
	jeu.concert.refus.disconnect(_refuse)
	jeu.reseau.non.disconnect(_non)


func occupe() -> bool:
	return instrument >= 0


func _process(delta: float) -> void:
	var j := jeu.joueur
	if occupe():
		_demande = maxf(_demande - delta, 0.0)
		if installe:
			if not j.a_table():
				quitter()
		elif j.a_table():
			_arriver()
		elif not j.en_route():
			quitter()
		return
	_temps -= delta
	if _temps > 0.0:
		return
	_temps = 0.15
	_choix = _le_plus_proche() if j.libre and j.danse == null and not j.assis and jeu.accueil == null else -1
	jeu.interface.proposer("Jouer %s  (G)" % Instruments.TOUS[_choix]["du"] if _choix >= 0 else "")


func _le_plus_proche() -> int:
	var mieux := PROCHE
	var r := -1
	for i in Instruments.TOUS.size():
		if libre(i):
			var d := Instruments.pose(i).origin.distance_to(jeu.joueur.position)
			if d < mieux:
				mieux = d
				r = i
	return r


## Personne ne joue de cet instrument, sinon un habitant qui cédera sa place.
func libre(i: int) -> bool:
	return jeu.concert.etat["places"][i] in [0, jeu.reseau.moi()]


# --- Prendre un instrument, le poser ------------------------------------------------------------------------------------------------------

## Le joueur accepte ce qu'on lui propose.
func jouer() -> void:
	if not occupe() and _choix >= 0 and jeu.joueur.libre and jeu.joueur.danse == null:
		aller_a(_choix)


func aller_a(i: int) -> void:
	quitter()
	if not libre(i):
		jeu.interface.annoncer("Quelqu'un joue déjà %s." % Instruments.TOUS[i]["du"])
		return
	jeu.interface.proposer("")
	instrument = i
	_demande = 4.0
	jeu.concert.demander("prendre", [i])                         # le musicien se lève pendant qu'on arrive
	if instrument != i:                                          # refusé
		return
	var t := Instruments.pose(i)
	var par := PackedVector3Array()
	var ici := PlanTheatre.vers_scene(Vector2(jeu.joueur.position.x, jeu.joueur.position.z))
	var place: Vector3 = Instruments.TOUS[i]["place"]
	if ici.distance_to(Vector2(place.x, place.y)) > 1.0:
		var points: Array = Instruments.TOUS[i]["chemin"]
		var de := 0
		for k in points.size():                                      # on prend le chemin là où l'on est
			if ici.distance_to(points[k]) < ici.distance_to(points[de]):
				de = k
		for p: Vector2 in points.slice(de):
			par.append(Instruments.sur_scene(Vector3(p.x, p.y, 0)).origin)
	jeu.joueur.s_installer(t.origin, Instruments.lacet(t), true, _vue(), par)


## La caméra : derrière le musicien, ou depuis les gradins.
func _vue() -> Dictionary:
	if du_public:
		return {"oeil": PlanTheatre.en_scene(Vector3(-0.6, 3.1, 9.4)), "cible": PlanTheatre.en_scene(Vector3(1.35, 2.25, 0.0))}
	var t := Instruments.pose(instrument)
	return {"oeil": t * (Instruments.TOUS[instrument]["oeil"] as Vector3), "cible": t * (Instruments.TOUS[instrument]["cible"] as Vector3)}


func changer_de_vue() -> void:
	if installe:
		du_public = not du_public
		jeu.joueur.changer_de_vue(_vue())


func _arriver() -> void:
	installe = true
	du_public = false
	orchestre.pret = true
	jeu.interface.a_table(true)
	ecran = EcranConcert.creer(self)
	jeu.interface.accueillir(ecran)
	if jeu.concert.mon_instrument() != instrument and _demande <= 0.0:
		_demande = 4.0
		jeu.concert.demander("prendre", [instrument])


## Pose l'instrument et rend la main au joueur ; il s'écarte pour que l'habitant reprenne sa place.
func quitter(s_ecarter := true) -> void:
	if not occupe():
		return
	var a_rendre := jeu.concert.mon_instrument() >= 0 or _demande > 0.0      # même si l'hôte n'a pas encore répondu
	var points: Array = Instruments.TOUS[instrument]["chemin"]
	instrument = -1                                             # d'abord : la réponse ne doit pas nous rasseoir
	_demande = 0.0
	var etait_la := installe
	orchestre.pret = false
	orchestre.partition = null
	if a_rendre:
		jeu.concert.demander("poser")
	if installe:
		installe = false
		jeu.interface.a_table(false)
		if is_instance_valid(ecran):
			ecran.queue_free()
		ecran = null
	jeu.joueur.arreter_promenade()
	jeu.joueur.se_lever()
	if etait_la and s_ecarter:
		var retour := PackedVector3Array()                      # par où l'on est venu, jusqu'au bout : le musicien reprend sa place
		for k in range(maxi(points.size() - 2, 0), -1, -1):
			retour.append(Instruments.sur_scene(Vector3(points[k].x, points[k].y, 0)).origin)
		jeu.joueur.promener(retour, "")


func _change() -> void:
	if not occupe():
		return
	var i := jeu.concert.mon_instrument()
	if i == instrument:
		_demande = 0.0
	elif i < 0 and _demande <= 0.0:                               # le salon s'est ouvert ou fermé : on redemande sa place
		_demande = 4.0
		jeu.concert.demander.call_deferred("prendre", [instrument])


func _refuse(pourquoi: String) -> void:
	if occupe():
		_demande = 0.0
		jeu.interface.annoncer(pourquoi)
		quitter()


func _non(pourquoi: String, _montant: int) -> void:
	_refuse(pourquoi)
