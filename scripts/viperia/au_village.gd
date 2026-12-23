class_name AuVillage
extends Node
## Le joueur à Psykoria : Ajjumma lui propose un bol. Il réchauffe, et il lève n'importe quel sort du chaudron.

const PROCHE := 2.3

var jeu: Jeu
var ecran: Control                         # jamais ouvert : on ne s'installe pas, on mange debout ou sur un tabouret

var _temps := 0.0
var _attente := 0.0


static func creer(j: Jeu) -> AuVillage:
	var a := AuVillage.new()
	a.jeu = j
	return a


func partir() -> void:
	jeu.interface.proposer("")


func quitter() -> void:
	pass


func occupe() -> bool:
	return false


func _pres() -> bool:
	var j := jeu.joueur
	var c := PlanPsykoria._de_la_cantine(Vector2(0, 0.7))
	return j.libre and j.danse == null and not j.en_route() and jeu.accueil == null and Vector2(j.position.x, j.position.z).distance_to(c) < PROCHE


func _process(delta: float) -> void:
	_attente -= delta
	_temps -= delta
	if _temps > 0.0:
		return
	_temps = 0.15
	jeu.interface.proposer("Prendre un bol chez Ajjumma  (G)" if _attente <= 0.0 and _pres() else "")


func jouer(_partout := false) -> void:
	if _attente > 0.0 or not _pres():
		return
	_attente = 6.0
	jeu.interface.proposer("")
	var qui: Array = jeu.foule.habitants.filter(func(h: Habitant) -> bool: return h.nom == "Ajjumma")
	var ensorcele := not jeu.marmite.sort_de(jeu.reseau.moi()).is_empty()
	if ensorcele:
		jeu.marmite.demander("guerir")
	if not qui.is_empty():
		jeu._faire_dire(qui[0], "Avale ça. Voilà, tu te ressembles à nouveau !" if ensorcele else jeu.foule.phrase(qui[0]), "saluer")
	jeu.ambiance.bruit("glou", -4.0)
	jeu.interface.annoncer("Le bouillon d'Ajjumma lève tous les sorts." if ensorcele else "Un bol bien chaud. Ça va tout de suite mieux.")
