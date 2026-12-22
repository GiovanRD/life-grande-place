shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
#include "commun.gdshaderinc"
// Rideaux d'eau : des filets clairs qui tombent. UV.x en mètres le long du bord, UV.y de 0 (haut) à 1 (bas).
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 haut : source_color = vec3(0.62, 0.52, 1.0);
uniform vec3 bas : source_color = vec3(1.0, 0.74, 0.96);
uniform float debit = 0.55;
uniform float vitesse = 0.55;
uniform float force = 1.0;
uniform float jets = 0.0;       // jets par mètre ; 0 : cascade
varying vec3 v_monde;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	float y = sqrt(UV.y + 0.02);
	float filets = texture(bruit, vec2(UV.x * 0.42, 0.37 + y * 0.02)).b;
	float gros = texture(bruit, vec2(UV.x * 0.10, 0.11)).g;
	float coule = texture(bruit, vec2(UV.x * 0.55, y * 0.55 - TIME * vitesse)).b;
	if (jets == 0.0)       // cascade : de longues traînées verticales plutôt qu'un grésillement
		coule = mix(texture(bruit, vec2(UV.x * 0.62 + 0.3, y * 0.10 - TIME * vitesse * 0.22)).b, coule, 0.25);
	float f = smoothstep(1.0 - debit - 0.16, 1.0 - debit + 0.10, filets * 0.72 + gros * 0.42);
	float a = f * (0.35 + 1.0 * smoothstep(0.35, 0.75, coule));
	if (jets > 0.0) {
		// Fontaine : des jets fins et séparés, qui s'élargissent en tombant.
		float n = UV.x * jets;
		float hasard = fract(sin(floor(n) * 91.7) * 437.5);
		float e = (fract(n) - 0.35 - 0.3 * hasard) * mix(9.0, 4.5, UV.y);
		float jet = exp(-e * e) * (0.35 + 0.9 * hasard);
		a = a * 0.22 + jet * (0.45 + 0.9 * smoothstep(0.3, 0.7, coule));
	}
	a *= smoothstep(0.0, 0.03, UV.y) * (1.0 - 0.35 * UV.y);
	a += 0.35 * smoothstep(0.82, 1.0, UV.y) * coule;
	ALBEDO = mix(haut, bas, UV.y) * a * force * exp(-distance(CAMERA_POSITION_WORLD, v_monde) * 0.004);
}
