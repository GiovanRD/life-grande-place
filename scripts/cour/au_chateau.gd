class_name AuChateau
extends Node
## Le joueur au Château LIFE : qui est sur le trône ? La couronne descend alors sur sa tête et la cour s'incline.
##
## Rien à envoyer aux amis : chacun voit déjà qui est assis, et où. Tous voient donc le même sacre.

const PROCHE := 3.4                        # à quelle distance du trône on propose d'y monter
const PERSONNE := -1
const MOI := 0

var jeu: Jeu
var qui := PERSONNE                        # sur le trône : moi, un ami (son numéro) ou personne

var _temps := 0.0


static func creer(j: Jeu) -> AuChateau:
	var a := AuChateau.new()
	a.jeu = j
	return a


func _ready() -> void:
	(jeu.lieu as Chateau).tete_du_trone = _sur_la_tete


func partir() -> void:
	jeu.interface.proposer("")


func quitter() -> void:
	pass


## On reste libre de ses mouvements, même assis sur le trône.
func occupe() -> bool:
	return false


## Va s'asseoir sur le trône ; `partout` : même s'il est loin (depuis le menu).
func jouer(partout := false) -> void:
	if qui == MOI or (not partout and jeu.joueur.position.distance_to(_trone()) > PROCHE):
		return
	if jeu.joueur.danse or not jeu.joueur.s_asseoir(6.0, (jeu.lieu as Chateau).trone):
		jeu.interface.annoncer("Le trône est déjà pris." if qui == PERSONNE else "%s est déjà sur le trône." % _nom())


static func _trone() -> Vector3:
	return Vector3(PlanChateau.TRONE.x, PlanChateau.ESTRADE_H, PlanChateau.TRONE.y)


func _process(delta: float) -> void:
	_temps -= delta
	if _temps > 0.0:
		return
	_temps = 0.15
	var avant := qui
	qui = _regarder()
	if qui != avant and qui != PERSONNE:
		jeu.interface.annoncer("Longue vie à %s !" % _nom())
		jeu.ambiance.bruit("sacre")
		jeu.foule.honorer(_trone())
	var j := jeu.joueur
	var pres := qui == PERSONNE and j.libre and j.danse == null and not j.assis and not j.en_route() and jeu.accueil == null and j.position.distance_to(_trone()) < PROCHE
	jeu.interface.proposer("Monter sur le trône  (G)" if pres else "")


func _regarder() -> int:
	if jeu.joueur.assis and jeu.joueur.position.distance_to(_trone()) < 0.9:
		return MOI
	for a: JoueurDistant in jeu.amis.values():
		if a.visible and a.danse == null and a.est_assis() and a.position.distance_to(_trone()) < 0.9:
			return a.id
	return PERSONNE


func _nom() -> String:
	return jeu.pseudo if qui == MOI else (jeu.amis[qui] as JoueurDistant).pseudo


## Où poser la couronne ; à l'origine : personne n'est sur le trône.
func _sur_la_tete() -> Transform3D:
	var p: Personnage = null
	if qui == MOI:
		p = jeu.joueur.perso
	elif jeu.amis.has(qui):
		p = (jeu.amis[qui] as JoueurDistant).perso
	return p.haut_de_la_tete() if p else Transform3D.IDENTITY
