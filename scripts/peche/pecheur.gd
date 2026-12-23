class_name Pecheur
extends Node3D
## Ce que l'on voit d'une personne qui pêche : sa canne qui plie, la ligne, le flotteur, l'ombre du poisson, les éclaboussures,
## la prise au bout du fil, et ses gestes. Sert au joueur, à ses amis et au pêcheur du lac. Les règles sont dans Lutte ; ici, on
## suit seulement l'étape qu'on nous donne (`montrer`). Se pose dans le lieu ; `qui` est le corps qui tient la canne (il regarde
## vers +Z).

const LONG := 2.45                         # la canne, en mètres
const G := Pose.GAUCHE
const D := Pose.DROITE
const JET := Vector3(1.55, 0, 5.4)         # où tombe le flotteur, vu du pêcheur
const AU_SEC := 0.55                       # secondes pour que la prise sorte de l'eau

var qui: Node3D
var geste: Geste
var coin := 0
var etape := Lutte.Etape.REPOS
var temps := 0.0
var espece := -1
var taille := 0.0                          # de la prise, en cm
var irise := false                         # une prise rare : des ronds arc-en-ciel
var bruit := Callable()                    # (nom, volume) : pour celui qui joue, ou de près
var tension := 0.0                         # 0 à 1 : combien le poisson tire

var _alea := RandomNumberGenerator.new()
var _t := 0.0
var _canne: MeshInstance3D
var _bois: ShaderMaterial
var _ligne: MeshInstance3D
var _fil: ShaderMaterial
var _flotteur: MeshInstance3D
var _ombre: MeshInstance3D
var _gouttes: CPUParticles3D
var _prise: MeshInstance3D
var _appat: MeshInstance3D
var _ondes: Array[MeshInstance3D] = []
var _age: Array[float] = []
var _quelle := 0
var _pose := Pose.new()
var _dir := Vector3(0.2, 0.6, 0.7)         # de la canne, dans le repère du corps
var _main := Vector3(-0.10, 1.0, 0.30)
var _buste := Vector2.ZERO                 # lacet, penché en avant
var _bas := 0.0
var _gauche := 1.0                         # la main gauche tient la canne (1) ou présente la prise (0)
var _courbe := Vector2.ZERO
var _eau := Vector3.ZERO                   # où la ligne entre dans l'eau (monde)
var _but := Vector3.ZERO
var _coup := 0.0                           # il vient de tirer
var _change := 0.0
var _onde_dans := 0.0
var _sorti := false
var _lache := false
var _bout := Vector3.ZERO

static var _mailles := {}


static func creer(corps: Node3D, sa_geste: Geste, le_coin: int, canne := 0) -> Pecheur:
	var p := Pecheur.new()
	p.qui = corps
	p.geste = sa_geste
	p.coin = le_coin
	p._monter()
	p.prendre(canne)
	return p


func _monter() -> void:
	_alea.randomize()
	_bois = Lieu._shader("canne", {"longueur": LONG})
	_canne = _objet(_maille("canne"), _bois)
	_fil = Lieu._shader("fil", {})
	_ligne = _objet(_maille("fil"), _fil)
	_ligne.extra_cull_margin = 30.0
	_ligne.layers = Lieu.COUCHE_SANS_REFLET
	_flotteur = _maille_peinte("flotteur")
	_appat = _maille_peinte("appat")
	_ombre = _objet(_maille("carre"), Lieu._shader("ombre_poisson", {"decalage": _alea.randf() * 9.0}))
	_ombre.layers = Lieu.COUCHE_SANS_REFLET
	for k in 4:
		var o := _objet(_maille("carre"), Lieu._shader("onde", {}))
		o.layers = Lieu.COUCHE_SANS_REFLET
		o.visible = false
		_ondes.append(o)
		_age.append(2.0)
	_gouttes = CPUParticles3D.new()
	_gouttes.emitting = false
	_gouttes.one_shot = true
	_gouttes.explosiveness = 0.92
	_gouttes.amount = 16
	_gouttes.lifetime = 0.75
	_gouttes.direction = Vector3.UP
	_gouttes.spread = 32.0
	_gouttes.initial_velocity_min = 1.3
	_gouttes.initial_velocity_max = 3.0
	_gouttes.gravity = Vector3(0, -7.5, 0)
	_gouttes.scale_amount_min = 0.5
	_gouttes.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.055)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.86, 0.92, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_fog = true
	q.material = m
	_gouttes.mesh = q
	add_child(_gouttes)
	montrer(Lutte.Etape.REPOS)


