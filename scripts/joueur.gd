class_name Joueur
extends Node3D
## Le joueur : déplacements, caméra par-dessus l'épaule (celle du visuel au départ), saut, gestes et promenades
## automatiques. Pas de moteur physique : le lieu dit où est le sol et ce qui arrête les pas.
##
## Le personnage reste toujours de dos : il ne s'écarte jamais de plus de ECART_MAX de la direction de la caméra. Vers
## l'arrière il recule, et quand il doit se tourner (saluer, promenade), c'est la caméra qui passe derrière lui.

signal promenade_finie(nom: String)
signal danse_quittee                # le joueur bouge pendant une danse à deux : il veut l'arrêter

const MARCHE := 1.9
const COURSE := 4.7
const RECULONS := 1.15
const ELAN_SAUT := 5.4
const GRAVITE := 18.0
const ECART_MAX := 1.05            # radians (60°)
const EPAULE := 0.31               # décalage de la caméra vers la droite
const HAUTEUR := 1.604             # point autour duquel tourne la caméra
const RECUL := 2.083
const TAILLE := 0.34

var perso: Personnage
var camera: Camera3D
var lieu: Lieu
var manche := Vector2.ZERO         # donné par l'interface
var libre := true                  # faux pendant le choix du personnage ou l'écriture d'un message
var foule: Foule
var danse: Duo                     # une danse à deux mène le corps et la caméra
var autres := {}                   # les autres joueurs du salon : numéro -> JoueurDistant
var vitesse_vue := 0.0             # celle de ses pas (négative : il recule), pour ses amis
var lacet := 0.0
var tangage := 0.0
var recul := RECUL
var assis := false
var debout := false                # installé sans siège : une borne de l'arcade, un ponton de pêche
var vue := {}                      # à une borne : « oeil » et « cible » de la caméra (« fixe » : on ne regarde pas autour)

var grandeur := 1.0                # d'une potion de Vipéria (voir Envoutement) : la caméra suit
var abaisse := 0.0                 # la même : de combien la caméra descend pour une petite bête (m)
var vole := false                  # la même : il peut battre des ailes en l'air
var folie := 0.0                   # la même : ses pas ne vont plus où il veut (0 à 1)
var pesanteur := 1.0               # la même : il retombe plus ou moins vite

var _vitesse := Vector2.ZERO
var _hauteur := 0.0
var _chute := 0.0
var _route := PackedVector3Array()
var _nom_route := ""
var _bloque := 0.0
var _recul_vu := RECUL
var _pivot_y := 0.0
var _suit_saut := 0.6              # part du saut que suit la caméra : presque tout quand on vole
var _glisse := false
var _repos_souris := 9.0
var _cap := 0.0                    # direction imposée au corps…
var _cap_reste := 0.0              # … pendant encore ce temps
var _pivote := 0.0
var _lache := false                # les touches ont été relâchées depuis le début de la danse
var _a_siege := false              # il va s'asseoir : une fois devant, il se tourne puis prend place
var _siege := Vector3.ZERO
var _siege_lacet := 0.0
var _sortie := 0.75                # en se levant : de combien il avance (négatif : il recule, une table est devant lui)
var _regard := Vector2.ZERO        # à une table, le joueur peut regarder un peu autour
var _decalage := Vector3.ZERO      # en se levant, le corps rejoint sa place en douceur
var _raccord := 1.0                # la caméra rejoint sa place derrière le joueur (1 : elle y est)
var _raccord_de := Transform3D.IDENTITY
var _raccord_duree := 1.0
var _raccord_attente := 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = Plan.CAMERA_CHAMP
	camera.near = 0.08
	camera.far = 420.0
	camera.top_level = true
	add_child(camera)


## Change de membre de LIFE sans bouger de place.
func incarner(id: String) -> void:
	var angle := PI + lacet
	if perso:
		angle = perso.rotation.y
		perso.free()
	perso = Personnage.creer(id)
	add_child(perso)
	perso.porter(Vitrine.porte)
	perso.rotation.y = angle


