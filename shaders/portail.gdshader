shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Le passage de Psykoria : un tourbillon violet et turquoise qui remplit l'arche. UV : -1 à 1 depuis le centre.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 v_monde;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec2 p = UV * vec2(0.86, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	float tour = a + 2.6 / (r + 0.35) - TIME * 0.55;
	vec2 q = vec2(cos(tour), sin(tour)) * r;
	float n = texture(bruit, q * 0.17 + 0.5).b;
	float f = texture(bruit, vec2(tour * 0.318, log(r + 0.12) * 0.42 + TIME * 0.055)).g;
	float bras = 0.5 + 0.5 * sin(tour * 3.0 + n * 5.0);
	vec3 c = mix(vec3(0.16, 0.02, 0.36), vec3(0.62, 0.14, 0.96), smoothstep(0.30, 0.72, n * 0.55 + f * 0.55));
	c = mix(c, vec3(0.10, 0.72, 0.92), smoothstep(0.62, 0.98, bras * 0.55 + f * 0.65) * smoothstep(1.0, 0.25, r));
	c = mix(c, vec3(1.0, 0.40, 0.80), smoothstep(0.55, 0.80, f) * smoothstep(0.2, 0.9, r) * 0.7);
	c += vec3(1.0, 0.82, 1.0) * exp(-r * r * 9.0) * (0.75 + 0.15 * sin(TIME * 1.6));
	c += vec3(0.85, 0.45, 1.0) * smoothstep(0.70, 1.0, max(abs(UV.x), r)) * 0.45;
	ALBEDO = finir(c, distance(CAMERA_POSITION_WORLD, v_monde) * 0.3);
}
