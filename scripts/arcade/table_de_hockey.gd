class_name TableDeHockey
extends Node3D
## La glace du salon : deux maillets et un palet. Le palet appartient à un seul joueur à la fois, celui dans le camp de qui il glisse :
## lui seul le fait rebondir et dit où il est ; quand le palet passe la ligne, il change de mains. Contre un habitant, tout se passe
## chez le joueur.
##
## Repère de la borne : le camp 0 est vers +Z, le camp 1 vers -Z.

signal bruit(nom: String, volume: float, ou: Vector3)
signal but(camp: int)                      # le camp qui marque ; dit par celui qui encaisse

const GLACE := 0.80                        # hauteur de la glace
const DEMI := Vector2(0.55, 1.18)
const CAGE := 0.215                        # demi-largeur d'une cage
const RP := 0.052                          # le palet
const RM := 0.074                          # un maillet
const VITE := 4.3                          # au plus, pour le palet
const TONS: Array[Color] = [Color("ff5aa8"), Color("4ab8ff")]
const ENVOI := 0.05

var camp := -1                             # le nôtre ; -1 : on regarde
var habitant := false                      # on joue contre un habitant : il est le camp d'en face
var actif := false                         # un match est en cours
var n := 0                                 # le numéro de l'engagement
var a_moi := false
var maillets: Array[Vector2] = [Vector2(0, 0.86), Vector2(0, -0.86)]
var palet := Vector2.ZERO
var vitesse := Vector2.ZERO
var but_du_doigt := Vector2.INF            # où le joueur veut son maillet

var _elans: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _vus: Array[Vector2] = [Vector2(0, 0.86), Vector2(0, -0.86)]             # ceux qui arrivent du réseau
var _corps: Array[MeshInstance3D] = []
var _palet: MeshInstance3D
var _score: Array[Label3D] = []
var _dit := false                          # ce but est déjà annoncé
var _chute := 0.0
var _depuis := 0.0                         # le dernier envoi
var _muet := 0.0
var _pret := 0.0                           # avant qu'on puisse jouer
var _hesite := 0.0
var _vise := 0.0
var _avance := 0                           # nos buts moins ceux de l'habitant : il s'applique davantage quand il perd
var _dort := 0.0                           # depuis quand le palet ne bouge presque plus
var _coince := 0.0                         # combien un maillet l'écrase contre une bande
var _libre := 0.0                          # il vient de s'en échapper : les maillets ne le touchent pas encore


func _ready() -> void:
	for k in 2:
		var c := Couture.new(24)
		var t := TONS[k]
		c.revolution(Vector3.ZERO, PackedVector2Array([Vector2(0, 0.002), Vector2(RM, 0.002), Vector2(RM, 0.020), Vector2(RM * 0.92, 0.030), Vector2(0.044, 0.034), Vector2(0.026, 0.042), Vector2(0.022, 0.066), Vector2(0.030, 0.080), Vector2(0.028, 0.094), Vector2(0.0, 0.102)]), t, Vector3.ZERO, 0.25, 1.0,
			[t, t, Color("ffe0a0"), t, t, t, t, Color("ffe0a0"), Color("ffe0a0"), Color("ffe0a0")] as Array[Color])
		_corps.append(_objet(c.finir()))
	var p := Couture.new(24)
	p.revolution(Vector3.ZERO, PackedVector2Array([Vector2(0, 0.002), Vector2(RP, 0.002), Vector2(RP, 0.014), Vector2(RP * 0.8, 0.018), Vector2(RP * 0.5, 0.018), Vector2(0, 0.018)]), Color("ffd070"), Vector3.ZERO, 0.8, 1.0,
		[Color("ffd070"), Color("ffd070"), Color("ffd070"), Color("fff4d8"), Color("ff7a2a"), Color("ff7a2a")] as Array[Color])
	_palet = _objet(p.finir())
	for k in 2:
		var l := Label3D.new()
		l.font = Cadre.police()
		l.font_size = 96
		l.pixel_size = 0.0021
		l.outline_size = 18
		l.outline_modulate = Color(0.10, 0.02, 0.18)
		l.modulate = Color("ffe0a0")
		l.position = Vector3(0, 1.93, 0.075 * (1 - 2 * k))
		l.rotation.y = PI * k
		add_child(l)
		_score.append(l)
	ecrire([0, 0])


func _objet(m: Mesh) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = Epreuve.verni()
	add_child(o)
	return Epreuve.discret(o, 12.0)


func ecrire(buts: Array) -> void:
	for k in 2:                                                # chacun lit son score à gauche
		_score[k].text = "%d – %d" % [buts[k], buts[1 - k]]