## Retour au point et à la vue d'arrivée du lieu ; `de` : l'endroit d'où l'on vient, si l'on en ressort par sa porte.
func replacer(de := "") -> void:
	position = lieu.depart
	lacet = lieu.lacet
	if lieu.arrivees.has(de):
		var a: Vector3 = lieu.arrivees[de]
		position = Vector3(a.x, lieu.sol(Vector2(a.x, a.y)), a.y)
		lacet = deg_to_rad(a.z)
	tangage = lieu.tangage
	camera.fov = lieu.champ
	recul = RECUL
	_recul_vu = RECUL
	_vitesse = Vector2.ZERO
	_cap_reste = 0.0
	_raccord = 1.0
	_pivot_y = position.y
	arreter_promenade()
	if perso:
		perso.rotation.y = PI + lacet
		perso.replacer()
	placer_camera()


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
		elif danse and m.pressed and m.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			danse.recule = clampf(danse.recule + (0.08 if m.button_index == MOUSE_BUTTON_WHEEL_DOWN else -0.08), 0.75, 1.7)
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
	if danse:
		danse.tourner_vue(d)
		return
	if assis and vue.has("fixe"):
		return
	if assis and not vue.is_empty():
		_regard = (_regard - d).clamp(Vector2(-0.8, -0.40), Vector2(0.8, 0.60))
		return
	lacet = wrapf(lacet - d.x, -PI, PI)
	tangage = clampf(tangage - d.y, deg_to_rad(-50), deg_to_rad(38))
	_repos_souris = 0.0
	_cap_reste = 0.0


func _touches() -> Vector2:
	var v := Vector2.ZERO
	for t: Array in [[KEY_W, Vector2.DOWN], [KEY_UP, Vector2.DOWN], [KEY_S, Vector2.UP], [KEY_DOWN, Vector2.UP], [KEY_A, Vector2.LEFT], [KEY_LEFT, Vector2.LEFT], [KEY_D, Vector2.RIGHT], [KEY_RIGHT, Vector2.RIGHT]]:
		if Input.is_physical_key_pressed(t[0]):
			v += t[1]
	return v.limit_length(1.0)      # y positif : vers l'avant


## Ce que demande le joueur, au clavier ou au manche.
func commande() -> Vector2:
	if not libre or a_table():
		return Vector2.ZERO
	var touches := _touches()
	var v := touches if touches != Vector2.ZERO else manche
	return v.rotated(folie * 1.5 * sin(Time.get_ticks_msec() * 0.0024)) if folie > 0.0 else v


func sauter() -> void:
	if danse:
		if libre:
			danse_quittee.emit()
		return
	if vole and _hauteur > 0.0 and libre:
		if _hauteur < 5.0:
			_chute = 2.6
		return
	if _hauteur <= 0.0 and libre and not a_table():
		se_lever()
		_chute = ELAN_SAUT
		_hauteur = 0.001
		perso.sauter()


## Joue une émotion ou une danse.
func faire(geste: String, duree := 0.0) -> void:
	if danse or a_table():
		return
	arreter_promenade()
	se_lever()
	if geste == "":
		perso.geste.arreter()
	else:
		perso.geste.jouer(geste, duree)


## Se tourner vers un point : la caméra passe derrière.
func regarder(p: Vector3, duree := 1.6) -> void:
	var d := p - position
	if Vector2(d.x, d.z).length_squared() > 0.0001:
		_cap = atan2(d.x, d.z)
		_cap_reste = duree


func se_lever() -> void:
	_a_siege = false
	if assis:
		assis = false
		var devant := Vector3(sin(_siege_lacet), 0, cos(_siege_lacet))
		var q := lieu.pousser(Vector2(position.x, position.z) + Vector2(devant.x, devant.z) * _sortie, TAILLE)
		var avant := position
		position = Vector3(q.x, lieu.sol(q), q.y)
		_decalage = avant - position
		perso.geste.arreter()
		if not vue.is_empty():
			raccorder(camera.global_transform, 0.9)
	vue = {}
	debout = false
	_sortie = 0.75


