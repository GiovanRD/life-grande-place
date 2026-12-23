shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;
#include "commun.gdshaderinc"
// La canne à pêche : elle se plie sous le poids (`courbe`, en mètres au bout). Le même calcul est dans Pecheur.bout_de_canne.
// La couleur du sommet : r choisit entre le bois (0) et le métal (1), g est l'ombre.
uniform vec2 courbe = vec2(0.0);
uniform float longueur = 2.45;
uniform vec3 bois : source_color = vec3(0.6, 0.4, 0.25);
uniform vec3 metal : source_color = vec3(1.0, 0.8, 0.5);
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	float t = clamp(VERTEX.y / longueur, 0.0, 1.0);
	VERTEX.xz += courbe * pow(t, 2.2);
	VERTEX.y -= dot(courbe, courbe) * 0.6 / longueur * t * t * t;
	v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normale = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	vec3 n = normalize(v_normale);
	vec3 c = mix(bois, metal, COLOR.r) * COLOR.g;
	float jour = 0.46 + 0.34 * n.y + 0.42 * max(dot(n, normalize(vec3(0.62, 0.34, -0.52))), 0.0);
	float reflet = pow(max(dot(reflect(-vue, n), normalize(vec3(0.52, 0.42, 0.30))), 0.0), 24.0);
	float bord = pow(1.0 - max(dot(n, vue), 0.0), 3.0);
	c = c * jour * vec3(1.12, 0.96, 0.98) + vec3(1.0, 0.72, 0.52) * (reflet * (0.35 + 0.8 * COLOR.r) + bord * 0.22);
	ALBEDO = finir(c, distance(CAMERA_POSITION_WORLD, v_monde));
}
