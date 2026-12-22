extends SceneTree
## Atelier : pose le même morceau du visuel (en haut) et d'une photo du jeu (en bas), agrandis.
##   outils\tester.ps1 -Script res://outils/comparer.gd -Suite "photo.jpg sortie.jpg x,y,l,h [x,y,l,h ...]"
## Sans morceau : les deux images entières. Affiche aussi la couleur moyenne de chaque morceau.


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var visuel := Image.load_from_file("res://reference/visuel.webp")
	var photo := Image.load_from_file(a[0])
	visuel.convert(Image.FORMAT_RGB8)
	photo.convert(Image.FORMAT_RGB8)
	photo.resize(visuel.get_width(), visuel.get_height(), Image.INTERPOLATE_LANCZOS)
	var morceaux := Array(a.slice(2)) if a.size() > 2 else ["0,0,1536,768"]
	var sortie: Image = null
	var y := 0
	var images: Array[Image] = []
	for m: String in morceaux:
		var n := m.split_floats(",")
		var r := Rect2i(int(n[0]), int(n[1]), int(n[2]), int(n[3]))
		for im: Image in [visuel, photo]:
			var c := im.get_region(r)
			var moyenne := c.duplicate() as Image
			moyenne.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
			var petite := c.duplicate() as Image
			petite.resize(4, 4, Image.INTERPOLATE_LANCZOS)
			print(m, " ", "visuel" if im == visuel else "photo ", " #", _moyenne(c).to_html(false))
			c.resize(1400, int(1400.0 * r.size.y / r.size.x), Image.INTERPOLATE_LANCZOS)
			images.append(c)
	var h := 0
	for im in images:
		h += im.get_height() + 6
	sortie = Image.create(1400, h, false, Image.FORMAT_RGB8)
	for im in images:
		sortie.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(0, y))
		y += im.get_height() + 6
	sortie.save_jpg(a[1], 0.9)
	quit(0)


func _moyenne(im: Image) -> Color:
	var s := Color(0, 0, 0)
	var n := 0
	for y in range(0, im.get_height(), 3):
		for x in range(0, im.get_width(), 3):
			s += im.get_pixel(x, y)
			n += 1
	return s / n
