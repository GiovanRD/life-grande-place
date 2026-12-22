extends SceneTree
## Atelier : prépare les habitants à partir des personnages « Microsoft Rocketbox » (licence MIT, voir
## habitants/LICENCE.md). Les fichiers d'origine (350 Mo) restent hors du projet ; on n'en garde que des versions légères,
## et les dames reçoivent une longue robe de bal. Les mouvements sont aussi traduits pour le squelette des membres de LIFE.
##   outils\tester.ps1 -Script res://outils/convertir.gd -Suite "C:/dossier_rocketbox [textures] [corps] [mouvements] [membres]"

const SORTIE := "res://habitants/"
## nom dans le jeu -> [dossier d'origine, préfixe des images]
const GENS := {
	"dame_a": ["Adults/Female_Party_02", "f022"], "dame_b": ["Adults/Female_Adult_03", "f003"],
	"dame_c": ["Adults/Female_Adult_11", "f011"], "dame_d": ["Professions/Business_Female_03", "f016"],
	"homme_a": ["Professions/Business_Male_01", "m005"], "homme_b": ["Professions/Business_Male_02", "m008"],
	"homme_c": ["Professions/Business_Male_03", "m020"], "homme_d": ["Professions/Business_Male_05", "m016"],
}
const MOUVEMENTS := {
	"repos": "_static/%s_idle_neutral_01", "repos_2": "_static/%s_idle_neutral_02", "parler": "_static/%s_gestic_talk_neutral_01",
	"ecouter": "_static/%s_gestic_listen_neutral_01", "applaudir": "_static/%s_claphands_01", "saluer": "_static/%s_wave_01",
	"assis": "_static/%s_sit_chair_idle_neutral_01", "marche": "_xy/%s_walk_neutral", "flaner": "_xy/%s_walk_stroll_01",
}
const UNE_FOIS: Array[String] = ["saluer"]
const MEMBRES := {"yuston": "m", "seigneur": "m", "niham": "f", "miss_tea": "f"}
const POUR_MEMBRES: Array[String] = ["applaudir", "saluer", "assis", "parler", "ecouter"]
const CADENCE := 15.0
## Os du visage : gardés au repos (seules les paupières bougent, dans habitant.gd).
const VISAGE: Array[String] = ["Eye", "Jaw", "Lip", "lip", "Tongue", "Mouth", "Masseter", "Caninus", "Blink", "Cheek", "Eyebrow", "Nose", "Nub", "Footsteps"]
## Correspondance entre le squelette des membres et celui des habitants : os -> [os d'en face, os suivant ici, os suivant en face]
const PAIRES := {
	"Hips": ["Bip01 Pelvis", "", ""], "Spine": ["Bip01 Spine", "", ""], "Spine1": ["Bip01 Spine1", "", ""], "Spine2": ["Bip01 Spine2", "", ""],
	"Neck": ["Bip01 Neck", "", ""], "Head": ["Bip01 Head", "", ""],
	"LeftShoulder": ["Bip01 L Clavicle", "", ""], "LeftArm": ["Bip01 L UpperArm", "LeftForeArm", "Bip01 L Forearm"],
	"LeftForeArm": ["Bip01 L Forearm", "LeftHand", "Bip01 L Hand"], "LeftHand": ["Bip01 L Hand", "LeftHand", "Bip01 L Hand"],
	"RightShoulder": ["Bip01 R Clavicle", "", ""], "RightArm": ["Bip01 R UpperArm", "RightForeArm", "Bip01 R Forearm"],
	"RightForeArm": ["Bip01 R Forearm", "RightHand", "Bip01 R Hand"], "RightHand": ["Bip01 R Hand", "RightHand", "Bip01 R Hand"],
	"LeftUpLeg": ["Bip01 L Thigh", "LeftLeg", "Bip01 L Calf"], "LeftLeg": ["Bip01 L Calf", "LeftFoot", "Bip01 L Foot"], "LeftFoot": ["Bip01 L Foot", "", ""],
	"RightUpLeg": ["Bip01 R Thigh", "RightLeg", "Bip01 R Calf"], "RightLeg": ["Bip01 R Calf", "RightFoot", "Bip01 R Foot"], "RightFoot": ["Bip01 R Foot", "", ""],
}

var _brut := ""


func _initialize() -> void:
	_t.call_deferred()


