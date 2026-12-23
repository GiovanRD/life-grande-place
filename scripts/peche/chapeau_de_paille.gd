class_name ChapeauDePaille
extends Node3D
## Le chapeau de Barnabé, le pêcheur du lac. Il suit la tête de celui qui le porte.

var habitant: Habitant

var _s: Skeleton3D
var _os := -1
var _repos := Transform3D.IDENTITY


static func mettre(h: Habitant) -> void:
	var c := ChapeauDePaille.new()
	c.name = "Chapeau"
	c.habitant = h
	h.modele.add_child(c)
	c._s = h._squelette
	c._os = c._s.find_bone("Bip01 Head")
	c._repos = c._s.get_bone_global_rest(c._os)
	var m := Modeleur.new()
	var paille := Color("e2b765")
	m.peindre(Color.WHITE, 0.03)
	m.teinter = func(p: Vector3) -> Color:                     # la paille tressée
		var a := atan2(p.x, p.z)
		return paille.darkened(0.16 * (0.5 + 0.5 * sin(a * 46.0)) * (0.5 + 0.5 * sin(p.length() * 260.0)) + 0.10 * (0.5 + 0.5 * sin(a * 5.0)))
	m.tour(Vector3.ZERO, PackedVector2Array([Vector2(0.108, -0.004), Vector2(0.19, -0.020), Vector2(0.235, -0.014), Vector2(0.237, -0.006), Vector2(0.19, -0.008), Vector2(0.112, 0.010), Vector2(0.108, 0.060), Vector2(0.092, 0.096), Vector2(0.050, 0.112), Vector2(0.001, 0.108)]), 30)
	m.teinter = Callable()
	m.peindre(Color("8a2f4e"), 0.04)
	m.tour(Vector3.ZERO, PackedVector2Array([Vector2(0.112, 0.008), Vector2(0.1165, 0.014), Vector2(0.114, 0.038), Vector2(0.109, 0.043)]), 30)
	var o := m.objet(0.0)
	c.add_child(o)
	o.position = Vector3(0, c._repos.origin.y + 0.135, c._repos.origin.z + 0.012)
	o.rotation.x = -0.10


func _process(_delta: float) -> void:
	if not habitant.visible:
		return
	var p := _s.get_bone_global_pose(_os)
	var t := Basis((p.basis * _repos.basis.inverse()).orthonormalized())
	transform = Transform3D(t, p.origin - t * _repos.origin)
