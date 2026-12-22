shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Le grand cristal d'ambre : facettes franches, cœur en feu, éclairs qui tournent.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() { v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; v_normale = NORMAL; }
void fragment() {
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	vec3 n = normalize(v_normale);
	float face = clamp(dot(n, vue), 0.0, 1.0);
	float cote = 0.5 + 0.5 * dot(n, normalize(vec3(-0.7, 0.35, 0.5)));
	vec3 c = mix(vec3(0.46, 0.07, 0.02), vec3(1.0, 0.40, 0.09), smoothstep(0.1, 0.95, cote));
	float dedans = texture(bruit, v_monde.xy * 0.10 + n.xy * 0.7 + vec2(0.0, TIME * 0.012)).r;
	c = mix(c, vec3(1.0, 0.66, 0.26), smoothstep(0.50, 0.85, dedans) * 0.35);
	c *= 0.70 + 0.55 * face;
	c += vec3(1.0, 0.75, 0.4) * pow(max(dot(reflect(-vue, n), normalize(vec3(sin(TIME * 0.4) * 0.5, 0.45, 0.8))), 0.0), 18.0);
	c += vec3(1.0, 0.45, 0.35) * pow(1.0 - face, 3.0) * 0.5;
	ALBEDO = finir(c, 20.0);
}
