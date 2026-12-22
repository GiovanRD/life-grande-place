shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Or et bronze : le métal reflète un ciel de couchant et les lampes proches.
uniform vec3 teinte : source_color = vec3(1.0, 0.72, 0.30);
uniform vec3 creux : source_color = vec3(0.20, 0.07, 0.06);
uniform float eclat = 1.0;
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_normale = NORMAL;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 l = lumiere_cuite(COLOR.rgb);
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	vec3 n = normalize(v_normale);
	vec3 r = reflect(-vue, n);
	// Environnement simplifié : horizon brûlant, ciel mauve, sol sombre.
	float h = r.y;
	vec3 env = mix(vec3(1.5, 0.86, 0.62), vec3(0.42, 0.40, 0.86), smoothstep(0.02, 0.55, h));
	env = mix(env, vec3(0.30, 0.13, 0.16), smoothstep(0.02, -0.25, h));
	float soleil = pow(max(dot(r, normalize(vec3(0.52, 0.42, 0.74))), 0.0), 40.0);
	vec3 c = mix(creux, teinte, clamp(0.25 + dot(l, vec3(0.4)), 0.0, 1.0)) * l * 0.55;
	c += teinte * env * (0.35 + 0.5 * clamp(l.r, 0.0, 1.6)) * 0.62 + vec3(1.0, 0.8, 0.5) * soleil * 1.6;
	ALBEDO = finir(c * eclat, distance(CAMERA_POSITION_WORLD, v_monde));
}
