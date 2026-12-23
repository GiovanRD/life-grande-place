shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Sol de forêt, 3 m x 3 m : mousse en coussins, terre noire, feuilles tombées. A = hauteur.
float feuille(vec2 p, float n, out float ton) {
	vec2 g = p * n; vec2 i = floor(g); float m = 0.0; ton = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = i + vec2(float(x), float(y)); vec2 k = mod(c, vec2(n));
		vec2 d = g - c - hasard2(k + 3.0);
		float a = hasard(k + 7.7) * 6.283;
		d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
		float l = 0.30 + 0.16 * hasard(k + 1.3);
		float f = 1.0 - smoothstep(0.80, 1.0, length(d / vec2(l, l * 0.42 * (1.0 - 0.5 * abs(d.x) / l))));
		f *= step(0.45, hasard(k + 12.1));
		if (f > m) { m = f; ton = hasard(k + 5.5) * (0.75 + 0.25 * smoothstep(0.0, 0.03, abs(d.y))); }
	}
	return m;
}
void fragment() {
	float grand = fbm(UV * 5.0, vec2(5.0), 6);
	float coussin = fbm(UV * 16.0 + 4.0, vec2(16.0), 5);
	float brin = fbm(UV * vec2(120.0), vec2(120.0), 3);
	float mousse = smoothstep(0.42, 0.58, grand + 0.25 * (coussin - 0.5));
	vec3 c = mix(vec3(0.16, 0.11, 0.12), vec3(0.30, 0.23, 0.20), coussin) * (0.7 + 0.6 * brin);
	vec3 vert = mix(vec3(0.13, 0.20, 0.09), vec3(0.42, 0.52, 0.20), smoothstep(0.30, 0.72, coussin)) * (0.55 + 0.9 * brin);
	c = mix(c, vert, mousse);
	float h = 0.25 + 0.35 * coussin * mousse + 0.20 * mousse + 0.12 * brin;
	float ton; float f = feuille(UV, 14.0, ton);
	vec3 morte = mix(vec3(0.30, 0.16, 0.16), vec3(0.55, 0.34, 0.42), ton);
	c = mix(c, morte, f * 0.8);
	h += 0.10 * f;
	COLOR = vec4(c, clamp(h, 0.02, 1.0));
}
