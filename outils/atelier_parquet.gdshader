shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Parquet en point de Hongrie, 2,4 m x 2,4 m : quatre rangs de lattes en chevrons, cirées. A = poli.
void fragment() {
	float rangs = 4.0;
	float x = UV.x * rangs;
	float rang = floor(x);
	float f = fract(x);
	float sens = mod(rang, 2.0) * 2.0 - 1.0;
	float n = 24.0;                                         // lattes par rang
	float y = UV.y * n + sens * (f - 0.5) * n / rangs;
	float latte = mod(floor(y), n);
	float g = fract(y);
	float id = hasard(vec2(latte + 3.0, rang + 7.0));
	float joint = smoothstep(0.012, 0.060, min(g, 1.0 - g)) * smoothstep(0.003, 0.012, min(f, 1.0 - f));
	vec2 q = vec2(f * 5.0 + id * 9.0 + rang * 3.0, y * 3.0 + id * 31.0);
	float veine = fbm(q * vec2(1.0, 2.6), vec2(512.0), 5);
	float fibre = fbm(q * vec2(6.0, 22.0), vec2(512.0), 3);
	float use = fbm(UV * 4.0, vec2(4.0), 5);
	vec3 c = mix(vec3(0.40, 0.20, 0.11), vec3(0.68, 0.40, 0.22), 0.15 + 0.7 * id);
	c *= 0.68 + 0.60 * veine;
	c *= 0.90 + 0.20 * fibre;
	c *= 0.90 + 0.22 * use;
	c *= mix(0.30, 1.0, joint);
	COLOR = vec4(c, clamp(0.35 + 0.55 * joint + 0.12 * use, 0.02, 1.0));
}
