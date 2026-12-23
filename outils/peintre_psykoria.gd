class_name PeintrePsykoria
extends Peintre
## Dessine les deux écriteaux de Psykoria : l'enseigne de la cantine, et la plaque au pied des arbres enlacés.

const IMAGES := {"enseigne_ajjumma": [1024, 256, 2, false], "plaque_ajju_nia": [768, 512, 2, false]}


func _draw() -> void:
	alea.seed = hash(sujet)
	var police := Cadre.police()
	match sujet:
		"enseigne_ajjumma":
			_bois(Vector2(2048, 512), Color("3a1622"), Color("5a2430"))
			_ecrit(police, "Chez Ajjumma", 1024.0, 312.0, 188, Color("ffd9a0"))
			for x: float in [236.0, 1812.0]:                    # deux bols qui fument
				draw_colored_polygon(lisse(PackedVector2Array([Vector2(x - 92, 262), Vector2(x + 92, 262), Vector2(x + 62, 346), Vector2(x - 62, 346)]), true, 5), Color("7fe6e0"))
				draw_colored_polygon(lisse(PackedVector2Array([Vector2(x - 84, 258), Vector2(x, 236), Vector2(x + 84, 258), Vector2(x, 280)]), true, 5), Color("ff9a4a"))
				for k in 3:
					var v := PackedVector2Array()
					for i in 14:
						v.append(Vector2(x - 40 + 40 * k + sin(i * 0.9 + k) * 11.0, 222 - i * 9.0))
					draw_polyline(v, Color("fff0e0", 0.75), 8.0, true)
		"plaque_ajju_nia":
			_bois(Vector2(1536, 1024), Color("241433"), Color("3a2050"))
			_ecrit(police, "Ajju & Nia", 768.0, 470.0, 270, Color("ffe2b8"))
			_ecrit(police, "les deux lumières", 768.0, 660.0, 118, Color("f0b8ee"))
			_ecrit(police, "de Psykoria", 768.0, 800.0, 118, Color("9fe8f0"))
			draw_circle(Vector2(560, 186), 46, Color("ff7ad0"), true, -1.0, true)
			draw_circle(Vector2(976, 186), 46, Color("5fe4ff"), true, -1.0, true)
			for k in 2:
				var c := Vector2([560.0, 976.0][k], 186.0)
				for i in 12:
					var a := TAU * i / 12.0
					draw_line(c + Vector2(cos(a), sin(a)) * 62.0, c + Vector2(cos(a), sin(a)) * (92.0 if i % 2 else 78.0), Color([Color("ff7ad0"), Color("5fe4ff")][k], 0.85), 7.0, true)


func _bois(t: Vector2, sombre: Color, clair: Color) -> void:
	draw_rect(Rect2(Vector2.ZERO, t), sombre)
	for k in 90:
		var y := alea.randf() * t.y
		var v := PackedVector2Array()
		for i in 17:
			v.append(Vector2(t.x * i / 16.0, y + 10.0 * sin(i * 0.7 + k) * alea.randf_range(0.3, 1.0)))
		draw_polyline(v, Color(clair, alea.randf_range(0.10, 0.45)), alea.randf_range(2.0, 9.0), true)
	draw_rect(Rect2(Vector2(26, 26), t - Vector2(52, 52)), Color("d8a860"), false, 10.0, true)
	draw_rect(Rect2(Vector2(48, 48), t - Vector2(96, 96)), Color("d8a860", 0.55), false, 4.0, true)


func _ecrit(police: Font, texte: String, x: float, y: float, taille: int, couleur: Color) -> void:
	var l := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	draw_string_outline(police, Vector2(x - l * 0.5, y), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 26, Color(0.06, 0.01, 0.10, 0.85))
	draw_string(police, Vector2(x - l * 0.5, y), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)
