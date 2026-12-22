class_name Ossature
extends RefCounted
## Traduit une Pose pour un squelette : pieds posés au sol, genoux et coudes pliés du bon côté, dos en courbe, mains sur
## leur but. Marche avec les deux familles de squelettes (membres de LIFE et habitants), sans toucher aux longueurs.

enum {BASSIN, DOS_1, DOS_2, DOS_3, COU, TETE, CLAV_G, BRAS_G, COUDE_G, MAIN_G, CLAV_D, BRAS_D, COUDE_D, MAIN_D,
	CUISSE_G, GENOU_G, PIED_G, POINTE_G, CUISSE_D, GENOU_D, PIED_D, POINTE_D, NOMBRE}

const MEMBRE: Array[String] = ["mixamorig_Hips", "mixamorig_Spine", "mixamorig_Spine1", "mixamorig_Spine2", "mixamorig_Neck", "mixamorig_Head",
	"mixamorig_LeftShoulder", "mixamorig_LeftArm", "mixamorig_LeftForeArm", "mixamorig_LeftHand",
	"mixamorig_RightShoulder", "mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_RightHand",
	"mixamorig_LeftUpLeg", "mixamorig_LeftLeg", "mixamorig_LeftFoot", "mixamorig_LeftToeBase",
	"mixamorig_RightUpLeg", "mixamorig_RightLeg", "mixamorig_RightFoot", "mixamorig_RightToeBase"]
const HABITANT: Array[String] = ["Bip01 Pelvis", "Bip01 Spine", "Bip01 Spine1", "Bip01 Spine2", "Bip01 Neck", "Bip01 Head",
	"Bip01 L Clavicle", "Bip01 L UpperArm", "Bip01 L Forearm", "Bip01 L Hand", "Bip01 R Clavicle", "Bip01 R UpperArm", "Bip01 R Forearm", "Bip01 R Hand",
	"Bip01 L Thigh", "Bip01 L Calf", "Bip01 L Foot", "Bip01 L Toe0", "Bip01 R Thigh", "Bip01 R Calf", "Bip01 R Foot", "Bip01 R Toe0"]

var s: Skeleton3D
var membre := false
var dame := false
var echelle := 1.0                                 # du squelette au personnage
var hauteur := 1.0                                # du sol au bassin, debout
var epaules := 1.4                                 # du sol aux épaules
var ecart := 0.10                                  # entre le milieu du corps et une cheville

var _i := PackedInt32Array()                       # rôle -> os
var _par := PackedInt32Array()                     # rôle -> rôle du parent (-1 : un autre os)
var _repos: Array[Transform3D] = []
var _entre: Array[Transform3D] = []                  # du rôle parent au vrai parent, quand un os inconnu les sépare
var _muets := PackedInt32Array()                   # ces os inconnus, laissés au repos
var _loc := PackedVector3Array()                   # place dans le repère du parent
var _k: Array[Basis] = []                          # du repère « direction + pliure » vers l'os
var _long := PackedFloat32Array()                  # longueur jusqu'à l'os suivant
var _g: Array[Transform3D] = []
var _cheville: Array[Vector3] = []                 # cheville vue depuis la boule du pied
var _boule: Array[Vector3] = []                    # boule du pied vue depuis le point sous la cheville
var _doigts: Array[Array] = [[], []]               # [os, repos, axe de pliure]


static func lire(squelette: Skeleton3D) -> Ossature:
	var o := Ossature.new()
	o._lire(squelette)
	return o


## Pose de repos d'un os, en mètres : certains squelettes sont dessinés à une autre taille que leur personnage.
func _repos_de(i: int) -> Transform3D:
	var t := s.get_bone_global_rest(i)
	t.origin *= echelle
	return t


