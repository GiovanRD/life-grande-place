shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Marbre blanc poli, sans joints, pour les colonnes et les sculptures du château : veines grises et dorées. Se répète.
float veines(vec2 uv, float per, float graine, float finesse) {
	vec2 q = uv * per + (fbm(uv * per + graine, vec2(per), 5) - 0.5) * 2.8;
	return 1.0 - smoothstep(0.0, finesse, abs(fbm(q + graine * 1.7, vec2(per), 5) - 0.48));
}
void fragment() {
	float nuage = fbm(UV * 4.0, vec2(4.0), 6);
	float fin = fbm(UV * 40.0, vec2(40.0), 3);
	vec3 c = mix(vec3(0.76, 0.71, 0.72), vec3(0.93, 0.90, 0.87), smoothstep(0.25, 0.70, nuage)) * (0.97 + 0.06 * fin);
	c = mix(c, vec3(0.52, 0.44, 0.50), veines(UV, 3.0, 3.0, 0.045) * 0.55);
	c = mix(c, vec3(0.62, 0.50, 0.48), veines(UV, 6.0, 11.0, 0.022) * 0.45);
	c = mix(c, vec3(0.80, 0.56, 0.32), veines(UV, 4.0, 23.0, 0.016) * 0.40);
	COLOR = vec4(c, 1.0);
}