func _t() -> void:
	var o := OS.get_cmdline_user_args()
	_brut = o[0].path_join("Assets")
	var tout := o.size() == 1
	DirAccess.make_dir_recursive_absolute(SORTIE)
	if tout or "textures" in o:
		for nom: String in GENS:
			_textures(nom)
	if tout or "corps" in o:
		for nom: String in GENS:
			_corps(nom)
	if tout or "mouvements" in o:
		for sexe: String in ["f", "m"]:
			_mouvements(sexe)
	if tout or "membres" in o:
		for nom: String in MEMBRES:
			_membre(nom, MEMBRES[nom])
	quit(0)


func _ouvrir(chemin: String) -> Node:
	var d := FBXDocument.new()
	var e := FBXState.new()
	if d.append_from_file(chemin, e) != OK:
		push_error("illisible : " + chemin)
		return null
	return d.generate_scene(e)


# --- Images ---------------------------------------------------------------------------------------------------------------

func _textures(nom: String) -> void:
	var dossier := _brut.path_join("Avatars").path_join(GENS[nom][0]).path_join("Textures")
	for piece: Array in [["body", "corps", 1024], ["head", "tete", 1024], ["opacity", "cheveux", 1024]]:
		var chemin := dossier.path_join("%s_%s_color.tga" % [GENS[nom][1], piece[0]])
		if not FileAccess.file_exists(chemin):
			continue
		var im := Image.load_from_file(chemin)
		im.resize(piece[2], piece[2], Image.INTERPOLATE_LANCZOS)
		var fin := SORTIE + nom + "_" + String(piece[1])
		if piece[0] == "opacity":
			im.fix_alpha_edges()
			im.save_png(fin + ".png")
			continue
		im.convert(Image.FORMAT_RGB8)
		if piece[0] == "body" and nom.begins_with("dame"):
			_etoffer(im, 0.50 if nom == "dame_d" else 0.38, 0.08 if nom == "dame_a" else 0.35)
		im.save_jpg(fin + ".jpg", 0.9)
	print(nom, " : images prêtes")


## Vêtements d'une dame : tout ce qui n'est pas la peau devient un satin gris, que le jeu teint à la couleur de la robe.
func _etoffer(im: Image, clair: float, motif: float) -> void:
	var flou := im.duplicate() as Image
	flou.resize(96, 96, Image.INTERPOLATE_TRILINEAR)
	flou.resize(im.get_width(), im.get_height(), Image.INTERPOLATE_CUBIC)
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			var f := flou.get_pixel(x, y)
			var peau := f.r > f.g * 1.12 and f.g > f.b * 1.02 and f.r > clair
			var ici := c.r > c.g * 1.1 and c.g >= c.b and c.r > clair * 0.8
			if peau and ici:
				continue
			# Le motif s'efface, les plis restent.
			var l := lerpf(f.get_luminance(), c.get_luminance(), motif)
			l = clampf(0.42 + l * 0.75, 0.0, 0.95)
			im.set_pixel(x, y, Color(l, l, l))


# --- Corps ----------------------------------------------------------------------------------------------------------------

func _corps(nom: String) -> void:
	var src := _ouvrir(_brut.path_join("Avatars").path_join(GENS[nom][0]).path_join("Export").path_join(String(GENS[nom][0]).get_file() + ".fbx"))
	var s: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]
	var m: Node3D = null
	for q in src.find_children("*", "", true, false):
		if q is MeshInstance3D or q is ImporterMeshInstance3D:
			m = q
	var maille: Mesh = m.mesh if m is MeshInstance3D else m.mesh.get_mesh()
	var peau: Skin = m.skin
	for femme_assise: bool in ([false, true] if nom.begins_with("dame") else [false]):
		var os := Skeleton3D.new()
		os.name = "Skeleton3D"
		for i in s.get_bone_count():
			os.add_bone(s.get_bone_name(i))
		for i in s.get_bone_count():
			os.set_bone_parent(i, s.get_bone_parent(i))
			os.set_bone_rest(i, s.get_bone_rest(i))
			os.reset_bone_pose(i)
		var corps := MeshInstance3D.new()
		corps.name = "Corps"
		corps.mesh = _habiller(nom, maille, s, peau, femme_assise)
		corps.skin = _habit(s, peau)
		os.add_child(corps)
		corps.owner = os
		corps.skeleton = NodePath("..")
		var scene := PackedScene.new()
		scene.pack(os)
		var fin := SORTIE + nom + ("_assise" if femme_assise else "") + ".scn"
		print(fin, " ", ResourceSaver.save(scene, fin, ResourceSaver.FLAG_COMPRESS), " ", FileAccess.get_file_as_bytes(fin).size() / 1024, " Ko")
		os.free()
	src.free()


