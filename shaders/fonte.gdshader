shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// La fonte noircie du chaudron, martelée et cuivrée par endroits, éclairée d'en bas par la braise.
uniform sampler2D image : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(0.34, 0.29, 0.33);
uniform vec3 cuivre : source_color = vec3(0.74, 0.54, 0.46);
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_normale = NORMAL;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 l = lumiere_cuite(COLOR.rgb);
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	vec2 p = vec2(atan(v_monde.x, v_monde.z) * 0.62, v_monde.y);
	vec2 m = texture(relief, p * 0.9).xy * 2.0 - 1.0;
	float tache = dot(texture(image, p * 0.55 + 0.3).rgb, vec3(0.8));
	vec3 n = normalize(v_normale + vec3(m.x * cos(p.x / 0.62), -m.y, -m.x * sin(p.x / 0.62)) * 0.55);
	float face = clamp(dot(n, vue), 0.0, 1.0);
	vec3 c = mix(teinte * 0.36, cuivre * 0.42, smoothstep(0.30, 0.95, tache)) * mix(l, vec3(dot(l, vec3(0.34))), 0.45);
	// Braise sous la panse, lueur de la potion sur le bord.
	float dessous = smoothstep(0.74, 0.38, v_monde.y) * smoothstep(0.25, -0.80, v_normale.y + 0.10);
	c += mix(vec3(0.70, 0.26, 0.20), vec3(1.0, 0.60, 0.46), dessous) * dessous * dessous * (0.35 + 0.85 * smoothstep(0.30, 0.80, tache)) * (0.92 + 0.08 * sin(TIME * 2.3));
	vec3 r = reflect(-vue, n);
	c += vec3(0.62, 0.44, 1.0) * pow(max(dot(r, normalize(vec3(0.45, 0.45, -0.77))), 0.0), 7.0) * 0.16;
	c += vec3(0.50, 0.36, 0.60) * pow(1.0 - face, 4.0) * 0.09;
	c += vec3(1.0, 0.55, 0.85) * pow(max(dot(r, normalize(vec3(-0.75, 0.25, 0.6))), 0.0), 22.0) * 0.20;
	ALBEDO = finir(c, distance(CAMERA_POSITION_WORLD, v_monde));
}
