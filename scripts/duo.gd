class_name Duo
extends Node3D
## Une danse à deux en cours : amène les deux partenaires face à face, leur donne à chaque image l'attitude écrite par
## Choregraphie, puis les salue à la fin. Quand le joueur en est, elle mène aussi sa caméra, qui tourne autour d'eux.
##
## Un danseur (Joueur, JoueurDistant ou Habitant) sait dire : corps_danse(), geste_danse(), marcher_danse(vitesse).

signal finie
signal commencee

enum Etape {APPROCHE, DANSE, FIN}

const APPROCHE := 1.7                    # secondes pour se placer
const TOUR := 0.30                       # radians par seconde : la caméra autour du couple

var meneur: Node3D
var suivante: Node3D
var choreo: Choregraphie
var etape := Etape.APPROCHE
var temps := -APPROCHE                   # secondes depuis le premier temps de la valse
var horloge := Callable()                # en réseau : l'heure de la danse, la même pour tous
var numero := 0                          # en réseau : pour s'y retrouver
var recule := 1.0                        # molette : plus près ou plus loin
var approche := APPROCHE                 # secondes pour rejoindre la piste

var _lieu: Lieu
var _arret := 0.0
var _depuis := 0.0
var _pm := Pose.new()
var _ps := Pose.new()
var _residu: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]          # ce qui restait à marcher au premier temps
var _angle := 0.0
var _hausse := 0.0
var _rayon_vu := 3.4
var _vue_t := 0.0
var _vue_de := Transform3D.IDENTITY
var _vise := Vector3.ZERO
var _saute := 0
var _parti := false


## `lacet` : vers où regarde le meneur au départ. `place` : rayon libre autour du centre. `approche_` : secondes pour y
## aller. Avant cela (temps plus petit), ils finissent leurs gestes : l'un invite, l'autre accepte.
static func creer(lieu_: Lieu, m: Node3D, s: Node3D, centre: Vector3, lacet: float, graine: int, place := 2.6, approche_ := APPROCHE) -> Duo:
	var d := Duo.new()
	d.name = "Duo"
	d._lieu = lieu_
	d.meneur = m
	d.suivante = s
	d.choreo = Choregraphie.new(graine, place, 0.47)
	d.approche = approche_
	d.temps = -approche_
	d.position = centre
	d.rotation.y = lacet
	d.process_priority = -1                                                 # avant les caméras
	return d


func danseurs() -> Array[Node3D]:
	return [meneur, suivante]


## Où en est la valse, en temps de musique.
func battement() -> float:
	return temps / Ambiance.TEMPS


func _process(delta: float) -> void:
	if not is_instance_valid(meneur) or not is_instance_valid(suivante):
		_finir()
		return
	delta = minf(delta, 0.1)
	var avant := temps
	temps = float(horloge.call()) if horloge.is_valid() else temps + delta
	if etape == Etape.APPROCHE:
		if temps < 0.0:
			if temps > -approche:
				if not _parti:
					_parti = true
					for d in danseurs():
						(d.call("geste_danse") as Geste).arreter()
				_approcher(delta)
			return
		etape = Etape.DANSE
		for k in 2:
			var d := danseurs()[k]
			d.call("marcher_danse", 0.0)
			_residu[k] = (d.position - _but(k)).limit_length(3.0)
		commencee.emit()
	if etape == Etape.DANSE:
		# Loin du regard, les couples d'habitants se calculent moins souvent.
		if not _sous_les_yeux():
			_saute = (_saute + 1) % 3
			if _saute != 0:
				return
		choreo.attitudes(battement(), _os(meneur), _os(suivante), _pm, _ps)
	else:
		_depuis += temps - avant
		if _depuis > Choregraphie.FIN:
			_finir()
			return
		choreo.attitudes_fin(_arret / Ambiance.TEMPS, _depuis, _os(meneur), _os(suivante), _pm, _ps)
	_porter(meneur, _pm, 0)
	_porter(suivante, _ps, 1)


func _sous_les_yeux() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return true
	var d := global_position + Vector3.UP - cam.global_position
	return d.length() < 14.0 and (d.length() < 4.5 or d.dot(-cam.global_basis.z) > 0.0)


static func _os(d: Node3D) -> Ossature:
	return (d.call("geste_danse") as Geste).os


## Où se place chacun avant le premier temps (dans le repère du lieu).
func _but(k: int) -> Vector3:
	var z := -choreo.ecart * 0.5 if k == 0 else choreo.ecart * 0.5 + 0.52
	return transform * Vector3(0, 0, z)


