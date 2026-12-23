class_name Cape
extends Node3D
## La longue cape des gens de la nuit (gardiens de Vipéria, psk de Psykoria) : col haut ou capuchon, un lisere, une broche.
## Elle suit le cou de celui qui la porte, ses mouvements restent libres devant.

var habitant: Habitant

var _s: Skeleton3D
var _os := -1
var _repos := Transform3D.IDENTITY


## `capuche` : relevée sur la tête ; sinon, un grand col.
static func mettre(h: Habitant, couleur: Color, lisere: Color, capuche := false) -> void:
	var c := Cape.new()
	c.name = "Cape"
	c.habitant = h
	h.modele.add_child(c)
	var m := _coudre(couleur, lisere, capuche, h.femme)
	c.add_child(m.objet(0.022))
	c._s = h._squelette
	c._os = c._s.find_bone("Bip01 Neck")
	c._repos = c._s.get_bone_global_rest(c._os)


func _process(_delta: float) -> void:
	if not habitant.visible:
		return
	var p := _s.get_bone_global_pose(_os)
	var d := p.origin - _repos.origin
	var t := (p.basis * _repos.basis.inverse()).orthonormalized()
	var q := Quaternion.IDENTITY.slerp(t.get_rotation_quaternion(), 0.35)
	transform = Transform3D(Basis(q), _repos.origin + d - Basis(q) * _repos.origin)


## u : le tour du corps, d'un bord à l'autre en passant par le dos ; v : du cou à l'ourlet.
static func _coudre(couleur: Color, lisere: Color, capuche: bool, femme: bool) -> Modeleur:
	var m := Modeleur.new()
	var haut := 1.435 if femme else 1.525
	var large := 0.205 if femme else 0.245
	var tissu := func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.0, 1.0, u) * lerpf(2.55, 2.10, smoothstep(0.0, 0.25, v))      # 0 : le milieu du dos
		var epaule := smoothstep(0.0, 0.16, v)
		var bas := smoothstep(0.10, 1.0, v)
		var rx := lerpf(0.082, large, epaule) + 0.215 * bas
		var rz := lerpf(0.082, 0.150, epaule) + 0.235 * bas
		var pli := 1.0 + (0.035 + 0.055 * bas) * smoothstep(0.14, 0.45, v) * sin(a * 7.0 + 0.6 * sin(v * 3.0))
		var y := lerpf(haut + 0.012, 0.075 + 0.02 * sin(a * 5.0), pow(v, 0.94)) - 0.028 * epaule * (1.0 - absf(sin(a))) * (1.0 - bas)
		return Vector3(sin(a) * rx * pli, y, -cos(a) * rz * pli - 0.012)
	m.peindre(Color.WHITE)
	m.teinter = func(p: Vector3) -> Color:
		var t := clampf(p.y / haut, 0.0, 1.0)
		return couleur.lerp(couleur.lightened(0.16), smoothstep(0.55, 1.0, t)).lerp(couleur.darkened(0.45), smoothstep(0.35, 0.0, t))
	m.souple = 0.0
	var de := m._v.size()
	m.etoffe(tissu, 44, 26)
	for i in range(de, m._v.size()):               # plus souple vers le bas
		m._uv2[i] = Vector2(0.0, smoothstep(0.9, 0.1, m._v[i].y / haut))
	# Le lisere, sur les deux bords et l'ourlet.
	m.peindre(lisere, 0.05)
	for u: float in [0.0, 1.0]:
		var bord := PackedVector3Array()
		for j in 27:
			bord.append(tissu.call(u, j / 26.0))
		m.tube(bord, PackedFloat32Array([0.0065]), 5)
	var ourlet := PackedVector3Array()
	for i in 45:
		ourlet.append(tissu.call(i / 44.0, 1.0))
	m.tube(ourlet, PackedFloat32Array([0.0065]), 5)
	# La broche : un croissant.
	var lune := PackedVector3Array()
	for i in 13:
		var a := lerpf(-2.2, 2.2, i / 12.0)
		lune.append(Vector3(sin(a) * 0.030, haut - 0.070 - cos(a) * 0.030, 0.142 if not femme else 0.128))
	m.peindre(Color(1.0, 0.86, 0.60), 0.5)
	m.tube(lune, PackedFloat32Array([0.001, 0.003, 0.005, 0.0065, 0.0075, 0.008, 0.0082, 0.008, 0.0075, 0.0065, 0.005, 0.003, 0.001]), 6)
	m.peindre(couleur.lightened(0.05))
	if capuche:
		m.etoffe(func(u: float, v: float) -> Vector3:
			var a := lerpf(-1.0, 1.0, u) * 2.02
			var t := v * PI * 0.5
			var r := lerpf(0.128, 0.150, sin(v * PI))
			var y := haut + 0.02 + 0.285 * sin(t) + 0.02 * cos(a) * v
			var serre := cos(t * 0.94)
			return Vector3(sin(a) * r * maxf(serre, 0.06) * 1.02, y, -cos(a) * r * maxf(serre, 0.06) * 1.10 + 0.012 + 0.045 * v), 28, 14)
	else:                                          # le grand col, ouvert devant
		m.etoffe(func(u: float, v: float) -> Vector3:
			var a := lerpf(-1.0, 1.0, u) * 2.25
			var r := lerpf(0.088, 0.142, v * v * 0.6 + v * 0.4)
			return Vector3(sin(a) * r, haut - 0.01 + (0.135 + 0.030 * cos(a)) * v, -cos(a) * r * 0.96 - 0.004), 28, 6)
		m.peindre(lisere, 0.05)
		var bord := PackedVector3Array()
		for i in 29:
			var a := lerpf(-1.0, 1.0, i / 28.0) * 2.25
			bord.append(Vector3(sin(a) * 0.142, haut - 0.01 + 0.135 + 0.030 * cos(a), -cos(a) * 0.142 * 0.96 - 0.004))
		m.tube(bord, PackedFloat32Array([0.0055]), 5)
	return m
