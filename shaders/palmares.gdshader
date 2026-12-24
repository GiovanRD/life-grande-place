shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Les panneaux de scores : une seule grande feuille, dont chaque panneau montre une case (UV2.x). Le mur des records (UV2.y à 1) passe
// d'un jeu à l'autre. La feuille n'a pas d'images réduites : on y lit seize points par pixel, et le texte reste net de loin.
uniform sampler2D feuille : source_color, filter_linear, repeat_disable;
uniform vec2 cases = vec2(5.0, 3.0);
uniform float jeux = 15.0;
uniform float duree = 6.0;
varying vec3 v_monde;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	float k = floor(UV2.x + 0.5);
	float vu = 1.0;
	if (UV2.y > 0.5) {
		float t = TIME / duree;
		k = mod(k + 3.0 * floor(t), jeux);
		vu = smoothstep(0.0, 0.07, fract(t)) * smoothstep(1.0, 0.93, fract(t));
	}
	vec2 coin = vec2(mod(k, cases.x), floor(k / cases.x));
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec3 c = vec3(0.0);
	for (int i = 0; i < 4; i++)
		for (int j = 0; j < 4; j++) {
			vec2 q = UV + dx * (float(i) * 0.25 - 0.375) + dy * (float(j) * 0.25 - 0.375);
			c += textureLod(feuille, (coin + clamp(q, vec2(0.004), vec2(0.996))) / cases, 0.0).rgb;
		}
	c *= 1.32 / 16.0;
	vec2 b = UV * 2.0 - 1.0;                                  // la vitre bombée : un peu plus sombre aux coins, un reflet en haut
	c *= 1.0 - 0.22 * dot(b * b, b * b);
	c += vec3(0.30, 0.14, 0.42) * smoothstep(0.35, 0.0, UV.y) * 0.10;
	ALBEDO = finir(mix(vec3(0.05, 0.02, 0.10), c, vu), 0.0);
}