func _objet(maille: Mesh, mat: Material) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = maille
	o.material_override = mat
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	return o


func _maille_peinte(nom: String) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/poisson.gdshader")
	return _objet(_maille(nom), mat)


## Change de canne.
func prendre(i: int) -> void:
	var c := Cannes.CANNES[i]
	_bois.set_shader_parameter("bois", c["teinte"])
	_bois.set_shader_parameter("metal", Color("ffcf74") if i < 8 else c["fil"])
	_fil.set_shader_parameter("teinte", c["fil"])


# --- Les étapes ------------------------------------------------------------------------------------------------------------------------

## `depuis` : l'étape a commencé il y a tant de secondes (un ami la reçoit avec un peu de retard).
func montrer(e: Lutte.Etape, quoi := -1, combien := 0.0, depuis := 0.0) -> void:
	var avant := etape
	etape = e
	temps = depuis
	_lache = false
	_sorti = false
	if quoi >= 0:
		espece = quoi
		taille = combien
		irise = Poissons.TOUS[quoi]["rang"] >= Poissons.GRAND
	var au_fil := e in [Lutte.Etape.ATTENTE, Lutte.Etape.TOUCHE, Lutte.Etape.COMBAT]
	_flotteur.visible = e in [Lutte.Etape.LANCER, Lutte.Etape.ATTENTE, Lutte.Etape.TOUCHE]
	_appat.visible = e in [Lutte.Etape.REPOS, Lutte.Etape.PERDU]
	_ombre.visible = au_fil and quoi >= 0 or e == Lutte.Etape.COMBAT
	if _prise and e != Lutte.Etape.PRISE:
		_prise.queue_free()
		_prise = null
	match e:
		Lutte.Etape.ATTENTE:
			_eau = _jet()
			if avant != e and depuis < 0.6:
				eclabousser(_eau, 0.35)
				_dire("plouf", -11.0)
		Lutte.Etape.TOUCHE:
			_eau = _jet()
			eclabousser(_eau, 0.5, irise)
			_dire("plouf", -8.0)
		Lutte.Etape.COMBAT:
			if avant == Lutte.Etape.TOUCHE:
				_coup = 1.0
				eclabousser(_eau, 0.8, irise)
				_dire("plouf", -4.0)
			_but = _jet()
			_change = 0.6
		Lutte.Etape.PRISE:
			eclabousser(_eau, 1.0, irise)
			_dire("sortie", -2.0)
			_sortir_la_prise()
		Lutte.Etape.PERDU:
			if avant == Lutte.Etape.COMBAT:
				eclabousser(_eau, 0.6)
				_dire("plouf", -5.0)


## Il tire sur sa ligne : un coup de canne.
func tirer(fort := 1.0) -> void:
	_coup = fort
	eclabousser(_eau, 0.35 + 0.45 * fort)
	_dire("plouf", -12.0 + 5.0 * fort)


## Le poisson se débat : un hameçon a lâché.
func secouer() -> void:
	_courbe *= -0.4
	eclabousser(_eau, 0.9)


func _dire(nom: String, volume: float) -> void:
	if bruit.is_valid():
		bruit.call(nom, volume)


func _repere() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, qui.global_rotation.y), qui.global_position)


