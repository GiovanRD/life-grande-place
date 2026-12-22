shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Marbre, toit, roche, bois, terre : une image, son relief, la lumière des sommets, un léger lustre.
uniform sampler2D image : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float echelle = 0.25;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float force_relief = 0.6;
uniform float lustre = 0.10;
uniform float gain = 1.0;
uniform float doux : hint_range(0.0, 1.0) = 0.0;       // efface les joints et les veines
uniform float blanc : hint_range(0.0, 1.0) = 0.0;      // le marbre reste blanc : il prend moins la couleur des lampes
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_normale = NORMAL;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 c = mix(texture(image, UV * echelle).rgb, vec3(0.78, 0.75, 0.76), doux) * teinte;
	vec3 l = lumiere_cuite(COLOR.rgb);
	vec2 r = (texture(relief, UV * echelle).xy * 2.0 - 1.0) * force_relief;
	l = mix(l, dot(l, vec3(0.42, 0.42, 0.16)) * vec3(1.16, 1.0, 0.94), blanc);
	l *= 1.0 + dot(r, vec2(0.5, 0.85));
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	vec3 n = normalize(v_normale);
	float bord = pow(1.0 - clamp(dot(n, vue), 0.0, 1.0), 4.0);
	vec3 ciel = mix(vec3(0.95, 0.50, 0.55), vec3(0.42, 0.42, 0.95), clamp(reflect(-vue, n).y, 0.0, 1.0));
	ALBEDO = finir(c * l * gain + ciel * bord * lustre, distance(CAMERA_POSITION_WORLD, v_monde));
}
