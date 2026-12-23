shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Fleurs et feuilles en cartes découpées ; elles frémissent, et s'éclairent à contre-jour.
uniform sampler2D image : source_color, filter_linear_mipmap;
uniform float gain = 1.25;
uniform vec3 teinte : source_color = vec3(0.93, 0.86, 1.0);
uniform float vent = 1.0;
uniform float brume = 1.0;          // 0 : aucun voile au loin
uniform float garde = 0.0;          // 1 : les feuilles gardent leur vert sous une lumière colorée
varying vec3 v_monde;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.1 + UV2.y * 6.28 + m.x * 0.35;
	m += vec3(sin(t), sin(t * 1.7) * 0.4, cos(t * 0.8)) * 0.045 * UV2.x * vent;
	v_monde = hors_du_sol(m, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec4 t = texture(image, UV);
	if (t.a < 0.42) discard;
	vec3 l = lumiere_cuite(COLOR.rgb);
	l = mix(l, vec3(dot(l, vec3(0.36, 0.36, 0.28))) * vec3(1.02, 1.0, 0.92), garde);
	vec3 c = t.rgb * teinte * (l * gain + vec3(0.07, 0.03, 0.08));
	ALBEDO = finir(c, distance(CAMERA_POSITION_WORLD, v_monde) * brume);
}