func _jet() -> Vector3:
	var p := _repere() * JET
	return Vector3(p.x, 0.0, p.z)


## Un rond dans l'eau et quelques gouttes. `arc` : l'arc-en-ciel des prises rares.
func eclabousser(p: Vector3, force: float, arc := false) -> void:
	_onde(p, 0.9 + 1.5 * force, 0.55 + 0.45 * force, arc)
	if force > 0.3:
		_gouttes.global_position = Vector3(p.x, 0.02, p.z)
		_gouttes.initial_velocity_max = 1.6 + 2.0 * force
		_gouttes.restart()


func _onde(p: Vector3, large: float, force: float, arc := false) -> void:
	_quelle = (_quelle + 1) % _ondes.size()
	var o := _ondes[_quelle]
	var l := large * (1.7 if arc else 1.0)
	o.global_transform = Transform3D(Basis.from_scale(Vector3(l, 1, l)), Vector3(p.x, 0.012 + 0.002 * _quelle, p.z))
	o.visible = true
	_age[_quelle] = 0.0
	(o.material_override as ShaderMaterial).set_shader_parameter("force", force * (1.2 if arc else 0.75))
	(o.material_override as ShaderMaterial).set_shader_parameter("irise", 1.0 if arc else 0.0)


func _sortir_la_prise() -> void:
	if espece < 0:
		return
	_prise = ModelePoisson.creer(espece, 1.0)
	add_child(_prise)
	_prise.scale = Vector3.ONE * _longueur_vue()


## À quelle taille on le montre : un vairon reste visible, et le plus grand des silures tient dans l'image.
func _longueur_vue() -> float:
	if espece >= Poissons.VRAIS:
		return 0.42
	return clampf(0.20 + 0.0085 * taille, 0.26, 1.05)


# --- La vie ------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_instance_valid(qui) or not is_instance_valid(geste):
		return
	_t += delta
	temps += delta
	_coup = move_toward(_coup, 0.0, delta * 2.2)
	for k in _ondes.size():
		if _ondes[k].visible:
			_age[k] += delta / 1.5
			(_ondes[k].material_override as ShaderMaterial).set_shader_parameter("age", _age[k])
			_ondes[k].visible = _age[k] < 1.15
	visible = qui.is_visible_in_tree()
	_nager(delta)
	_gestes(delta)
	_tendre(delta)


## Où le poisson emmène la ligne.
func _nager(delta: float) -> void:
	tension = 0.0
	match etape:
		Lutte.Etape.ATTENTE:
			_onde_dans -= delta
			if _onde_dans <= 0.0:
				_onde_dans = _alea.randf_range(1.1, 2.0)
				_onde(_eau, 0.7, 0.4)
			_ombrer(_eau + Vector3(sin(_t * 0.7), 0, cos(_t * 0.7)) * lerpf(1.7, 0.7, smoothstep(0.0, 3.0, temps)), Vector3(cos(_t * 0.7), 0, -sin(_t * 0.7)), 0.62 * smoothstep(0.2, 1.6, temps), 6.0)
		Lutte.Etape.TOUCHE:
			_onde_dans -= delta
			if _onde_dans <= 0.0:
				_onde_dans = 0.42
				_onde(_eau, 1.0, 0.8, irise)
			tension = 0.25 + 0.2 * absf(sin(_t * 13.0))
			_ombrer(_eau - _repere().basis.z * 0.1, _repere().basis.z, 0.78, 12.0)
		Lutte.Etape.COMBAT:
			_change -= delta
			if _change <= 0.0:
				_change = _alea.randf_range(0.5, 1.2)
				_but = _repere() * Vector3(JET.x + _alea.randf_range(-1.5, 1.7), 0, JET.z + _alea.randf_range(-1.7, 0.9))
				_but.y = 0.0
			var avant := _eau
			_eau = _eau.lerp(_but, 1.0 - exp(-delta * 2.6))
			var pas := _eau - avant
			_onde_dans -= delta * (1.0 + pas.length() / maxf(delta, 0.001))
			if _onde_dans <= 0.0:
				_onde_dans = 0.55
				_onde(_eau, 0.9, 0.7)
			tension = 0.62 + 0.16 * sin(_t * 9.0) + 0.35 * _coup
			_ombrer(_eau + (pas.normalized() * 0.2 if pas.length() > 0.0005 else Vector3.ZERO), pas if pas.length() > 0.0005 else _repere().basis.x, 0.80, 14.0)


