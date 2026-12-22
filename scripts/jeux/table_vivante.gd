class_name TableVivante
extends Node3D
## Ce qui bouge sur une table du casino, pour tous ceux qui la regardent : les jetons qu'on pousse, les cartes qu'on
## distribue et qu'on retourne, la bille de la roulette, les trois dés, la roue de la fortune, et les habitants qui
## complètent la table de poker.
##
## Elle montre l'état annoncé par Croupier. Tout suit l'horloge de l'hôte : les amis voient la même bille au même moment.

signal bruit(nom: String, ou: Vector3)

const GLISSE := 0.34                       # une carte ou une pile rejoint sa place
const RETOURNE := 0.30
const CARTE := Vector2(0.088, 0.123)
const H := PlanCasino.TABLE_H + 0.004
const BILLE_TOMBE := 6.6                   # secondes après le lancer
const DES_POSES := 2.3
const ROUE_ARRET := 6.8
const TAILLES := {"blackjack": 1.25, "baccara": 1.32, "poker": 1.30}


class CartePosee:
	var id := 0
	var de := Vector3.ZERO
	var vers := Vector3.ZERO
	var lacet := 0.0
	var depart := 0.0
	var montree := INF                     # heure où elle se retourne ; INF : elle reste cachée
	var finie := INF
	var taille := 1.0
	var bruitee := false


class PilePosee:
	var montant := 0
	var de := Vector3.ZERO
	var vers := Vector3.ZERO
	var depart := 0.0
	var finie := INF
	var haute := false                     # la réserve d'un joueur : plus de jetons, plus petits


var jeu := ""
var plan := {}
var casino: Casino
var heure := Callable()
var croupier: Habitant
var joueur: Node3D
var moi := Callable()                      # notre numéro ; nos gains à nous s'affichent dans EcranJeu
var etat := {}

var _cartes := {}
var _piles := {}
var _maille_cartes: MultiMesh
var _maille_jetons: MultiMesh
var _bille: MeshInstance3D
var _des: Array[MeshInstance3D] = []
var _anneau: MeshInstance3D                # à qui de jouer
var _robots := {}
var _actif := 0.0                          # jusqu'à quand il y a quelque chose à animer
var _manche := -1
var _debut := 0.0                          # heure où la manche a commencé
var _angle_roue := [0.0, 0.0]
var _dernier := -1                         # dernier numéro sorti
var _tic := 0


static func creer(t: Dictionary, lieu: Casino, horloge: Callable) -> TableVivante:
	var v := TableVivante.new()
	v.jeu = t["jeu"]
	v.name = "Table_" + v.jeu
	v.plan = t
	v.casino = lieu
	v.heure = horloge
	v.transform = Transform3D(Basis(Vector3.UP, PlanCasino.lacet_table(t)), Vector3(t["x"], 0, t["z"]))
	return v


func _ready() -> void:
	if jeu in TAILLES:
		var m := Vector3(CARTE.x * 0.5, 0, CARTE.y * 0.5)
		var rect := Lieu._en_maillage(PackedVector3Array([Vector3(-m.x, 0, -m.z), Vector3(m.x, 0, -m.z), Vector3(m.x, 0, m.z), Vector3(-m.x, 0, m.z)]),
			PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), PackedInt32Array([0, 1, 2, 0, 2, 3]))
		_maille_cartes = _multiple(rect, Lieu._shader("cartes", {"image": load("res://textures/cartes.png")}), 64)
	_maille_jetons = _multiple(_un_jeton(), Lieu._shader("jeton", {"joue": true}), 480)
	if jeu == "roulette":
		_bille = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.0145
		s.height = 0.029
		s.radial_segments = 12
		s.rings = 6
		_bille.mesh = s
		_bille.material_override = _uni(Color(1.0, 0.95, 0.88))
		_bille.layers = Lieu.COUCHE_SANS_REFLET
		add_child(_bille)
		_poser_bille(0.0)
	elif jeu == "des":
		var matiere := Lieu._shader("des", {})
		for i in 3:
			var d := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3.ONE * 0.078
			d.mesh = b
			d.material_override = matiere
			d.layers = Lieu.COUCHE_SANS_REFLET
			add_child(d)
			_des.append(d)
			d.transform = _de_pose(i, [6, 3, 5][i], 0)
	elif jeu in ["blackjack", "poker"]:
		_anneau = MeshInstance3D.new()
		var a := TorusMesh.new()
		a.inner_radius = 0.105
		a.outer_radius = 0.118
		a.rings = 32
		a.ring_segments = 6
		_anneau.mesh = a
		_anneau.material_override = _uni(Color(1.0, 0.72, 0.25))
		_anneau.layers = Lieu.COUCHE_SANS_REFLET
		_anneau.visible = false
		add_child(_anneau)


