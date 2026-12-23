shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Pierre ou écorce de la forêt : son image, puis de la mousse sur tout ce qui regarde vers le haut, et la lune sur les bords.
uniform sampler2D image : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D tapis : source_color, repeat_enable, filter_linear_mipmap;
uniform float echelle = 0.66;
uniform vec3 teinte : source_color = vec3(1.0);
uniform vec3 vert : source_color = vec3(0.86, 0.86, 0.50);
uniform float mousse = 1.0;             // 0 : pierre nue
uniform float seuil = 0.45;             // pente à partir de laquelle elle pousse
uniform float force_relief = 1.0;
uniform float gain = 1.0;
uniform float mouille = 0.0;            // brille comme une pierre humide
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_normale = NORMAL;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 n = normalize(v_normale);
	vec3 c = texture(image, UV * echelle).rgb * teinte;
	vec2 r = (texture(relief, UV * echelle).xy * 2.0 - 1.0) * force_relief;
	vec2 ou = vec2(v_monde.x + v_monde.y * 0.45, v_monde.z - v_monde.y * 0.62);
	float brin = dot(texture(tapis, ou * 1.25).rgb, vec3(0.62)) * (0.45 + 2.4 * dot(texture(tapis, ou * 0.31 + 0.4).rgb, vec3(0.5)));
	float touffe = dot(texture(tapis, ou * 3.1).rgb, vec3(0.9));
	float couvre = smoothstep(seuil - 0.22, seuil + 0.22, n.y + (brin - 0.25) * 0.9 + r.y * 0.15) * mousse;
	c = mix(c, vert * (0.12 + 0.62 * brin) * (0.55 + 1.2 * touffe), couvre);
	vec3 l = lumiere_cuite(COLOR.rgb);
	l *= 1.0 + dot(r, vec2(0.55, 0.95)) * (1.0 - 0.5 * couvre);
	l = mix(l, vec3(dot(l, vec3(0.36, 0.36, 0.28))) * vec3(1.05, 1.0, 0.85), couvre * 0.65);      // la mousse garde son vert sous les lueurs
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	float face = clamp(dot(n, vue), 0.0, 1.0);
	vec3 fini = c * l * gain;
	fini += vec3(0.20, 0.13, 0.42) * pow(1.0 - face, 3.0) * (0.10 + 0.25 * max(n.y, 0.0)) * (0.3 + dot(l, vec3(0.5)));
	vec3 h = reflect(-vue, normalize(n + vec3(r.x, 0.0, r.y) * 0.5));
	fini += l * mouille * pow(clamp(h.y * 0.5 + 0.5, 0.0, 1.0), 3.0) * (1.0 - couvre) * (0.15 + pow(1.0 - face, 2.0));
	ALBEDO = finir(fini, distance(CAMERA_POSITION_WORLD, v_monde));
}