func _lire(squelette: Skeleton3D) -> void:
	s = squelette
	echelle = s.global_basis.get_scale().x if s.is_inside_tree() else 1.0
	membre = s.find_bone("mixamorig_Hips") >= 0
	var noms := MEMBRE if membre else HABITANT
	var role_de := {}
	for r in NOMBRE:
		var i := s.find_bone(noms[r])
		_i.append(i)
		role_de[i] = r
		_repos.append(_repos_de(i) if i >= 0 else Transform3D.IDENTITY)
		_g.append(_repos[r])
	for r in NOMBRE:
		var p := s.get_bone_parent(_i[r]) if _i[r] >= 0 else -1
		var direct := p
		while p >= 0 and not role_de.has(p):                      # un os de plus dans la chaîne : on remonte jusqu'au connu
			_muets.append(p)
			p = s.get_bone_parent(p)
		_entre.append((_repos[role_de[p]].affine_inverse() * _repos_de(direct)) if p >= 0 and p != direct else Transform3D.IDENTITY)
		_par.append(role_de.get(p, -1))
		_loc.append((_repos[_par[r]].affine_inverse() * _repos[r]).origin if _par[r] >= 0 else _repos[r].origin)
		_long.append(0.0)
		_k.append(Basis.IDENTITY)
	var sol := minf(_repos[POINTE_G].origin.y, 0.0)
	hauteur = _repos[BASSIN].origin.y
	epaules = _repos[BRAS_G].origin.y
	ecart = clampf(absf(_repos[PIED_G].origin.x), 0.07, 0.12)
	for c in 2:
		var b := BRAS_G if c == 0 else BRAS_D
		var j := CUISSE_G if c == 0 else CUISSE_D
		for m: Array in [[b, b + 1, b + 2, Vector3.FORWARD], [j, j + 1, j + 2, Vector3.BACK]]:
			var a := _repos[m[0]].origin
			var e := _repos[m[1]].origin
			var f := _repos[m[2]].origin
			var n := (f - a).cross(m[3] as Vector3).normalized()
			_long[m[0]] = a.distance_to(e)
			_long[m[1]] = e.distance_to(f)
			_k[m[0]] = _cadre((e - a).normalized(), n).transposed() * _repos[m[0]].basis.orthonormalized()
			_k[m[1]] = _cadre((f - e).normalized(), n).transposed() * _repos[m[1]].basis.orthonormalized()
		var ch := _repos[j + 2].origin
		var po := _repos[j + 3].origin if _i[j + 3] >= 0 else ch + Vector3(0, -0.08, 0.13)
		_boule.append(Vector3(0, 0, maxf(po.z - ch.z, 0.10)))
		_cheville.append(Vector3(0, ch.y - sol, -maxf(po.z - ch.z, 0.10)))
		_lire_main(c, b + 2)


## Repère de la main (doigts, paume) et os des doigts.
func _lire_main(c: int, r: int) -> void:
	var cote := "Left" if c == 0 else "Right"
	var l := "L" if c == 0 else "R"
	var place := func(doigt: int, phalange: int) -> int:
		if membre:
			return s.find_bone("mixamorig_%sHand%s%d" % [cote, ["Thumb", "Index", "Middle", "Ring", "Pinky"][doigt], phalange + 1])
		return s.find_bone("Bip01 %s Finger%d%s" % [l, doigt, "" if phalange == 0 else str(phalange)])
	var ici := _repos[r].origin
	var d := (ici - _repos[r - 1].origin).normalized()
	var large := Vector3.BACK
	var milieu: int = place.call(2, 0)
	if milieu < 0:
		milieu = place.call(1, 0)
	if milieu >= 0:
		d = (_repos_de(milieu).origin - ici).normalized()
	if place.call(1, 0) >= 0 and place.call(4, 0) >= 0:
		large = (_repos_de(place.call(1, 0)).origin - _repos_de(place.call(4, 0)).origin).normalized()
	var p := d.cross(large).normalized() * (1.0 if c == 0 else -1.0)
	_k[r] = _cadre(d, p).transposed() * _repos[r].basis.orthonormalized()
	for doigt in 5:
		for phalange in 3:
			var i: int = place.call(doigt, phalange)
			if i < 0:
				continue
			# Plier vers la paume : on tourne la direction du doigt vers la paume.
			var axe := d.cross(p) if doigt > 0 else (d.cross(p) * 0.4 + d * (0.7 if c == 0 else -0.7)).normalized()
			_doigts[c].append([i, s.get_bone_rest(i).basis.get_rotation_quaternion(), (s.get_bone_global_rest(i).basis.orthonormalized().transposed() * axe).normalized(), doigt])