func _ombrer(p: Vector3, vers: Vector3, force: float, nage: float) -> void:
	var l := _longueur_vue() * 1.5 if espece >= 0 else 0.6
	var avant := Vector3(vers.x, 0, vers.z).normalized()
	if avant == Vector3.ZERO:
		avant = Vector3.BACK
	var b := Basis(Vector3.UP.cross(avant), Vector3.UP, avant)                  # la tête est vers +V, le +Z du carré
	_ombre.global_transform = Transform3D(b * Basis.from_scale(Vector3(l * 0.62, 1, l)), Vector3(p.x, 0.008, p.z))
	(_ombre.material_override as ShaderMaterial).set_shader_parameter("force", force)
	(_ombre.material_override as ShaderMaterial).set_shader_parameter("nage", nage)


## Les bras, le dos et la canne, selon l'étape. Tout glisse d'une attitude à l'autre.
func _gestes(delta: float) -> void:
	var k := geste.os.epaules / 1.40
	var souffle := sin(_t * 1.5)
	var dir := Vector3(0.62, 0.60, 0.58)
	var main := Vector3(-0.09, 0.98 + 0.006 * souffle, 0.29)
	var buste := Vector2(0.06, 0.05 + 0.01 * souffle)
	var bas := 0.02
	var vite := 7.0
	var gauche := 1.0
	match etape:
		Lutte.Etape.REPOS:
			dir = Vector3(0.66, 0.70, 0.42)
		Lutte.Etape.LANCER:
			if temps < 0.52:                                      # la canne passe par-dessus l'épaule…
				dir = Vector3(-0.30, 0.80, -0.62)
				main = Vector3(-0.17, 1.27, 0.12)
				buste = Vector2(-0.30, -0.10)
				vite = 9.0
			elif temps < 0.85:                                    # … et fouette vers le large
				dir = Vector3(0.22, 0.14, 0.97)
				main = Vector3(-0.05, 1.10, 0.43)
				buste = Vector2(0.24, 0.22)
				bas = 0.05
				vite = 19.0
		Lutte.Etape.TOUCHE:
			dir = Vector3(0.60, 0.46 + 0.05 * sin(_t * 15.0), 0.66)
			main = Vector3(-0.08, 0.96, 0.33)
			buste = Vector2(0.10, 0.15)
			bas = 0.04
			vite = 13.0
		Lutte.Etape.COMBAT:
			var cote := clampf((_repere().affine_inverse() * _eau).x - JET.x, -2.0, 2.0)
			dir = Vector3(0.62 - 0.10 * cote, 0.74 + 0.02 * sin(_t * 8.0), 0.48 - 0.42 * _coup)
			main = Vector3(-0.07, 1.00 + 0.10 * _coup + 0.010 * sin(_t * 11.0), 0.30 - 0.09 * _coup)
			buste = Vector2(0.05 + 0.10 * cote, -0.12 - 0.16 * _coup + 0.02 * sin(_t * 6.0))
			bas = 0.07 + 0.04 * _coup
			vite = 12.0
		Lutte.Etape.PRISE:
			dir = Vector3(0.44, 0.90, 0.20)
			main = Vector3(-0.15, 1.04, 0.24)
			buste = Vector2(0.10, -0.05)
			bas = 0.01
			vite = 8.0
			gauche = 0.0 if temps > 0.25 else 1.0
		Lutte.Etape.PERDU:
			dir = Vector3(0.10, 0.93, 0.05) if temps < 0.45 else Vector3(0.62, 0.50, 0.60)
			buste = Vector2(0.0, -0.18) if temps < 0.45 else Vector2(0.04, 0.17)
			vite = 11.0 if temps < 0.45 else 5.0
	var f := 1.0 - exp(-delta * vite)
	_dir = _dir.lerp(dir.normalized(), f).normalized()
	_main = _main.lerp(main, f)
	_buste = _buste.lerp(buste, f)
	_bas = lerpf(_bas, bas, f)
	_gauche = lerpf(_gauche, gauche, 1.0 - exp(-delta * 9.0))
	var p := _pose.debout()
	var recule := -_buste.y * 0.35
	p.bassin = Vector3(0.0, -0.012 - _bas * k, -recule * 0.35)
	p.b_bassin = Pose.tourne(_buste.x * 0.35, _buste.y * 0.3)
	p.b_buste = Pose.tourne(_buste.x, _buste.y)
	var tete := Vector2(0.14, 0.13)
	if etape == Lutte.Etape.PRISE:
		tete = Vector2(0.34, -0.02)
	elif etape == Lutte.Etape.LANCER and temps < 0.52:
		tete = Vector2(0.12, 0.02)
	p.b_tete = Pose.tourne(tete.x, tete.y)
	p.pied[G] = Vector3(0.13, 0, 0.17) * k
	p.pied[D] = Vector3(-0.15, 0, -0.13) * k
	p.pied_lacet[G] = 0.10
	p.pied_lacet[D] = -0.42
	var prise := _main * k
	var d := _dir
	for c in 2:
		var s := 1.0 - 2.0 * c
		var n := Vector3(-s, 0, 0.12)                             # la paume regarde la canne
		n = (n - d * n.dot(d)).normalized()
		var doigts := (d.cross(n) if c == G else n.cross(d)).normalized()
		var tient := prise + d * (0.30 * k if c == G else 0.0)
		p.main[c] = tient - doigts * 0.078 * k - n * 0.032 * k
		p.main_force[c] = 1.0
		p.doigts[c] = doigts
		p.paume[c] = n
		p.paume_force[c] = 1.0
		p.coude[c] = Vector3(0.62 * s, -0.95, -0.35)
		p.pli[c] = 0.78
	if _gauche < 0.99:                                            # sa main libre présente la prise, paume vers le ciel
		var offre := Vector3(0.30, 1.02 + 0.012 * souffle, 0.36) * k
		p.main[G] = offre.lerp(p.main[G], _gauche)
		p.doigts[G] = Vector3(0.25, 0.10, 0.95).lerp(p.doigts[G], _gauche).normalized()
		p.paume[G] = Vector3(-0.15, 0.98, -0.06).lerp(p.paume[G], _gauche).normalized()
		p.pli[G] = lerpf(0.10, 0.78, _gauche)
	geste.mener(p)
	# La canne : sa poignée est dans la main droite.
	var t := Instruments.dresser(prise - d * 0.16 * k, d, Vector3(0, 0, 1))
	_canne.global_transform = qui.global_transform * t