func _approcher(delta: float) -> void:
	for k in 2:
		var d := danseurs()[k]
		var corps: Node3D = d.call("corps_danse")
		var v := _but(k) - d.position
		v.y = 0.0
		var loin := v.length()
		var allure := minf(loin / maxf(-temps - 0.25, 0.12), 2.6)
		if loin > 0.03:
			d.position += v.limit_length(allure * delta)
		if _lieu:
			d.position.y = _lieu.sol(Vector2(d.position.x, d.position.z))
		var vers := atan2(v.x, v.z) if loin > 0.45 else rotation.y + PI * k
		corps.rotation.y = lerp_angle(corps.rotation.y, vers, 1.0 - exp(-delta * 7.0))
		d.call("marcher_danse", allure if loin > 0.12 else 0.0)


## Donne sa pose à un danseur : le nœud se place sous le bassin, la pose est traduite dans son repère.
func _porter(d: Node3D, p: Pose, k: int) -> void:
	var tour := atan2(p.b_bassin.z.x, p.b_bassin.z.z)
	var reste := _residu[k] * (1.0 - smoothstep(0.0, 0.8, temps)) if etape == Etape.DANSE else Vector3.ZERO
	var place := Vector3(p.bassin.x, 0, p.bassin.z)
	d.position = transform * place + Vector3(reste.x, 0, reste.z)
	d.position.y = position.y
	(d.call("corps_danse") as Node3D).rotation.y = rotation.y + tour
	p.deplacer(Transform3D(Basis(Vector3.UP, tour), place).affine_inverse())
	(d.call("geste_danse") as Geste).mener(p)


# --- Arrêt ------------------------------------------------------------------------------------------------------------------------

## Arrête la danse, à tout moment : ils finissent leur geste et se saluent. `quand` : heure de la danse (réseau).
func arreter(quand := INF) -> void:
	if etape == Etape.FIN:
		return
	if etape == Etape.APPROCHE:
		_finir()
		return
	_arret = clampf(quand, 0.0, temps)
	_depuis = temps - _arret
	etape = Etape.FIN


## Un des danseurs s'en va d'un coup (il a quitté le jeu).
func abandonner() -> void:
	_finir()


func _finir() -> void:
	if is_queued_for_deletion():
		return
	for d in danseurs():
		if is_instance_valid(d):
			(d.call("geste_danse") as Geste).arreter()
	set_process(false)
	finie.emit()
	queue_free()


# --- Caméra -------------------------------------------------------------------------------------------------------------------------

## Le joueur peut pousser la caméra d'un côté ou de l'autre ; elle reprend ensuite sa ronde.
func tourner_vue(d: Vector2) -> void:
	_angle -= d.x
	_hausse = clampf(_hausse + d.y * 1.3, -0.75, 1.3)


## La caméra danse autour du couple : elle tourne, monte et descend avec la musique, et s'approche pour les renversés.
## Pendant la révérence, elle revient derrière `qui` (le joueur), qu'on retrouve de dos.
func cadrer(camera: Camera3D, delta: float, qui: Node3D) -> void:
	var m := (meneur.global_position + suivante.global_position) * 0.5
	if _vue_t == 0.0:
		_vue_de = camera.global_transform
		_vise = m
		var ici := camera.global_position - m
		_angle = atan2(ici.x, ici.z)                                          # on part de là où l'on regardait
	_vue_t += delta
	var b := maxf(battement(), 0.0)
	var pres := choreo.intensite(b) if etape == Etape.DANSE else 0.0
	_vise = _vise.lerp(m, 1.0 - exp(-delta * 4.0))
	if etape == Etape.FIN:
		var dos := qui.global_position - m
		_angle = lerp_angle(_angle, atan2(dos.x, dos.z) + 0.42, 1.0 - exp(-delta * 1.7))
	else:
		_angle += delta * TOUR * (1.0 + 0.45 * sin(b * TAU / 24.0)) * (1.0 - 0.7 * pres)
	_hausse = lerpf(_hausse, 0.0, 1.0 - exp(-delta * 0.25))
	var rayon := (3.0 + 0.5 * sin(b * TAU / 48.0) - 0.6 * pres) * recule
	var haut := 0.36 + 0.34 * sin(b * TAU / 36.0 + 0.8) + 0.05 * sin(b * TAU / 3.0) - 0.35 * pres + _hausse
	var but := _vise + Vector3(0, 1.06 - 0.12 * pres, 0)
	var dir := Vector3(sin(_angle), 0, cos(_angle))
	if _lieu:                                                               # contourne ce qui bouche la vue
		for k in 8:
			if not _lieu.gene(but + dir * rayon + Vector3(0, haut, 0)):
				break
			rayon *= 0.88
			haut += 0.10
	_rayon_vu = lerpf(_rayon_vu, rayon, 1.0 - exp(-delta * 3.0))
	_haut_vu = lerpf(_haut_vu, haut, 1.0 - exp(-delta * 4.0))
	var t := Transform3D(Basis.IDENTITY, but + dir * _rayon_vu + Vector3(0, _haut_vu, 0)).looking_at(but, Vector3.UP)
	var f := smoothstep(0.0, 1.9, _vue_t)
	camera.global_transform = _vue_de.interpolate_with(t, f) if f < 1.0 else t

var _haut_vu := 0.4