## Plie les doigts d'une main : 0 à plat, 1 poing fermé.
func plier_doigts(c: int, pli: float, force := 1.0) -> void:
	for f: Array in _doigts[c]:
		var a := pli * (1.25 if f[3] > 0 else 0.5) * (0.8 + 0.09 * float(f[3]))
		var q := (f[1] as Quaternion) * Quaternion(f[2] as Vector3, a)
		s.set_bone_pose_rotation(f[0], q if force >= 1.0 else s.get_bone_pose_rotation(f[0]).slerp(q, force))


static func _cadre(d: Vector3, n: Vector3) -> Basis:
	var y := (n - d * n.dot(d)).normalized()
	if y.length_squared() < 0.5:
		y = d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
	return Basis(d, y, d.cross(y))


## Articulation du milieu, pour aller de `a` à `c` avec des segments `la` et `lb`, le coude (ou le genou) vers `cote`.
static func _plier(a: Vector3, c: Vector3, la: float, lb: float, cote: Vector3) -> Vector3:
	var d := c - a
	var l := clampf(d.length(), absf(la - lb) + 0.01, la + lb - 0.0008)
	d = d.normalized() if d.length_squared() > 0.000001 else Vector3.DOWN
	var x := (la * la + l * l - lb * lb) / (2.0 * l)
	var p := cote - d * cote.dot(d)
	p = p.normalized() if p.length_squared() > 0.000001 else d.cross(Vector3.RIGHT).normalized()
	return a + d * x + p * sqrt(maxf(la * la - x * x, 0.0))


## Où sera le poignet si l'on suit seulement les directions des bras.
func applique_a(c: int, p: Pose) -> Vector3:
	var r := BRAS_G if c == 0 else BRAS_D
	var m := Vector3(1.0 if c == 0 else -1.0, 1, 1)
	return _g[r].origin + p.b_buste * ((p.haut[c].normalized() * m) * _long[r] + (p.avant[c].normalized() * m) * _long[r + 1])


## Où seront les lèvres dans cette pose (pour y porter une flûte).
func levres_estimees(p: Pose) -> Vector3:
	var milieu := (_repos[BRAS_G].origin + _repos[BRAS_D].origin) * 0.5
	var cou := (epaule_estimee(p, 0) + epaule_estimee(p, 1)) * 0.5
	return cou + p.b_buste.slerp(p.b_tete, 0.35) * (_repos[TETE].origin - milieu) + p.b_tete * (Vector3(0, 0.028, 0.098) if membre else Vector3(0, 0.030, 0.110))


## Longueur utile d'un bras, de l'épaule au poignet.
func portee_bras() -> float:
	return (_long[BRAS_G] + _long[COUDE_G]) * 0.985


## Où sera l'épaule `c` dans cette pose (pour y accorder les mains avant de poser le squelette).
func epaule_estimee(p: Pose, c: int) -> Vector3:
	var r := BRAS_G if c == 0 else BRAS_D
	var pli := _repos[DOS_2].origin
	return _caler(p) + p.b_bassin.slerp(p.b_buste, 0.3) * (pli - _repos[BASSIN].origin) + p.b_buste * (_repos[r].origin - pli)


var _chevilles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _b_pied: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]

## Place les chevilles, puis baisse le bassin si les jambes sont trop courtes ; renvoie la place du bassin.
func _caler(p: Pose) -> Vector3:
	var chevilles := _chevilles
	var b_pied := _b_pied
	var place := Vector3(p.bassin.x, hauteur + p.bassin.y, p.bassin.z)
	for c in 2:
		var j := CUISSE_G if c == 0 else CUISSE_D
		var tour := Basis(Vector3.UP, p.pied_lacet[c])
		b_pied[c] = tour * Basis(Vector3.RIGHT, p.pied_leve[c])
		if p.pied_leve[c] >= 0.0:                                 # le talon se lève : on tourne autour de la boule du pied
			chevilles[c] = p.pied[c] + tour * _boule[c] + b_pied[c] * _cheville[c]
		else:                                                     # la pointe se lève : on tourne autour du talon
			chevilles[c] = p.pied[c] + b_pied[c] * Vector3(0, _cheville[c].y, 0)
		var hanche := place + p.b_bassin * (_repos[j].origin - _repos[BASSIN].origin)
		var e := chevilles[c] - hanche
		var portee := (_long[j] + _long[j + 1]) * 0.996
		var a_plat := minf(Vector2(e.x, e.z).length(), portee * 0.92)
		var limite := chevilles[c].y + sqrt(portee * portee - a_plat * a_plat)
		if hanche.y > limite:
			place.y -= hanche.y - limite
	return place