## Le fil, du bout de la canne à l'eau (ou à la prise), et la canne qui plie sous le poids.
func _tendre(delta: float) -> void:
	var c := _canne.global_transform
	var vers := (_eau - c * Vector3(0, LONG, 0)).normalized()
	var poids := tension
	if etape == Lutte.Etape.PRISE:
		vers = Vector3.DOWN
		poids = clampf(0.12 + 0.5 * _longueur_vue(), 0.0, 0.62) * smoothstep(0.0, 0.4, temps) * (1.0 + 0.5 * exp(-temps * 2.5) * sin(temps * 11.0))
	elif etape == Lutte.Etape.LANCER:                             # la canne fouette
		vers = c.basis.z.normalized() * (1.0 if temps < 0.52 else -1.0)
		poids = 0.35 if temps < 0.80 else 0.0
	var local := c.basis.inverse() * vers
	_courbe = _courbe.lerp(Vector2(local.x, local.z) * poids * 0.80, 1.0 - exp(-delta * 11.0))
	_bois.set_shader_parameter("courbe", _courbe)
	_bout = c * Vector3(_courbe.x, LONG - _courbe.length_squared() * 0.6 / LONG, _courbe.y)
	var fin := _eau
	var mou := 0.0
	match etape:
		Lutte.Etape.REPOS, Lutte.Etape.PERDU:
			fin = _bout + Vector3(0.05 * sin(_t * 1.7), -1.05, 0.05 * cos(_t * 1.3))
			_appat.global_position = fin
			mou = 0.02
		Lutte.Etape.LANCER:
			var but := _jet()
			if temps < 0.66:
				fin = _bout + Vector3(0, -0.45, 0) - _repere().basis.z * 0.12
				_eau = but
			else:
				_lache = true
				var u := clampf((temps - 0.66) / (Lutte.VOL - 0.66), 0.0, 1.0)
				fin = _bout.lerp(but, u) + Vector3(0, 1.15 * 4.0 * u * (1.0 - u), 0)
			_flotteur.global_position = fin
			mou = 0.25
		Lutte.Etape.ATTENTE:
			fin = _eau + Vector3(0, 0.015 + 0.012 * sin(_t * 2.1), 0)
			_flotteur.global_position = fin
			_flotteur.rotation = Vector3(0.10 * sin(_t * 1.6), 0, 0.12 * sin(_t * 1.9))
			mou = 0.42
		Lutte.Etape.TOUCHE:
			fin = _eau + Vector3(0, -0.05 - 0.05 * absf(sin(_t * 13.0)), 0)
			_flotteur.global_position = fin
			mou = 0.12
		Lutte.Etape.COMBAT:
			fin = _eau + Vector3(0, -0.02, 0)
		Lutte.Etape.PRISE:
			fin = _tenir_la_prise()
	_fil.set_shader_parameter("de", _bout)
	_fil.set_shader_parameter("a", fin)
	_fil.set_shader_parameter("mou", mou)


