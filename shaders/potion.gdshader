shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// La surface de la potion : elle tourne, luit, et fait des bulles. UV : -1 à 1 depuis le centre.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(0.70, 0.18, 1.0);
uniform vec3 clair : source_color = vec3(1.0, 0.62, 1.0);
uniform float bouillon = 0.25;
varying vec3 v_monde;
void vertex() { v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = length(UV);
	float a = atan(UV.y, UV.x) + (1.0 - r) * 2.6 - TIME * (0.25 + 0.9 * bouillon);
	vec2 p = vec2(cos(a), sin(a)) * r;
	float n = texture(bruit, p * 0.22 + TIME * 0.01).b;
	float f = texture(bruit, p * 0.45 - TIME * 0.02).g;
	vec3 c = mix(teinte * 0.55, clair, smoothstep(0.42, 0.72, n * 0.65 + f * 0.45));
	float bulles = 0.0;
	for (int i = 0; i < 7; i++) {
		float h = fract(sin(float(i) * 91.7) * 437.5);
		float t = fract(TIME * (0.35 + 0.9 * bouillon) * (0.6 + 0.6 * h) + h * 7.0);
		float k = floor(TIME * (0.35 + 0.9 * bouillon) * (0.6 + 0.6 * h) + h * 7.0);
		vec2 o = vec2(sin(k * 12.9 + h * 40.0), cos(k * 7.3 + h * 70.0)) * 0.66;
		float rb = (0.05 + 0.13 * h) * t;
		float d = length(UV - o);
		bulles += smoothstep(0.025, 0.0, abs(d - rb)) * (1.0 - t * t);
	}
	c += clair * bulles * (0.35 + 0.8 * bouillon);
	c *= 0.75 + 0.45 * smoothstep(1.0, 0.2, r);
	ALBEDO = finir(c, distance(CAMERA_POSITION_WORLD, v_monde) * 0.4);
}
