shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Le ciel de Psykoria : la nuit de Vipéria, avec de grands rideaux d'aurore turquoise et roses qui s'enroulent.
// U = tour d'horizon (0,5 = droit devant, vers -Z), V = 0 au zénith.
const vec2 PER = vec2(512.0);
void fragment() {
	float haut = 1.0 - UV.y;
	float elev = haut * 1.5708;
	float azimut = (UV.x - 0.5) * 6.28318;
	vec3 d = vec3(sin(azimut) * cos(elev), sin(elev), -cos(azimut) * cos(elev));
	vec3 lune = normalize(vec3(0.24, 0.285, -0.93));
	float vers = max(dot(d, lune), 0.0);
	vec3 c = mix(vec3(0.30, 0.17, 0.44), vec3(0.060, 0.050, 0.20), smoothstep(0.0, 0.65, haut));
	c = mix(c, vec3(0.62, 0.34, 0.76), pow(vers, 8.0) * 0.70);
	vec2 p = d.xz / (d.y + 0.30) + 60.0;
	vec2 w = vec2(fbm(p * 0.8, PER, 4), fbm(p * 0.8 + 37.0, PER, 4)) - 0.5;
	// Trois rideaux : des lignes de niveau d'un bruit très étiré, plus claires d'un côté.
	for (int k = 0; k < 3; k++) {
		float s = float(k);
		vec2 q = p * vec2(0.55, 0.80) + w * 1.9 + s * 17.3;
		float n = fbm(q, PER, 4) - 0.50 - 0.05 * s;
		float rideau = exp(-abs(n) * 60.0) + 0.60 * smoothstep(0.0, 0.012, n) * exp(-max(n, 0.0) * 15.0);
		float plis = 0.55 + 0.45 * fbm(vec2(atan(q.x - 60.0, q.y - 60.0) * 24.0 + n * 6.0, s * 5.0), PER, 3);
		vec3 teinte = k == 0 ? vec3(0.08, 0.72, 0.70) : (k == 1 ? vec3(0.86, 0.22, 0.72) : vec3(0.40, 0.34, 0.98));
		c += teinte * rideau * plis * (0.62 - 0.10 * s) * smoothstep(0.0, 0.10, haut) * smoothstep(1.0, 0.70, haut);
	}
	vec2 g = UV * vec2(900.0, 225.0);
	vec2 i = floor(g);
	float h = hasard(i + 3.0);
	float etoile = step(0.984, h) * smoothstep(0.42, 0.05, length(fract(g) - 0.3 - 0.4 * hasard2(i)));
	c += vec3(0.88, 0.82, 1.0) * etoile * smoothstep(0.10, 0.4, haut) * (0.35 + 0.65 * hasard(i + 9.0)) * (1.0 - pow(vers, 14.0));
	COLOR = vec4(min(c, vec3(1.0)), 1.0);
}
