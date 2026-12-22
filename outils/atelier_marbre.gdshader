shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Marbre crème du palais, 4 m x 4 m : assises discrètes, veines, coulures. RVB = teinte, A = hauteur.
void fragment() {
	vec2 p = UV * vec2(4.0, 8.0);
	float rang = floor(p.y);
	p.x += 0.5 * mod(rang, 2.0);
	vec2 id = vec2(mod(floor(p.x), 4.0), rang);
	vec2 f = fract(p);
	vec2 e = min(f, 1.0 - f) * vec2(1.0, 0.5);
	float joint = smoothstep(0.004, 0.016, min(e.x, e.y));
	float ton = hasard(id + 3.0);
	vec2 q = UV * 6.0 + (fbm(UV * 6.0, vec2(6.0), 4) - 0.5) * 1.6;
	float veine = abs(fbm(q, vec2(6.0), 5) - 0.48);
	veine = 1.0 - smoothstep(0.0, 0.035, veine);
	float tache = fbm(UV * 5.0 + 11.0, vec2(5.0), 6);
	float grain = fbm(UV * 96.0, vec2(96.0), 3);
	float coulure = fbm(UV * vec2(40.0, 3.0), vec2(40.0, 3.0), 4);
	vec3 c = mix(vec3(0.90, 0.84, 0.80), vec3(0.97, 0.93, 0.89), ton);
	c *= 0.80 + 0.36 * tache;
	c = mix(c, c * vec3(0.80, 0.68, 0.66), veine * 0.5);
	c *= 1.0 - 0.22 * smoothstep(0.45, 0.8, coulure);
	c *= 0.95 + 0.1 * grain;
	c *= mix(0.68, 1.0, joint);
	COLOR = vec4(c, clamp(0.5 + 0.35 * joint + 0.05 * (tache - 0.5) + 0.05 * (grain - 0.5) - 0.05 * veine + (ton - 0.5) * 0.04, 0.02, 1.0));
}
