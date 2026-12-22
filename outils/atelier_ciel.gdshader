shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Le ciel du visuel : bleu franc en haut, mauve puis rose à l'horizon, petits cumulus roses éclairés par en dessous.
// U = tour d'horizon (se raccorde), V = 0 au zénith, 1 à l'horizon.

const vec2 PER = vec2(512.0);

float bosses(vec2 p) {
	vec2 w = vec2(fbm(p * 1.3, PER, 3), fbm(p * 1.3 + 41.0, PER, 3)) - 0.5;
	float gros = fbm(p + w * 0.8, PER, 3);
	float detail = fbm(p * 4.0 + w * 2.0, PER, 5);
	return gros + (detail - 0.5) * 0.42;
}

void fragment() {
	float haut = 1.0 - UV.y;                       // 0 horizon, 1 zénith
	float elev = haut * 1.5708;
	float azimut = (UV.x - 0.5) * 6.28318;
	vec3 zenith = vec3(0.17, 0.27, 0.74);
	vec3 bleu = vec3(0.29, 0.42, 0.93);
	vec3 mauve = vec3(0.50, 0.46, 0.93);
	vec3 rose = vec3(0.76, 0.54, 0.90);
	vec3 peche = vec3(0.98, 0.66, 0.72);
	vec3 c = mix(bleu, zenith, smoothstep(0.32, 0.9, haut));
	c = mix(mauve, c, smoothstep(0.10, 0.33, haut));
	c = mix(rose, c, smoothstep(0.02, 0.20, haut));
	c = mix(peche, c, smoothstep(-0.03, 0.08, haut));
	// Côté soleil couchant (à droite du palais), l'horizon est plus chaud.
	float soleil = 0.5 + 0.5 * cos((UV.x - 0.80) * 6.28318);
	c = mix(c, vec3(0.92, 0.62, 0.86), 0.62 * soleil * soleil * (1.0 - smoothstep(0.0, 0.42, haut)));
	c = mix(c, vec3(1.0, 0.66, 0.68), 0.30 * soleil * (1.0 - smoothstep(0.0, 0.24, haut)));

	// Nuages posés sur un plafond : ils s'écrasent naturellement vers l'horizon.
	vec2 dir = vec2(sin(azimut), -cos(azimut)) * cos(elev);
	vec2 p = dir / (sin(elev) + 0.42) * 3.1 + 200.0;
	float amas = fbm(p * 0.45 + 90.0, PER, 3);     // des bancs et des trouées
	float n = bosses(p) + (amas - 0.5) * 0.9;
	float vers = bosses(p + normalize(vec2(0.8, 0.5)) * 0.10) + (amas - 0.5) * 0.9;
	float lum = clamp((n - vers) * 4.2 + 0.48, 0.0, 1.0);
	float voile = smoothstep(0.42, 0.60, n);
	float dense = smoothstep(0.50, 0.70, n);
	vec3 ombre = mix(vec3(0.72, 0.48, 0.80), vec3(0.52, 0.42, 0.86), smoothstep(0.05, 0.5, haut));
	vec3 clair = mix(vec3(1.0, 0.70, 0.80), vec3(0.95, 0.68, 0.98), smoothstep(0.02, 0.35, haut));
	vec3 nuage = mix(ombre, clair, smoothstep(0.15, 0.85, lum));
	nuage = mix(nuage, vec3(1.0, 0.84, 0.94), smoothstep(0.7, 1.0, lum) * dense * 0.6);
	c = mix(c, nuage, voile * 0.55 + dense * 0.38);
	// Filaments très fins, plus haut.
	vec2 q = p * vec2(0.6, 0.6);
	float f = fbm(vec2(q.x * 5.0 + q.y * 3.0, q.y * 1.1 - q.x * 0.4) + 60.0, PER, 5);
	c = mix(c, vec3(0.78, 0.62, 0.98), smoothstep(0.56, 0.78, f) * 0.35 * (1.0 - voile));
	COLOR = vec4(c, 1.0);
}
