shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Le canal et le bassin.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D reflet : source_color, filter_linear, repeat_disable;
uniform vec3 fond : source_color = vec3(0.17, 0.20, 0.42);
uniform float a_reflet = 1.0;
uniform float ecume = 0.0;
varying vec3 v_monde;
void vertex() { v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = v_monde.xz;
	vec3 vers = CAMERA_POSITION_WORLD - v_monde;
	float dist = length(vers);
	vec2 a = texture(bruit, p * 0.09 + vec2(TIME * 0.011, TIME * 0.017)).gb;
	vec2 b = texture(bruit, p * 0.13 - vec2(TIME * 0.016, TIME * 0.009)).bg;
	vec2 n = (a + b) - 1.0;
	float frais = 0.25 + 0.75 * pow(1.0 - clamp(vers.y / dist, 0.0, 1.0), 3.0);
	vec3 ciel = mix(vec3(0.80, 0.48, 0.70), vec3(0.34, 0.42, 0.92), 0.5 + n.x);
	vec2 s = clamp(vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + n * vec2(0.05, 0.10), vec2(0.002), vec2(0.998));
	vec3 miroir = mix(ciel, texture(reflet, s).rgb, a_reflet);
	vec3 c = mix(fond, miroir, clamp(frais, 0.0, 0.9));
	c += vec3(1.0, 0.86, 0.95) * smoothstep(0.62, 0.95, a.x * b.x * 2.6) * (0.12 + ecume);
	ALBEDO = finir(c, dist);
}
