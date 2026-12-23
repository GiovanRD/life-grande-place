extends RefCounted
## Les acteurs du film : Niham très détaillée, et le bras du nouvel arrivant. Leurs modèles sont dans modeles/ (voir
## alleger.gd, greffer.gd, visage.gd et main.gd), qui ne fait pas partie du jeu.

const D := "res://outils/film/modeles/"
const CLIGNE := 0
const SOURIRE := 1
const PARLE := 2
const Main := preload("res://outils/film/main.gd")


static func image(nom: String) -> ImageTexture:
	var i := Image.load_from_file(D + nom + ".png")
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


static func matiere(peau: String, relief: String, grain: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://outils/film/acteur.gdshader")
	m.set_shader_parameter("image", image(peau))
	m.set_shader_parameter("relief", image(relief))
	m.set_shader_parameter("grain", image(grain))
	return m


## À appeler une fois le personnage dans la scène : lui donne le corps très détaillé. Renvoie son maillage, pour le visage.
static func habiller_niham(p: Personnage) -> MeshInstance3D:
	var e: MeshInstance3D = p.squelette.find_children("*", "MeshInstance3D", true, false)[0]
	e.mesh = load(D + "niham_film.res")
	e.set_surface_override_material(0, matiere("niham_peau", "niham_relief", "niham_grain"))
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return e


static func visage(e: MeshInstance3D, cligne: float, sourire: float, parle := 0.0) -> void:
	e.set_blend_shape_value(CLIGNE, cligne)
	e.set_blend_shape_value(SOURIRE, sourire)
	e.set_blend_shape_value(PARLE, parle)


## Le bras droit. Son nœud est au poignet ; les doigts vont vers -X, la paume regarde vers -Y, le pouce est vers +Z.
static func bras() -> Skeleton3D:
	var s: Skeleton3D = Main.squelette()
	var e := MeshInstance3D.new()
	e.name = "Peau"
	e.mesh = load(D + "bras.res")
	e.material_override = matiere("heritier", "heritier_relief", "heritier_grain")
	for q: Array in [["mat", 0.52], ["yeux", 0.0], ["teinte", Color(0.93, 0.95, 0.98)]]:
		(e.material_override as ShaderMaterial).set_shader_parameter(q[0], q[1])
	s.add_child(e)
	e.skin = s.create_skin_from_rest_transforms()
	e.skeleton = NodePath("..")
	return s


## `prise` : 0, main ouverte ; 1, elle pince une feuille entre le pouce et l'index.
static func serrer(s: Skeleton3D, prise: float, poignet := Vector3.ZERO) -> void:
	s.set_bone_pose_rotation(1, Quaternion.from_euler(poignet))
	for d in range(1, 5):
		var plis := [lerpf(0.10, 0.16 + 0.07 * d, prise), lerpf(0.16, 0.22 + 0.13 * d, prise), lerpf(0.10, 0.12 + 0.08 * d, prise)]
		for k in 3:
			var ecarte := (0.055 * (2.5 - d) * (1.0 - prise)) if k == 0 else 0.0
			s.set_bone_pose_rotation(2 + d * 3 + k, Quaternion(Vector3.BACK, plis[k]) * Quaternion(Vector3.UP, ecarte))
	# Le pouce s'écarte de la paume, puis revient se poser en face de l'index.
	s.set_bone_pose_rotation(2, Quaternion(Vector3.RIGHT, lerpf(0.10, 0.18, prise)) * Quaternion(Vector3.UP, lerpf(0.16, -0.26, prise)))
	s.set_bone_pose_rotation(3, Quaternion(Vector3.UP, lerpf(0.05, -0.20, prise)))
	s.set_bone_pose_rotation(4, Quaternion(Vector3.UP, lerpf(0.02, -0.12, prise)))


## Là où passe la feuille quand la main la tient (repère du bras) : juste sous la pulpe de l'index.
const FEUILLE := Vector3(-0.852, 1.4815, 0.050)


## Tenir une feuille : les quatre doigts presque droits passent derrière, le pouce se pose devant. `prise` : de 0 à 1.
static func tenir(s: Skeleton3D, prise: float) -> void:
	s.set_bone_pose_rotation(1, Quaternion.IDENTITY)
	for d in range(1, 5):
		var ouvert := [0.05, 0.14, 0.10]
		var ferme := [-0.03 - 0.015 * d, 0.02 + 0.015 * d, 0.04]
		for k in 3:
			var ecarte := 0.045 * (2.5 - d) * (1.0 - 0.6 * prise) if k == 0 else 0.0
			s.set_bone_pose_rotation(2 + d * 3 + k, Quaternion(Vector3.BACK, lerpf(ouvert[k], ferme[k], prise)) * Quaternion(Vector3.UP, ecarte))
	s.set_bone_pose_rotation(2, Quaternion(Vector3.UP, lerpf(0.12, -0.34, prise)) * Quaternion(Vector3.BACK, lerpf(0.30, 0.06, prise)))
	s.set_bone_pose_rotation(3, Quaternion(Vector3.UP, lerpf(0.04, -0.12, prise)) * Quaternion(Vector3.BACK, lerpf(0.0, -0.02, prise)))
	s.set_bone_pose_rotation(4, Quaternion(Vector3.UP, lerpf(0.02, -0.06, prise)) * Quaternion(Vector3.BACK, lerpf(0.0, -0.10, prise)))


## Le bras, doigts vers `doigts`, paume vers `paume`.
static func sens_du_bras(doigts: Vector3, paume: Vector3) -> Basis:
	var x := -doigts.normalized()
	var y := -(paume - paume.project(x)).normalized()
	return Basis(x, y, x.cross(y))
