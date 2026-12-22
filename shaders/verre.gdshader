shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Vitraux et lanternes : éclairés de l'intérieur, la lumière y ondule doucement.
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float force = 1.6;
uniform vec2 coeur = vec2(0.5, 0.6);       // point le plus lumineux de l'image
uniform float halo = 0.8;
varying vec3 v_monde;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 c = texture(image, UV).rgb * teinte;
	vec4 b = texture(bruit, v_monde.xy * 0.13 + v_monde.zz * 0.1);
	float feu = 0.72 + 0.55 * texture(bruit, v_monde.xy * 0.045 + vec2(TIME * 0.006, TIME * 0.004)).r;
	float pres = 1.0 + halo * exp(-dot(UV - coeur, UV - coeur) * 7.0);
	c *= force * feu * pres * (0.86 + 0.3 * b.g) * UV2.x;
	c += c * c * 0.35;
	ALBEDO = finir(c, distance(CAMERA_POSITION_WORLD, v_monde) * 0.6);
}
