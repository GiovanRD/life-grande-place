class_name Pouf
extends MeshInstance3D
## Le petit nuage qui accompagne chaque sort. Il disparaît tout seul.

const DUREE := 1.25

var _age := 0.0
var _duree := DUREE

static var _maillage: ArrayMesh


static func creer(ou: Vector3, teinte: Color, taille := 1.0, duree := DUREE) -> Pouf:
	var p := Pouf.new()
	p.position = ou
	p._duree = duree
	p.material_override = Lieu._shader("pouf", {"bruit": load("res://textures/bruit_nuit.png"), "teinte": teinte, "taille": taille})
	return p


func _ready() -> void:
	if _maillage == null:
		_maillage = _faire()
	mesh = _maillage
	top_level = true
	custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _faire() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in 20:
		var a := k * 2.399963
		var y := lerpf(-0.35, 1.0, (k + 0.5) / 20.0)
		var r := sqrt(1.0 - y * y)
		var o := v.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(Vector3.ZERO)
			n.append(Vector3(sin(a) * r, y, cos(a) * r))
			uv.append(q)
			uv2.append(Vector2(0, fmod(k * 0.618, 1.0)))
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	return Lieu._en_maillage(v, uv, idx, uv2, PackedColorArray(), n)


func _process(delta: float) -> void:
	_age += delta / _duree
	(material_override as ShaderMaterial).set_shader_parameter("age", minf(_age, 1.0))
	if _age >= 1.0:
		queue_free()
