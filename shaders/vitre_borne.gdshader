shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// La vitre d'une borne : presque rien, sauf deux reflets obliques qui glissent quand on bouge et un bord qui brille.
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_normale = normalize(mat3(MODEL_MATRIX) * NORMAL);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	vec3 n = normalize(v_normale);
	float bord = pow(1.0 - abs(dot(n, vue)), 4.0);
	vec3 r = reflect(-vue, n);
	float raie = smoothstep(0.10, 0.0, abs(fract((r.x + r.z) * 0.9 + v_monde.y * 0.55) - 0.5) - 0.05) * 0.5
		+ smoothstep(0.03, 0.0, abs(fract((r.x + r.z) * 0.9 + v_monde.y * 0.55 + 0.17) - 0.5) - 0.01) * 0.4;
	ALBEDO = vec3(1.0, 0.86, 0.96) * raie * 0.09 + vec3(1.0, 0.72, 0.90) * bord * 0.22;
}
