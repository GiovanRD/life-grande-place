shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Un jeton : la tranche rayée de blanc et le dessus à l'anneau d'or. UV2.x : 0 tranche (UV.x tour), 1 dessus (UV de -1 à 1).
// La couleur vient de UV2.y (0 à 5) pour les jetons du décor, ou de l'exemplaire (INSTANCE_CUSTOM.x) pour ceux qu'on joue.
uniform bool joue = false;
varying vec3 v_monde;
varying flat int v_ton;
const vec3 TONS[6] = {vec3(0.62, 0.03, 0.05), vec3(0.80, 0.42, 0.06), vec3(0.02, 0.018, 0.025), vec3(0.04, 0.22, 0.08), vec3(0.20, 0.04, 0.40), vec3(0.66, 0.05, 0.26)};
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_ton = int((joue ? INSTANCE_CUSTOM.x * 10.0 : UV2.y) + 0.5);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 ton = TONS[clamp(v_ton, 0, 5)];
	vec3 c;
	if (UV2.x < 0.5) {
		float r = fract(UV.x * 8.0);
		c = mix(ton, vec3(0.92, 0.84, 0.70), step(0.56, r) * step(r, 0.94));
		c *= 0.62 + 0.38 * smoothstep(0.0, 0.22, UV.y) * smoothstep(1.0, 0.78, UV.y);
	} else {
		float r = length(UV);
		float a = fract(atan(UV.y, UV.x) / 6.2831853 * 8.0);
		c = r > 0.76 ? mix(ton, vec3(0.92, 0.84, 0.70), step(0.56, a) * step(a, 0.94)) : ton * 1.15;
		c = mix(c, vec3(0.95, 0.60, 0.20), smoothstep(0.05, 0.02, abs(r - 0.68)));
		c = mix(c, vec3(0.95, 0.70, 0.32), smoothstep(0.40, 0.36, r) * 0.55);
	}
	vec3 l = joue ? vec3(1.15, 0.86, 0.66) : lumiere_cuite(COLOR.rgb) * 1.25 + 0.05;
	ALBEDO = finir(c * l, 0.0);
}