# --- Installé quelque part (voir AuArcade, AuBord) -------------------------------------------------------------------------------------------

## Installé devant une borne, à un instrument ou au bord de l'eau : il ne se déplace plus, jusqu'à ce qu'il se lève.
## (La vue du trône est « libre » : on repart en marchant.)
func a_table() -> bool:
	return assis and not vue.is_empty() and not vue.has("libre")


## Regarde la même place d'un autre endroit.
func changer_de_vue(camera_: Dictionary) -> void:
	vue = camera_
	_regard = Vector2.ZERO
	raccorder(camera.global_transform, 1.2)


## Il y va, encore debout.
func en_route() -> bool:
	return _a_siege


## Va s'installer en `p`, tourné vers `angle`. Il arrive par derrière : la table est devant. `par` : points où passer avant.
func s_installer(p: Vector3, angle: float, sans_siege: bool, camera_: Dictionary, par := PackedVector3Array()) -> void:
	se_lever()
	promener(par + PackedVector3Array([p - Vector3(sin(angle), 0, cos(angle)) * (0.06 if sans_siege else 0.85)]), "")
	_siege = p
	_siege_lacet = angle
	_a_siege = true
	debout = sans_siege
	vue = camera_
	_sortie = -0.10 if sans_siege else -0.85


## Une autre chaise de la même table : la sienne vient d'être prise.
func changer_de_place(p: Vector3, angle: float, camera_: Dictionary) -> void:
	_siege = p
	_siege_lacet = angle
	vue = camera_
	lacet = wrapf(angle - PI, -PI, PI)
	raccorder(camera.global_transform, 0.8)


func _vue_de_table() -> Transform3D:
	var oeil: Vector3 = vue["oeil"]
	var b := Basis.looking_at((vue["cible"] as Vector3) - oeil)
	return Transform3D(Basis(Vector3.UP, _regard.x) * b * Basis(Vector3.RIGHT, _regard.y), oeil)


## S'asseoir sur le siège libre le plus proche : il s'en approche, se tourne et prend place. Faux s'il n'y en a pas.
## `lequel` : ce siège-là, où que l'on soit.
func s_asseoir(portee := 6.0, lequel := -1) -> bool:
	var trouve := -1
	var choix := Vector3.ZERO
	var angle := 0.0
	for i in lieu.bancs.size():
		if lequel >= 0 and i != lequel:
			continue
		var b := lieu.bancs[i]
		var base := Basis(Vector3.UP, deg_to_rad(b.z))
		for x: float in ([0.0] if lieu.seuls.has(i) else [-0.5, 0.0, 0.5]):
			var p := Vector3(b.x, b.w, b.y) + base * Vector3(x, 0, 0.10)
			var d := Vector2(p.x - position.x, p.z - position.z).length() if lequel < 0 else 0.0
			if d < portee and (foule == null or foule.proche(p, 0.5) == null) and not autres.values().any(func(a: JoueurDistant) -> bool: return a.visible and a.position.distance_to(p) < 0.5):
				portee = d
				choix = p
				angle = deg_to_rad(b.z)
				trouve = i
	if trouve < 0:
		return false
	se_lever()
	promener(PackedVector3Array([choix + Vector3(sin(angle), 0, cos(angle)) * 0.7]), "")
	_siege = choix
	_siege_lacet = angle
	_a_siege = true
	vue = lieu.vues_des_sieges.get(trouve, {})
	return true


func _prendre_place() -> void:
	arreter_promenade()
	_a_siege = false
	assis = true
	_vitesse = Vector2.ZERO
	_repos_souris = 9.0
	if debout:
		perso.geste.arreter()
	else:
		perso.geste.jouer("assis")
	if not vue.is_empty():
		lacet = wrapf(_siege_lacet - PI, -PI, PI)
		tangage = -0.06
		_regard = Vector2.ZERO
		raccorder(camera.global_transform, 1.1)


# --- Danse à deux (voir Duo) --------------------------------------------------------------------------------------------------------

