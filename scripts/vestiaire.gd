class_name Vestiaire
## Prépare les habitants : fond tous les morceaux d'un modèle en un seul maillage (un appel de dessin par personne),
## retire sacs, chapeaux et couronnes, ajoute robe ou queue-de-pie, et ne garde que les animations utiles.
## Chaque tenue est préparée une seule fois, puis partagée. La couleur du sommet dit quelle teinte de la palette prendre.

enum {TISSU, PEAU, CHEVEUX, OEIL, OR, SOULIER, CHEMISE, OMBRE, RIEN}

const GARDEES: Array[String] = ["Idle_Neutral", "Walk"]
const DOIGTS: Array[String] = ["Index", "Middle", "Ring", "Pinky", "Thumb"]

static var _faites := {}


## Renvoie {maillage, habit (Skin), animations (AnimationLibrary)} pour un modèle et une posture.
static func tenue(qui: String, femme: bool, assise: bool, modele: Node3D) -> Dictionary:
	var cle := "%s%s%s" % [qui, femme, assise]
	if not _faites.has(cle):
		_faites[cle] = _faire(qui, femme, assise, modele)
	return _faites[cle]


static func _faire(qui: String, femme: bool, assise: bool, modele: Node3D) -> Dictionary:
	var s: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
	var vers_modele := vers_modele(s, modele)
	var habit := Skin.new()
	var pts := PackedVector3Array()
	var nor := PackedVector3Array()
	var cou := PackedColorArray()
	var uvs := PackedVector2Array()
	var plan := PackedVector2Array()                                      # place sur le corps, en mètres (plastron)
	var oss := PackedInt32Array()
	var poids := PackedFloat32Array()
	var idx := PackedInt32Array()
	for m: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		if String(m.name) in ["Backpack", "Sword"]:
			continue
		var decal := habit.get_bind_count()
		var noms := PackedStringArray()
		var repos: Array[Transform3D] = []
		for b in m.skin.get_bind_count():
			var os := m.skin.get_bind_bone(b)
			if os < 0:
				os = s.find_bone(m.skin.get_bind_name(b))
			noms.append(s.get_bone_name(os))
			repos.append(vers_modele * s.get_bone_global_rest(os) * m.skin.get_bind_pose(b))
			habit.add_bind(os, m.skin.get_bind_pose(b))
		for i in m.mesh.get_surface_count():
			var t := m.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = t[Mesh.ARRAY_NORMAL]
			var o: PackedInt32Array = t[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = t[Mesh.ARRAY_WEIGHTS]
			var par := o.size() / v.size()
			var matiere := m.mesh.surface_get_material(i).resource_name
			var place := PackedInt32Array()                                 # sommet du modèle -> sommet soudé (-1 : retiré)
			place.resize(v.size())
			var soudes := {}
			var doux := _adoucir(v, n)
			for k in v.size():
				var fort := 0
				for q in range(1, 4):
					if w[k * par + q] > w[k * par + fort]:
						fort = q
				var bind := o[k * par + fort]
				var p := repos[bind] * v[k]
				var role := _role(qui, femme, String(m.name), matiere, noms[bind])
				if role == RIEN:
					place[k] = -1
					continue
				var cle := Vector3i((v[k] / 0.000005).round())
				if soudes.has(cle):
					place[k] = soudes[cle]
					continue
				soudes[cle] = pts.size()
				place[k] = pts.size()
				var normale := doux[k]
				if qui == "villageois" and matiere != "Skin" and p.y > 1.38 and p.z < 0.0 and not noms[bind].begins_with("UpperArm"):
					p = Vector3(p.x * 0.3, 1.36, 0.05)                      # couverture roulée : rentrée dans le corps
					v[k] = repos[bind].affine_inverse() * p
				elif qui == "villageois" and noms[bind] in ["Chest", "Torso", "Abdomen"]:
					# Sac à dos : aplati contre le dos, il devient le dos de la robe.
					var x := clampf(p.x + 0.014, -0.15, 0.15)
					var dos := 0.055 - 0.105 * sqrt(1.0 - (x / 0.17) * (x / 0.17))
					if p.z < dos:
						p = Vector3(x * 0.95 - 0.014, minf(p.y, 1.45), dos)
						v[k] = repos[bind].affine_inverse() * p
						normale = (repos[bind].basis.inverse() * Vector3(x * 4.0, 0.0, -1.0)).normalized()
				pts.append(v[k])
				nor.append(normale)
				cou.append(Color(role / 8.0, clampf(0.5 + p.z, 0.0, 1.0), 0))
				uvs.append(Vector2.ZERO)
				plan.append(Vector2(p.x + 0.014, p.y))
				for q in 4:
					oss.append(o[k * par + q] + decal)
					poids.append(w[k * par + q])
			var suite: PackedInt32Array = t[Mesh.ARRAY_INDEX]
			for k in range(0, suite.size(), 3):
				var t0 := place[suite[k]]
				var t1 := place[suite[k + 1]]
				var t2 := place[suite[k + 2]]
				if t0 >= 0 and t1 >= 0 and t2 >= 0 and t0 != t1 and t1 != t2 and t0 != t2:
					idx.append_array([t0, t1, t2])
	# Pièces ajoutées : dessinées en mètres dans le repère du personnage, portées par ces os.
	var portes := {}
	for nom: String in ["Hips", "UpperLeg.L", "UpperLeg.R", "Body", "Head"]:
		var os := s.find_bone(nom)
		portes[nom] = habit.get_bind_count()
		habit.add_bind(os, (vers_modele * s.get_bone_global_rest(os)).affine_inverse())
	var bassin := Vector3(-0.005, (vers_modele * s.get_bone_global_rest(s.find_bone("Hips"))).origin.y, 0.035)
	var jupe := _robe_assise(portes["Body"]) if femme and assise else _jupe(femme, assise, bassin, portes)
	var tete := (vers_modele * s.get_bone_global_rest(s.find_bone("Head"))).origin
	var pieces := [jupe]
	if femme and qui == "villageois":
		pieces.append(_boule(tete + Vector3(0, 0.17, -0.135), 0.062, portes["Head"], CHEVEUX))      # chignon
	for piece: Array in pieces:
		var base := pts.size()
		pts.append_array(piece[0])
		nor.append_array(piece[1])
		cou.append_array(piece[2])
		uvs.append_array(piece[3])
		for k in piece[0].size():
			plan.append(Vector2(9, 9))
		oss.append_array(piece[4])
		poids.append_array(piece[5])
		for k: int in piece[6]:
			idx.append(base + k)
	var tout := []
	tout.resize(Mesh.ARRAY_MAX)
	tout[Mesh.ARRAY_VERTEX] = pts
	tout[Mesh.ARRAY_NORMAL] = nor
	tout[Mesh.ARRAY_COLOR] = cou
	tout[Mesh.ARRAY_TEX_UV] = uvs
	tout[Mesh.ARRAY_TEX_UV2] = plan
	tout[Mesh.ARRAY_BONES] = oss
	tout[Mesh.ARRAY_WEIGHTS] = poids
	tout[Mesh.ARRAY_INDEX] = idx
	var maillage := ArrayMesh.new()
	maillage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tout)
	return {"maillage": maillage, "habit": habit, "animations": _animations(modele)}


