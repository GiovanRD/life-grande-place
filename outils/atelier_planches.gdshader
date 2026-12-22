shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Lattes du ponton, 2 m x 2 m : dix lattes en travers de la marche (elles se suivent selon U). A = hauteur.
void fragment() {
	float x = UV.x * 10.0;
	float latte = floor(x);
	float f = fract(x);
	float coupe = fract(UV.y + hasard(vec2(latte, 3.0)));       // un joint par latte, décalé
	float bout = smoothstep(0.0, 0.006, min(coupe, 1.0 - coupe));
	float id = hasard(vec2(latte, floor(UV.y + hasard(vec2(latte, 3.0))) + 9.0));
	float joint = smoothstep(0.015, 0.075, min(f, 1.0 - f)) * bout;
	vec2 q = vec2(UV.x * 60.0, UV.y * 5.0) + vec2(fbm(UV * vec2(10.0, 4.0), vec2(10.0, 4.0), 3) * 3.0, 0.0);
	float veine = fbm(q, vec2(60.0, 5.0), 5);
	float fibre = fbm(UV * vec2(190.0, 12.0), vec2(190.0, 12.0), 3);
	float usure = fbm(UV * 4.0 + 5.0, vec2(4.0), 5);
	vec3 c = mix(vec3(0.42, 0.24, 0.15), vec3(0.74, 0.47, 0.30), 0.25 + 0.5 * id);
	c *= 0.66 + 0.62 * veine;
	c *= 0.90 + 0.22 * fibre;
	c = mix(c, c * vec3(1.15, 1.02, 0.95), usure);
	c *= mix(0.26, 1.0, joint);
	COLOR = vec4(c, clamp(0.35 + 0.45 * joint + 0.16 * (veine - 0.5) + 0.08 * (fibre - 0.5), 0.02, 1.0));
}
