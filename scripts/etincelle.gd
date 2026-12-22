class_name Etincelle
extends Control
## Petite étoile rose qui scintille sur le bord du panneau du lieu.

var _r := 10.0


static func creer(centre: Vector2, r: float) -> Etincelle:
	var e := Etincelle.new()
	e.position = centre
	e._r = r
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e


func _process(_d: float) -> void:
	modulate.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.003 + position.y)


func _draw() -> void:
	for i in 4:
		var d := Vector2.from_angle(i * PI * 0.5) * _r * (1.5 if i % 2 == 0 else 0.8)
		var o := d.orthogonal().normalized() * _r * 0.14
		draw_colored_polygon(PackedVector2Array([o, d, -o]), Color("ffc0ec"))
	draw_circle(Vector2.ZERO, _r * 0.24, Color("fff2fb"), true, -1.0, true)