## Passage du repère du squelette (cent fois plus petit, parfois couché) à celui du personnage, en mètres.
static func vers_modele(s: Skeleton3D, modele: Node3D) -> Transform3D:
	var t := s.transform
	var n := s.get_parent()
	while n != modele and n is Node3D:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## Normales moyennées aux sommets confondus : les modèles à facettes deviennent lisses.
static func _adoucir(v: PackedVector3Array, n: PackedVector3Array) -> PackedVector3Array:
	var somme := {}
	var pas := 0.00001
	for k in v.size():
		var c := Vector3i((v[k] / pas).round())
		somme[c] = somme.get(c, Vector3.ZERO) + n[k]
	var r := PackedVector3Array()
	r.resize(v.size())
	for k in v.size():
		var d: Vector3 = somme[Vector3i((v[k] / pas).round())]
		r[k] = d.normalized() if d.length_squared() > 0.0001 else n[k]
	return r


## Quelle teinte pour ce sommet : dépend de la matière du modèle et de l'os qui le porte.
static func _role(qui: String, femme: bool, piece: String, matiere: String, os: String) -> int:
	var jambe := os.begins_with("UpperLeg") or os.begins_with("LowerLeg") or os.begins_with("Foot") or os.begins_with("PT")
	if piece.ends_with("Head"):
		if matiere == "Skin":
			return PEAU
		if matiere == "Eye" or (qui == "villageois" and matiere == "Brown") or (qui == "voyageur_capuche" and matiere == "Brown") or (qui == "herboriste" and matiere == "Brown"):
			return OEIL
		if qui == "herboriste" and matiere in ["Purple", "Gold"]:
			return RIEN                                                   # chapeau de sorcière
		if qui == "noble" and matiere == "Gold":
			return RIEN                                                   # couronne
		if qui == "fermier" and matiere in ["Beige", "Red"]:
			return TISSU if matiere == "Beige" else OR                    # chapeau de ville et son ruban
		return CHEVEUX
	if femme and jambe:
		return RIEN                                                       # caché sous la robe
	if piece.ends_with("Feet"):
		return SOULIER
	var main := os.begins_with("Wrist") or DOIGTS.any(func(x: String) -> bool: return os.begins_with(x))
	if matiere == "Skin":
		return TISSU if not femme and (os.begins_with("UpperArm") or os.begins_with("LowerArm")) else PEAU      # manches longues
	if matiere == "Gold":
		return OR
	if main:
		return PEAU
	if jambe or piece.ends_with("Legs") or piece.ends_with("Pants"):
		return OMBRE
	return TISSU


