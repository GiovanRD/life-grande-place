class_name Joueur
extends Node3D
## Le joueur : déplacements, caméra par-dessus l'épaule (celle du visuel au départ), saut, gestes et promenades
## automatiques. Pas de moteur physique : le bord de la place et des cercles suffisent.

signal promenade_finie(nom: String)

const MARCHE := 1.9
const COURSE := 4.7
const ELAN_SAUT := 5.4
const GRAVITE := 18.0
const EPAULE := 0.31               # décalage de la caméra vers la droite
const HAUTEUR := 1.604             # point autour duquel tourne la caméra
const RECUL := 2.083
const TAILLE := 0.42

var perso: Personnage
var camera: Camera3D
var manche := Vector2.ZERO         # donné par l'interface
var libre := true                  # faux pendant le choix du personnage ou l'écriture d'un message
var foule: Foule
var lacet := deg_to_rad(Plan.CAMERA_LACET)
var tangage := deg_to_rad(Plan.CAMERA_TANGAGE)
var recul := RECUL
var assis := false

var _obstacles: Array[Vector3] = []        # x, z, rayon
var _vitesse := Vector2.ZERO
var _hauteur := 0.0
var _chute := 0.0
var _route := PackedVector3Array()
var _nom_route := ""
var _bloque := 0.0
var _recul_vu := RECUL
var _glisse := false
var _repos_souris := 9.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = Plan.CAMERA_CHAMP
	camera.near = 0.08
	camera.far = 400.0
	camera.top_level = true
	add_child(camera)
	_relever_obstacles()
	replacer()


## Change de membre de LIFE sans bouger de place.
func incarner(id: String) -> void:
	var angle := PI + lacet
	if perso:
		angle = perso.rotation.y
		perso.free()
	perso = Personnage.creer(id)
	add_child(perso)
	perso.rotation.y = angle


## Retour au point et à la vue du visuel.
func replacer() -> void:
	position = Plan.JOUEUR_DEPART
	lacet = deg_to_rad(Plan.CAMERA_LACET)
	tangage = deg_to_rad(Plan.CAMERA_TANGAGE)
	recul = RECUL
	_recul_vu = RECUL
	_vitesse = Vector2.ZERO
	if perso:
		perso.rotation.y = PI + lacet
		perso.replacer()
	placer_camera()


func _relever_obstacles() -> void:
	_obstacles.append(Vector3(0, 0, Plan.FONTAINE_MARCHE + 0.55))
	for l in Plan.LAMPES:
		_obstacles.append(Vector3(l.x, l.y, 0.42))
	for b in Plan.BANCS:
		var le_long := Vector2(cos(deg_to_rad(b.z)), -sin(deg_to_rad(b.z)))
		for k: float in [-0.75, 0.0, 0.75]:
			_obstacles.append(Vector3(b.x + le_long.x * k, b.y + le_long.y * k, 0.45))
	for m: Array in Plan.MASSIFS:
		var a := deg_to_rad(m[4])
		var le_long := Vector2(cos(a), -sin(a))
		var n := maxi(1, int(ceil(m[2] / m[3])))
		for k in n * 2 + 1:
			var d: float = lerpf(-1.0, 1.0, k / (n * 2.0)) * maxf(m[2] - m[3] * 0.8, 0.0)
			_obstacles.append(Vector3(m[0] + le_long.x * d, m[1] + le_long.y * d, m[3] + 0.1))
	for a in Plan.ARBRES:
		_obstacles.append(Vector3(a.x, a.y, 0.6 * a.z))


# --- Commandes ----------------------------------------------------------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if not libre or e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventScreenDrag:
		_tourner_vue((e as InputEventScreenDrag).relative * 0.0052)
	elif e is InputEventMouseButton:
		var m := e as InputEventMouseButton
		if m.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_glisse = m.pressed
		elif m.pressed and m.button_index == MOUSE_BUTTON_WHEEL_UP:
			recul = maxf(recul - 0.25, 1.5)
		elif m.pressed and m.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			recul = minf(recul + 0.25, 6.0)
	elif e is InputEventMouseMotion and _glisse:
		_tourner_vue((e as InputEventMouseMotion).relative * 0.0042)
	elif e is InputEventMagnifyGesture:
		recul = clampf(recul / (e as InputEventMagnifyGesture).factor, 1.5, 6.0)
	elif e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_SPACE:
		sauter()


