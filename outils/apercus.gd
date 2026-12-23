extends SceneTree
## Découpe, dans des photos prises par voir.gd, ce que l'on aperçoit à travers une arche (voir shaders/apercu.gdshader).
##   outils\tester.ps1 -Script res://outils/apercus.gd -Suite "photo.jpg centre_x apercu_viperia …"      # trois mots par image

const TAILLE := Vector2i(332, 512)


func _initialize() -> void:
	_decouper.call_deferred()


func _decouper() -> void:
	var mots := OS.get_cmdline_user_args()
	for i in range(0, mots.size() - 2, 3):
		var image := Image.load_from_file(mots[i])
		if image == null:
			print("ERREUR : photo illisible ", mots[i])
			continue
		var h := image.get_height()
		var l := roundi(h * float(TAILLE.x) / TAILLE.y)
		image = image.get_region(Rect2i(clampi(int(mots[i + 1]) - l / 2, 0, image.get_width() - l), 0, l, h))
		image.resize(TAILLE.x, TAILLE.y, Image.INTERPOLATE_LANCZOS)
		image.save_png("res://textures/%s.png" % mots[i + 2])
		print("textures/", mots[i + 2], ".png")
	quit(0)