## Robe longue ou basques de queue-de-pie. Le tissu suit en partie les cuisses ; assis, il les suit tout à fait.
static func _jupe(femme: bool, assise: bool, bassin: Vector3, portes: Dictionary) -> Array:
	var profil: Array[Vector2] = []                                       # (rayon, hauteur sous le bassin)
	if femme:
		profil = [Vector2(0.142, 0.17), Vector2(0.152, 0.07), Vector2(0.20, -0.05), Vector2(0.25, -0.22), Vector2(0.31, -0.45), Vector2(0.40, -0.70), Vector2(0.50, -bassin.y + 0.015)]
	else:
		profil = [Vector2(0.158, 0.16), Vector2(0.168, 0.05), Vector2(0.185, -0.08), Vector2(0.20, -0.24), Vector2(0.21, -0.44)]
		if assise:
			profil.resize(2)
	var nc := 32
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var o := PackedInt32Array()
	var w := PackedFloat32Array()
	var ix := PackedInt32Array()
	for j in profil.size():
		var t := float(j) / (profil.size() - 1)
		for i in nc + 1:
			var a := TAU * i / nc
			var pli := 1.0 + (0.09 * t * cos(a * 10.0) if femme else 0.02 * t * cos(a * 7.0))
			var arriere := maxf(-cos(a), 0.0)
			var h := profil[j].y
			if not femme:                                                 # plus long derrière que devant
				h -= t * arriere * 0.20
			var r := profil[j].x * pli * (1.0 + (0.30 * t * t * arriere if femme and not assise else 0.0))
			v.append(bassin + Vector3(sin(a) * r, h, cos(a) * r * 0.88))
			c.append(Color(TISSU / 8.0, 0, 0))
			u.append(Vector2(float(i) / nc, t))
			var gauche := clampf(0.5 + sin(a) * 1.1, 0.0, 1.0)
			var suit := 0.0 if assise else (0.62 if femme else 0.45) * t * (1.0 if cos(a) > 0.0 else 0.8)
			o.append_array([portes["Hips"], portes["UpperLeg.L"], portes["UpperLeg.R"], 0])
			w.append_array([1.0 - suit, gauche * suit, (1.0 - gauche) * suit, 0.0])
	for j in profil.size() - 1:
		for i in nc:
			if not femme and j > 0 and (i < 6 or i >= nc - 6):            # la veste s'ouvre devant
				continue
			var k := j * (nc + 1) + i
			ix.append_array([k, k + 1, k + nc + 2, k, k + nc + 2, k + nc + 1])
	return [v, _normales(v, ix, nc), c, u, o, w, ix]


