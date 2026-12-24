shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Marbre noir de l'arcade, 4 dalles sur 4 : veines d'or et de brume violette, joints dorés très fins. RVB = teinte,
// A = poli (1) ou veine et joint (moins poli).
float veines(vec2 uv, float per, float graine, float finesse) {
	vec2 q = uv * per + (fbm(uv * per + graine, vec2(per), 5) - 0.5) * 2.6;
	return 1.0 - smoothstep(0.0, finesse, abs(fbm(q + graine * 1.7, vec2(per), 5) - 0.48));
}
void fragment() {
	vec2 p = UV * 4.0;
	vec2 id = floor(p);
	vec2 f = fract(p);
	float joint = 1.0 - smoothstep(0.0022, 0.0055, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	float ton = hasard(id + 5.0);
	vec2 dec = hasard2(id + 9.0);                       // chaque dalle a ses propres veines
	vec2 u = (f * 0.25 + dec);
	float tache = fbm(UV * 6.0, vec2(6.0), 6);
	float brume = smoothstep(0.45, 0.75, fbm(u * 9.0, vec2(64.0), 5));
	float grandes = veines(u, 7.0, 3.0, 0.016) * smoothstep(0.40, 0.62, fbm(u * 5.0 + 4.0, vec2(64.0), 3));
	float fines = veines(u, 15.0, 11.0, 0.012) * smoothstep(0.46, 0.66, fbm(u * 8.0 + 8.0, vec2(64.0), 3));
	vec3 c = mix(vec3(0.105, 0.085, 0.120), vec3(0.150, 0.115, 0.155), ton);
	c *= 0.65 + 0.7 * tache;
	c = mix(c, vec3(0.32, 0.24, 0.34), brume * 0.45);
	c = mix(c, vec3(0.86, 0.66, 0.48), clamp(grandes * 0.75 + fines * 0.45, 0.0, 1.0));
	c = mix(c, vec3(0.95, 0.66, 0.34), joint * 0.7);
	COLOR = vec4(c, clamp(1.0 - 0.5 * joint - 0.25 * grandes, 0.02, 1.0));
}