## La prise jaillit de l'eau et vient pendre devant lui. Renvoie le nœud au bout du fil.
func _tenir_la_prise() -> Vector3:
	var k := geste.os.epaules / 1.40
	var l := _longueur_vue()
	var place := qui.global_transform * (Vector3(0.42, 1.18 + 0.42 * minf(l, 0.7), 0.62) * k)
	var u := clampf(temps / AU_SEC, 0.0, 1.0)
	var nez := _eau.lerp(place, smoothstep(0.0, 1.0, u)) + Vector3(0, 1.2 * 4.0 * u * (1.0 - u), 0)
	if _prise == null:
		return nez
	if u >= 1.0 and not _sorti:
		_sorti = true
	var balance := 0.30 * exp(-maxf(temps - AU_SEC, 0.0) * 1.1) * sin(temps * 5.2) + 0.03 * sin(_t * 1.9)
	(_prise.material_override as ShaderMaterial).set_shader_parameter("fretille", maxf(1.15 - 0.30 * temps, 0.22 + 0.20 * maxf(sin(_t * 1.3), 0.0)))
	var face := Basis(Vector3.UP, qui.global_rotation.y)
	if espece < Poissons.VRAIS:
		# La tête en haut, de profil pour la caméra qui est derrière lui.
		var b := face * Basis(Vector3.BACK, balance) * Basis(Vector3.UP, PI * 0.5 + 0.35 * sin(_t * 0.8)) * Basis(Vector3.RIGHT, -PI * 0.5)
		_prise.global_transform = Transform3D(b.scaled(Vector3.ONE * l), nez - b.z * 0.5 * l)
	else:
		var b := face * Basis(Vector3.BACK, balance) * Basis(Vector3.UP, 0.5 * sin(_t * 0.8))
		_prise.global_transform = Transform3D(b.scaled(Vector3.ONE * l), nez - b.y * 0.32 * l)
	return nez


