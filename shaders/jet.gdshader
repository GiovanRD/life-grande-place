shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
#include "commun.gdshaderinc"
// Jets d'eau illuminés : des rubans qui font face à la caméra. UV.x : travers (0 à 1), UV.y : du départ à la chute ;
// UV2.x : demi-largeur ; NORMAL : direction du jet. Les gouttes filent le long du ruban.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 pied : source_color = vec3(1.0, 0.86, 0.70);
uniform vec3 cime : source_color = vec3(0.92, 0.72, 1.0);
uniform float force = 1.0;
uniform float vitesse = 0.9;
varying vec3 v_monde;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	m = hors_du_sol(m, CAMERA_POSITION_WORLD);
	vec3 cote = normalize(cross(NORMAL, CAMERA_POSITION_WORLD - m));
	m += cote * (UV.x * 2.0 - 1.0) * UV2.x;
	v_monde = m;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float filet = texture(bruit, vec2(UV.x * 0.35 + UV2.y, UV.y * 0.55 - TIME * vitesse * 0.5)).b;
	float gouttes = texture(bruit, vec2(UV.x * 0.9 + UV2.y * 3.0, UV.y * 1.7 - TIME * vitesse)).b;
	float a = exp(-x * x * 9.0) * 0.55 + max(1.0 - x, 0.0) * 0.35 * smoothstep(0.35, 0.75, filet);
	a += smoothstep(0.62, 0.86, gouttes) * max(1.0 - x, 0.0) * 0.8;
	a *= smoothstep(0.0, 0.02, UV.y) * (1.0 - smoothstep(0.90, 1.0, UV.y));
	vec3 c = mix(pied, cime, smoothstep(0.0, 0.7, UV.y));
	ALBEDO = c * a * force * COLOR.r;
}