func commencer_danse(d: Duo) -> void:
	arreter_promenade()
	se_lever()
	danse = d
	_lache = false
	_cap_reste = 0.0                           # sinon, après la révérence, il finirait de se tourner
	_vitesse = Vector2.ZERO
	_hauteur = 0.0
	_chute = 0.0
	_decalage = Vector3.ZERO
	perso.position = Vector3.ZERO
	perso.ombre_au_sol(0.0)
	d.finie.connect(_fin_de_danse)


## La danse est finie : on se retrouve derrière lui, face à sa partenaire.
func _fin_de_danse() -> void:
	danse = null
	lacet = wrapf(perso.rotation.y - PI, -PI, PI)
	tangage = -0.06
	recul = RECUL
	_recul_vu = RECUL
	_pivot_y = position.y
	_repos_souris = 9.0
	raccorder(camera.global_transform, 1.1)


func corps_danse() -> Node3D:
	return perso


func geste_danse() -> Geste:
	return perso.geste


func marcher_danse(vitesse: float) -> void:
	perso.avancer_a(vitesse)


# --- Promenades ------------------------------------------------------------------------------------------------------------------

## Marche tout seul le long de ces points ; un geste du manche l'arrête.
func promener(points: PackedVector3Array, nom: String) -> void:
	if danse:
		return
	se_lever()
	perso.geste.arreter()
	_route = PackedVector3Array()
	var de := position
	for p in points:
		_route.append_array(lieu.itineraire(de, p))
		de = p
	_nom_route = nom
	_bloque = 0.0


func arreter_promenade() -> void:
	_a_siege = false
	_route = PackedVector3Array()
	_nom_route = ""


func en_promenade() -> bool:
	return not _route.is_empty()


