shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, fog_disabled, shadows_disabled;
#include "commun.gdshaderinc"
// Les cascades de Vipéria : de longs voiles d'eau bleutés, déchirés sur les bords, plus blancs là où ils accrochent la lune.
// UV.x en mètres le long du bord ; UV.y de 0 (haut) à 1 (bas).
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 sombre : source_color = vec3(0.30, 0.34, 0.62);
uniform vec3 clair : source_color = vec3(0.86, 0.90, 1.0);
uniform float hauteur = 3.0;
uniform float debit = 0.6;
varying vec3 v_monde;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	float chute = sqrt(UV.y + 0.015) * hauteur;
	float ecarte = 0.10 * (texture(bruit, vec2(UV.x * 0.13, chute * 0.05 - TIME * 0.03)).r - 0.5);
	float x = UV.x + ecarte;
	float voile = textureLod(bruit, vec2(x * 0.085, 0.23 + chute * 0.004), 1.0).g;
	float meche = textureLod(bruit, vec2(x * 0.33, chute * 0.018 - TIME * 0.045), 1.0).b;
	float fin = textureLod(bruit, vec2(x * 0.85 + 0.4, chute * 0.045 - TIME * 0.13), 0.5).b;
	float coule = textureLod(bruit, vec2(x * 0.20, chute * 0.16 - TIME * 0.34), 1.5).r;
	float a = smoothstep(1.0 - debit - 0.22, 1.0 - debit + 0.22, voile * 0.55 + meche * 0.55);
	a *= 0.55 + 0.75 * smoothstep(0.30, 0.70, fin * 0.6 + coule * 0.4);
	a *= smoothstep(0.0, 0.02, UV.y);
	float blanc = smoothstep(0.42, 0.66, meche * 0.5 + fin * 0.5) * (0.55 + 0.45 * smoothstep(0.55, 0.0, UV.y)) + 0.55 * smoothstep(0.80, 1.0, UV.y) * smoothstep(0.35, 0.6, coule);
	a = clamp(a + 0.35 * smoothstep(0.84, 1.0, UV.y), 0.0, 1.0);
	vec3 c = finir(mix(sombre, clair, clamp(blanc, 0.0, 1.0)), distance(CAMERA_POSITION_WORLD, v_monde) * 0.55);
	ALBEDO = c * a * 0.92;
	ALPHA = a * 0.80;
}
