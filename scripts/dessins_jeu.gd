class_name DessinsJeu
## Ce que les écrans de jeu dessinent tous : des sommes, des mots qui tiennent dans leur case, le fond des petites listes, un ticket.
## Toujours appelé depuis un _draw().


## 12 500, et non 12500.
static func somme(n: int) -> String:
	var t := str(absi(n))
	var r := ""
	for i in t.length():
		if i > 0 and (t.length() - i) % 3 == 0:
			r += " "
		r += t[i]
	return ("-" if n < 0 else "") + r


static func ecrire(c: CanvasItem, r: Rect2, texte: String, taille: int, couleur := Cadre.CREME, centre := true) -> void:
	while taille > 10 and Cadre.police().get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x > r.size.x:
		taille -= 1
	var l := Cadre.police().get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var p := Vector2(r.position.x + ((r.size.x - l) * 0.5 if centre else 0.0), r.position.y + r.size.y * 0.5 + taille * 0.36)
	c.draw_string(Cadre.police(), p + Vector2(1, 2), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(0.05, 0.02, 0.08, 0.8 * couleur.a))
	c.draw_string(Cadre.police(), p, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


static var _fond: StyleBoxFlat

## Le fond prune à coins ronds des petites listes posées sur l'image.
static func fond(c: CanvasItem, r: Rect2) -> void:
	if _fond == null:
		_fond = StyleBoxFlat.new()
		_fond.bg_color = Color(0.13, 0.05, 0.18, 0.80)
		_fond.set_corner_radius_all(16)
		_fond.border_color = Color("e2b48c", 0.45)
		_fond.set_border_width_all(1)
	c.draw_style_box(_fond, r)


## Un ticket de l'arcade : deux encoches rondes, un liseré et un papillon.
static func ticket(taille: float) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var d := Vector2(taille * 0.62, taille * 0.40)
		var p := PackedVector2Array()
		for s: Array in [[Vector2(d.x, 0), PI * 0.5, PI * 1.5, -1.0], [Vector2(-d.x, 0), -PI * 0.5, PI * 0.5, -1.0]]:
			p.append(s[0] + Vector2(0, -d.y if s[0].x > 0.0 else d.y))
			for k in 9:
				var a := lerpf(-PI * 0.5, PI * 0.5, k / 8.0)
				var q := Vector2(-cos(a), sin(a)) * taille * 0.13
				p.append(s[0] + (q if s[0].x > 0.0 else -q))
			p.append(s[0] + Vector2(0, d.y if s[0].x > 0.0 else -d.y))
		c.draw_set_transform(Vector2.ZERO, -0.22)
		c.draw_colored_polygon(p, Color("f3a93a"))
		p.append(p[0])
		c.draw_polyline(p, Color("ffe9b0"), 2.0, true)
		for s: float in [-1.0, 1.0]:
			c.draw_circle(Vector2(s * taille * 0.15, -taille * 0.08), taille * 0.15, Color("8a2f7a"), true, -1.0, true)
			c.draw_circle(Vector2(s * taille * 0.12, taille * 0.13), taille * 0.11, Color("c04a90"), true, -1.0, true)
		c.draw_line(Vector2(0, -taille * 0.2), Vector2(0, taille * 0.22), Color("4a1640"), taille * 0.07, true))
	return c
