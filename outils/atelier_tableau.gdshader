shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Une vue du jeu, peinte à l'huile : filtre de Kuwahara (la touche suit les formes), vernis chaud, coins assombris.
uniform sampler2D source : filter_linear;
void fragment() {
	vec2 e = 1.0 / vec2(textureSize(source, 0));
	vec3 moy[4]; vec3 car[4];
	for (int k = 0; k < 4; k++) { moy[k] = vec3(0.0); car[k] = vec3(0.0); }
	vec2 cotes[4];
	cotes[0] = vec2(-1.0, -1.0); cotes[1] = vec2(1.0, -1.0); cotes[2] = vec2(1.0, 1.0); cotes[3] = vec2(-1.0, 1.0);
	for (int k = 0; k < 4; k++) for (int j = 0; j <= 6; j++) for (int i = 0; i <= 6; i++) {
		vec3 c = texture(source, UV + cotes[k] * vec2(float(i), float(j)) * e).rgb;
		moy[k] += c; car[k] += c * c;
	}
	vec3 fini = vec3(0.0);
	float mieux = 1e9;
	for (int k = 0; k < 4; k++) {
		moy[k] /= 49.0;
		vec3 v = abs(car[k] / 49.0 - moy[k] * moy[k]);
		float s = v.r + v.g + v.b;
		if (s < mieux) { mieux = s; fini = moy[k]; }
	}
	float toile = fbm(UV * vec2(420.0, 260.0), vec2(420.0, 260.0), 2);
	fini *= 0.94 + 0.12 * toile;
	fini = mix(fini, fini * vec3(1.08, 0.98, 0.84), 0.6);
	vec2 q = UV * 2.0 - 1.0;
	fini *= 1.0 - 0.28 * dot(q * q, q * q);
	COLOR = vec4(fini, 1.0);
}