# --- Marche -----------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if perso == null or lieu == null:
		return
	delta = minf(delta, 0.05)
	_repos_souris += delta
	if danse:
		if commande() == Vector2.ZERO:
			_lache = true
		elif _lache and danse.etape != Duo.Etape.FIN:
			_lache = false
			danse_quittee.emit()
		if danse:
			danse.cadrer(camera, delta, self)
			_degager_la_vue()
		return
	var v := commande()
	var courir := Input.is_physical_key_pressed(KEY_SHIFT) or (manche.length() > 0.92 and v == manche)
	var devant := PI + lacet
	var corps := perso.rotation.y
	var but := Vector2.ZERO
	var sens := 1.0
	var tenu := false                       # une direction est imposée : la caméra doit suivre
	if v != Vector2.ZERO:
		arreter_promenade()
		se_lever()
		perso.geste.arreter()
		_cap_reste = 0.0
		var a := atan2(v.x, v.y)            # 0 : tout droit ; positif : à droite
		var arriere := absf(a) > 1.92
		var allure := RECULONS if arriere else (COURSE if courir else MARCHE)
		var avant := Vector2(-sin(lacet), -cos(lacet))
		var droite := Vector2(cos(lacet), -sin(lacet))
		but = (avant * v.y + droite * v.x) * allure
		if arriere:
			sens = -1.0
			a = wrapf(a + PI, -PI, PI)
		corps = devant - clampf(a, -ECART_MAX, ECART_MAX)
		if not arriere and _repos_souris > 0.25:       # la caméra accompagne le virage
			lacet = wrapf(lacet - sin(a) * v.length() * (1.9 if courir else 1.35) * delta, -PI, PI)
	elif not _route.is_empty():
		but = _suivre_route(delta)
		if but != Vector2.ZERO:
			corps = atan2(but.x, but.y)
			tenu = true
			if absf(wrapf(corps - perso.rotation.y, -PI, PI)) > 1.2:     # on se tourne avant de partir
				but *= 0.15
	elif _a_siege:                             # devant le siège : on se tourne, puis on s'assoit
		corps = _siege_lacet
		tenu = true
		if absf(wrapf(perso.rotation.y - corps, -PI, PI)) < 0.35:
			_prendre_place()
	elif _cap_reste > 0.0:
		_cap_reste -= delta
		corps = _cap
		tenu = true
	elif assis:
		tenu = true
	if tenu:
		var retard := wrapf(corps - devant, -PI, PI)
		var pas := retard * (1.0 - exp(-delta * (3.0 if not _route.is_empty() else 2.0)))
		if absf(retard) > ECART_MAX:
			pas = signf(retard) * maxf(absf(pas), minf(4.2 * delta, absf(retard) - ECART_MAX))
		elif assis or (_route.is_empty() and absf(retard) < ECART_MAX * 0.72) or _repos_souris < 1.0:
			pas = 0.0
		lacet = wrapf(lacet + pas, -PI, PI)
		devant = PI + lacet
	_decalage *= exp(-delta * 6.0)
	if assis:
		position = position.lerp(_siege, 1.0 - exp(-delta * 5.0))
		perso.rotation.y = lerp_angle(perso.rotation.y, _siege_lacet, 1.0 - exp(-delta * 5.0))
	else:
		var avant_ := perso.rotation.y
		var voulu := lerp_angle(avant_, corps, 1.0 - exp(-delta * 10.0))
		var ecart := clampf(wrapf(voulu - devant, -PI, PI), -ECART_MAX, ECART_MAX)
		perso.rotation.y = devant + ecart
		_pivote = lerpf(_pivote, absf(wrapf(perso.rotation.y - avant_, -PI, PI)) / maxf(delta, 0.001), 1.0 - exp(-delta * 8.0))
	_vitesse = _vitesse.lerp(but, 1.0 - exp(-delta * (11.0 if but != Vector2.ZERO else 14.0)))
	if not assis:
		var q := _pousser(Vector2(position.x, position.z) + _vitesse * delta)
		position = Vector3(q.x, lieu.sol(q), q.y)
	var allure_vue := _vitesse.length()
	if allure_vue < 0.15 and _pivote > 1.1 and perso.geste.geste == "":
		allure_vue = 0.75                       # il piétine pour se tourner, au lieu de glisser
	vitesse_vue = allure_vue * sens
	perso.avancer_a(vitesse_vue)
	if _hauteur > 0.0 or _chute > 0.0:
		_hauteur += _chute * delta
		_chute -= GRAVITE * pesanteur * delta
		if _hauteur <= 0.0:
			_hauteur = 0.0
			_chute = 0.0
	perso.position = Vector3(0, _hauteur, 0) + _decalage
	perso.ombre_au_sol(_hauteur)
	if libre:
		placer_camera(delta)
		_degager_la_vue()


func _suivre_route(delta: float) -> Vector2:
	var d := Vector2(_route[0].x - position.x, _route[0].z - position.z)
	_bloque = _bloque + delta if _vitesse.length() < 0.12 else 0.0
	if _a_siege and _route.size() <= 2 and Vector2(_siege.x - position.x, _siege.z - position.z).length() < (0.30 if debout else 1.15):
		_route = PackedVector3Array()
		return Vector2.ZERO
	if d.length() < 0.55 or _bloque > 2.2:
		_bloque = 0.0
		_route.remove_at(0)
		if _route.is_empty():
			var nom := _nom_route
			_nom_route = ""
			promenade_finie.emit(nom)
			return Vector2.ZERO
		return _vitesse
	return d.normalized() * MARCHE


## Repousse le joueur hors des obstacles et des habitants, et le garde dans le lieu.
## Il heurte quelqu'un (`d` : de cette personne à lui, `r` : la distance à garder) : il glisse sur le côté au lieu de buter.
func _contourner(q: Vector2, d: Vector2, r: float) -> Vector2:
	var n := d.normalized()
	var cote := Vector2(-n.y, n.x)
	if (q - Vector2(position.x, position.z)).dot(cote) < -0.0001:
		cote = -cote
	var entre := r - d.length()
	return q + n * entre + cote * minf(entre, 0.06) * 0.8


