shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Cristaux : des facettes franches, clairs à la pointe, une lumière dedans. UV.y : 0 au pied, 1 à la pointe.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 sombre : source_color = vec3(0.30, 0.06, 0.52);
uniform vec3 teinte : source_color = vec3(0.72, 0.30, 0.98);
uniform vec3 pointe : source_color = vec3(1.0, 0.80, 1.0);
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_normale = NORMAL;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	vec3 n = normalize(v_normale);
	float face = clamp(dot(n, vue), 0.0, 1.0);
	float cote = 0.5 + 0.5 * dot(n, normalize(vec3(-0.6, 0.5, 0.6)));
	vec3 c = mix(sombre, teinte, smoothstep(0.05, 0.9, cote));
	c = mix(c, pointe, smoothstep(0.35, 1.0, UV.y) * (0.10 + 0.45 * cote));
	float veine = texture(bruit, v_monde.xy * 0.9 + n.xz * 0.8).b;
	c = mix(c, pointe, smoothstep(0.62, 0.74, veine) * 0.25);
	c += pointe * pow(max(dot(reflect(-vue, n), normalize(vec3(sin(TIME * 0.5) * 0.6, 0.5, 0.7))), 0.0), 16.0) * 0.8;
	c += teinte * pow(1.0 - face, 2.5) * 0.7;
	c *= 0.90 + 0.10 * sin(TIME * 0.8 + v_monde.x * 2.0);
	ALBEDO = finir(c, distance(CAMERA_POSITION_WORLD, v_monde) * 0.5);
}
