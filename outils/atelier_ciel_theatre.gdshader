shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Le ciel du théâtre, vu entre les arbres : gris-bleu pâle en haut, crème, puis l'or du couchant à l'horizon, et de
// longs nuages doux. U = tour d'horizon (se raccorde ; 0,5 = derrière la scène), V = 0 au zénith.
const vec2 PER = vec2(512.0);

void fragment() {
	float haut = 1.0 - UV.y;
	float elev = haut * 1.5708;
	float azimut = (UV.x - 0.5) * 6.28318;
	vec3 zenith = vec3(0.40, 0.42, 0.62);
	vec3 pale = vec3(0.62, 0.62, 0.74);
	vec3 creme = vec3(0.90, 0.74, 0.70);
	vec3 peche = vec3(1.00, 0.70, 0.46);
	vec3 or = vec3(1.00, 0.62, 0.30);
	vec3 c = mix(pale, zenith, smoothstep(0.30, 0.90, haut));
	c = mix(creme, c, smoothstep(0.10, 0.30, haut));
	c = mix(peche, c, smoothstep(0.02, 0.17, haut));
	c = mix(or, c, smoothstep(-0.02, 0.08, haut));
	float soleil = pow(0.5 + 0.5 * cos(azimut + 0.30), 5.0);          // à gauche de la scène
	c = mix(c, vec3(1.0, 0.72, 0.42), 0.75 * soleil * (1.0 - smoothstep(0.03, 0.26, haut)));
	c = mix(c, vec3(0.78, 0.56, 0.66), 0.35 * (1.0 - soleil) * (1.0 - smoothstep(0.0, 0.40, haut)));
	vec2 dir = vec2(sin(azimut), -cos(azimut)) * cos(elev);
	vec2 p = dir / (sin(elev) + 0.22) * 1.3;
	p = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * p + 200.0;
	vec2 w = vec2(fbm(p * 0.8, PER, 4), fbm(p * 0.8 + 41.0, PER, 4)) - 0.5;
	float n = fbm(p * vec2(0.5, 1.1) + w * 1.2, PER, 4) + (fbm(p * vec2(1.9, 4.6) + w * 2.2, PER, 6) - 0.5) * 0.66;
	float v = smoothstep(0.44, 0.74, n);
	vec3 nuage = mix(vec3(1.0, 0.76, 0.62), vec3(0.80, 0.70, 0.78), smoothstep(0.08, 0.50, haut));
	c = mix(c, nuage, v * 0.62 * smoothstep(0.0, 0.10, haut));
	COLOR = vec4(c, 1.0);
}
