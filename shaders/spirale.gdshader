shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// La grande spirale de Psykoria : des dalles anciennes où courent des lignes de lumière qui tournent. UV : -1 à 1 depuis le centre.
uniform sampler2D image : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 v_monde;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
float trait(float x, float large, float doux) { return smoothstep(large + doux, large, abs(x)); }
void fragment() {
	float r = length(UV);
	float a = atan(UV.x, UV.y);
	float flou = clamp(fwidth(r) * 9.0, 0.02, 0.5);
	vec3 pierre = texture(image, v_monde.xz * 0.27).rgb * vec3(0.92, 0.82, 0.98);
	vec3 l = lumiere_cuite(COLOR.rgb);
	vec3 c = pierre * l;
	float n = texture(bruit, UV * 0.9 + TIME * 0.006).b;
	float tour = a / 6.28318 * 5.0 + pow(r, 0.62) * 6.4 - TIME * 0.055 + (n - 0.5) * 0.12;
	float f = fract(tour) - 0.5;                       // cinq bras qui s'enroulent
	float bras = trait(f, 0.055 + 0.02 * r, 0.03 + flou * 0.4);
	float halo = exp(-abs(f) * 9.0);
	float contre = fract(a / 6.28318 * 5.0 - pow(r, 0.62) * 6.4 + TIME * 0.035) - 0.5;
	float fil = trait(contre, 0.012, 0.02 + flou * 0.4);
	vec3 teinte = 0.5 + 0.5 * cos(6.28318 * (vec3(0.90, 0.42, 0.15) + r * 0.55 + floor(tour) * 0.2 - TIME * 0.03));
	teinte = mix(vec3(0.62, 0.22, 1.0), teinte, 0.75);
	float dans = smoothstep(0.93, 0.89, r) * smoothstep(0.045, 0.10, r);
	float vie = 0.85 + 0.15 * sin(TIME * 0.9 - r * 8.0);
	c = mix(c, c * 0.55, dans * 0.55);
	c += teinte * (bras * 0.95 + halo * 0.16) * dans * vie;
	c += vec3(0.95, 0.72, 0.52) * fil * dans * 0.22;
	float anneau = trait(r - 0.925, 0.008, 0.012 + flou * 0.05) + trait(r - 0.968, 0.004, 0.012 + flou * 0.05);
	float points = trait(r - 0.947, 0.006, 0.008 + flou * 0.04) * step(0.55, fract(a / 6.28318 * 60.0));
	c += vec3(1.0, 0.74, 0.96) * (anneau * 0.75 + points * 0.6) * vie;
	c += vec3(1.0, 0.86, 1.0) * exp(-r * r * 520.0) * 0.9;
	ALBEDO = finir(c, distance(CAMERA_POSITION_WORLD, v_monde) * 0.6);
}