## Pose le squelette. `f` : 0 laisse l'animation en cours, 1 la remplace.
func appliquer(p: Pose, f := 1.0) -> void:
	var place := _caler(p)
	var chevilles := _chevilles
	var b_pied := _b_pied
	# --- Tronc
	_g[BASSIN] = Transform3D(p.b_bassin * _repos[BASSIN].basis, place)
	_suivre(DOS_1, p.b_bassin.slerp(p.b_buste, 0.22))
	_suivre(DOS_2, p.b_bassin.slerp(p.b_buste, 0.62))
	_suivre(DOS_3, p.b_buste)
	_suivre(COU, p.b_buste.slerp(p.b_tete, 0.42))
	_suivre(TETE, p.b_tete)
	_placer_bras(p, p.b_buste)
	# --- Jambes
	for c in 2:
		var j := CUISSE_G if c == 0 else CUISSE_D
		var cote := 1.0 if c == 0 else -1.0
		var a := _g[_par[j]] * _loc[j] if _par[j] >= 0 else _repos[j].origin
		var devant := (p.b_bassin.z + Basis(Vector3.UP, p.pied_lacet[c]).z * 1.2).normalized() + p.b_bassin.x * cote * p.genou[c]
		var e := _plier(a, chevilles[c], _long[j], _long[j + 1], devant)
		var fin := e + (chevilles[c] - e).normalized() * _long[j + 1]
		var n := (fin - a).cross(devant).normalized()
		_g[j] = Transform3D(_cadre((e - a).normalized(), n) * _k[j], a)
		_g[j + 1] = Transform3D(_cadre((fin - e).normalized(), n) * _k[j + 1], e)
		_g[j + 2] = Transform3D(b_pied[c] * _repos[j + 2].basis.orthonormalized(), fin)
		if _i[j + 3] >= 0:                                        # les orteils restent à plat quand le talon se lève
			var leve := clampf(p.pied_leve[c], 0.0, 0.9)
			_g[j + 3] = Transform3D(b_pied[c] * Basis(Vector3.RIGHT, -leve * 0.85) * _repos[j + 3].basis.orthonormalized(), _g[j + 2] * _loc[j + 3])
	_ecrire(f)
	for c in 2:
		if p.pli[c] >= 0.0:
			plier_doigts(c, p.pli[c], f)


## Ne change que les bras et laisse le reste à l'animation (applaudir en restant assis). Les mains sont données dans le
## repère du buste, à partir du milieu des épaules.
func appliquer_bras(p: Pose, f: float) -> void:
	for r in [BASSIN, DOS_1, DOS_2, DOS_3, COU, TETE, CLAV_G, CLAV_D]:
		if _i[r] >= 0:
			_g[r] = s.get_bone_global_pose(_i[r])
			_g[r].origin *= echelle
	var buste := (_g[DOS_3].basis.orthonormalized() * _repos[DOS_3].basis.orthonormalized().transposed()).orthonormalized()
	var milieu := (_g[CLAV_G] * _loc[BRAS_G] + _g[CLAV_D] * _loc[BRAS_D]) * 0.5
	var q := _bras.copier(p)
	for c in 2:
		q.main[c] = milieu + buste * p.main[c]
		q.coude[c] = buste * p.coude[c]
		q.paume[c] = buste * p.paume[c]
		q.doigts[c] = buste * p.doigts[c]
	_placer_bras(q, buste)
	_ecrire(f, CLAV_G, CUISSE_G)


var _bras := Pose.new()


