class_name Palmares
extends Node3D
## Les meilleurs scores de l'arcade, affichés en grand : un panneau au-dessus de chaque jeu, et le mur des records au fond de la salle.
## Tous les panneaux sont dessinés sur une seule feuille, refaite seulement quand un score change : ils ne coûtent qu'un appel à la carte
## graphique. EcranArcade montre le même panneau à côté du jeu.

const LIGNES := 5
const CASE := Vector2(320, 256)
const COLONNES := 5
const MEDAILLES: Array[Color] = [Color("ffcf5a"), Color("d8dcf0"), Color("e59a62"), Color("9a7ad0"), Color("9a7ad0")]

## Ce qui donne les scores d'un jeu : [[nom, score]…], du meilleur au moins bon. AuArcade le branche.
var lire := Callable()
var moi := ""                              # le pseudo du joueur : ses lignes ressortent

var _feuille: SubViewport
var _panneaux: Array[Control] = []


func _ready() -> void:
	name = "Palmares"
	var jeux := JeuxArcade.JEUX.keys()
	_feuille = SubViewport.new()
	_feuille.size = Vector2i(int(CASE.x) * COLONNES, int(CASE.y) * ceili(jeux.size() / float(COLONNES)))
	_feuille.disable_3d = true
	_feuille.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_feuille)
	for k in jeux.size():
		var c := Control.new()
		c.position = CASE * Vector2(k % COLONNES, k / COLONNES)
		c.size = CASE
		c.clip_contents = true
		c.draw.connect(func() -> void: dessiner(c, jeux[k], CASE, _lignes(jeux[k]), moi))
		_feuille.add_child(c)
		_panneaux.append(c)
	var m := MeshInstance3D.new()
	m.mesh = _ecrans(jeux)
	m.material_override = Lieu._shader("palmares", {"feuille": _feuille.get_texture(), "jeux": float(jeux.size()), "cases": Vector2(COLONNES, _feuille.size.y / CASE.y)})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _lignes(jeu: String) -> Array:
	return lire.call(jeu) if lire.is_valid() else []


## Un score a changé : la feuille est redessinée, une fois.
func rafraichir() -> void:
	for c in _panneaux:
		c.queue_redraw()
	_feuille.render_target_update_mode = SubViewport.UPDATE_ONCE


## Tous les écrans en un seul maillage. UV2 : la case de la feuille, et 1 pour ceux du mur, qui changent de jeu.
static func _ecrans(jeux: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var poser := func(t: Transform3D, l: float, case_: Vector2) -> void:
		var o := v.size()
		for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			v.append(t * Vector3(q.x * l * 0.5, q.y * l * 0.4, 0.0))
			uv.append(Vector2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5))
			uv2.append(case_)
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	for i in PlanArcade.BORNES.size():
		var jeu: String = PlanArcade.BORNES[i][0]
		for cote in (2 if jeu == "hockey" else 1):
			poser.call(JeuxArcade.panneau(i, cote), JeuxArcade.large_panneau(i), Vector2(jeux.find(jeu), 0))
	for k in 3:
		poser.call(Transform3D(Basis.IDENTITY, PlanArcade.RECORDS + Vector3((k - 1) * PlanArcade.RECORDS_PAS, 0, 0)), PlanArcade.RECORDS_LARGE, Vector2(k, 1))
	return Lieu._en_maillage(v, uv, idx, uv2)


# --- Le dessin d'un panneau --------------------------------------------------------------------------------------------------------------

## Dessine sur `c` le panneau de ce jeu, étiré à `taille` (cinq sur quatre). `lignes` : [[nom, score]…].
static func dessiner(c: Control, jeu: String, taille: Vector2, lignes: Array, moi_: String) -> void:
	var e := taille.x / CASE.x
	var ton: Color = JeuxArcade.TONS[jeu]
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * e)
	var r := Rect2(Vector2.ZERO, CASE)
	_fondu(c, r, Color("2c1048"), Color("0d0418"))
	_fondu(c, Rect2(0, 0, CASE.x, 66), Color(ton.darkened(0.35), 0.75), Color(ton.darkened(0.6), 0.35))
	for g: Array in [[7.0, 0.16], [4.0, 0.35], [1.6, 1.0]]:                          # le cadre de néon
		c.draw_rect(r.grow(-7.0), Color(ton, g[1]), false, g[0])
	_ecrire(c, {"hockey": "LE PLUS DE VICTOIRES", "pince": "LE PLUS DE LOTS"}.get(jeu, "MEILLEURS SCORES"), Rect2(20, 12, 280, 20), 17, Color("ffe39a"), 0)
	_ecrire(c, JeuxArcade.fiche(jeu)["nom"], Rect2(16, 32, 288, 30), 24, ton.lerp(Color.WHITE, 0.72), 0)
	for x: float in [30.0, 290.0]:
		_papillon(c, Vector2(x, 22), 9.0)
	for i in LIGNES:
		var y := 72.0 + i * 34.0
		var la := i < lignes.size()
		var a_moi: bool = la and lignes[i][0] == moi_
		c.draw_rect(Rect2(16, y, 288, 30), Color(ton, 0.26) if a_moi else Color(1, 1, 1, 0.075 if i % 2 == 0 else 0.04))
		c.draw_circle(Vector2(34, y + 15), 11.5, MEDAILLES[i] if la else Color(MEDAILLES[i], 0.28), true, -1.0, true)
		_ecrire(c, str(i + 1), Rect2(22, y + 1, 24, 28), 17, Color("2a0f3a"), 0)
		if la:
			_ecrire(c, DessinsJeu.somme(lignes[i][1]), Rect2(196, y, 100, 30), 21, Color("ffe39a") if i == 0 else Color("fff2dc"), 1)
			_ecrire(c, lignes[i][0], Rect2(54, y, 150, 30), 20, Color("a6ffe0") if a_moi else Color("fff2dc"), -1)
		elif i == lignes.size():
			_ecrire(c, "Place à prendre !", Rect2(54, y, 240, 30), 18, Color(ton.lerp(Color.WHITE, 0.45), 0.9), -1)
	c.draw_set_transform(Vector2.ZERO)


## Un texte dans un cadre, réduit s'il est trop long ; `cote` : -1 à gauche, 0 au milieu, 1 à droite.
static func _ecrire(c: Control, texte: String, r: Rect2, taille: int, couleur: Color, cote: int) -> void:
	var f := Cadre.police()
	while taille > 10 and f.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x > r.size.x:
		taille -= 1
	var l := f.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var o := Vector2(r.position.x + (r.size.x - l) * (cote * 0.5 + 0.5), r.position.y + r.size.y * 0.5 + taille * 0.36)
	if couleur.v > 0.5:
		c.draw_string(f, o + Vector2(1, 2), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(0.05, 0.01, 0.09, 0.8))
	c.draw_string(f, o, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


static func _fondu(c: Control, r: Rect2, haut: Color, bas: Color) -> void:
	c.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([haut, haut, bas, bas]))


static func _papillon(c: Control, p: Vector2, t: float) -> void:
	for s: float in [-1.0, 1.0]:
		c.draw_colored_polygon(PackedVector2Array([p, p + Vector2(t * s, -t), p + Vector2(t * 1.15 * s, -t * 0.1), p + Vector2(t * 0.35 * s, t * 0.15)]), Color("ffcf6a"))
		c.draw_colored_polygon(PackedVector2Array([p, p + Vector2(t * 0.8 * s, t * 0.25), p + Vector2(t * 0.6 * s, t * 0.95)]), Color("ff8ac8"))
