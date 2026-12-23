shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// La cire d'une bougie allumée : elle s'éclaire de l'intérieur près de la flamme (UV2.x).
uniform vec3 teinte : source_color = vec3(1.0, 0.84, 0.70);
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_normale = NORMAL;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	float face = clamp(dot(normalize(v_normale), vue), 0.0, 1.0);
	float feu = UV2.x * (0.94 + 0.06 * sin(TIME * 9.0 + v_monde.x * 30.0));
	vec3 c = mix(vec3(0.62, 0.38, 0.36), teinte, feu) * (0.45 + 0.55 * feu);
	c = mix(c, vec3(1.0, 0.62, 0.36), (1.0 - face) * 0.30) * (0.75 + 0.30 * face);
	ALBEDO = finir(c, distance(CAMERA_POSITION_WORLD, v_monde) * 0.5);
}
