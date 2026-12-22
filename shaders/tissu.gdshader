shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Rideaux, coussins, corolles, feuilles de nénuphar : une couleur du cœur (UV.y = 0) au bord (UV.y = 1), la lumière
// des sommets, et un peu de lumière qui passe au travers.
uniform vec3 coeur : source_color = vec3(1.0, 0.92, 0.80);
uniform vec3 bord : source_color = vec3(1.0, 0.92, 0.80);
uniform float gain = 1.0;
uniform float travers = 0.10;       // lumière propre, comme une étoffe éclairée par derrière
uniform float soie = 0.12;
uniform float vent = 0.0;
uniform vec3 creux : source_color = vec3(0.36, 0.18, 0.16);
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	m += NORMAL * sin(TIME * 0.9 + m.x * 1.7 + m.z * 1.3) * 0.03 * vent * UV.y;
	v_monde = hors_du_sol(m, CAMERA_POSITION_WORLD);
	v_normale = NORMAL;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 l = lumiere_cuite(COLOR.rgb);
	vec3 c = mix(coeur, bord, smoothstep(0.05, 0.95, UV.y));
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	float f = abs(dot(normalize(v_normale), vue));
	vec3 fini = c * (l * gain + travers);
	fini = mix(fini, fini * creux * 2.0, UV2.y);                 // plis et creux, notés à la construction
	fini += c * pow(1.0 - f, 3.0) * soie * (0.4 + dot(l, vec3(0.4)));
	ALBEDO = finir(fini, distance(CAMERA_POSITION_WORLD, v_monde));
}
