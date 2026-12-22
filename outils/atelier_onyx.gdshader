shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Onyx du comptoir : un marbre rose fumé que la lumière traverse, veiné d'or. A = part de lumière qui passe.
void fragment() {
	vec2 q = UV * vec2(8.0, 4.0) + (fbm(UV * vec2(8.0, 4.0), vec2(8.0, 4.0), 5) - 0.5) * 3.0;
	float v = abs(fbm(q, vec2(8.0, 4.0), 5) - 0.48);
	float veine = 1.0 - smoothstep(0.0, 0.028, v);
	float lueur = 1.0 - smoothstep(0.0, 0.16, v);
	float t = fbm(UV * vec2(12.0, 6.0) + 5.0, vec2(12.0, 6.0), 6);
	vec3 c = mix(vec3(0.42, 0.27, 0.27), vec3(0.78, 0.58, 0.52), t);
	c = mix(c, vec3(1.0, 0.72, 0.40), veine * 0.8);
	COLOR = vec4(c, clamp(0.25 + 0.55 * lueur + 0.3 * t, 0.02, 1.0));
}