func _pousser(q: Vector2) -> Vector2:
	if foule:
		for h in foule.habitants:
			var d := q - Vector2(h.position.x, h.position.z)
			var r := h.rayon + 0.25
			if d.length_squared() < r * r and d.length_squared() > 0.0001:
				q = _contourner(q, d, r)
	for a: JoueurDistant in autres.values():
		var d := q - Vector2(a.position.x, a.position.z)
		if a.visible and d.length_squared() < 0.36 and d.length_squared() > 0.0001:
			q = _contourner(q, d, 0.6)
	return lieu.pousser(q, TAILLE)


# --- Caméra ----------------------------------------------------------------------------------------------------------------------

func placer_camera(delta := 1.0) -> void:
	var b := Basis.from_euler(Vector3(tangage - 0.20 * abaisse, lacet, 0))
	_suit_saut = lerpf(_suit_saut, 0.6 if pesanteur >= 1.0 else 0.96, 1.0 - exp(-delta * 2.5))
	_pivot_y = lerpf(_pivot_y, position.y, 1.0 - exp(-delta * 12.0))
	var pivot := Vector3(position.x + _decalage.x, _pivot_y + HAUTEUR * grandeur + _hauteur * _suit_saut - abaisse - (0.35 * grandeur if assis else 0.0), position.z + _decalage.z)
	var loin := recul * lerpf(0.30, 1.0, grandeur) if grandeur < 1.0 else recul * grandeur
	var epaule := EPAULE * grandeur
	var voulu := loin
	for k in range(4, 13):      # on s'arrête avant d'entrer dans un mur, dans le sol ou hors du lieu
		var d := loin * k / 12.0
		if lieu.gene(pivot + b * Vector3(epaule, 0, d)) and grandeur >= 1.0:
			voulu = maxf(loin * (k - 1) / 12.0, 0.7)
			break
	_recul_vu = lerpf(_recul_vu, voulu, 1.0 - exp(-delta * (18.0 if voulu < _recul_vu else 5.0)))
	var t := Transform3D(b, pivot + b * Vector3(epaule, 0, _recul_vu)) if not assis or vue.is_empty() else _vue_de_table()
	if _raccord < 1.0:
		_raccord_attente = 0.0 if commande() != Vector2.ZERO else _raccord_attente - delta
		if _raccord_attente <= 0.0:
			_raccord = minf(_raccord + delta / _raccord_duree, 1.0)
		t = _raccord_de.interpolate_with(t, smoothstep(0.0, 1.0, _raccord))
	camera.global_transform = t


## La caméra part de `de`, y reste `attente` secondes, puis vient se placer derrière le joueur.
func raccorder(de: Transform3D, duree: float, attente := 0.0) -> void:
	_raccord = 0.0
	_raccord_de = de
	_raccord_duree = duree
	_raccord_attente = attente
	camera.global_transform = de


## Hauteur du saut en cours.
func hauteur() -> float:
	return _hauteur


## Les gens trop près de la caméra, ou entre elle et les danseurs, s'effacent un instant.
func _degager_la_vue() -> void:
	var c := camera.global_position
	var oeil := Vector2(c.x, c.z)
	var vers := Vector2.ZERO
	if danse:
		vers = Vector2(danse.global_position.x, danse.global_position.z) - oeil
	var tous: Array[Node3D] = []
	tous.assign(foule.habitants if foule else [])
	tous.append_array(autres.values())
	for h in tous:
		if absf(h.global_position.y + 1.0 - c.y) > 2.0:
			continue
		var d := Vector2(h.global_position.x, h.global_position.z) - oeil
		var bouche := d.length_squared() < 0.6
		if danse and not bouche and h not in danse.danseurs():
			var t := d.dot(vers) / maxf(vers.length_squared(), 0.01)
			bouche = t > 0.0 and t < 0.86 and (d - vers * t).length() < 0.35 + 0.45 * t
		if bouche:
			h.call("cacher")


## À quel point le personnage montre son dos : 0 juste derrière lui, PI s'il fait face à la caméra.
func ecart_de_dos() -> float:
	return absf(wrapf(perso.rotation.y - PI - lacet, -PI, PI))
