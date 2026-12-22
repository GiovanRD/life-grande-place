shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Le ciel du lac : violet en haut, mauve, rose, puis orangé derrière la statue ; de longues traînées de nuages
// roses qui s'écartent en éventail. U = tour d'horizon (se raccorde ; 0,5 = derrière la statue), V = 0 au zénith.

const vec2 PER = vec2(512.0);

float bancs(vec2 p) {
	vec2 w = vec2(fbm(p * 0.9, PER, 4), fbm(p * 0.9 + 41.0, PER, 4)) - 0.5;
	float gros = fbm(p * vec2(0.55, 1.0) + w * 1.3, PER, 4);
	float detail = fbm(p * vec2(2.1, 4.6) + w * 2.4, PER, 6);
	float ecume = fbm(p * vec2(6.5, 11.0) + w * 4.0, PER, 4);
	return gros + (detail - 0.5) * 0.74 + (ecume - 0.5) * 0.20;
}

void fragment() {
	float haut = 1.0 - UV.y;
	float elev = haut * 1.5708;
	float azimut = (UV.x - 0.5) * 6.28318;
	vec3 zenith = vec3(0.29, 0.27, 0.68);
	vec3 violet = vec3(0.43, 0.37, 0.79);
	vec3 mauve = vec3(0.66, 0.44, 0.80);
	vec3 rose = vec3(0.94, 0.52, 0.70);
	vec3 peche = vec3(0.99, 0.66, 0.46);
	vec3 c = mix(violet, zenith, smoothstep(0.30, 0.85, haut));
	c = mix(mauve, c, smoothstep(0.10, 0.34, haut));
	c = mix(rose, c, smoothstep(0.03, 0.19, haut));
	c = mix(peche, c, smoothstep(-0.01, 0.105, haut));
	// Le soleil vient de passer derrière la colline, un peu à droite de la statue.
	float soleil = 0.5 + 0.5 * cos(azimut - 0.44);
	soleil = pow(soleil, 5.0);
	c = mix(c, vec3(1.0, 0.70, 0.42), 0.92 * soleil * (1.0 - smoothstep(0.02, 0.21, haut)));
	c = mix(c, vec3(0.98, 0.56, 0.60), 0.45 * soleil * (1.0 - smoothstep(0.05, 0.42, haut)));
	c = mix(c, vec3(0.52, 0.42, 0.78), 0.30 * (1.0 - soleil) * (1.0 - smoothstep(0.0, 0.40, haut)));

	// Nuages sur un plafond, étirés dans une direction : la perspective les ouvre en éventail.
	vec2 dir = vec2(sin(azimut), -cos(azimut)) * cos(elev);
	vec2 p = dir / (sin(elev) + 0.19) * 1.55;
	p = mat2(vec2(0.88, 0.47), vec2(-0.47, 0.88)) * p + 200.0;
	float n = bancs(p);
	float vers = bancs(p + vec2(0.05, -0.16));
	float lum = clamp((n - vers) * 2.6 + 0.50, 0.0, 1.0);
	float amas = fbm(p * 0.30 + 70.0, PER, 3);
	n += (amas - 0.5) * 0.7;
	float voile = smoothstep(0.40, 0.58, n);
	float dense = smoothstep(0.48, 0.68, n);
	vec3 ombre = mix(vec3(0.60, 0.30, 0.58), vec3(0.31, 0.26, 0.62), smoothstep(0.05, 0.40, haut));
	vec3 clair = mix(vec3(1.0, 0.58, 0.50), vec3(0.98, 0.50, 0.70), smoothstep(0.05, 0.45, haut));
	vec3 nuage = mix(ombre, clair, smoothstep(0.18, 0.80, lum));
	nuage = mix(nuage, vec3(1.0, 0.76, 0.70), smoothstep(0.72, 1.0, lum) * dense * (0.4 + 0.5 * soleil));
	float bas = smoothstep(0.0, 0.07, haut);
	c = mix(c, nuage, (voile * 0.46 + dense * 0.46) * (0.35 + 0.65 * bas));
	COLOR = vec4(c, 1.0);
}