func _tourner_vue(d: Vector2) -> void:
	lacet = wrapf(lacet - d.x, -PI, PI)
	tangage = clampf(tangage - d.y, deg_to_rad(-50), deg_to_rad(38))
	_repos_souris = 0.0


func _touches() -> Vector2:
	var v := Vector2.ZERO
	for t: Array in [[KEY_W, Vector2.DOWN], [KEY_UP, Vector2.DOWN], [KEY_S, Vector2.UP], [KEY_DOWN, Vector2.UP], [KEY_A, Vector2.LEFT], [KEY_LEFT, Vector2.LEFT], [KEY_D, Vector2.RIGHT], [KEY_RIGHT, Vector2.RIGHT]]:
		if Input.is_physical_key_pressed(t[0]):
			v += t[1]
	return v.limit_length(1.0)      # y positif : vers l'avant


func sauter() -> void:
	if _hauteur <= 0.0 and libre:
		se_lever()
		_chute = ELAN_SAUT
		_hauteur = 0.001
		perso.sauter()


## Joue une émotion ou une danse.
func faire(geste: String, duree := 0.0) -> void:
	arreter_promenade()
	se_lever()
	perso.geste.jouer(geste, duree)


func se_lever() -> void:
	if assis:
		assis = false
		var devant := Vector3(sin(perso.rotation.y), 0, cos(perso.rotation.y))
		position += devant * 0.75
		perso.geste.arreter()


## S'asseoir sur le banc le plus proche ; renvoie faux s'il n'y a pas de place à portée.
func s_asseoir(portee := 2.4) -> bool:
	var choix := Vector3.ZERO
	var angle := 0.0
	for b in Plan.BANCS:
		var base := Basis(Vector3.UP, deg_to_rad(b.z))
		for x: float in [-0.5, 0.0, 0.5]:
			var p := Vector3(b.x, 0, b.y) + base * Vector3(x, 0, 0.10)
			var d := Vector2(p.x - position.x, p.z - position.z).length()
			if d < portee and (foule == null or foule.proche(p, 0.5) == null):
				portee = d
				choix = p
				angle = deg_to_rad(b.z)
	if choix == Vector3.ZERO:
		return false
	arreter_promenade()
	position = choix
	perso.rotation.y = angle
	perso.replacer()
	perso.geste.jouer("assis")
	assis = true
	return true


# --- Promenades ------------------------------------------------------------------------------------------------------------------

## Marche tout seul le long de ces points ; un geste du manche l'arrête.
func promener(points: PackedVector3Array, nom: String) -> void:
	se_lever()
	perso.geste.arreter()
	_route = PackedVector3Array()
	var de := position
	for p in points:
		_route.append_array(contourner(de, p))
		de = p
	_nom_route = nom
	_bloque = 0.0


func arreter_promenade() -> void:
	_route = PackedVector3Array()
	_nom_route = ""


func en_promenade() -> bool:
	return not _route.is_empty()


## Chemin de `a` à `b` qui fait le tour de la fontaine si elle est sur la route.
static func contourner(a: Vector3, b: Vector3) -> PackedVector3Array:
	var r := PackedVector3Array()
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, p, q).length() < 7.4:
		var a0 := p.angle()
		var ecart := wrapf(q.angle() - a0, -PI, PI)
		var n := int(absf(ecart) / 0.3)
		for k in range(1, n):
			var d := Vector2.from_angle(a0 + ecart * k / n) * 8.4
			r.append(Vector3(d.x, 0, d.y))
	r.append(b)
	return r