## Où la ligne entre dans l'eau.
func ou_est_la_ligne() -> Vector3:
	return _eau


## Il range sa canne.
func ranger() -> void:
	if is_instance_valid(geste) and geste.mene():
		geste.arreter()
	queue_free()


# --- Les mailles partagées ----------------------------------------------------------------------------------------------------------------

static func _maille(nom: String) -> Mesh:
	if not _mailles.has(nom):
		match nom:
			"canne": _mailles[nom] = _faire_canne()
			"fil": _mailles[nom] = _faire_fil()
			"carre":
				var p := PlaneMesh.new()
				p.size = Vector2.ONE
				_mailles[nom] = p
			"flotteur":
				var m := Modeleur.new()
				m.peindre(Color("f2efe6"), 0.25)
				m.tour(Vector3.ZERO, PackedVector2Array([Vector2(0.001, -0.050), Vector2(0.024, -0.034), Vector2(0.036, -0.006), Vector2(0.036, 0.0)]), 12)
				m.peindre(Color("ff4a3a"), 0.7)
				m.tour(Vector3.ZERO, PackedVector2Array([Vector2(0.036, 0.0), Vector2(0.033, 0.018), Vector2(0.018, 0.036), Vector2(0.006, 0.044), Vector2(0.004, 0.105), Vector2(0.001, 0.108)]), 12)
				m.peindre(Color("ffd36a"), 0.9)
				m.boule(Vector3(0, 0.112, 0), Vector3(0.010, 0.010, 0.010), Basis.IDENTITY, 8, 6)
				_mailles[nom] = m.maillage()
			"appat":
				var m := Modeleur.new()
				m.peindre(Color("ffd36a"), 0.6)
				var crochet := PackedVector3Array([Vector3(0, 0.0, 0), Vector3(0, -0.045, 0)])
				for i in 7:
					var a := PI * i / 6.0
					crochet.append(Vector3(0.014 - 0.014 * cos(a), -0.045 - 0.014 * sin(a), 0))
				m.tube(crochet, PackedFloat32Array([0.0028]), 5)
				m.peindre(Color("d8ff8a"), 0.9)
				m.boule(Vector3(0.012, -0.056, 0), Vector3(0.012, 0.009, 0.009), Basis.IDENTITY, 8, 6)
				_mailles[nom] = m.maillage()
	return _mailles[nom]


