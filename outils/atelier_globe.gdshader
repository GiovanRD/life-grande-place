shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Le globe de la bibliothèque : une carte ancienne, mers de parchemin brun, terres dorées, méridiens.
void fragment() {
	vec2 u = UV * vec2(4.0, 2.0);
	float h = fbm(u + vec2(3.0, 5.0), vec2(4.0, 64.0), 6);
	float terre = smoothstep(0.50, 0.515, h);
	float cote = 1.0 - smoothstep(0.0, 0.016, abs(h - 0.505));
	float papier = fbm(UV * vec2(24.0, 12.0), vec2(24.0, 12.0), 5);
	vec3 c = mix(vec3(0.13, 0.24, 0.30), vec3(0.66, 0.46, 0.22), terre) * (0.72 + 0.5 * papier);
	c = mix(c, vec3(0.24, 0.12, 0.06), cote * 0.85);
	vec2 g = abs(fract(UV * vec2(12.0, 6.0)) - 0.5);
	c = mix(c, vec3(0.20, 0.10, 0.06), (1.0 - smoothstep(0.0, 0.03, 0.5 - max(g.x, g.y))) * 0.45);
	COLOR = vec4(c, 1.0);
}
