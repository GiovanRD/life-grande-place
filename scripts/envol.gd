class_name Envol
extends Node3D
## Petits papillons d'or qui volettent dans le lieu. En passer un tout près l'attrape ; il revient plus loin après
## un moment.

signal attrape(lieu: Vector3)

const NOMBRE := 14
const PORTEE := 1.05
const RETOUR := 40.0               # secondes avant de revenir

var _mm := MultiMesh.new()
var _coins := PackedVector3Array()
var _attente := PackedFloat32Array()
var lieu: Lieu

var _t := 0.0
var _alea := RandomNumberGenerator.new()


func _ready() -> void:
	_alea.randomize()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = Lieu.maillage_papillon()
	_mm.instance_count = NOMBRE
	for i in NOMBRE:
		_coins.append(lieu.un_coin(_alea))
		_attente.append(0.0)
		_mm.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), 0, 0))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/papillon.gdshader")
	m.set_shader_parameter("image", load("res://textures/papillon.png"))
	m.set_shader_parameter("amplitude", 0.75)
	m.set_shader_parameter("repos", 0.35)
	m.set_shader_parameter("cadence", 11.0)
	m.set_shader_parameter("force", 1.35)
	var e := MultiMeshInstance3D.new()
	e.multimesh = _mm
	e.material_override = m
	e.layers = Lieu.COUCHE_SANS_REFLET
	e.custom_aabb = AABB(Vector3(-60, -1, -60), Vector3(120, 10, 120))
	add_child(e)
	avancer(0.0, Vector3(0, 0, 999))


## Positions des papillons encore à attraper (pour la carte).
func presents() -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in NOMBRE:
		if _attente[i] <= 0.0:
			r.append(_coins[i])
	return r


func avancer(delta: float, joueur: Vector3) -> void:
	_t += delta
	for i in NOMBRE:
		if _attente[i] > 0.0:
			_attente[i] -= delta
			_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -5, 0)))
			if _attente[i] <= 0.0:
				_coins[i] = lieu.un_coin(_alea)
			continue
		var a := _t * (0.5 + 0.03 * i) + i * 2.4
		var p := _coins[i] + Vector3(sin(a) * 0.8, 0.22 * sin(a * 2.3), cos(a * 0.8) * 0.8)
		var b := Basis.from_euler(Vector3(-0.9, a + PI * 0.5, 0)).scaled(Vector3.ONE * 0.30)
		_mm.set_instance_transform(i, Transform3D(b, p))
		if Vector2(p.x - joueur.x, p.z - joueur.z).length() < PORTEE:
			_attente[i] = RETOUR
			attrape.emit(p)