## La canne, dressée le long de +Y : la poignée, le moulinet, les anneaux et la pointe. Couleur : r, le métal ; g, l'ombre.
static func _faire_canne() -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var anneau := func(axe: Vector3, y: Vector3, r: float, couleur: Color, suite: bool, cotes: int) -> void:
		var x := y.cross(Vector3.BACK if absf(y.z) < 0.8 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		var de := v.size()
		for i in cotes:
			var a := TAU * i / cotes
			v.append(axe + (x * cos(a) + z * sin(a)) * r)
			c.append(couleur)
		if suite:
			for i in cotes:
				var j := (i + 1) % cotes
				ix.append_array([de - cotes + i, de + i, de + j, de - cotes + i, de + j, de - cotes + j])
	var liege := Color(0.0, 0.62, 0)
	var profil: Array[Array] = [[0.0, 0.001, Color(1, 0.8, 0)], [0.0, 0.017, Color(1, 0.8, 0)], [0.03, 0.017, Color(1, 1, 0)], [0.031, 0.0145, liege], [0.12, 0.0155, liege], [0.20, 0.0135, liege], [0.21, 0.0165, Color(1, 1, 0)], [0.23, 0.0165, Color(1, 1, 0)], [0.231, 0.0135, liege],
		[0.40, 0.0150, liege], [0.52, 0.0125, liege], [0.525, 0.0145, Color(1, 1, 0)], [0.55, 0.0145, Color(1, 1, 0)], [0.551, 0.0125, Color(0, 1, 0)]]
	for i in 15:
		var t := (i + 1) / 15.0
		profil.append([lerpf(0.551, LONG, t), lerpf(0.0125, 0.0045, pow(t, 0.8)), Color(0, 1, 0)])
	for i in profil.size():
		anneau.call(Vector3(0, profil[i][0], 0), Vector3.UP, profil[i][1], profil[i][2], i > 0, 8)
	for y: float in [0.86, 1.22, 1.55, 1.84, 2.08, 2.28, LONG - 0.01]:          # les anneaux où passe le fil, dessous
		var r := lerpf(0.017, 0.006, (y - 0.86) / 1.6)
		for bague: float in [0.0, 0.012]:
			anneau.call(Vector3(0, y + bague, 0), Vector3.UP, lerpf(0.0142, 0.0060, (y - 0.86) / 1.6), Color(1, 1, 0), bague > 0.0, 8)
		var centre := Vector3(0, y, lerpf(0.026, 0.010, (y - 0.86) / 1.6))
		for i in 9:
			var a := TAU * i / 8.0
			anneau.call(centre + Vector3(cos(a), 0, sin(a)) * r, Vector3(-sin(a), 0, cos(a)), 0.0016, Color(1, 1, 0), i > 0, 5)
	# Le moulinet, sous la poignée, avec sa manivelle.
	var m := Vector3(0, 0.315, 0.062)
	for l: Array in [[-0.030, 0.001, 1.0], [-0.030, 0.034, 1.0], [-0.024, 0.036, 1.0], [-0.022, 0.024, 0.55], [0.022, 0.024, 0.55], [0.024, 0.036, 1.0], [0.030, 0.034, 1.0], [0.030, 0.001, 1.0]]:
		anneau.call(m + Vector3(l[0], 0, 0), Vector3.RIGHT, l[1], Color(1, l[2], 0), float(l[1]) != 0.001 or float(l[0]) > 0.0, 12)
	for l: Array in [[Vector3(0, 0.315, 0.010), Vector3(0, 0.315, 0.040), 0.007], [m + Vector3(0.030, 0, 0), m + Vector3(0.052, 0, 0), 0.005], [m + Vector3(0.050, 0, 0), m + Vector3(0.050, 0.044, 0.012), 0.0045], [m + Vector3(0.050, 0.044, 0.012), m + Vector3(0.080, 0.044, 0.012), 0.0085]]:
		var sens := ((l[1] as Vector3) - (l[0] as Vector3)).normalized()
		anneau.call(l[0], sens, l[2], Color(1, 0.9, 0), false, 6)
		anneau.call(l[1], sens, l[2], Color(1, 0.9, 0), true, 6)
		anneau.call(l[1], sens, 0.0005, Color(1, 0.9, 0), true, 6)
	return _normales(v, c, ix)


static func _normales(v: PackedVector3Array, c: PackedColorArray, ix: PackedInt32Array) -> ArrayMesh:
	var n := PackedVector3Array()
	n.resize(v.size())
	for i in range(0, ix.size(), 3):
		var q := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]])
		for j in 3:
			n[ix[i + j]] += q
	for i in n.size():
		n[i] = n[i].normalized()
	return Lieu._en_maillage(v, PackedVector2Array(), ix, PackedVector2Array(), c, n)


## Le fil : un ruban que le shader tend entre deux points, face à la caméra. x : le long ; y : le bord.
static func _faire_fil() -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for i in 29:
		var t := i / 28.0
		v.append_array([Vector3(t, -1, 0), Vector3(t, 1, 0)])
		if i > 0:
			var k := i * 2
			ix.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	var m := Lieu._en_maillage(v, PackedVector2Array(), ix)
	m.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 10, 40))
	return m
