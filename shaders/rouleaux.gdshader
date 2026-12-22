shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Les trois rouleaux d'une machine à sous (UV.x de 0 à 3 : le rouleau ; UV.y de 0 à 3 : la ligne). `arret` : le symbole
// de la ligne du milieu, qui avance avec le rouleau ; `vitesse` brouille le dessin.
uniform sampler2D image : source_color, filter_linear_mipmap, repeat_disable;
uniform int bande[24];
uniform vec3 arret = vec3(0.0);
uniform vec3 vitesse = vec3(0.0);
uniform float fete = 0.0;           // 1 : la ligne du milieu clignote
varying vec3 v_monde;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	int k = clamp(int(UV.x), 0, 2);
	float x = fract(UV.x);
	vec2 dx = dFdx(UV) * vec2(0.125, 1.0);
	vec2 dy = dFdy(UV) * vec2(0.125, 1.0);
	vec4 s = vec4(0.0);
	float flou = min(vitesse[k] * 0.030, 0.9);
	for (int i = 0; i < 5; i++) {
		float p = arret[k] + UV.y - 1.0 + (float(i) - 2.0) * 0.25 * flou;
		float n = floor(p);
		int b = bande[int(mod(n, 24.0))];
		vec2 q = vec2((float(b) + clamp((x - 0.5) / 0.86 + 0.5, 0.01, 0.99)) / 8.0, clamp((p - n - 0.5) / 0.86 + 0.5, 0.01, 0.99));
		s += textureGrad(image, q, dx, dy);
	}
	s /= 5.0;
	float rond = 1.0 - pow(abs(UV.y / 1.5 - 1.0), 2.4) * 0.72;          // le galbe du rouleau
	vec3 c = mix(vec3(1.0, 0.94, 0.82), s.rgb / max(s.a, 0.01), clamp(s.a, 0.0, 1.0)) * rond;
	c *= smoothstep(0.0, 0.035, min(x, 1.0 - x));                        // joints
	float ligne = 1.0 - smoothstep(0.010, 0.022, abs(abs(UV.y - 1.5) - 0.5));
	c = mix(c, vec3(1.0, 0.62, 0.15), ligne * 0.8);
	c += vec3(1.0, 0.7, 0.2) * fete * step(abs(UV.y - 1.5), 0.5) * (0.25 + 0.25 * sin(TIME * 14.0));
	ALBEDO = finir(c * 0.82, 0.0);
}
