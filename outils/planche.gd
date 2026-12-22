extends SceneTree
## Atelier : réunit des images en une planche.
##   outils\tester.ps1 -Script res://outils/planche.gd -Suite "C:/sortie.jpg colonnes largeur C:/a.jpg C:/b.jpg …"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var colonnes := int(a[1])
	var l := int(a[2])
	var images: Array[Image] = []
	for f in a.slice(3):
		var im := Image.load_from_file(f)
		if im:
			im.convert(Image.FORMAT_RGB8)
			im.resize(l, int(l * im.get_height() / float(im.get_width())), Image.INTERPOLATE_LANCZOS)
			images.append(im)
	var h := images[0].get_height()
	var p := Image.create(colonnes * l, ceili(images.size() / float(colonnes)) * h, false, Image.FORMAT_RGB8)
	for i in images.size():
		p.blit_rect(images[i], Rect2i(Vector2i.ZERO, images[i].get_size()), Vector2i(i % colonnes * l, i / colonnes * h))
	p.save_jpg(a[0], 0.9)
	quit(0)
