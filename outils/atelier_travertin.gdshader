shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Pierre calcaire dorée du théâtre, 3 m x 3 m : grandes taches douces, lits à peine marqués, petits trous. A = hauteur.
void fragment() {
	vec2 w = vec2(fbm(UV * 4.0, vec2(4.0), 4), fbm(UV * 4.0 + 17.0, vec2(4.0), 4)) - 0.5;
	float tache = fbm(UV * 5.0 + w * 1.2, vec2(5.0), 6);
	float lit = fbm(UV * vec2(3.0, 26.0) + w * vec2(1.0, 5.0), vec2(3.0, 26.0), 4);
	float grain = fbm(UV * 110.0, vec2(110.0), 3);
	float trous = fbm(UV * vec2(46.0, 70.0) + w * 3.0, vec2(46.0, 70.0), 3);
	float creux = smoothstep(0.66, 0.78, trous) * smoothstep(0.42, 0.62, tache);
	float use = fbm(UV * 11.0 + 31.0, vec2(11.0), 5);
	vec3 c = mix(vec3(0.76, 0.66, 0.56), vec3(0.93, 0.87, 0.79), smoothstep(0.25, 0.75, tache));
	c = mix(c, c * vec3(0.88, 0.78, 0.68), smoothstep(0.52, 0.72, lit) * 0.55);
	c = mix(c, c * vec3(0.72, 0.62, 0.56), smoothstep(0.55, 0.78, use) * 0.45);
	c *= 0.92 + 0.16 * grain;
	c *= 1.0 - 0.45 * creux;
	COLOR = vec4(c, clamp(0.62 + 0.22 * (tache - 0.5) + 0.12 * (grain - 0.5) + 0.14 * (lit - 0.5) - 0.42 * creux, 0.02, 1.0));
}