func _placer_bras(p: Pose, buste: Basis) -> void:
	for c in 2:
		var r := BRAS_G if c == 0 else BRAS_D
		var m := Vector3(1.0 if c == 0 else -1.0, 1, 1)
		var h := (p.haut[c].normalized() * m)
		_suivre(r - 1, buste)
		_suivre(r, buste)
		var monte := h.y
		if p.main_force[c] > 0.0:
			monte = lerpf(monte, (buste.transposed() * (p.main[c] - _g[r].origin)).normalized().y, p.main_force[c])
		if monte > -0.35:                                         # l'épaule accompagne le bras qui monte
			_suivre(r - 1, buste * Basis(Vector3.BACK, m.x * (monte + 0.35) * 0.30))
			_suivre(r, buste)
		var a := _g[r].origin
		var coude := a + buste * h * _long[r]
		var but := coude + buste * (p.avant[c].normalized() * m) * _long[r + 1]
		var vers := coude - a.lerp(but, 0.5)
		vers += buste * (Vector3(0.25 * m.x, -0.3, -1.0) * 0.03)
		if p.main_force[c] > 0.0:
			but = but.lerp(p.main[c], p.main_force[c])
			vers = vers.normalized().lerp(p.coude[c].normalized(), p.main_force[c])
		var e := _plier(a, but, _long[r], _long[r + 1], vers)
		var d2 := (but - e).normalized()
		var n := (but - a).cross(vers).normalized()
		_g[r].basis = _cadre((e - a).normalized(), n) * _k[r]
		var b_avant := _cadre(d2, n)
		_g[r + 1] = Transform3D(b_avant * _k[r + 1], e)
		var b_main := b_avant * _k[r + 1] * _repos[r + 1].basis.orthonormalized().transposed() * _repos[r + 2].basis.orthonormalized()
		if p.paume_force[c] > 0.0:
			var voulu := _cadre(p.doigts[c].normalized(), p.paume[c].normalized()) * _k[r + 2]
			var q := (voulu * b_main.transposed()).get_rotation_quaternion()
			q = Quaternion.IDENTITY.slerp(q, p.paume_force[c])
			var tord := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(d2), q.w)
			_g[r + 1].basis = Basis(d2, wrapf(tord, -PI, PI) * 0.55) * _g[r + 1].basis       # l'avant-bras tourne avec la main
			b_main = Basis(q) * b_main
		_g[r + 2] = Transform3D(b_main, _g[r + 1] * _loc[r + 2])


func _suivre(r: int, b: Basis) -> void:
	_g[r] = Transform3D(b * _repos[r].basis.orthonormalized(), _g[_par[r]] * _loc[r])


func _ecrire(f: float, de := 0, a := NOMBRE) -> void:
	for i in (_muets if de == 0 else PackedInt32Array()):
		s.set_bone_pose_rotation(i, s.get_bone_pose_rotation(i).slerp(s.get_bone_rest(i).basis.get_rotation_quaternion(), f))
	for r in range(de, a):
		var i := _i[r]
		if i < 0:
			continue
		var parent: Transform3D
		if _par[r] >= 0:
			parent = _g[_par[r]] * _entre[r]
		else:
			var o := s.get_bone_parent(i)
			parent = s.get_bone_global_pose(o) if o >= 0 else Transform3D.IDENTITY
			parent.origin *= echelle
		var q := (parent.basis.orthonormalized().transposed() * _g[r].basis).orthonormalized().get_rotation_quaternion()
		if f < 1.0:
			q = s.get_bone_pose_rotation(i).slerp(q, f)
		s.set_bone_pose_rotation(i, q)
		if r == BASSIN:
			var o := parent.affine_inverse() * _g[r].origin / echelle
			s.set_bone_pose_position(i, o if f >= 1.0 else s.get_bone_pose_position(i).lerp(o, f))


## Où est une partie du corps dans la dernière pose calculée (repère du personnage).
func ou(role: int) -> Transform3D:
	return _g[role]


## Repères de la dernière pose, pour y poser les mains de l'autre : épaule, omoplate.
func epaule(c: int) -> Vector3:
	return _g[BRAS_G if c == 0 else BRAS_D].origin
