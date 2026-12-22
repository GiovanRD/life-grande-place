shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Bannières violettes et or.
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic;
varying vec3 v_monde;
varying float v_pli;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float p = sin(UV.y * 5.0 - TIME * 1.5 + m.x + UV.x * 2.6);
	v_pli = cos(UV.y * 5.0 - TIME * 1.5 + m.x + UV.x * 2.6);
	m += NORMAL * p * 0.07 * UV.y;
	v_monde = m;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec4 t = texture(image, UV);
	if (t.a < 0.5) discard;
	float d = max(max(t.r, t.g) - t.b, 0.0);        // l'or luit de lui-même
	vec3 l = lumiere_cuite(COLOR.rgb) * (1.0 + 0.16 * v_pli) * 0.7 + 0.13;
	ALBEDO = finir(t.rgb * l + t.rgb * d * 1.5, distance(CAMERA_POSITION_WORLD, v_monde));
}
