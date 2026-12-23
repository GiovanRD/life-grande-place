extends Node
## L'objectif du film. Chaque image est la moyenne de plusieurs prises, décalées dans le temps (flou de mouvement), sur
## la lentille (profondeur de champ), d'une fraction de pixel (bords lisses) et autour des lampes (ombres douces).
##
## La caméra principale ne dessine rien : elle sert de repère au décor (reflets, salles visibles). Les prises se font
## seize par seize, puis une image vide les rassemble ; `prendre` renvoie l'image finie, ou null.

const PAR_TOUR := 16
const OBTURATEUR := 0.5                     # part de l'image pendant laquelle l'obturateur est ouvert

const MOYENNE := """shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D p0 : filter_nearest; uniform sampler2D p1 : filter_nearest; uniform sampler2D p2 : filter_nearest; uniform sampler2D p3 : filter_nearest;
uniform sampler2D p4 : filter_nearest; uniform sampler2D p5 : filter_nearest; uniform sampler2D p6 : filter_nearest; uniform sampler2D p7 : filter_nearest;
uniform int nombre = 8;
uniform float graine = 0.0;
// Les hautes lumières reprennent leur force avant la moyenne : floues, elles restent des perles de lumière.
vec3 ouvrir(vec3 c) { vec3 l = pow(c, vec3(2.2)); return l / (1.03 - 0.86 * max(l.r, max(l.g, l.b))); }
vec3 fermer(vec3 e) { float m = max(e.r, max(e.g, e.b)); return pow(max(e * 1.03 / (1.0 + 0.86 * m), vec3(0.0)), vec3(1.0 / 2.2)); }
void fragment() {
	vec3 s = ouvrir(texture(p0, UV).rgb);
	if (nombre > 1) s += ouvrir(texture(p1, UV).rgb);
	if (nombre > 2) s += ouvrir(texture(p2, UV).rgb);
	if (nombre > 3) s += ouvrir(texture(p3, UV).rgb);
	if (nombre > 4) s += ouvrir(texture(p4, UV).rgb);
	if (nombre > 5) s += ouvrir(texture(p5, UV).rgb);
	if (nombre > 6) s += ouvrir(texture(p6, UV).rgb);
	if (nombre > 7) s += ouvrir(texture(p7, UV).rgb);
	float g = fract(52.9829189 * fract(dot(FRAGCOORD.xy + graine * 5.588238, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(fermer(s / float(nombre)) + (g - 0.5) / 255.0, 1.0);
}"""

## Le flou de chaque point, en pixels, lu dans la profondeur de l'image.
const PROFONDEUR := """shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D prof : hint_depth_texture, filter_nearest;
uniform float nette = 10.0;
uniform float lentille = 0.0;                // rayon, déjà converti en pixels à un mètre
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0); }
void fragment() {
	float d = texture(prof, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
	float loin = max(-v.z / v.w, 0.02);
	ALBEDO = vec3(sqrt(clamp(lentille * abs(1.0 / loin - 1.0 / nette) / 64.0, 0.0, 1.0)));
}"""

## Entre deux prises, la lentille laisse un vide : on le remplit, d'autant plus que le point est flou.
const POLIR := """shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D p0 : filter_linear, repeat_disable;
uniform sampler2D p1 : filter_nearest, repeat_disable;      // le flou
uniform int nombre = 1;
uniform float ecart = 0.25;                 // distance entre deux prises, en part du rayon de flou
uniform float graine = 0.0;
float flou(vec2 uv) { float f = texture(p1, uv).r; return f * f * 64.0 * ecart; }
void fragment() {
	vec2 px = 1.0 / vec2(textureSize(p0, 0));
	vec3 s = texture(p0, UV).rgb;
	float r = min(flou(UV), 16.0);
	if (r > 0.6) {
		float n = 1.0;
		s *= s;
		for (int i = 0; i < 28; i++) {
			float a = float(i) * 2.399963;
			float l = sqrt((float(i) + 0.5) / 28.0) * r;
			vec2 q = UV + vec2(cos(a), sin(a)) * l * px;
			float w = clamp(flou(q) - l + 1.0, 0.0, 1.0);
			vec3 c = texture(p0, q).rgb;
			s += c * c * w;
			n += w;
		}
		s = sqrt(s / n);
	}
	float g = fract(52.9829189 * fract(dot(FRAGCOORD.xy + graine * 5.588238, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(s + (g - 0.5) / 255.0, 1.0);
}"""

var prises := 16                            # par image
var taille := Vector2i(1920, 960)
## Réglés par la mise en scène, à chaque prise :
var place := Transform3D.IDENTITY
var champ := 50.0
var nette := 10.0                           # distance de mise au point, en mètres
var ouverture := 0.0                        # rayon de la lentille, en mètres
var pres := 0.05
var essai := 1.0                            # aperçu : multiplie la mise au point

var repere: Camera3D                        # la caméra principale
var _cameras: Array[Camera3D] = []
var _vues: Array[SubViewport] = []
var _groupes: Array[SubViewport] = []
var _finale: SubViewport
var _polie: SubViewport
var _profonde: SubViewport
var _camera_profonde: Camera3D
var _mesure: ShaderMaterial
var _n := 0


