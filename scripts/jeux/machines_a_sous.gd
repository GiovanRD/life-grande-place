class_name MachinesASous
extends Node
## Les machines à sous du casino : trois rouleaux, une seule ligne, chacun joue pour soi. Les symboles et les gains sont
## dans Regles ; les rouleaux de Casino tournent vraiment, l'écran ne montre que la mise et le tableau des gains.

signal fini(gain: int, symboles: Array)

const MISES: Array[int] = [10, 20, 50, 100, 200, 500]
const DUREES: Array[float] = [1.35, 1.95, 2.60]

var au: AuCasino
var tourne := false

var _i := -1
var _mise := 0
var _t := 0.0
var _de := Vector3.ZERO
var _vers := Vector3.ZERO
var _arrets := Vector3.ZERO
var _poses := 0
var _crans := 0
var _alea := RandomNumberGenerator.new()
var _fete := 0.0


func _ready() -> void:
	_alea.randomize()


## Quelqu'un joue déjà devant celle-ci.
func prise(i: int) -> bool:
	var m := PlanCasino.MACHINES[i]
	var p := Vector3(m.x, 0, m.y) + Vector3(sin(deg_to_rad(m.z)), 0, cos(deg_to_rad(m.z))) * 0.9
	return au.jeu.foule.proche(p, 0.7) != null or au.jeu.amis.values().any(func(a: JoueurDistant) -> bool: return a.visible and a.position.distance_to(p) < 0.7)


func ouvrir(i: int) -> EcranJeu:
	_i = i
	var arret: Vector3 = casino_matiere().get_shader_parameter("arret")
	_arrets = Vector3(fposmod(arret.x, 24.0), fposmod(arret.y, 24.0), fposmod(arret.z, 24.0))
	return EcranJeu.creer(au, "machine")


## On s'en va : si les rouleaux tournent encore, le résultat compte quand même.
func fermer() -> void:
	if tourne:
		_t = 99.0
		_finir()
	if _i >= 0:
		casino_matiere().set_shader_parameter("fete", 0.0)
	_i = -1


func casino_matiere() -> ShaderMaterial:
	return au.casino.rouleaux[_i]


## Abaisse le levier. Faux si l'on n'a pas de quoi.
func lancer(mise: int) -> bool:
	if tourne or _i < 0 or mise not in MISES:
		return false
	if au.jeu.disponible() < mise:
		au.jeu.interface.annoncer("Il vous faut %s pièces. Les papillons d'or en donnent !" % DessinsJeu.somme(mise))
		return false
	_mise = mise
	au.jeu.gagner(-mise)
	tourne = true
	_t = 0.0
	_poses = 0
	_de = _arrets
	for k in 3:
		var but := _alea.randi_range(0, 23)
		_vers[k] = but
		_de[k] = but + 24.0 * (2 + k) + fposmod(_arrets[k] - but, 24.0)
	casino_matiere().set_shader_parameter("fete", 0.0)
	au.jeu.ambiance.bruit("levier")
	return true


func symboles() -> Array:
	return [Regles.BANDE[int(_vers.x)], Regles.BANDE[int(_vers.y)], Regles.BANDE[int(_vers.z)]]


func _process(delta: float) -> void:
	if _i < 0:
		return
	if _fete > 0.0:
		_fete -= delta
		if _fete <= 0.0:
			casino_matiere().set_shader_parameter("fete", 0.0)
	if not tourne:
		return
	_t += delta
	var arret := Vector3.ZERO
	var vite := Vector3.ZERO
	for k in 3:
		var u := clampf(_t / DUREES[k], 0.0, 1.0)
		var f := pow(1.0 - u, 1.7)
		arret[k] = lerpf(_vers[k], _de[k], f)
		vite[k] = (_de[k] - _vers[k]) * 1.7 * pow(1.0 - u, 0.7) / DUREES[k]
		if u >= 1.0 and _poses == k:
			_poses += 1
			au.jeu.ambiance.bruit("rouleau")
	casino_matiere().set_shader_parameter("arret", arret)
	casino_matiere().set_shader_parameter("vitesse", vite)
	var cran := int(arret.z * 0.5)
	if cran != _crans:
		_crans = cran
		au.jeu.ambiance.bruit("tic", -14.0)
	if _poses == 3:
		_finir()


func _finir() -> void:
	tourne = false
	_arrets = _vers
	casino_matiere().set_shader_parameter("arret", _vers)
	casino_matiere().set_shader_parameter("vitesse", Vector3.ZERO)
	var gain := int(_mise * Regles.rapport_machine(symboles()) + 0.001)
	if gain > 0:
		au.jeu.gagner(gain)
		au.jeu.ambiance.bruit("gain" if gain > _mise else "jeton")
		if gain > _mise:
			_fete = 2.4
			casino_matiere().set_shader_parameter("fete", 1.0)
	fini.emit(gain, symboles())
