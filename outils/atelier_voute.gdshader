shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// La coupole étoilée de l'arcade, vue à plat : nuit violette et bleue, voie lactée, étoiles.
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 per = vec2(64.0);
	float n = fbm(UV * 5.0 + 3.0, per, 6);
	float m = fbm(UV * 11.0 + 21.0, per, 5);
	float voie = exp(-pow((p.x * 0.55 + p.y * 0.85 + (n - 0.5) * 0.9) * 2.4, 2.0));
	vec3 c = mix(vec3(0.045, 0.030, 0.130), vec3(0.120, 0.055, 0.260), smoothstep(0.30, 0.70, n));
	c = mix(c, vec3(0.38, 0.16, 0.62), voie * smoothstep(0.32, 0.72, m) * 0.95);
	c = mix(c, vec3(0.10, 0.16, 0.44), smoothstep(0.48, 0.80, fbm(UV * 4.0 + 40.0, per, 4)) * 0.65);
	c += vec3(0.40, 0.16, 0.34) * pow(voie, 3.0) * smoothstep(0.5, 0.8, m) * 0.5;
	for (int k = 0; k < 3; k++) {
		float g = 60.0 + 70.0 * float(k);
		vec2 q = UV * g;
		vec2 i = floor(q);
		vec2 h = hasard2(i + 7.0 * float(k));
		float vif = step(0.86 - 0.22 * voie, hasard(i + 31.0 + float(k)));
		float r = length(fract(q) - 0.2 - 0.6 * h);
		float t = (0.05 + 0.10 * hasard(i + 3.0)) * (k == 0 ? 1.3 : 1.0);
		c += mix(vec3(1.0, 0.86, 0.70), vec3(0.80, 0.80, 1.0), h.x) * vif * exp(-r * r / (t * t)) * (0.5 + 0.7 * h.y);
	}
	for (int k = 0; k < 14; k++) {                        // quelques grandes étoiles à branches
		vec2 e = hasard2(vec2(float(k) * 3.1, 8.0)) * 1.7 - 0.85;
		vec2 d = abs(p - e);
		float r = length(d);
		c += vec3(0.86, 0.72, 1.0) * (exp(-r * r * 9000.0) + 0.35 * exp(-r * 60.0) + 0.6 * exp(-d.x * 420.0) * exp(-d.y * 45.0) + 0.6 * exp(-d.y * 420.0) * exp(-d.x * 45.0));
	}
	COLOR = vec4(c, 1.0);
}