func preparer(monde: Node, nombre: int, format: Vector2i) -> void:
	prises = nombre
	taille = format
	RenderingServer.directional_shadow_atlas_set_size(4096, false)          # ombres en haute précision
	monde.get_tree().root.disable_3d = true
	repere = Camera3D.new()
	repere.far = 420.0
	monde.add_child(repere)
	repere.make_current()
	for i in mini(prises, PAR_TOUR):
		var v := SubViewport.new()
		v.size = taille
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.positional_shadow_atlas_size = 0
		monde.add_child(v)
		var c := Camera3D.new()
		v.add_child(c)
		c.make_current()
		_vues.append(v)
		_cameras.append(c)
	_profonde = SubViewport.new()
	_profonde.size = taille
	_profonde.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_profonde.positional_shadow_atlas_size = 0
	monde.add_child(_profonde)
	_camera_profonde = Camera3D.new()
	_camera_profonde.far = 420.0
	_profonde.add_child(_camera_profonde)
	_camera_profonde.make_current()
	var ecran := MeshInstance3D.new()
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE
	ecran.mesh = carre
	ecran.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	ecran.layers = 1 << 12
	ecran.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesure = ShaderMaterial.new()
	_mesure.shader = Shader.new()
	_mesure.shader.code = PROFONDEUR
	_mesure.render_priority = 127
	ecran.material_override = _mesure
	_camera_profonde.add_child(ecran)
	for c in _cameras:
		c.cull_mask &= ~(1 << 12)
	repere.cull_mask &= ~(1 << 12)
	_polie = _melangeur(monde, 1)
	((_polie.get_child(0) as ColorRect).material as ShaderMaterial).shader.code = POLIR
	((_polie.get_child(0) as ColorRect).material as ShaderMaterial).set_shader_parameter("ecart", 1.6 / sqrt(float(prises)))
	var g := ceili(prises / 8.0)
	_finale = _melangeur(_polie, g if g > 1 else prises)
	_brancher(_polie, 0, _finale)
	_brancher(_polie, 1, _profonde)
	if g > 1:
		for i in g:
			_groupes.append(_melangeur(_finale, mini(8, prises - i * 8)))
			for k in mini(8, prises - i * 8):
				_brancher(_groupes[i], k, _vues[(i * 8 + k) % PAR_TOUR])
			_brancher(_finale, i, _groupes[i])
	else:
		for k in prises:
			_brancher(_finale, k, _vues[k])


func _melangeur(parent: Node, nombre: int) -> SubViewport:
	var v := SubViewport.new()
	v.size = taille
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	parent.add_child(v)
	var r := ColorRect.new()
	r.size = taille
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = MOYENNE
	m.set_shader_parameter("nombre", nombre)
	r.material = m
	v.add_child(r)
	return v


func _brancher(v: SubViewport, k: int, source: SubViewport) -> void:
	((v.get_child(0) as ColorRect).material as ShaderMaterial).set_shader_parameter("p%d" % k, source.get_texture())


## Point `i` d'une suite bien répartie sur un disque de rayon 1.
static func disque(i: int, n: int, tourne := 0.0) -> Vector2:
	return Vector2.from_angle(i * 2.399963 + tourne) * sqrt((i + 0.5) / n)


## Pose la caméra principale ; à appeler à chaque pas, même sans dessiner.
func viser() -> void:
	repere.global_transform = place
	repere.fov = champ
	repere.near = pres


## Lance la prise `s` de l'image en cours.
func tirer(s: int) -> void:
	var c := _cameras[s % PAR_TOUR]
	var ordre := (s * 7) % prises if prises % 7 != 0 else s     # la lentille ne suit pas l'ordre du temps
	var l := disque(ordre, prises, 0.7) * ouverture
	var haut := 2.0 * pres * tan(deg_to_rad(champ) * 0.5)
	var pixel := Vector2(fposmod(s * 0.7548777, 1.0) - 0.5, fposmod(s * 0.5698403, 1.0) - 0.5) * (haut / taille.y) if prises > 1 else Vector2.ZERO
	c.set_frustum(haut, pixel - l * (pres / (nette * essai)), pres, 420.0)
	c.global_transform = place * Transform3D(Basis.IDENTITY, Vector3(l.x, l.y, 0.0))
	_vues[s % PAR_TOUR].render_target_update_mode = SubViewport.UPDATE_ONCE
	if s == prises / 2:                                       # la profondeur, vue du milieu de la lentille
		_camera_profonde.global_transform = place
		_camera_profonde.fov = champ
		_camera_profonde.near = pres
		_mesure.set_shader_parameter("nette", nette * essai)
		_mesure.set_shader_parameter("lentille", ouverture * taille.y / (2.0 * tan(deg_to_rad(champ) * 0.5)))
		_profonde.render_target_update_mode = SubViewport.UPDATE_ONCE


## Faut-il rassembler les prises avant de continuer ? Prépare l'image vide qui le fait.
func rassembler(s: int) -> bool:
	if s != prises - 1 and s % PAR_TOUR != PAR_TOUR - 1:
		return false
	for g in _groupes.size():
		if g * 8 <= s and g * 8 > s - PAR_TOUR:
			_dessiner(_groupes[g])
	if s == prises - 1:
		_dessiner(_finale)
		_dessiner(_polie)
	return true


func _dessiner(v: SubViewport) -> void:
	_n += 1
	((v.get_child(0) as ColorRect).material as ShaderMaterial).set_shader_parameter("graine", float(_n % 61))
	v.render_target_update_mode = SubViewport.UPDATE_ONCE


func image() -> Image:
	var i := _polie.get_texture().get_image()
	i.convert(Image.FORMAT_RGB8)
	return i
