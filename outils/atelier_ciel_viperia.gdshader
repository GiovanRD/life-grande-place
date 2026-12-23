shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// La nuit violette de Vipéria : sombre partout, une grande clarté mauve du côté de la lune, des étoiles entre les nuages.
// U = tour d'horizon (0,5 = droit devant, vers -Z), V = 0 au zénith.
const vec2 PER = vec2(512.0);
void fragment() {
	float haut = 1.0 - UV.y;
	float elev = haut * 1.5708;
	float azimut = (UV.x - 0.5) * 6.28318;
	vec3 d = vec3(sin(azimut) * cos(elev), sin(elev), -cos(azimut) * cos(elev));
	vec3 lune = normalize(vec3(0.345, 0.335, -0.88));
	float vers = max(dot(d, lune), 0.0);
	vec3 c = mix(vec3(0.27, 0.23, 0.45), vec3(0.090, 0.080, 0.22), smoothstep(0.0, 0.7, haut));
	c = mix(c, vec3(0.58, 0.41, 0.76), pow(vers, 7.0) * 0.75);
	c = mix(c, vec3(0.72, 0.50, 0.84), pow(vers, 30.0) * 0.60);
	vec2 p = d.xz / (d.y + 0.22) * 1.3 + 90.0;
	vec2 w = vec2(fbm(p * 0.9, PER, 4), fbm(p * 0.9 + 41.0, PER, 4)) - 0.5;
	float n = fbm(p * vec2(0.9, 1.5) + w * 1.6, PER, 6);
	vec3 nuage = mix(vec3(0.20, 0.17, 0.35), vec3(0.72, 0.52, 0.82), pow(vers, 5.0));
	c = mix(c, nuage, smoothstep(0.46, 0.70, n) * 0.55);
	vec2 g = UV * vec2(900.0, 225.0);
	vec2 i = floor(g);
	float h = hasard(i + 3.0);
	float etoile = step(0.988, h) * smoothstep(0.42, 0.05, length(fract(g) - 0.3 - 0.4 * hasard2(i))) * smoothstep(0.55, 0.40, n);
	c += vec3(0.85, 0.78, 1.0) * etoile * smoothstep(0.12, 0.4, haut) * (0.35 + 0.65 * hasard(i + 9.0)) * (1.0 - pow(vers, 12.0));
	COLOR = vec4(c, 1.0);
}
