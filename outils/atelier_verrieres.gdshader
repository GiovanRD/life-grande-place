shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Deux vitraux de cellules cernées d'or. À gauche : la coupole violette. À droite : les éventails rouges et roses.

// x : distance au plomb le plus proche ; yz : cellule.
vec3 cellules(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	vec2 pres = vec2(0.0);
	vec2 cel = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 r = g + 0.12 + 0.76 * hasard2(i + g + 7.0) - f;
		float d = dot(r, r);
		if (d < d1) { d1 = d; pres = r; cel = i + g; }
	}
	float bord = 9.0;
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 r = g + 0.12 + 0.76 * hasard2(i + g + 7.0) - f;
		if (dot(r - pres, r - pres) > 0.0001) bord = min(bord, dot(0.5 * (r + pres), normalize(r - pres)));
	}
	return vec3(bord, cel);
}

void fragment() {
	bool dome = UV.x < 0.5;
	vec2 uv = vec2(fract(UV.x * 2.0), UV.y);
	vec2 tord = vec2(fbm(uv * 5.0 + 3.0, vec2(64.0), 4), fbm(uv * 5.0 + 33.0, vec2(64.0), 4)) - 0.5;
	vec3 c;
	if (dome) {
		vec3 v = cellules(uv * vec2(4.6, 7.0) + tord * 1.2 + 20.0);
		float ton = hasard(v.yz + 2.0);
		float brume = fbm(uv * 4.0, vec2(64.0), 5);
		c = mix(vec3(0.26, 0.09, 0.44), vec3(0.54, 0.16, 0.60), ton);
		c = mix(c, vec3(0.88, 0.40, 0.76), smoothstep(0.50, 0.82, brume) * 0.75);
		c = mix(c, vec3(0.30, 0.24, 0.66), smoothstep(0.75, 1.0, ton) * 0.6);
		c *= 0.55 + 0.75 * brume + 0.30 * smoothstep(0.0, 0.5, v.x);
		// Les lampes du dedans éclairent le bas de la coupole.
		c = mix(c, vec3(1.0, 0.52, 0.42), 0.55 * smoothstep(0.72, 1.0, uv.y));
		float plomb = 1.0 - smoothstep(0.018, 0.034, v.x);
		c = mix(c, vec3(0.93, 0.62, 0.26), plomb);
		float feston = abs(uv.y - 0.86 + 0.05 * abs(sin(uv.x * 9.42)));
		c = mix(c, vec3(1.0, 0.74, 0.34), 1.0 - smoothstep(0.006, 0.013, feston));
	} else {
		vec3 v = cellules(uv * 6.0 + tord * 1.1 + 40.0);
		float ton = hasard(v.yz + 5.0);
		c = mix(vec3(0.70, 0.08, 0.16), vec3(0.62, 0.08, 0.42), ton);
		c = mix(c, vec3(0.95, 0.24, 0.20), smoothstep(0.6, 1.0, hasard(v.yz + 11.0)));
		c *= 0.62 + 0.7 * smoothstep(0.0, 0.4, v.x) + 0.35 * fbm(uv * 8.0, vec2(64.0), 4);
		float plomb = 1.0 - smoothstep(0.035, 0.065, v.x);
		c = mix(c, vec3(1.0, 0.70, 0.30), plomb);
		c += vec3(1.0, 0.75, 0.35) * (1.0 - smoothstep(0.0, 0.10, length(fract(uv * 6.0 + tord) - 0.5))) * step(0.72, ton);
	}
	COLOR = vec4(c, 1.0);
}