func _multiple(maillage: Mesh, matiere: Material, combien: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = maillage
	m.instance_count = combien
	m.visible_instance_count = 0
	var e := MultiMeshInstance3D.new()
	e.multimesh = m
	e.material_override = matiere
	e.layers = Lieu.COUCHE_SANS_REFLET
	e.custom_aabb = AABB(Vector3(-2.2, 0.5, -1.6), Vector3(4.4, 0.9, 3.2))
	add_child(e)
	return m


static func _uni(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


## Un jeton : même maillage que ceux du décor (UV2.x : 0 la tranche, 1 le dessus).
static func _un_jeton() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in 13:
		var a := TAU * i / 12.0
		for j in 2:
			v.append(Vector3(sin(a) * 0.031, 0.0101 * j, cos(a) * 0.031))
			uv.append(Vector2(i / 12.0, j))
			uv2.append(Vector2.ZERO)
	for i in 12:
		idx.append_array([i * 2, i * 2 + 1, i * 2 + 3, i * 2, i * 2 + 3, i * 2 + 2])
	var c := v.size()
	v.append(Vector3(0, 0.0101, 0))
	uv.append(Vector2.ZERO)
	uv2.append(Vector2(1, 0))
	for i in 13:
		var a := TAU * i / 12.0
		v.append(Vector3(sin(a) * 0.031, 0.0101, cos(a) * 0.031))
		uv.append(Vector2(sin(a), cos(a)))
		uv2.append(Vector2(1, 0))
	for i in 12:
		idx.append_array([c, c + 2 + i, c + 1 + i])
	return Lieu._en_maillage(v, uv, idx, uv2)


# --- Où vont les choses --------------------------------------------------------------------------------------------------------------

func _angle(i: int) -> float:
	return deg_to_rad(float((plan["places"] as Array)[i]))


func _bord(a: float, part: float, y := H) -> Vector3:
	var p := PlanCasino.bord_table(plan, a, part)
	return Vector3(p.x, y, p.y)


## Devant la place `i` ; `cote` : décalage vers la droite de celui qui y est assis.
func _devant(i: int, part: float, cote := 0.0) -> Vector3:
	var p := _bord(_angle(i), part)
	var vers := -Vector3(p.x, 0, p.z).normalized()
	return p + Vector3(-vers.z, 0, vers.x) * cote


func _chez_croupier() -> Vector3:
	if jeu == "roue":
		return Vector3(0, 0.57, -0.2)
	return _bord(deg_to_rad(float(plan["croupier"])), 0.90, H + 0.02)


func _chez(i: int) -> Vector3:
	if jeu == "roue":
		return Vector3(0, 0.57, 0.5)
	return _bord(_angle(i), 1.02, H + 0.02)


func _case(c: int, i: int) -> Vector3:
	var a := TAU * i / 6.0 + 0.5
	if jeu == "roue":
		return Vector3(lerpf(-0.70, 0.70, c / 4.0), 0.566, 0.16) + Vector3(sin(a) * 0.062, 0, cos(a) * 0.062)
	var r := DispositionTapis.de(jeu, c)
	var m := Vector2((r.get_center().x - 0.5) * 2.0 * float(plan["a"]), (r.get_center().y - 0.5) * 2.0 * float(plan["b"]))
	var ecart := minf(0.10, minf(r.size.x * float(plan["a"]), r.size.y * float(plan["b"])) - 0.031)
	return Vector3(m.x + sin(a) * maxf(ecart, 0.012), H, m.y + cos(a) * maxf(ecart, 0.012))


## Dans le monde, à la hauteur des yeux de celui qui est à la place `i`.
func _au_dessus(i: int, y := 1.62) -> Vector3:
	var q := PlanCasino.autour(plan, float((plan["places"] as Array)[i]))
	return Vector3(q.x, y, q.y)


# --- L'état change --------------------------------------------------------------------------------------------------------------------

func montrer(e: Dictionary) -> void:
	var avant := etat
	etat = e
	var t: float = heure.call()
	if e.is_empty():
		_cartes.clear()
		_piles.clear()
		_manche = -1
		_regler_robots([])
		_actif = t + 1.0
		return
	if int(e["manche"]) != _manche:
		_manche = e["manche"]
		_debut = t
		if avant.is_empty() and jeu != "poker":
			_debut = t - 30.0                                # on arrive en cours de route : tout est déjà posé
	if e.has("tirage"):
		if e["phase"] == PartieTirage.TIRAGE:
			_debut = float(e["fin"]) - float(PartieTirage.DUREES[jeu])
		elif e["phase"] == PartieTirage.RESULTAT and avant.is_empty():
			_debut = t - 30.0
		if not (e["passe"] as Array).is_empty() and jeu == "roulette" and e["phase"] != PartieTirage.TIRAGE:
			_dernier = e["passe"][0]
		if jeu == "roue" and e["phase"] == PartieTirage.TIRAGE and (avant.is_empty() or avant["phase"] != PartieTirage.TIRAGE):
			var vise := TAU * int(e["tirage"][0]) / Regles.SECTEURS.size()
			var de := casino.roue.rotation.z
			_angle_roue = [de, de + TAU * 5.0 + fposmod(vise - de, TAU)]
	_ranger_cartes(_cartes_voulues(e), t)
	_ranger_piles(_piles_voulues(e), t, e, avant)
	_montrer_tour(e)
	if jeu == "poker":
		_regler_robots(e["places"])
	_annoncer(e, avant)
	_actif = maxf(_actif, t + 1.6)
	if e.has("tirage") and e["phase"] == PartieTirage.TIRAGE:
		_actif = maxf(_actif, float(e["fin"]) + 1.0)


func _annoncer(e: Dictionary, avant: Dictionary) -> void:
	if avant.is_empty():
		return
	var fini: bool = e["phase"] == (PartiePoker.ABATTAGE if jeu == "poker" else (PartieBlackjack.RESULTAT if jeu == "blackjack" else PartieTirage.RESULTAT))
	var l: Array = e["places"]
	for i in l.size():
		var p: Dictionary = l[i]
		if p.is_empty() or (moi.is_valid() and p["id"] == moi.call()):
			continue
		if fini and avant["phase"] != e["phase"] and int(p["gain"]) > 0:
			_dire(i, "+ " + DessinsJeu.somme(p["gain"]), Color("ffd35e"), 2.8)
		elif jeu == "poker":
			var q: Dictionary = avant["places"][i]
			if p["geste"] != "" and (q.is_empty() or q["geste"] != p["geste"] or q["mise"] != p["mise"]):
				_dire(i, p["geste"], Color("fff0dc"), 1.5)


## Un mot qui monte au-dessus d'un joueur.
func _dire(i: int, texte: String, couleur: Color, duree: float) -> void:
	var l := Label3D.new()
	l.text = texte
	l.font = Cadre.police()
	l.font_size = 52
	l.outline_size = 16
	l.pixel_size = 0.0028
	l.modulate = couleur
	l.outline_modulate = Color(0.10, 0.03, 0.14, 0.95)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.shaded = false
	l.layers = Lieu.COUCHE_SANS_REFLET
	casino.add_child(l)
	l.position = _au_dessus(i, 1.95 if plan.get("debout", false) else 1.52)
	var t := l.create_tween().set_parallel()
	t.tween_property(l, "position:y", l.position.y + 0.30, duree).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(duree - 0.5)
	t.tween_property(l, "outline_modulate:a", 0.0, 0.5).set_delay(duree - 0.5)
	t.chain().tween_callback(l.queue_free)


func _montrer_tour(e: Dictionary) -> void:
	if _anneau == null:
		return
	var i: int = e["tour"]
	_anneau.visible = i >= 0 and i < (plan["places"] as Array).size()
	if _anneau.visible:
		_anneau.position = _devant(i, 0.70) if jeu == "blackjack" else _devant(i, 0.72)


# --- Cartes ---------------------------------------------------------------------------------------------------------------------------

## Les cartes qui doivent être sur la table : [clé, carte, place, orientation, heure du départ, taille].
func _cartes_voulues(e: Dictionary) -> Array[Array]:
	var r: Array[Array] = []
	match jeu:
		"blackjack": _cartes_blackjack(e, r)
		"baccara": _cartes_baccara(e, r)
		"poker": _cartes_poker(e, r)
	return r


## L'orientation qui met le haut d'une carte dans cette direction.
static func _haut_vers(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


func _cartes_blackjack(e: Dictionary, r: Array[Array]) -> void:
	var l: Array = e["places"]
	var servis: Array[int] = []
	for i in l.size():
		if not (l[i] as Dictionary).is_empty() and not (l[i]["mains"] as Array).is_empty():
			servis.append(i)
	var n := servis.size() + 1
	for i in servis:
		var mains: Array = l[i]["mains"]
		var vers := -_bord(_angle(i), 1.0, 0.0).normalized()
		var droite := Vector3(-vers.z, 0, vers.x)
		var large := 0.052
		for k in mains.size():
			var c: Array = mains[k]["c"]
			var o := _devant(i, 0.445) + droite * ((k - (mains.size() - 1) * 0.5) * 0.21 - (c.size() - 1) * large * 0.5)
			for j in c.size():
				var quand := _debut + PartieBlackjack.DONNE * (servis.find(i) + j * n) if j < 2 and mains.size() == 1 else 0.0
				r.append(["%d/%d/%d" % [i, k, j], c[j], o + droite * large * j + vers * 0.012 * j + Vector3(0, 0.0013 * j, 0), _haut_vers(vers), quand, 1.0])
	var dc: Array = e["croupier"]
	var ou := _bord(deg_to_rad(float(plan["croupier"])), 0.66)
	var vers_c := ou.normalized()
	for j in dc.size():
		var x := (j - (dc.size() - 1) * 0.5) * 0.118
		r.append(["c/%d" % j, dc[j], ou + Vector3(-vers_c.z, 0, vers_c.x) * x + Vector3(0, 0.0013 * j, 0), _haut_vers(vers_c), _debut + PartieBlackjack.DONNE * (n - 1 + j * n) if j < 2 else 0.0, 1.0])


## Quand part la carte `j` de la main `m` (0 joueur, 1 banque), en secondes depuis le début du tirage.
static func quand_baccara(m: int, j: int) -> float:
	return [0.25 + 0.5 * m, 1.25 + 0.5 * m, 3.1 + 1.2 * m][j]


func _cartes_baccara(e: Dictionary, r: Array[Array]) -> void:
	var t: Array = e["tirage"]
	if t.is_empty():
		return
	var nj: int = t[0]
	var mains := [t.slice(1, 1 + nj), t.slice(1 + nj)]
	for m in 2:
		var c: Array = mains[m]
		var x := (0.335 if m == 0 else 0.665) - 0.5
		var o := Vector3(x * 2.0 * float(plan["a"]), H, (0.2275 - 0.5) * 2.0 * float(plan["b"]))
		for j in c.size():
			var quand: float = _debut + quand_baccara(m, j)
			var p := o + Vector3((j - 0.5) * 0.128 - (0.075 if c.size() == 3 else 0.0), 0, 0)
			if j == 2:
				p = o + Vector3(0.212, 0, 0)
			r.append(["%d/%d" % [m, j], c[j], p, PI * 0.5 if j == 2 else 0.0, quand, 1.0])


func _cartes_poker(e: Dictionary, r: Array[Array]) -> void:
	var l: Array = e["places"]
	var servis: Array[int] = []
	for i in l.size():
		if not (l[i] as Dictionary).is_empty() and l[i]["etat"] in [PartiePoker.EN_JEU, PartiePoker.TAPIS]:
			servis.append(i)
	for i in servis:
		var c: Array = l[i]["c"]
		var vers := -_bord(_angle(i), 1.0, 0.0).normalized()
		var droite := Vector3(-vers.z, 0, vers.x)
		var o := _devant(i, 0.80, -0.10)
		for j in c.size():
			r.append(["%d/%d" % [i, j], c[j], o + droite * 0.085 * j + vers * 0.008 * j + Vector3(0, 0.0014 * j, 0), _haut_vers(vers) - 0.07 * (2 * j - 1), _debut + 0.16 * (servis.find(i) + j * servis.size()), 1.0])
	var com: Array = e["tableau"]
	var t: float = heure.call()
	for j in com.size():
		r.append(["t/%d" % j, com[j], Vector3((j - 2) * 0.2578, H, -0.076), 0.0, t + 0.18 * j if j < 3 else 0.0, 1.62])


func _ranger_cartes(voulues: Array[Array], t: float) -> void:
	if _maille_cartes == null:
		return
	var vues := {}
	var sabot := _chez_croupier()
	for v in voulues:
		vues[v[0]] = true
		var c: CartePosee = _cartes.get(v[0])
		if c == null or c.finie < INF:
			c = CartePosee.new()
			c.id = v[1]
			c.de = sabot
			c.vers = v[2]
			c.lacet = v[3]
			c.depart = maxf(v[4], t) if float(v[4]) > t - 3.0 else t - 3.0
			c.montree = c.depart + GLISSE * 0.8 if c.id != Regles.CACHEE else INF
			c.taille = float(TAILLES[jeu]) * float(v[5])
			c.bruitee = float(v[4]) < t - 3.0 and float(v[4]) != 0.0
			if float(v[4]) == 0.0:                          # une carte tirée maintenant
				c.depart = t
				c.montree = t + GLISSE * 0.8 if c.id != Regles.CACHEE else INF
			_cartes[v[0]] = c
			_actif = maxf(_actif, c.depart + 1.2)
			continue
		if c.id != v[1]:
			if c.id == Regles.CACHEE:
				c.montree = t
				bruit.emit("carte", global_position)
			c.id = v[1]
		if c.vers.distance_squared_to(v[2]) > 0.00001:
			c.de = _ou(c.de, c.vers, c.depart, t)
			c.vers = v[2]
			c.depart = minf(t, maxf(c.depart, t - GLISSE)) if t < c.depart else t
	for cle: String in _cartes:
		var c: CartePosee = _cartes[cle]
		if not vues.has(cle) and c.finie == INF:
			c.de = _ou(c.de, c.vers, c.depart, t)
			c.vers = sabot
			c.depart = t
			c.finie = t + GLISSE


static func _ou(de: Vector3, vers: Vector3, depart: float, t: float) -> Vector3:
	return de.lerp(vers, ease(clampf((t - depart) / GLISSE, 0.0, 1.0), 0.45))


func _dessiner_cartes(t: float) -> void:
	var n := 0
	for cle: String in _cartes.keys():
		var c: CartePosee = _cartes[cle]
		if t > c.finie:
			_cartes.erase(cle)
			continue
		if t < c.depart or n >= _maille_cartes.instance_count:
			continue
		if not c.bruitee:
			c.bruitee = true
			bruit.emit("carte", global_position)
		var q := clampf((t - c.montree) / RETOURNE, 0.0, 1.0) if c.montree < INF else 0.0
		q = smoothstep(0.0, 1.0, q)
		var p := _ou(c.de, c.vers, c.depart, t)
		p.y += sin(PI * clampf((t - c.depart) / GLISSE, 0.0, 1.0)) * 0.03 + sin(PI * q) * CARTE.x * 0.62 * c.taille
		var b := Basis(Vector3.UP, c.lacet) * Basis(Vector3.BACK, PI * (1.0 - q))
		_maille_cartes.set_instance_transform(n, Transform3D(b.scaled(Vector3.ONE * c.taille), p))
		_maille_cartes.set_instance_custom_data(n, Color(maxi(c.id, 0) / 64.0, 0, 0, 0))
		n += 1
	_maille_cartes.visible_instance_count = n


# --- Jetons ------------------------------------------------------------------------------------------------------------------------------

## Les piles qui doivent être sur la table : clé -> [montant, place, réserve ?].
func _piles_voulues(e: Dictionary) -> Dictionary:
	var r := {}
	var l: Array = e["places"]
	for i in l.size():
		var p: Dictionary = l[i]
		if p.is_empty():
			continue
		if jeu == "poker":
			if int(p["mise"]) > 0:
				r["%d/m" % i] = [p["mise"], _devant(i, 0.56, 0.04), false]
			if int(p["pile"]) > 0:
				r["%d/p" % i] = [p["pile"], _devant(i, 0.82, 0.24), true]
		elif jeu == "blackjack":
			if e["phase"] == Partie.MISES:
				if (p["mises"] as Dictionary).has(0):
					r["%d/0" % i] = [p["mises"][0], _devant(i, 0.70), false]
				continue
			var mains: Array = p["mains"]
			for k in mains.size():
				var ou := _devant(i, 0.70, (k - (mains.size() - 1) * 0.5) * 0.12)
				var rend: float = mains[k].get("r", 1.0)
				if rend > 0.0:
					r["%d/%d" % [i, k]] = [mains[k]["m"], ou, false]
				if rend > 1.0:
					r["%d/%d/g" % [i, k]] = [int(float(mains[k]["m"]) * (rend - 1.0)), ou + (_devant(i, 0.70, 0.075) - _devant(i, 0.70)), false]
		else:
			for c: int in p["mises"]:
				var m: int = p["mises"][c]
				var rend := 1.0
				if e["phase"] == PartieTirage.RESULTAT and not (e["tirage"] as Array).is_empty():
					rend = Regles.rapport(jeu, c, e["tirage"])
				if rend > 0.0:
					r["%d/%d" % [i, c]] = [m, _case(c, i), false]
				if rend > 1.0:
					r["%d/%d/g" % [i, c]] = [int(m * (rend - 1.0)), _case(c, i) + Vector3(0.068, 0, 0), false]
	if jeu == "poker":
		var pot := int(e["pot"])
		for p: Dictionary in l:
			pot -= int(p.get("mise", 0))
		if pot > 0 and e["phase"] != PartiePoker.ABATTAGE:
			r["pot"] = [pot, Vector3(0, H, -0.44), true]
		if e["donneur"] >= 0 and not (l[e["donneur"]] as Dictionary).is_empty() and e["phase"] != PartiePoker.ATTENTE:
			r["donneur"] = [-1, _devant(e["donneur"], 0.66, -0.20), false]
	return r


func _ranger_piles(voulues: Dictionary, t: float, e: Dictionary, avant: Dictionary) -> void:
	var son := ""
	for cle: String in voulues:
		var v: Array = voulues[cle]
		var p: PilePosee = _piles.get(cle)
		if p == null or p.finie < INF:
			p = PilePosee.new()
			p.vers = v[1]
			p.haute = v[2]
			p.depart = t if not avant.is_empty() else t - 9.0
			if cle.ends_with("/g"):
				p.de = _chez_croupier()
			elif cle == "pot":
				p.de = p.vers
			else:
				p.de = _chez(int(cle.get_slice("/", 0))) if cle != "donneur" else _chez_croupier()
			_piles[cle] = p
			son = "jeton"
		elif p.vers.distance_squared_to(v[1]) > 0.0001:
			p.de = _ou(p.de, p.vers, p.depart, t)
			p.vers = v[1]
			p.depart = t
		if p.montant < int(v[0]) and p.montant > 0:
			son = "jeton"
		p.montant = v[0]
	for cle: String in _piles:
		var p: PilePosee = _piles[cle]
		if voulues.has(cle) or p.finie < INF:
			continue
		p.de = _ou(p.de, p.vers, p.depart, t)
		p.depart = t
		p.finie = t + GLISSE * 1.4
		p.vers = _ou_part(cle, e)
		son = "jeton"
	if son != "" and not avant.is_empty():
		bruit.emit(son, global_position)


## Une pile qui quitte le tapis : au croupier si elle est perdue, à son joueur s'il la reprend, au pot, ou au gagnant.
func _ou_part(cle: String, e: Dictionary) -> Vector3:
	if jeu == "poker":
		if cle.ends_with("/m"):
			return Vector3(0, H, -0.44)
		if cle == "pot":
			var l: Array = e["places"]
			for i in l.size():
				if not (l[i] as Dictionary).is_empty() and int(l[i]["gain"]) > 0:
					return _devant(i, 0.82, 0.24)
		return _chez(int(cle.get_slice("/", 0))) if cle.ends_with("/p") else _chez_croupier()
	return _chez(int(cle.get_slice("/", 0))) if e["phase"] == Partie.MISES else _chez_croupier()


## Les jetons d'une somme, du plus gros au plus petit. Une réserve est changée en petite monnaie : la pile se voit mieux.
static func monnaie(n: int, haute := false) -> Array[int]:
	var r: Array[int] = []
	var plus := n
	if haute:
		plus = maxi(n / 3, 10)
	for k in range(DessinsJeu.JETONS.size() - 1, -1, -1):
		var v := DessinsJeu.JETONS[k]
		while n >= v and v <= plus and r.size() < 24:
			r.append(v)
			n -= v
			if haute and n / v < 2 and k > 0:                 # on garde de quoi remplir avec des plus petits
				break
	return r


func _dessiner_jetons(t: float) -> void:
	var n := 0
	for cle: String in _piles.keys():
		var p: PilePosee = _piles[cle]
		if t > p.finie:
			_piles.erase(cle)
			continue
		var o := _ou(p.de, p.vers, p.depart, t)
		var tous := monnaie(p.montant, p.haute)
		if cle == "donneur":
			tous = [-1]
		var haut := 8 if p.haute else 9
		for k in tous.size():
			if n >= _maille_jetons.instance_count:
				break
			var colonne := k / haut
			var g := fmod(k * 2.399 + cle.hash() % 7, TAU)
			var q := o + Vector3([0.0, 0.066, 0.033][colonne % 3], 0.0105 * (k % haut), [0.0, 0.0, 0.058][colonne % 3]) + Vector3(sin(g), 0, cos(g)) * 0.0015
			_maille_jetons.set_instance_transform(n, Transform3D(Basis(Vector3.UP, g), q))
			_maille_jetons.set_instance_custom_data(n, Color((5 if tous[k] < 0 else int(DessinsJeu.ORDRE_TONS[tous[k]])) / 10.0, 0, 0, 0))
			n += 1
	_maille_jetons.visible_instance_count = n


# --- Bille, dés, roue ------------------------------------------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(global_position) > 400.0:
		return
	var t: float = heure.call()
	if jeu == "roulette":
		casino.cylindre.rotation.y = fposmod(t * 0.5, TAU)
		_poser_bille(t)
	if _anneau and _anneau.visible:
		var g := 1.0 + 0.05 * sin(t * 5.0)
		_anneau.scale = Vector3(g, 0.4, g)
	if t > _actif:
		return
	if _maille_cartes:
		_dessiner_cartes(t)
	_dessiner_jetons(t)
	if jeu == "des":
		_lancer_des(t)
	elif jeu == "roue":
		_tourner_roue(t)


## La bille court sur le bord du cylindre, ralentit, tombe et rebondit dans sa case, puis tourne avec elle.
func _poser_bille(t: float) -> void:
	var tire: Array = etat.get("tirage", [])
	var n := int(tire[0]) if not tire.is_empty() else _dernier
	_bille.visible = n >= 0
	if n < 0:
		return
	var case_ := TAU * Regles.CYLINDRE.find(n) / 37.0
	var angle := case_ - t * 0.5
	var r := 0.228
	var y := 0.024
	if not tire.is_empty():
		var u := _debut + BILLE_TOMBE - t
		if u > 6.4:
			_bille.visible = false                          # le croupier l'a encore en main
			return
		if u > 0.0:
			angle = case_ - (t + u) * 0.5 - (1.5 * u + 0.75 * u * u)
			var f := clampf(u / 1.9, 0.0, 1.0)
			r = lerpf(0.228, 0.398, smoothstep(0.0, 1.0, f))
			y = lerpf(0.024, 0.052, f) + absf(sin(u * 7.0)) * 0.05 * (1.0 - f) * minf(u * 2.0, 1.0)
			var saut := int(u * 7.0 / PI) if u < 1.9 else -1
			if saut >= 0 and saut != _tic:
				bruit.emit("tic", global_position)
			_tic = saut
	_bille.position = Vector3(PlanCasino.CYLINDRE.x + sin(angle) * r, PlanCasino.TABLE_H + 0.055 + y, PlanCasino.CYLINDRE.y - cos(angle) * r)


const FACES: Array[Vector3] = [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.DOWN]

func _de_pose(i: int, valeur: int, graine: int) -> Transform3D:
	var n := FACES[valeur - 1]
	var b := Basis(Vector3.RIGHT, PI) if valeur == 6 else (Basis(Quaternion(n, Vector3.UP)) if valeur > 1 else Basis.IDENTITY)
	b = Basis(Vector3.UP, 0.7 * sin(graine * 1.7 + i * 2.1)) * b
	return Transform3D(b, Vector3(-1.22 + 0.13 * i, H + 0.039, -0.36 - 0.05 * i + 0.03 * sin(graine * 2.3 + i * 4.0)))


func _lancer_des(t: float) -> void:
	var tire: Array = etat.get("tirage", [])
	if tire.is_empty():
		return
	for i in 3:
		var pose := _de_pose(i, tire[i], _manche)
		var u := clampf((t - _debut - 0.35 - 0.10 * i) / (DES_POSES - 0.35), 0.0, 1.0)
		var tour := (1.0 - ease(u, 0.4)) * (15.0 + 3.0 * i)
		var axe := Vector3(sin(_manche + i * 1.3), 0.35, cos(_manche * 1.9 + i)).normalized()
		var de := Vector3(-0.10 + 0.09 * i, H + 0.32, -0.62)
		var p := de.lerp(pose.origin, ease(u, 0.55))
		var haut := absf(cos(u * PI * 2.5)) * 0.24 * pow(1.0 - u, 1.4)
		p.y = pose.origin.y + haut
		if u <= 0.0:
			p = de + Vector3(0.012 * sin(t * 40.0 + i), 0.012 * sin(t * 51.0 + i), 0)
		_des[i].transform = Transform3D(Basis(axe, tour) * pose.basis, p)
	var choc := int((t - _debut - 0.35) / (DES_POSES - 0.35) * 2.5 + 0.5)
	if choc != _tic and choc > 0 and choc < 4:
		bruit.emit("de", global_position)
	_tic = choc


func _tourner_roue(t: float) -> void:
	if (etat.get("tirage", []) as Array).is_empty() or etat["phase"] != PartieTirage.TIRAGE:
		if _angle_roue[1] != 0.0 and not (etat.get("tirage", []) as Array).is_empty():
			casino.roue.rotation.z = _angle_roue[1]
		return
	var u := clampf((t - _debut) / ROUE_ARRET, 0.0, 1.0)
	casino.roue.rotation.z = lerpf(_angle_roue[0], _angle_roue[1], 1.0 - pow(1.0 - u, 2.6))
	var cran := int(casino.roue.rotation.z / TAU * Regles.SECTEURS.size() + 0.5)
	if cran != _tic:
		bruit.emit("tic", global_position)
	_tic = cran


# --- Les habitants qui jouent au poker ----------------------------------------------------------------------------------------------------------

func _regler_robots(places_: Array) -> void:
	var la := {}
	for i in places_.size():
		var p: Dictionary = places_[i]
		if not p.is_empty() and p["robot"]:
			la[p["id"]] = i
	for id: int in _robots.keys():
		if not la.has(id):
			(_robots[id] as Node).queue_free()
			_robots.erase(id)
	for id: int in la:
		if _robots.has(id):
			continue
		var h := Habitant.creer(id in [-2, -4], 40 - id)
		h.vie = Habitant.Vie.ASSIS
		h.nom = PartiePoker.ROBOTS[-1 - id][0]
		h.lieu = casino
		h.attention = joueur
		var q := PlanCasino.autour(plan, float((plan["places"] as Array)[la[id]]))
		h.position = Vector3(q.x, 0, q.y)
		h.rotation.y = deg_to_rad(q.z)
		casino.add_child(h)
		var l := Label3D.new()
		l.text = h.nom
		l.font = Cadre.police()
		l.font_size = 40
		l.outline_size = 12
		l.pixel_size = 0.0024
		l.modulate = Color("f0a8e6")
		l.outline_modulate = Color(0.10, 0.04, 0.16, 0.9)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.shaded = false
		l.layers = Lieu.COUCHE_SANS_REFLET
		l.position.y = 1.44
		h.add_child(l)
		_robots[id] = h
