shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Vieille écorce de Vipéria, 2 m x 2 m : de longues côtes tordues (le long de V), des creux noirs, un peu de mousse. A = hauteur.
void fragment() {
	float plie = (fbm(UV * vec2(4.0, 3.0), vec2(4.0, 3.0), 5) - 0.5) * 1.5;
	vec2 q = vec2(UV.x * 11.0 + plie, UV.y * 3.0);
	float cote = abs(fract(q.x + 0.35 * fbm(UV * vec2(9.0, 6.0), vec2(9.0, 6.0), 4)) * 2.0 - 1.0);
	float bosse = 1.0 - pow(cote, 1.7);
	float fibre = fbm(vec2(UV.x * 40.0 + plie * 4.0, UV.y * 6.0), vec2(40.0, 6.0), 5);
	float grain = fbm(UV * vec2(110.0, 40.0), vec2(110.0, 40.0), 3);
	float noeud = smoothstep(0.62, 0.80, fbm(UV * vec2(5.0, 4.0) + 9.0, vec2(5.0, 4.0), 4));
	float large = fbm(UV * vec2(3.0, 4.0) + 50.0, vec2(3.0, 4.0), 5);
	bosse = mix(bosse, fbm(UV * vec2(14.0, 5.0) + 20.0, vec2(14.0, 5.0), 5), smoothstep(0.35, 0.65, large) * 0.85);
	float h = clamp(0.10 + 0.50 * bosse + 0.42 * (fibre - 0.5) + 0.14 * (grain - 0.5) + 0.12 * noeud, 0.02, 1.0);
	vec3 c = mix(vec3(0.12, 0.095, 0.095), vec3(0.54, 0.45, 0.38), smoothstep(0.12, 0.80, h));
	c *= 0.72 + 0.60 * fibre;
	c *= (0.88 + 0.24 * grain) * (0.62 + 0.76 * large);
	float mousse = smoothstep(0.52, 0.70, fbm(UV * vec2(6.0, 5.0) + 31.0, vec2(6.0, 5.0), 6) + 0.18 * (h - 0.5));
	c = mix(c, vec3(0.22, 0.28, 0.12) * (0.6 + 0.9 * grain), mousse * 0.55);
	COLOR = vec4(c, h);
}
