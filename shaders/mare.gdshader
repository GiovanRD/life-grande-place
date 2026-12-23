shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// L'eau noire de Vipéria : presque un miroir, à peine ridée ; les lueurs du chaudron et de la lune s'y étirent.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D reflet : source_color, filter_linear, repeat_disable;
uniform vec3 fond : source_color = vec3(0.10, 0.10, 0.23);
uniform float remous = 1.0;
varying vec3 v_monde;
void vertex() { v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = v_monde.xz;
	vec3 vers = CAMERA_POSITION_WORLD - v_monde;
	float dist = length(vers);
	vec3 vue = vers / dist;
	vec2 av = normalize(mix(vec2(0.0, 1.0), normalize(vers.xz + vec2(0.0001)), 0.5));
	vec2 q = vec2(dot(p, vec2(av.y, -av.x)) * 0.22, dot(p, av));
	vec2 a = texture(bruit, q * 0.14 + vec2(TIME * 0.006, TIME * 0.013)).gb - 0.5;
	vec2 b = texture(bruit, q * 0.52 - vec2(TIME * 0.013, TIME * 0.022)).bg - 0.5;
	vec2 n = (a * 0.40 + b * 0.55) * remous;
	vec2 s = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	vec3 miroir = vec3(0.0);
	vec3 trainee = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		float k = float(i) / 4.0;
		vec3 t = texture(reflet, clamp(s + n * vec2(0.022, 0.075) + vec2(0.0, (k - 0.35) * 0.05), vec2(0.002), vec2(0.998))).rgb;
		miroir += t * 0.2;
		vec3 u = texture(reflet, clamp(s + vec2(n.x * 0.030, n.y * 0.05 + k * 0.17), vec2(0.002), vec2(0.998))).rgb;
		trainee += max(u - vec3(0.20, 0.16, 0.30), 0.0) * (1.1 - k * 0.8) * 0.2;
	}
	float frais = 0.22 + 0.70 * pow(1.0 - clamp(vue.y + n.y * 0.25, 0.0, 1.0), 2.6);
	float ride = smoothstep(-0.10, 0.22, n.y + n.x * 0.2);
	vec3 c = mix(fond * (0.75 + 0.6 * ride), miroir * vec3(0.86, 0.80, 1.0), frais);
	c += trainee * 2.8 * (0.45 + 0.75 * ride);
	c += vec3(0.42, 0.34, 0.80) * smoothstep(0.16, 0.34, n.y) * 0.10;
	ALBEDO = finir(c, dist);
}
