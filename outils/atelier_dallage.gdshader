shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Le sol du château, 4 m x 4 m : octogones de marbre crème et rose, cabochons prune aux angles, filets d'or. RVB = teinte,
// A = poli (1) ou joint.
float veines(vec2 uv, float per, float graine, float finesse) {
	vec2 q = uv * per + (fbm(uv * per + graine, vec2(per), 5) - 0.5) * 2.4;
	return 1.0 - smoothstep(0.0, finesse, abs(fbm(q + graine * 1.7, vec2(per), 5) - 0.48));
}
void fragment() {
	vec2 p = UV * 4.0;
	vec2 id = floor(p);
	vec2 c = 0.5 - abs(fract(p) - 0.5);
	float s = c.x + c.y;
	float cab = 1.0 - smoothstep(0.196, 0.200, s);
	float filet = 1.0 - smoothstep(0.006, 0.010, abs(s - 0.208));
	float joint = (1.0 - smoothstep(0.0025, 0.0060, min(c.x, c.y))) * (1.0 - cab);
	vec2 coin = mod(floor(p + 0.5), 4.0);
	vec2 u = fract(p) * 0.25 + hasard2(id + 9.0);
	float ton = hasard(id + 5.0);
	float tache = fbm(UV * 7.0, vec2(7.0), 6);
	float grandes = veines(u, 7.0, 3.0, 0.030) * 0.7;
	float fines = veines(u, 15.0, 11.0, 0.020) * 0.5;
	vec3 creme = mix(vec3(0.86, 0.79, 0.72), vec3(0.93, 0.87, 0.80), ton);
	vec3 rose = mix(vec3(0.72, 0.52, 0.52), vec3(0.80, 0.60, 0.58), ton);
	vec3 col = mix(creme, rose, mod(id.x + id.y, 2.0));
	col *= 0.80 + 0.36 * tache;
	col = mix(col, col * vec3(0.66, 0.50, 0.52), clamp(grandes + fines, 0.0, 1.0));
	vec3 prune = mix(vec3(0.20, 0.06, 0.24), vec3(0.32, 0.10, 0.30), hasard(coin + 3.0)) * (0.7 + 0.6 * tache);
	prune = mix(prune, vec3(0.80, 0.52, 0.62), veines(UV * 1.0, 24.0, 5.0, 0.012) * 0.6);
	col = mix(col, prune, cab);
	col = mix(col, vec3(0.95, 0.64, 0.28), max(filet, joint * 0.55));
	COLOR = vec4(col, clamp(1.0 - 0.35 * joint - 0.20 * filet, 0.02, 1.0));
}
