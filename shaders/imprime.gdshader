shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Une image posée sur un objet (feutre, cartes, façade de machine, bouteilles) : elle prend la lumière des sommets et,
// selon `lueur`, luit d'elle-même.
uniform sampler2D image : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float echelle = 1.0;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float gain = 1.0;
uniform float lueur = 0.0;
uniform float lustre = 0.0;
uniform float trou = 0.0;           // 1 : l'image est découpée
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_normale = normalize(mat3(MODEL_MATRIX) * NORMAL);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec4 t = texture(image, UV * echelle);
	if (trou > 0.5 && t.a < 0.45) discard;
	vec3 l = lumiere_cuite(COLOR.rgb);
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	float bord = pow(1.0 - abs(dot(normalize(v_normale), vue)), 3.0);
	vec3 c = t.rgb * teinte;
	ALBEDO = finir(c * (l * gain + lueur) + vec3(1.0, 0.62, 0.34) * bord * lustre, 0.0);
}
