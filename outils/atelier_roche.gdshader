shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Falaise derrière les viaducs, 6 m x 6 m.
void fragment() {
	vec2 q = UV * vec2(5.0, 4.0) + (fbm(UV * 5.0, vec2(5.0), 5) - 0.5) * 1.4;
	float a = fbm(q, vec2(5.0, 4.0), 6);
	float crete = 1.0 - abs(2.0 * fbm(UV * vec2(8.0, 3.0) + a, vec2(8.0, 3.0), 5) - 0.95);
	float grain = fbm(UV * 48.0, vec2(48.0), 3);
	float h = clamp(0.25 + 0.55 * a + 0.35 * pow(crete, 4.0), 0.02, 1.0);
	vec3 c = mix(vec3(0.24, 0.20, 0.32), vec3(0.62, 0.52, 0.60), smoothstep(0.3, 0.85, h)) * (0.8 + 0.4 * grain);
	c = mix(c, vec3(0.26, 0.30, 0.22), smoothstep(0.55, 0.75, fbm(UV * 7.0 + 21.0, vec2(7.0), 5)) * 0.6);
	COLOR = vec4(c, h);
}
