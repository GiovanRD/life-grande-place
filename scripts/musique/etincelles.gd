class_name Etincelles
extends MultiMeshInstance3D
## Les notes d'or qui s'envolent des instruments quand on joue : graves et ambrées, ou aiguës et roses. Une seule grille
## d'images pour toutes : elles ne coûtent qu'un appel de dessin.

const NOMBRE := 56
const DUREE := 2.3
const REPIT := 0.30                        # secondes entre deux notes d'un même habitant

var _nees: Array[Dictionary] = []          # {p, v, age, forme, taille, penche, couleur}
var _suivante := 0
var _dernier := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _temps := 0.0


func _init() -> void:
	name = "Etincelles"
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = q
	m.instance_count = NOMBRE
	multimesh = m
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/note.gdshader")
	material_override = s
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = Lieu.COUCHE_SANS_REFLET
	custom_aabb = AABB(Vector3(-14, 0, -14), Vector3(28, 9, 28))
	for i in NOMBRE:
		_nees.append({"age": 2.0})
		m.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -50, 0)))
		m.set_instance_custom_data(i, Color(1, 0, 0, 0))


## Une note part de l'instrument `i`. Celles d'un joueur partent toutes, celles des habitants de temps en temps.
func lancer(i: int, note: int, joueur: bool) -> void:
	if not joueur and _temps - _dernier[i] < REPIT * (1.0 + 0.8 * Lieu.allege):
		return
	_dernier[i] = _temps
	var haut := clampf((note - 36) / 50.0, 0.0, 1.0) if i != Instruments.BATTERIE else randf()
	var ou := Instruments.pose(i) * Vector3(randf_range(-0.30, 0.30), 1.25 + 0.25 * haut, 0.45 + randf_range(-0.1, 0.1))
	_nees[_suivante] = {"p": ou, "v": Vector3(randf_range(-0.16, 0.16), randf_range(0.42, 0.62), randf_range(-0.05, 0.16)), "age": 0.0, "forme": float(randi() % 2),
		"taille": (0.25 if joueur else 0.17) * randf_range(0.85, 1.15), "penche": randf_range(-0.25, 0.25), "couleur": Color(1.0, 0.55, 0.16).lerp(Color(1.0, 0.46, 0.86), haut) * (1.15 if joueur else 0.75)}
	_suivante = (_suivante + 1) % NOMBRE


func _process(delta: float) -> void:
	_temps += delta
	for i in NOMBRE:
		var n := _nees[i]
		if n["age"] >= 1.0:
			if n["age"] < 2.0:
				n["age"] = 2.0
				multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -50, 0)))
			continue
		n["age"] += delta / DUREE
		n["p"] += (n["v"] as Vector3) * delta * (1.0 - 0.4 * float(n["age"]))
		var p: Vector3 = n["p"] + Vector3(sin(float(n["age"]) * 7.0 + i) * 0.07, 0, 0)
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
		multimesh.set_instance_color(i, n["couleur"])
		multimesh.set_instance_custom_data(i, Color(n["age"], n["forme"], n["taille"], float(n["penche"]) + 0.12 * sin(float(n["age"]) * 6.0 + i)))
