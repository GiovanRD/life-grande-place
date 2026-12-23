class_name Ouverture
extends CanvasLayer
## Le film d'ouverture : la reine Niham accueille un nouvel arrivant. C'est la première chose que voit un joueur ; ensuite,
## on le retrouve dans le menu. Une touche ou un clic montre le bouton « Passer », un second passe le film.
## (Le film est fabriqué par outils/film/ : film.gd calcule les images, monter.gd les assemble.)

signal finie                               # arrivé au bout, ou passé

const FILM := "res://videos/ouverture.ogv"

var _film: VideoStreamPlayer
var _fond: ColorRect
var _bouton: Button
var _montre := 0.0                         # secondes pendant lesquelles le bouton reste là
var _remue := 0.0                          # de combien la souris vient de bouger : un frémissement ne montre rien
var _depuis := 0.0
var _fini := false
var _en_pause: Array[Node] = []            # les sons du jeu qui se taisent pendant le film


static func existe() -> bool:
	return ResourceLoader.exists(FILM)


func _init() -> void:
	layer = 30


func _ready() -> void:
	_fond = ColorRect.new()
	_fond.color = Color.BLACK
	_fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_fond)
	_film = VideoStreamPlayer.new()
	_film.stream = load(FILM)
	_film.expand = true
	_film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film.finished.connect(_finir)
	_fond.add_child(_film)
	_bouton = Button.new()
	_bouton.text = "Passer  ›"
	_bouton.focus_mode = Control.FOCUS_NONE
	_bouton.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_bouton.position = Vector2(-196, -82)
	_bouton.size = Vector2(160, 50)
	_bouton.add_theme_font_override("font", Cadre.police())
	_bouton.add_theme_font_size_override("font_size", 20)
	for s: String in ["normal", "hover", "pressed", "focus"]:
		var f := StyleBoxFlat.new()
		f.bg_color = {"normal": Color(0.13, 0.05, 0.20, 0.62), "hover": Color(0.27, 0.12, 0.38, 0.80), "pressed": Color(0.10, 0.03, 0.15, 0.85), "focus": Color(0, 0, 0, 0)}[s]
		f.set_corner_radius_all(25)
		if s != "focus":
			f.set_border_width_all(1)
			f.border_color = Color(Cadre.DORE, 0.55)
		_bouton.add_theme_stylebox_override(s, f)
	for s: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		_bouton.add_theme_color_override(s, Cadre.CREME)
	_bouton.modulate.a = 0.0
	_bouton.visible = false
	_bouton.pressed.connect(passer)
	_fond.add_child(_bouton)
	_fond.resized.connect(_cadrer)
	_cadrer()


## `pendant_le_jeu` : on est déjà dans le jeu, qui se tait le temps du film.
func lancer(pendant_le_jeu := false) -> void:
	if pendant_le_jeu:
		for genre: String in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
			for n: Node in get_tree().root.find_children("*", genre, true, false):
				if not n.get("stream_paused"):
					n.set("stream_paused", true)
					_en_pause.append(n)
	_film.play()


## L'image garde ses proportions ; le reste de l'écran est noir.
func _cadrer() -> void:
	var e := _fond.size
	var h := minf(e.y, e.x * 0.5)
	_film.size = Vector2(h * 2.0, h)
	_film.position = (e - _film.size) * 0.5
	var bord := Telephone.marges(e).y
	_bouton.offset_left = -196.0 - bord
	_bouton.offset_right = -36.0 - bord


func _process(delta: float) -> void:
	_montre -= delta
	_depuis += delta
	_remue = maxf(_remue - delta * 120.0, 0.0)
	var but := 1.0 if _montre > 0.0 and not _fini else 0.0
	_bouton.modulate.a = move_toward(_bouton.modulate.a, but, delta * 5.0)
	_bouton.visible = _bouton.modulate.a > 0.01
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _bouton.visible or _fini else Input.MOUSE_MODE_HIDDEN


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Le premier appui montre le bouton ; le suivant passe le film.
func _input(e: InputEvent) -> void:
	if _fini:
		return
	var touche := e as InputEventKey
	var clic := e as InputEventMouseButton
	if touche and touche.pressed and not touche.echo and touche.physical_keycode == KEY_F11:
		get_viewport().set_input_as_handled()
		Jeu.basculer_plein_ecran()
	elif touche and touche.pressed and not touche.echo and not touche.physical_keycode in [KEY_ALT, KEY_CTRL, KEY_SHIFT, KEY_META, KEY_PRINT]:
		get_viewport().set_input_as_handled()
		if _montre > 0.0 or touche.physical_keycode == KEY_ESCAPE:
			passer()
		else:
			_montre = 4.0
	elif clic and clic.pressed or e is InputEventScreenTouch and e.pressed:
		_montre = 4.0
	elif e is InputEventMouseMotion and _depuis > 1.0:
		_remue += (e as InputEventMouseMotion).relative.length()
		if _remue > 90.0:
			_montre = maxf(_montre, 2.5)


func passer() -> void:
	if _fini:
		return
	_fini = true
	var t := create_tween().set_parallel()
	t.tween_property(_film, "modulate", Color.BLACK, 0.45)
	t.tween_property(_film, "volume_db", -50.0, 0.45)
	t.chain().tween_callback(func() -> void:
		_film.paused = true
		finie.emit())


func _finir() -> void:
	if not _fini:
		_fini = true
		finie.emit()


## Le jeu est prêt derrière : le film s'efface.
func fermer(duree := 0.9) -> void:
	for n in _en_pause:
		if is_instance_valid(n):
			n.set("stream_paused", false)
	_en_pause.clear()
	_fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := create_tween()
	t.tween_property(_fond, "modulate:a", 0.0, duree)
	t.tween_callback(queue_free)