func _habit(s: Skeleton3D, peau: Skin) -> Skin:
	var h := Skin.new()
	for b in peau.get_bind_count():
		h.add_bind(_os(s, peau, b), peau.get_bind_pose(b))
	return h


func _os(s: Skeleton3D, peau: Skin, b: int) -> int:
	var i := peau.get_bind_bone(b)
	return i if i >= 0 else s.find_bone(peau.get_bind_name(b))


## Refait le maillage : pour les dames, on retire ce que la robe cache et on ajoute la robe.
func _habiller(nom: String, maille: Mesh, s: Skeleton3D, peau: Skin, assise: bool) -> ArrayMesh:
	var dame := nom.begins_with("dame")
	var im := ImporterMesh.new()
	for i in maille.get_surface_count():
		var t := maille.surface_get_arrays(i)
		var v: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
		var o: PackedInt32Array = t[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = t[Mesh.ARRAY_WEIGHTS]
		var par := o.size() / v.size()
		var nom_m := maille.surface_get_material(i).resource_name
		var neuf := []
		neuf.resize(Mesh.ARRAY_MAX)
		var n: PackedVector3Array = t[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = t[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = t[Mesh.ARRAY_INDEX]
		var cou := PackedColorArray()
		cou.resize(v.size())
		cou.fill(Color(0, 0, 0))
		if par == 8:
			push_error("huit poids par sommet : " + nom)
		if dame and nom_m.ends_with("_body"):
			var place := PackedVector3Array()                      # sommets en mètres, dans le repère du personnage
			place.resize(v.size())
			var cache := PackedByteArray()
			cache.resize(v.size())
			for k in v.size():
				var fort := 0
				for q in range(1, par):
					if w[k * par + q] > w[k * par + fort]:
						fort = q
				var b := o[k * par + fort]
				var os := s.get_bone_name(_os(s, peau, b))
				var p := s.get_bone_global_rest(_os(s, peau, b)) * peau.get_bind_pose(b) * v[k]
				place[k] = p
				var jambe := os.ends_with("Thigh") or os.ends_with("Calf")
				cache[k] = 1 if (jambe and p.y > 0.30) or os.ends_with("Pelvis") or (os.ends_with("Spine") and p.y < 1.02) else 0
			var garde := PackedInt32Array()
			for k in range(0, idx.size(), 3):
				if cache[idx[k]] + cache[idx[k + 1]] + cache[idx[k + 2]] < 3:
					garde.append_array([idx[k], idx[k + 1], idx[k + 2]])
			idx = garde
			var robe := _robe(place, cache, s, peau, assise)
			var base := v.size()
			v.append_array(robe[0])
			n.append_array(robe[1])
			uv.append_array(robe[2])
			cou.append_array(robe[3])
			o.append_array(robe[4])
			w.append_array(robe[5])
			for k: int in robe[6]:
				idx.append(base + k)
		neuf[Mesh.ARRAY_VERTEX] = v
		neuf[Mesh.ARRAY_NORMAL] = n
		neuf[Mesh.ARRAY_TEX_UV] = uv
		neuf[Mesh.ARRAY_COLOR] = cou
		neuf[Mesh.ARRAY_BONES] = o
		neuf[Mesh.ARRAY_WEIGHTS] = w
		neuf[Mesh.ARRAY_INDEX] = idx
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, neuf, [], {}, null, nom_m.get_slice("_", 1))
	var os_ := []
	for b in peau.get_bind_count():
		os_.append(s.get_bone_global_rest(_os(s, peau, b)) * peau.get_bind_pose(b))
	im.generate_lods(25.0, 60.0, os_)
	return im.get_mesh()


## Longue robe de bal : elle épouse la taille, puis s'évase jusqu'au sol. Elle suit en partie les jambes.
func _robe(corps: PackedVector3Array, _cache: PackedByteArray, s: Skeleton3D, peau: Skin, assise: bool) -> Array:
	var bind := {}
	for b in peau.get_bind_count():
		bind[s.get_bone_name(_os(s, peau, b))] = b
	var rep: Transform3D = (s.get_bone_global_rest(s.find_bone("Bip01 Pelvis")) * peau.get_bind_pose(bind["Bip01 Pelvis"])).affine_inverse()
	# (hauteur, rayon minimal)
	var profil: Array[Vector2] = [Vector2(1.085, 0.0), Vector2(1.045, 0.0), Vector2(0.99, 0.0), Vector2(0.92, 0.172), Vector2(0.83, 0.205), Vector2(0.72, 0.245),
		Vector2(0.60, 0.285), Vector2(0.47, 0.33), Vector2(0.34, 0.378), Vector2(0.20, 0.428), Vector2(0.08, 0.468), Vector2(0.018, 0.485)]
	if assise:
		profil = [Vector2(1.085, 0.0), Vector2(1.045, 0.0), Vector2(0.99, 0.0), Vector2(0.92, 0.165), Vector2(0.83, 0.175), Vector2(0.72, 0.18),
			Vector2(0.60, 0.18), Vector2(0.50, 0.185), Vector2(0.40, 0.20), Vector2(0.27, 0.225), Vector2(0.12, 0.26), Vector2(0.03, 0.285)]
	var nc := 44
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var o := PackedInt32Array()
	var w := PackedFloat32Array()
	var ix := PackedInt32Array()
	for j in profil.size():
		var t := float(j) / (profil.size() - 1)
		var y := profil[j].x
		for i in nc + 1:
			var a := TAU * (i % nc) / nc
			var d := Vector3(sin(a), 0, cos(a))
			var axe := Vector3(0, y, lerpf(-0.012, 0.0, minf(t * 3.0, 1.0)))
			var r := 0.0
			for p in corps:                                        # le corps, à cette hauteur et dans cette direction
				if absf(p.y - y) < 0.035 and absf(p.x) < 0.24:
					var e := p - axe
					e.y = 0.0
					if e.normalized().dot(d) > 0.955:
						r = maxf(r, e.dot(d))
			r = r + 0.007 if r > 0.05 else 0.12
			r = maxf(r, profil[j].y * (1.0 if absf(d.x) > absf(d.z) else 0.94))
			var evase := clampf((0.95 - y) / 0.93, 0.0, 1.0)
			r *= 1.0 + 0.075 * evase * evase * cos(a * 11.0) + 0.03 * evase * cos(a * 4.0 + 1.0)
			if not assise:                                         # petite traîne
				r *= 1.0 + 0.16 * evase * evase * maxf(-cos(a), 0.0)
			v.append(axe + d * r)
			u.append(Vector2(float(i) / nc, t))
			c.append(Color(1.0, evase, 0.0))
			var g := smoothstep(-0.13, 0.13, d.x * r)
			var k := (1.0 if assise else 0.55) * smoothstep(0.98, 0.78, y)
			var bas := smoothstep(0.60, 0.40, y)
			if not assise:
				k *= lerpf(0.55, 1.0, smoothstep(-0.4, 0.6, d.z))      # le devant suit mieux les genoux que l'arrière
			o.append_array([bind["Bip01 Pelvis"], bind["Bip01 L Thigh"] if bas < 0.5 else bind["Bip01 L Calf"], bind["Bip01 R Thigh"] if bas < 0.5 else bind["Bip01 R Calf"], bind["Bip01 L Thigh"] if g > 0.5 else bind["Bip01 R Thigh"]])
			var melange := (bas if bas < 0.5 else 1.0 - bas)
			w.append_array([1.0 - k, k * g * (1.0 - melange), k * (1.0 - g) * (1.0 - melange), k * melange])
	for j in profil.size() - 1:
		for i in nc:
			var q := j * (nc + 1) + i
			ix.append_array([q, q + 1, q + nc + 2, q, q + nc + 2, q + nc + 1])
	var n := PackedVector3Array()
	n.resize(v.size())
	for k in range(0, ix.size(), 3):
		var f := (v[ix[k + 2]] - v[ix[k]]).cross(v[ix[k + 1]] - v[ix[k]])
		for q in 3:
			n[ix[k + q]] += f
	for j in profil.size():
		var q := n[j * (nc + 1)] + n[j * (nc + 1) + nc]
		n[j * (nc + 1)] = q
		n[j * (nc + 1) + nc] = q
	for k in v.size():
		n[k] = (rep.basis * n[k]).normalized()
		v[k] = rep * v[k]
	return [v, n, u, c, o, w, ix]


# --- Mouvements -------------------------------------------------------------------------------------------------------------

func _mouvements(sexe: String) -> void:
	var b := AnimationLibrary.new()
	for nom: String in MOUVEMENTS:
		var src := _ouvrir(_chemin(nom, sexe))
		var s: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]
		var a: Animation = (src.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation("Take 001")
		var n := Animation.new()
		n.length = a.length
		n.loop_mode = Animation.LOOP_NONE if nom in UNE_FOIS else Animation.LOOP_LINEAR
		var cles := maxi(roundi(a.length * CADENCE), 2)
		for p in a.get_track_count():
			var os := String(a.track_get_path(p).get_concatenated_subnames())
			if VISAGE.any(func(x: String) -> bool: return x in os) or s.find_bone(os) < 0:
				continue
			if a.track_get_type(p) == Animation.TYPE_POSITION_3D and os == "Bip01":
				var q := n.add_track(Animation.TYPE_POSITION_3D)
				n.track_set_path(q, "Skeleton3D:" + os)
				var file := a.position_track_interpolate(p, a.length) - a.position_track_interpolate(p, 0.0)
				for k in cles + 1:
					var t := a.length * k / cles
					n.position_track_insert_key(q, t, a.position_track_interpolate(p, t) - Vector3(file.x, 0, file.z) * k / cles)
				if file.length() > 0.2:
					print(sexe, " ", nom, " : ", snappedf(file.z / a.length, 0.001), " m/s")
			elif a.track_get_type(p) == Animation.TYPE_ROTATION_3D:
				var premier := a.rotation_track_interpolate(p, 0.0)
				var bouge := 0.0
				var pas := 3 if "Finger" in os else 1
				var val: Array[Quaternion] = []
				for k in range(0, cles + 1, pas):
					var r := a.rotation_track_interpolate(p, a.length * k / cles)
					bouge = maxf(bouge, premier.angle_to(r))
					val.append(r)
				var q := n.add_track(Animation.TYPE_ROTATION_3D)
				n.track_set_path(q, "Skeleton3D:" + os)
				if bouge < 0.012:
					n.rotation_track_insert_key(q, 0.0, premier)
				else:
					for k in val.size():
						n.rotation_track_insert_key(q, a.length * k * pas / cles, val[k])
		b.add_animation(nom, n)
		src.free()
	var fin := SORTIE + "mouvements_%s.res" % sexe
	print(fin, " ", ResourceSaver.save(b, fin, ResourceSaver.FLAG_COMPRESS), " ", FileAccess.get_file_as_bytes(fin).size() / 1024, " Ko")


func _chemin(nom: String, sexe: String) -> String:
	return _brut.path_join("Animations/all_animations_max_motextr") + String(MOUVEMENTS[nom]) % sexe + ".max.fbx"


# --- Membres de LIFE -----------------------------------------------------------------------------------------------------------

## Traduit quelques mouvements pour le squelette d'un membre : on reporte la rotation de chaque os, dans l'espace.
func _membre(qui: String, sexe: String) -> void:
	var modele := (load("res://personnages/%s.glb" % qui) as PackedScene).instantiate()
	var c: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
	var chemin := String((modele.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation("Walking").track_get_path(0)).get_slice(":", 0)
	var hanches := c.find_bone("mixamorig_Hips")
	var b := AnimationLibrary.new()
	for nom in POUR_MEMBRES:
		var src := _ouvrir(_chemin(nom, sexe))
		root.add_child(src)                                            # hors de la scène, un squelette ne se met pas à jour
		var s: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]
		var a: Animation = (src.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation("Take 001")
		var pistes := {}
		for p in a.get_track_count():
			var i := s.find_bone(String(a.track_get_path(p).get_concatenated_subnames()))
			if i >= 0 and a.track_get_type(p) in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
				pistes[Vector2i(i, a.track_get_type(p))] = p
		# Repères de départ : la pose de repos des habitants (debout, bras à 45 degrés).
		var ref := _ouvrir(_brut.path_join("Avatars/Adults/Female_Party_02/Export/Female_Party_02.fbx") if sexe == "f" else _brut.path_join("Avatars/Professions/Business_Male_01/Export/Business_Male_01.fbx"))
		var sr: Skeleton3D = ref.find_children("*", "Skeleton3D", true, false)[0]
		var aligne := {}
		for os: String in PAIRES:
			var i := c.find_bone("mixamorig_" + os)
			var p: Array = PAIRES[os]
			var j := sr.find_bone(p[0])
			var tourne := Quaternion.IDENTITY
			if p[1] != "":
				var ici := _direction(c, i, "mixamorig_" + String(p[1]), "mixamorig_LeftForeArm" if os == "LeftHand" else "mixamorig_RightForeArm")
				var la := _direction(sr, j, p[2], "Bip01 L Forearm" if os == "LeftHand" else "Bip01 R Forearm")
				tourne = Quaternion(ici, la)
			aligne[os] = sr.get_bone_global_rest(j).basis.get_rotation_quaternion().inverse() * tourne * c.get_bone_global_rest(i).basis.get_rotation_quaternion()
		var haut := sr.get_bone_global_rest(sr.find_bone("Bip01 Pelvis")).origin.y
		ref.free()
		var n := Animation.new()
		n.length = a.length
		n.loop_mode = Animation.LOOP_NONE if nom in UNE_FOIS else Animation.LOOP_LINEAR
		var cles := maxi(roundi(a.length * CADENCE), 2)
		var q_pos := n.add_track(Animation.TYPE_POSITION_3D)
		n.track_set_path(q_pos, chemin + ":mixamorig_Hips")
		var q_rot := {}
		for os: String in PAIRES:
			q_rot[os] = n.add_track(Animation.TYPE_ROTATION_3D)
			n.track_set_path(q_rot[os], chemin + ":mixamorig_" + os)
		var debout := 0.919 if sexe == "f" else 0.895
		var echelle := c.get_bone_global_rest(hanches).origin.y / haut
		for k in cles + 1:
			var t := a.length * k / cles
			for i in s.get_bone_count():
				if pistes.has(Vector2i(i, Animation.TYPE_ROTATION_3D)):
					s.set_bone_pose_rotation(i, a.rotation_track_interpolate(pistes[Vector2i(i, Animation.TYPE_ROTATION_3D)], t))
				if pistes.has(Vector2i(i, Animation.TYPE_POSITION_3D)):
					s.set_bone_pose_position(i, a.position_track_interpolate(pistes[Vector2i(i, Animation.TYPE_POSITION_3D)], t))
			var bassin := s.get_bone_global_pose(s.find_bone("Bip01 Pelvis")).origin - Vector3(0, debout, 0)
			var parent := c.get_bone_parent(hanches)
			var depuis := c.get_bone_global_rest(parent).affine_inverse() if parent >= 0 else Transform3D.IDENTITY
			n.position_track_insert_key(q_pos, t, depuis * (c.get_bone_global_rest(hanches).origin + bassin * echelle))
			var g := {}                                               # os du membre -> rotation dans l'espace
			for i in c.get_bone_count():
				var os := c.get_bone_name(i).trim_prefix("mixamorig_")
				var pr: Quaternion = g[c.get_bone_parent(i)] if c.get_bone_parent(i) >= 0 else Quaternion.IDENTITY
				if PAIRES.has(os):
					var la := s.get_bone_global_pose(s.find_bone(PAIRES[os][0])).basis.get_rotation_quaternion()
					g[i] = (la * (aligne[os] as Quaternion)).normalized()
					n.rotation_track_insert_key(q_rot[os], t, (pr.inverse() * (g[i] as Quaternion)).normalized())
				else:
					g[i] = pr * c.get_bone_rest(i).basis.get_rotation_quaternion()
		b.add_animation(nom, n)
		src.free()
	var fin := SORTIE + "mouvements_%s.res" % qui
	print(fin, " ", ResourceSaver.save(b, fin, ResourceSaver.FLAG_COMPRESS), " ", FileAccess.get_file_as_bytes(fin).size() / 1024, " Ko")
	modele.free()


## Direction d'un os dans la pose de repos : vers l'os suivant, ou dans le prolongement de l'avant-bras pour une main.
func _direction(s: Skeleton3D, i: int, suivant: String, avant: String) -> Vector3:
	var j := s.find_bone(suivant)
	var ici := s.get_bone_global_rest(i).origin
	if j == i:
		return (ici - s.get_bone_global_rest(s.find_bone(avant)).origin).normalized()
	return (s.get_bone_global_rest(j).origin - ici).normalized()