## Ce que dit la salle : qui joue, le score, et qui engage.
func regler(feuille: Dictionary, mon_camp: int, en_cours: bool) -> void:
	camp = mon_camp
	habitant = feuille["habitant"]
	ecrire(feuille["buts"])
	if camp >= 0:
		_avance = feuille["buts"][camp] - feuille["buts"][1 - camp]
	var nouveau: bool = feuille["n"] != n
	n = feuille["n"]
	actif = en_cours
	if nouveau or not en_cours:
		var qui: int = feuille["engage"]
		palet = Vector2(0, 0.42 if qui == 0 else -0.42)
		vitesse = Vector2.ZERO
		a_moi = camp >= 0 and (habitant or camp == qui)
		_dit = false
		_chute = 0.0
		_pret = 0.9
		_muet = 0.0


## Le point de la glace sous le doigt.
func sous(oeil: Camera3D, point: Vector2) -> Vector2:
	var t := global_transform.affine_inverse()
	var o := t * oeil.project_ray_origin(point)
	var d := t.basis * oeil.project_ray_normal(point)
	if d.y > -0.02:
		return Vector2.INF
	var p := o + d * ((GLACE + 0.05 - o.y) / d.y)
	return Vector2(p.x, p.z)


func main(k: int) -> Vector3:
	return global_transform * Vector3(maillets[k].x, GLACE + 0.10, maillets[k].y)


# --- Le jeu ---------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_pret = maxf(_pret - delta, 0.0)
	_depuis += delta
	_libre = maxf(_libre - delta, 0.0)
	_coince = maxf(_coince - delta * 0.25, 0.0)
	for k in 2:
		if k == camp:
			_bouger(k, but_du_doigt if but_du_doigt != Vector2.INF else maillets[k], 5.2, delta)
		elif habitant and camp >= 0:
			_bouger(k, _penser(k, delta), clampf(0.95 + 0.22 * _avance, 0.50, 2.0), delta)
		elif k != camp and not habitant or camp < 0:
			var avant := maillets[k]
			maillets[k] = maillets[k].lerp(_vus[k], 1.0 - exp(-delta * 22.0))
			_elans[k] = (maillets[k] - avant) / delta
	if actif and _pret <= 0.0 and _chute <= 0.0:
		for k in 5:
			_glisser(delta / 5.0)
		_reveiller(delta)
		_changer_de_mains()
	if _chute > 0.0:
		_chute += delta
	# Un message s'est perdu et plus personne ne tient le palet : le camp 0 le reprend.
	_muet += delta
	if actif and camp == 0 and not a_moi and not habitant and _muet > 2.0:
		a_moi = true
		palet.y = clampf(palet.y, -DEMI.y + RP, DEMI.y - RP)
		_muet = 0.0
	for k in 2:
		_corps[k].position = Vector3(maillets[k].x, GLACE, maillets[k].y)
	_palet.visible = actif and _chute < 0.35
	_palet.position = Vector3(palet.x, GLACE - _chute * 0.9, palet.y)


func _bouger(k: int, but_: Vector2, allure: float, d: float) -> void:
	var s := 1.0 if k == 0 else -1.0
	var b := Vector2(clampf(but_.x, -DEMI.x + RM, DEMI.x - RM), s * clampf(but_.y * s, RM + 0.01, DEMI.y - RM))
	var avant := maillets[k]
	maillets[k] = avant.move_toward(avant.lerp(b, 1.0 - exp(-d * 38.0)), allure * d)
	_elans[k] = _elans[k].lerp((maillets[k] - avant) / d, 0.6)


## L'habitant : il garde sa cage, et frappe quand le palet entre chez lui.
func _penser(k: int, d: float) -> Vector2:
	var s := 1.0 if k == 0 else -1.0
	_hesite -= d
	if _hesite <= 0.0:
		_hesite = randf_range(0.25, 0.7)
		_vise = randf_range(-0.11, 0.11) * (1.0 + 0.5 * clampi(-_avance, 0, 3))
	if not actif:
		return Vector2(0, s * 0.86)
	var chez_lui := palet.y * s
	if chez_lui > 0.0 and vitesse.y * s < 1.1:
		if (maillets[k].y - palet.y) * s < RM * 0.7:                 # le palet est passé derrière : il recule
			return Vector2(palet.x + (0.17 if maillets[k].x > palet.x else -0.17), s * (DEMI.y - RM))
		var tir := (Vector2(_vise * 5.0, -s * DEMI.y) - palet).normalized()          # tout droit, ou par la bande
		var derriere := palet - tir * (RP + RM + 0.05)
		if (maillets[k] - palet).normalized().dot(-tir) < 0.86 and maillets[k].distance_to(palet) < 0.30:
			return derriere
		return palet + tir * 0.10                                   # il fonce dessus
	return Vector2(clampf(palet.x * 0.55 + _vise * 1.5, -CAGE * 1.2, CAGE * 1.2), s * 0.94)


