class_name Tissu
extends SkeletonModifier3D
## Capes, robes et grandes manches. Les modèles ont une grille d'os « <nom>_<colonne>_<rang> » : chaque os est un
## point qui tombe, garde sa distance avec ses voisins et contourne les jambes. Agit après l'animation.

const PAS := 1.0 / 60.0
const POIDS := Vector3(0, -9.5, 0)

var prefixe := "tissu"
var forme := 0.02            # retour vers la forme du modèle, en haut (0 : libre)
var forme_bas := 0.01        # le même à l'ourlet
var ecart := 0.0             # distance maximale à la forme du modèle (0 : sans limite)
var frein := 0.95
var robe := false            # la nappe fait le tour du corps

var _os: Array[PackedInt32Array] = []        # colonnes -> rangs -> os
var _attache := PackedInt32Array()           # os qui porte chaque colonne
var _local: Array = []                       # colonnes -> rangs -> Transform3D dans le repère de l'attache
var _p: Array[PackedVector3Array] = []
var _avant: Array[PackedVector3Array] = []
var _long: Array[PackedFloat32Array] = []
var _jambes: Array[Vector3i] = []            # os haut, os bas, rayon en millimètres
var _bassin := -1
var _reste := 0.0
var _pret := false
var _ech := 1.0                              # le personnage est plus grand ou plus petit que d'habitude


## Ajoute à un personnage tous les tissus que son squelette prévoit.
static func habiller(s: Skeleton3D) -> void:
	for nom: String in ["tissu", "manche_g", "manche_d"]:
		if s.find_bone(nom + "_0_0") < 0:
			continue
		var t := Tissu.new()
		t.name = nom.capitalize().replace(" ", "")
		t.prefixe = nom
		if nom == "tissu":
			t.robe = s.get_bone_name(s.get_bone_parent(s.find_bone("tissu_1_0"))).ends_with("Hips")
		if t.robe:
			t.forme = 0.16
			t.forme_bas = 0.035
			t.ecart = 0.34
		elif nom != "tissu":
			t.forme = 0.0
			t.forme_bas = 0.0
			t.frein = 0.9
		s.add_child(t)


func _ready() -> void:
	var s := get_skeleton()
	var c := 0
	while s.find_bone("%s_%d_0" % [prefixe, c]) >= 0:
		var rangs := PackedInt32Array()
		var r := 0
		while s.find_bone("%s_%d_%d" % [prefixe, c, r]) >= 0:
			rangs.append(s.find_bone("%s_%d_%d" % [prefixe, c, r]))
			r += 1
		var porte := s.get_bone_parent(rangs[0])
		var inverse := s.get_bone_global_rest(porte).affine_inverse()
		var local := []
		var long := PackedFloat32Array([0.0])
		for k in rangs.size():
			local.append(inverse * s.get_bone_global_rest(rangs[k]))
			if k > 0:
				long.append(s.get_bone_global_rest(rangs[k]).origin.distance_to(s.get_bone_global_rest(rangs[k - 1]).origin))
		_os.append(rangs)
		_attache.append(porte)
		_local.append(local)
		_long.append(long)
		var vide := PackedVector3Array()
		vide.resize(rangs.size())
		_p.append(vide)
		_avant.append(vide.duplicate())
		c += 1
	_bassin = s.find_bone("mixamorig_Hips")
	for cote: String in ["Left", "Right"]:
		_jambes.append(Vector3i(s.find_bone("mixamorig_%sUpLeg" % cote), s.find_bone("mixamorig_%sLeg" % cote), 105))
		_jambes.append(Vector3i(s.find_bone("mixamorig_%sLeg" % cote), s.find_bone("mixamorig_%sFoot" % cote), 85))


## À appeler quand le personnage est déplacé d'un coup.
func reposer() -> void:
	_pret = false


func _process_modification_with_delta(delta: float) -> void:
	var s := get_skeleton()
	var monde := s.global_transform
	_ech = monde.basis.get_scale().x
	var poses: Array[Transform3D] = []
	for a in _attache:
		poses.append(monde * s.get_bone_global_pose(a))
	if _pret and _p[0][0].distance_to((poses[0] * (_local[0][0] as Transform3D)).origin) > 1.5 * maxf(_ech, 1.0):
		_pret = false
	if not _pret:
		_pret = true
		for c in _os.size():
			for r in _os[c].size():
				var q: Vector3 = (poses[c] * (_local[c][r] as Transform3D)).origin
				if not robe and r > 0:
					q = _p[c][r - 1] + Vector3.DOWN * _long[c][r] * _ech
				_p[c][r] = q
				_avant[c][r] = q
	_reste = minf(_reste + delta, PAS * 3.0)
	while _reste >= PAS:
		_reste -= PAS
		_avancer(s, monde, poses)
	_ecrire(s, monde, poses)