## Robe d'une dame assise, modelée dans la pose : taille, genoux, puis elle tombe jusqu'aux pieds.
static func _robe_assise(porte: int) -> Array:
	# hauteur, avancée, demi-largeur, demi-épaisseur
	var anneaux: Array[Vector4] = [Vector4(0.77, 0.035, 0.142, 0.122), Vector4(0.68, 0.045, 0.165, 0.135), Vector4(0.615, 0.11, 0.185, 0.125),
		Vector4(0.60, 0.26, 0.19, 0.10), Vector4(0.585, 0.42, 0.19, 0.098), Vector4(0.52, 0.52, 0.195, 0.10), Vector4(0.36, 0.56, 0.21, 0.11), Vector4(0.18, 0.575, 0.245, 0.14), Vector4(0.02, 0.59, 0.30, 0.19)]
	var nc := 32
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var o := PackedInt32Array()
	var w := PackedFloat32Array()
	var ix := PackedInt32Array()
	for j in anneaux.size():
		var q := anneaux[j]
		var avant := anneaux[mini(j + 1, anneaux.size() - 1)]
		var apres := anneaux[maxi(j - 1, 0)]
		var file := Vector3(0, avant.x - apres.x, avant.y - apres.y).normalized()
		var devant := file.cross(Vector3.RIGHT)                          # à la taille : vers l'avant ; aux genoux : vers le haut
		var t := float(j) / (anneaux.size() - 1)
		for i in nc + 1:
			var a := TAU * i / nc
			var pli := 1.0 + 0.10 * t * t * cos(a * 10.0)
			v.append(Vector3(sin(a) * q.z * pli - 0.005, q.x + 0.40, q.y) + devant * cos(a) * q.w * pli)
			c.append(Color(TISSU / 8.0, 0, 0))
			u.append(Vector2(float(i) / nc, t))
			o.append_array([porte, 0, 0, 0])
			w.append_array([1.0, 0.0, 0.0, 0.0])
	for j in anneaux.size() - 1:
		for i in nc:
			var k := j * (nc + 1) + i
			ix.append_array([k, k + 1, k + nc + 2, k, k + nc + 2, k + nc + 1])
	return [v, _normales(v, ix, nc), c, u, o, w, ix]


static func _normales(v: PackedVector3Array, ix: PackedInt32Array, nc: int) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(v.size())
	for k in range(0, ix.size(), 3):
		var f := (v[ix[k + 2]] - v[ix[k]]).cross(v[ix[k + 1]] - v[ix[k]])
		for q in 3:
			n[ix[k + q]] += f
	for j in v.size() / (nc + 1):                                         # couture
		var s := n[j * (nc + 1)] + n[j * (nc + 1) + nc]
		n[j * (nc + 1)] = s
		n[j * (nc + 1) + nc] = s
	for k in n.size():
		n[k] = n[k].normalized() if n[k].length_squared() > 0.0 else Vector3.UP
	return n


static func _boule(centre: Vector3, r: float, porte: int, role: int) -> Array:
	var t := SphereMesh.new()
	t.radius = r
	t.height = r * 2.0
	t.radial_segments = 10
	t.rings = 6
	var a := t.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var o := PackedInt32Array()
	var w := PackedFloat32Array()
	for k in v.size():
		v[k] += centre
		c.append(Color(role / 8.0, 0, 0))
		u.append(Vector2.ZERO)
		o.append_array([porte, 0, 0, 0])
		w.append_array([1.0, 0.0, 0.0, 0.0])
	return [v, a[Mesh.ARRAY_NORMAL], c, u, o, w, a[Mesh.ARRAY_INDEX]]


## Copie des animations utiles, sans les pistes des doigts (deux tiers du calcul).
static func _animations(modele: Node3D) -> AnimationLibrary:
	var a: AnimationPlayer = modele.find_children("*", "AnimationPlayer", true, false)[0]
	var l := AnimationLibrary.new()
	for nom in GARDEES:
		var an := a.get_animation("CharacterArmature|" + nom).duplicate() as Animation
		an.loop_mode = Animation.LOOP_LINEAR
		for t in range(an.get_track_count() - 1, -1, -1):
			var os := String(an.track_get_path(t).get_concatenated_subnames())
			if an.track_get_type(t) == Animation.TYPE_SCALE_3D or DOIGTS.any(func(x: String) -> bool: return os.begins_with(x)):
				an.remove_track(t)
		l.add_animation(nom, an)
	return l