func _glisser(d: float) -> void:
	palet += vitesse * d
	vitesse *= 1.0 - 0.12 * d
	if absf(palet.x) > DEMI.x - RP:
		palet.x = signf(palet.x) * (DEMI.x - RP)
		if vitesse.x * palet.x > 0.0:
			_choc(absf(vitesse.x))
			vitesse.x *= -0.90
	var dans_l_axe := absf(palet.x) < CAGE - RP * 0.4
	if absf(palet.y) > DEMI.y - RP and not dans_l_axe:
		palet.y = signf(palet.y) * (DEMI.y - RP)
		if vitesse.y * palet.y > 0.0:
			_choc(absf(vitesse.y))
			vitesse.y *= -0.90
	elif absf(palet.y) > DEMI.y + RP * 0.6 and (a_moi or camp < 0):
		_marquer(1 if palet.y > 0.0 else 0)
		return
	for k in 2:
		if not (a_moi or k == camp) or _libre > 0.0:               # chez l'autre, c'est lui qui frappe
			continue
		var c := palet - maillets[k]
		var l := c.length()
		if l < RP + RM and l > 0.0001:
			var q := c / l
			palet = maillets[k] + q * (RP + RM)
			var v := (vitesse - _elans[k]).dot(q)
			if v < 0.0:
				vitesse -= q * v * 1.86
				_choc(-v)
			var dedans := Vector2(clampf(palet.x, -DEMI.x + RP, DEMI.x - RP), palet.y if absf(palet.x) < CAGE - RP * 0.4 else clampf(palet.y, -DEMI.y + RP, DEMI.y - RP))
			if dedans.distance_squared_to(palet) > 0.000004:           # écrasé contre la bande : c'est le maillet qui recule
				palet = dedans
				vitesse *= 0.3
				maillets[k] = palet - q * (RP + RM)
				_coince += 0.02
				if _coince > 0.6:
					_coince = 0.0
					_libre = 0.22
					vitesse = (Vector2(0, signf(palet.y) * 0.45) - palet).normalized() * 1.5
	vitesse = vitesse.limit_length(VITE)


## L'air qui sort de la glace repousse un palet endormi vers le milieu d'un camp : on peut toujours l'atteindre.
func _reveiller(d: float) -> void:
	_dort = _dort + d if vitesse.length() < 0.22 else 0.0
	if _dort < 1.1 or not a_moi:
		return
	_dort = 0.0
	var ou := Vector2(randf_range(-0.2, 0.2), (0.55 if palet.y > 0.0 or (palet.y == 0.0 and randf() < 0.5) else -0.55))
	vitesse = (ou - palet).normalized() * 0.55


func _choc(force: float) -> void:
	if force > 0.25:
		bruit.emit("palet", clampf(-12.0 + force * 4.0, -12.0, 0.0), global_transform * Vector3(palet.x, GLACE, palet.y))


func _marquer(qui: int) -> void:
	_chute = 0.001
	bruit.emit("but", 0.0, global_transform * Vector3(palet.x, GLACE, palet.y))
	if a_moi and not _dit:
		_dit = true
		but.emit(qui)


## Le palet passe la ligne : il est à l'autre, dès que celui-ci le dit.
func _changer_de_mains() -> void:
	if habitant and camp >= 0:
		a_moi = true


# --- Le réseau -------------------------------------------------------------------------------------------------------------------------------

## Ce qu'on envoie, ou un tableau vide si ce n'est pas le moment.
func paquet() -> PackedFloat32Array:
	if camp < 0 or _depuis < ENVOI:
		return PackedFloat32Array()
	_depuis = 0.0
	var m := maillets[camp]
	var o := maillets[1 - camp]
	return PackedFloat32Array([camp, m.x, m.y, o.x, o.y, 1.0 if a_moi else 0.0, palet.x, palet.y, vitesse.x, vitesse.y, n])


func recevoir(v: PackedFloat32Array) -> void:
	var c := int(v[0])
	if c == camp or c < 0 or c > 1:
		return
	_vus[c] = _dans_la_glace(Vector2(v[1], v[2]))
	if habitant:
		_vus[1 - c] = _dans_la_glace(Vector2(v[3], v[4]))
	if v[5] < 0.5 or int(v[10]) != n:
		return
	_muet = 0.0
	var p := Vector2(clampf(v[6], -DEMI.x, DEMI.x), clampf(v[7], -DEMI.y - 0.2, DEMI.y + 0.2))
	var e := Vector2(v[8], v[9]).limit_length(VITE)
	if camp < 0:                                               # on regarde : on suit le dernier qui parle
		palet = p if palet.distance_to(p) > 0.25 else palet.lerp(p, 0.6)
		vitesse = e
		return
	var chez_moi := p.y > 0.0 if camp == 0 else p.y < 0.0
	# Deux joueurs croient le tenir : celui du camp 0 a raison.
	if a_moi and chez_moi and (camp == 0 or palet.y < 0.0):
		return
	a_moi = chez_moi
	palet = p if palet.distance_to(p) > 0.25 else palet.lerp(p, 0.7)
	vitesse = e


static func _dans_la_glace(p: Vector2) -> Vector2:
	return p.clamp(-DEMI, DEMI)