# --- Marche -----------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if perso == null:
		return
	delta = minf(delta, 0.05)
	_repos_souris += delta
	var v := Vector2.ZERO
	var courir := false
	if libre:
		var touches := _touches()
		v = touches if touches != Vector2.ZERO else manche
		courir = Input.is_physical_key_pressed(KEY_SHIFT) or (touches == Vector2.ZERO and manche.length() > 0.92)
	var but := Vector2.ZERO
	if v != Vector2.ZERO:
		arreter_promenade()
		se_lever()
		perso.geste.arreter()
		var avant := Vector2(-sin(lacet), -cos(lacet))
		var droite := Vector2(cos(lacet), -sin(lacet))
		but = (avant * v.y + droite * v.x) * (COURSE if courir else MARCHE)
	elif not _route.is_empty():
		but = _suivre_route(delta)
	_vitesse = _vitesse.lerp(but, 1.0 - exp(-delta * (11.0 if but != Vector2.ZERO else 14.0)))
	if not assis:
		position = _pousser(position + Vector3(_vitesse.x, 0, _vitesse.y) * delta)
	if _vitesse.length() > 0.2:
		perso.rotation.y = lerp_angle(perso.rotation.y, atan2(_vitesse.x, _vitesse.y), 1.0 - exp(-delta * 10.0))
		if _repos_souris > 1.2:
			# La caméra se replace doucement derrière le marcheur.
			var derriere := atan2(-_vitesse.x, -_vitesse.y)
			var ecart := wrapf(derriere - lacet, -PI, PI)
			if absf(ecart) < 2.4:
				lacet = wrapf(lacet + ecart * (1.0 - exp(-delta * (1.6 if en_promenade() else 0.7))), -PI, PI)
	elif perso.geste.geste == "toupie":
		perso.rotation.y += delta * 6.5
	elif perso.geste.geste == "valse":
		perso.rotation.y += delta * 1.3
	perso.avancer_a(_vitesse.length())
	if _hauteur > 0.0 or _chute > 0.0:
		_hauteur += _chute * delta
		_chute -= GRAVITE * delta
		if _hauteur <= 0.0:
			_hauteur = 0.0
			_chute = 0.0
	perso.position.y = _hauteur
	perso.ombre_au_sol(_hauteur)
	if libre:
		placer_camera(delta)


func _suivre_route(delta: float) -> Vector2:
	var d := Vector2(_route[0].x - position.x, _route[0].z - position.z)
	_bloque = _bloque + delta if _vitesse.length() < 0.35 else 0.0
	if d.length() < 0.55 or _bloque > 1.6:
		_bloque = 0.0
		_route.remove_at(0)
		if _route.is_empty():
			var nom := _nom_route
			_nom_route = ""
			promenade_finie.emit(nom)
			return Vector2.ZERO
		return _vitesse
	return d.normalized() * MARCHE


## Repousse le joueur hors des obstacles et des habitants, et le garde sur la place.
func _pousser(p: Vector3) -> Vector3:
	var q := Vector2(p.x, p.z)
	for tour in 2:
		for o in _obstacles:
			var d := q - Vector2(o.x, o.y)
			var r := o.z + TAILLE * 0.8
			if d.length_squared() < r * r:
				q = Vector2(o.x, o.y) + (d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN) * r
		if foule:
			for h in foule.habitants:
				var d := q - Vector2(h.position.x, h.position.z)
				var r := h.rayon + 0.25
				if d.length_squared() < r * r and d.length_squared() > 0.0001:
					q = Vector2(h.position.x, h.position.z) + d.normalized() * r
	var rz := (Plan.BORD_Z_PALAIS if q.y < 0.0 else Plan.BORD_Z_JARDIN) - 1.0
	var n := Vector2(q.x / (Plan.BORD_X - 1.0), q.y / rz)
	if n.length() > 1.0:
		n = n.normalized()
		q = Vector2(n.x * (Plan.BORD_X - 1.0), n.y * rz)
	return Vector3(q.x, 0, q.y)


# --- Caméra ----------------------------------------------------------------------------------------------------------------------

func placer_camera(delta := 1.0) -> void:
	var b := Basis.from_euler(Vector3(tangage, lacet, 0))
	var pivot := position + Vector3(0, HAUTEUR + _hauteur * 0.6 - (0.35 if assis else 0.0), 0)
	var voulu := recul
	for k in range(4, 13):      # on s'arrête avant d'entrer dans la fontaine, dans le sol ou hors de la place
		var d := recul * k / 12.0
		if _gene(pivot + b * Vector3(EPAULE, 0, d)):
			voulu = maxf(recul * (k - 1) / 12.0, 0.7)
			break
	_recul_vu = lerpf(_recul_vu, voulu, 1.0 - exp(-delta * (18.0 if voulu < _recul_vu else 5.0)))
	camera.global_transform = Transform3D(b, pivot + b * Vector3(EPAULE, 0, _recul_vu))


func _gene(p: Vector3) -> bool:
	if p.y < 0.28:
		return true
	if p.y < 1.9 and Vector2(p.x, p.z).length() < Plan.FONTAINE_BASSIN + 0.5:
		return true
	return not Plan.dans_la_place(Vector2(p.x, p.z), -0.4)
