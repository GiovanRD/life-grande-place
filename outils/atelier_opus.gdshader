shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Dallage du théâtre, 6 m x 6 m : de grandes pierres irrégulières aux bords usés, joints de terre. RVB = teinte, A = hauteur.
const float N = 9.0;

vec2 centre(vec2 c) {
	vec2 m = mod(c, N);
	return vec2(hasard(m + 11.0), hasard(m + 47.0)) * 0.78 + 0.11;
}

void fragment() {
	vec2 p = UV * N;
	p += (vec2(fbm(UV * 18.0, vec2(18.0), 4), fbm(UV * 18.0 + 5.0, vec2(18.0), 4)) - 0.5) * 0.20;
	vec2 c = floor(p);
	vec2 f = p - c;
	vec2 pres = vec2(0.0);
	vec2 ou = vec2(0.0);
	float mieux = 9.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 r = g + centre(c + g) - f;
		float d = dot(r, r);
		if (d < mieux) { mieux = d; pres = r; ou = g; }
	}
	float d = 9.0;
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
		vec2 g = ou + vec2(float(i), float(j));
		vec2 r = g + centre(c + g) - f;
		if (dot(pres - r, pres - r) > 0.0001) d = min(d, dot(0.5 * (pres + r), normalize(r - pres)));
	}
	vec2 id = mod(c + ou, N);
	d *= 6.0 / N;                                // en mètres
	float largeur = 0.006 + 0.012 * fbm(UV * 9.0 + 3.0, vec2(9.0), 3);
	float joint = smoothstep(largeur, largeur + 0.016, d);
	float bord = smoothstep(0.0, 0.11, d);
	float ton = hasard(id + 5.0);
	float tache = fbm(UV * 12.0, vec2(12.0), 6);
	float grain = fbm(UV * 90.0, vec2(90.0), 4);
	float creux = smoothstep(0.56, 0.72, fbm(UV * 36.0 + 9.0, vec2(36.0), 4));
	vec3 col = mix(vec3(0.60, 0.46, 0.40), vec3(0.80, 0.68, 0.62), ton);
	col = mix(col, vec3(0.78, 0.60, 0.60), step(0.72, hasard(id + 77.0)) * 0.7);
	col = mix(col, vec3(0.62, 0.52, 0.56), step(0.80, hasard(id + 21.0)) * 0.7);
	col *= 0.66 + 0.60 * tache + 0.22 * (grain - 0.5);
	col *= 1.0 - 0.22 * creux;
	col *= mix(0.80, 1.0, bord);
	col = mix(vec3(0.34, 0.24, 0.19), col, joint);
	float h = 0.30 + 0.42 * joint * mix(0.78, 1.0, bord) + 0.10 * (tache - 0.5) + 0.05 * (grain - 0.5) + (ton - 0.5) * 0.08 - 0.05 * creux;
	COLOR = vec4(col, clamp(h, 0.02, 1.0));
}
