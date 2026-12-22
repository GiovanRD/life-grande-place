shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Le comptoir du bar : l'onyx est éclairé par dessous et par le haut (UV en mètres ; UV2.x : 0 en bas, 1 en haut).
uniform sampler2D image : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 v_monde;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec4 t = texture(image, UV * vec2(0.42, 0.62));
	vec3 l = lumiere_cuite(COLOR.rgb);
	float bas = exp(-UV2.x * 9.0);
	float haut = exp(-(1.0 - UV2.x) * 10.0);
	float f = bas * 1.35 + haut * 1.75;
	vec3 c = t.rgb * t.rgb * (l * 0.42 + 0.12);
	c += vec3(1.0, 0.44, 0.13) * f * (0.25 + 0.7 * t.a) + vec3(1.0, 0.75, 0.42) * pow(f, 3.0) * 0.10;
	c += vec3(1.0, 0.50, 0.18) * t.a * t.a * 0.05;
	ALBEDO = finir(c, 0.0);
}