func _avancer(s: Skeleton3D, monde: Transform3D, poses: Array[Transform3D]) -> void:
	var nc := _os.size()
	var axe := (monde * s.get_bone_global_pose(_bassin)).origin
	var capsules: Array = []
	for j in _jambes:
		capsules.append([(monde * s.get_bone_global_pose(j.x)).origin, (monde * s.get_bone_global_pose(j.y)).origin, j.z * 0.001 * _ech])
	var sol := monde.origin.y + 0.015 * _ech
	for c in nc:
		var p := _p[c]
		var v := _avant[c]
		var n := p.size()
		p[0] = (poses[c] * (_local[c][0] as Transform3D)).origin
		for r in range(1, n):
			var q := p[r]
			var suite := q + (q - v[r]) * frein + POIDS * _ech * PAS * PAS
			v[r] = q
			var t := float(r) / (n - 1)
			var f := lerpf(forme, forme_bas, t)
			if f > 0.0:
				var cible: Vector3 = (poses[c] * (_local[c][r] as Transform3D)).origin
				suite = suite.lerp(cible, f)
				if ecart > 0.0:
					var d := suite - cible
					var lim := ecart * t * _ech
					if d.length_squared() > lim * lim:
						suite = cible + d.normalized() * lim
			p[r] = suite
		_p[c] = p
		_avant[c] = v
	for tour in 2:
		for c in nc:
			var p := _p[c]
			for r in range(1, p.size()):
				var q := p[r]
				# Voisine : ni trop loin, ni collée.
				var k := c + 1 if c + 1 < nc else (0 if robe else -1)
				if k >= 0 and r < _p[k].size():
					var o := _p[k][r]
					var d := q - o
					var l := maxf(d.length(), 0.001)
					var repos: float = (_local[c][r] as Transform3D).origin.distance_to((_local[k][r] as Transform3D).origin) if _attache[c] == _attache[k] else 0.16
					repos *= _ech
					var vise := clampf(l, repos * 0.75, repos * 1.12)
					var bouge := d * (0.4 * (vise - l) / l)
					q += bouge
					var autre := _p[k]
					autre[r] = o - bouge
					_p[k] = autre
				# Hors des jambes.
				for cap: Array in capsules:
					var a: Vector3 = cap[0]
					var ab: Vector3 = (cap[1] as Vector3) - a
					var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
					var pres := a + ab * t
					var d := q - pres
					var rayon: float = cap[2]
					if d.length_squared() < rayon * rayon:
						var dehors := q - axe if robe else -monde.basis.z
						dehors.y = 0.0
						q = pres + (d.normalized() * 0.4 + dehors.normalized()).normalized() * rayon
				# Longueur gardée depuis le rang au-dessus.
				var h := q - p[r - 1]
				q = p[r - 1] + h * (_long[c][r] * _ech / maxf(h.length(), 0.001))
				q.y = maxf(q.y, sol)
				p[r] = q
			_p[c] = p


## Oriente chaque os vers le point suivant.
func _ecrire(s: Skeleton3D, monde: Transform3D, poses: Array[Transform3D]) -> void:
	var inverse := monde.affine_inverse()
	for c in _os.size():
		var n := _os[c].size()
		var tourne := Quaternion.IDENTITY
		for r in n:
			var repos: Transform3D = poses[c] * (_local[c][r] as Transform3D)
			if r < n - 1:
				var avant: Vector3 = (poses[c] * (_local[c][r + 1] as Transform3D)).origin - repos.origin
				var apres := _p[c][r + 1] - _p[c][r]
				if avant.length_squared() > 0.00001 and apres.length_squared() > 0.00001:
					tourne = Quaternion(avant.normalized(), apres.normalized())
			s.set_bone_global_pose(_os[c][r], inverse * Transform3D(Basis(tourne) * repos.basis, _p[c][r]))
