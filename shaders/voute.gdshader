shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// La coupole étoilée : elle luit d'elle-même, ses étoiles scintillent ; la corniche la réchauffe par en bas.
uniform sampler2D image : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 v_monde;
void vertex() { v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(image, UV).rgb;
	float vif = smoothstep(0.45, 0.95, max(c.r, c.b));
	float s = texture(bruit, UV * 5.0 + vec2(TIME * 0.013, -TIME * 0.009)).b;
	c *= vec3(0.62, 0.66, 1.0) * (1.05 + vif * (s - 0.4) * 2.8);
	c += vec3(0.95, 0.42, 0.16) * pow(UV2.x, 16.0) * 0.5;       // UV2.x : 1 au bord, 0 au sommet
	ALBEDO = finir(c, 0.0);
}
