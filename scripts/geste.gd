class_name Geste
extends SkeletonModifier3D
## Joue les gestes et les danses d'un personnage, par-dessus son animation. Trois sources :
##   - des mouvements enregistrés (saluer, applaudir, parler, s'asseoir…), joués par son AnimationPlayer ;
##   - des attitudes calculées (voir Attitudes), traduites pour son squelette par Ossature ;
##   - une danse à deux, menée par Duo.

## Émotions proposées au joueur : nom affiché, durée en secondes.
const EMOTIONS := {"saluer": ["Saluer", 3.0], "applaudir": ["Applaudir", 4.5], "hourra": ["Hourra", 3.1], "reverence": ["Révérence", 3.0], "coeur": ["Cœur", 4.0], "reflechir": ["Réfléchir", 5.0]}
## Danses en solo : elles durent jusqu'au prochain pas.
const DANSES := {"valse": ["Valse", 0.0], "papillon": ["Papillon", 0.0], "balancier": ["Balancier", 0.0], "disco": ["Disco", 0.0], "toupie": ["Toupie", 0.0], "vague": ["Vague", 0.0]}
const ENREGISTRES: Array[String] = ["saluer", "applaudir", "parler", "ecouter", "assis"]
const BIBLIOTHEQUE := "vie"

var geste := ""
var temps := 0.0
var dame := false
var os: Ossature
var anime: AnimationPlayer

var _pose := Pose.new()
var _avant := Pose.new()             # l'attitude qu'on quitte
var _fondu := 1.0
var _force := 0.0
var _fin := 0.0
var _depart := 0.0                   # temps de la musique au début du geste
var _menee := false


static func installer(s: Skeleton3D, lecteur: AnimationPlayer, est_dame: bool) -> Geste:
	var g := Geste.new()
	g.name = "Geste"
	g.os = Ossature.lire(s)
	g.anime = lecteur
	g.dame = est_dame
	g.os.dame = est_dame
	g.active = false
	s.add_child(g)
	return g


static func existe(nom: String) -> bool:
	return nom in ENREGISTRES or nom in Attitudes.CONNUES


## Commence un geste ; `duree` 0 : jusqu'à arreter().
func jouer(nom: String, duree := 0.0) -> void:
	if not existe(nom) or _menee:
		return
	_quitter()
	geste = nom
	temps = 0.0
	_fin = duree
	if nom in ENREGISTRES:
		var clip := BIBLIOTHEQUE + "/" + nom
		if anime.has_animation(clip):
			anime.speed_scale = 1.0
			anime.play(clip, 0.35)
			if anime.get_animation(clip).loop_mode == Animation.LOOP_NONE:
				_fin = anime.get_animation(clip).length - 0.3
	else:
		_depart = Ambiance.battement
	active = true


func arreter() -> void:
	geste = ""
	_menee = false


## Un mouvement enregistré est en cours : l'animation de marche ou de repos attend.
func enregistre() -> bool:
	return geste in ENREGISTRES


## Danse à deux : Duo donne l'attitude à chaque image.
func mener(p: Pose) -> void:
	if not _menee:
		_quitter()
		_menee = true
	geste = "duo"
	_pose.copier(p)
	active = true


func mene() -> bool:
	return _menee


## Garde l'attitude en cours pour s'y fondre depuis la suivante.
func _quitter() -> void:
	if _force > 0.02 and geste not in ENREGISTRES:
		_avant.copier(_pose)
		_fondu = 0.0
	else:
		_fondu = 1.0


func _process_modification_with_delta(delta: float) -> void:
	temps += delta
	if geste != "" and _fin > 0.0 and temps > _fin and not _menee:
		geste = ""
	var calcule := geste != "" and geste not in ENREGISTRES
	_force = move_toward(_force, 1.0 if calcule else 0.0, delta * 3.2)
	if _force <= 0.0:
		if geste == "":
			set_deferred("active", false)
		return
	if calcule and not _menee:
		Attitudes.remplir(geste, temps, Ambiance.battement - floorf(_depart / 6.0) * 6.0, os.epaules / 1.40, dame, _pose)
	if _fondu < 1.0:
		_fondu = minf(_fondu + delta * 2.2, 1.0)
		os.appliquer(_melange.copier(_avant).melanger(_pose, _fondu), smoothstep(0.0, 1.0, _force))
	else:
		os.appliquer(_pose, smoothstep(0.0, 1.0, _force))

var _melange := Pose.new()
