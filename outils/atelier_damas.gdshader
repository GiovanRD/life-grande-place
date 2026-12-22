shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Damas rouge du tapis : des rinceaux ton sur ton et le grain de la laine. A = hauteur.
void fragment() {
	vec2 p = UV * 3.0;
	float c = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 f = fract(p + 0.5 * float(k)) - 0.5;
		float r = length(f);
		float a = atan(f.y, f.x);
		float petale = 0.20 + 0.10 * cos(a * 6.0) + 0.05 * cos(a * 3.0 + 1.0);
		c = max(c, 1.0 - smoothstep(0.004, 0.022, abs(r - petale)));
		c = max(c, 1.0 - smoothstep(0.004, 0.020, abs(r - petale * 0.55)));
		c = max(c, (1.0 - smoothstep(0.004, 0.020, abs(r - 0.36 - 0.03 * sin(a * 10.0)))) * 0.8);
	}
	vec2 q = UV * 7.0 + (fbm(UV * 7.0, vec2(7.0), 4) - 0.5) * 3.0;
	float rinceau = 1.0 - smoothstep(0.0, 0.05, abs(fbm(q, vec2(7.0), 4) - 0.47));
	c = max(c * 0.8, rinceau * 0.8);
	float laine = fbm(UV * 200.0, vec2(200.0), 2);
	float use = fbm(UV * 4.0, vec2(4.0), 5);
	vec3 t = mix(vec3(0.60, 0.085, 0.070), vec3(0.76, 0.20, 0.11), c);
	t *= 0.80 + 0.22 * laine + 0.22 * use;
	COLOR = vec4(t, clamp(0.35 + 0.3 * laine + 0.2 * c, 0.02, 1.0));
}
