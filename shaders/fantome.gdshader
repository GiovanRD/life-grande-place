shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, fog_disabled, shadows_disabled;
// Un personnage devenu fantôme : presque rien au milieu, un contour de brume bleutée.
uniform float force = 1.0;
varying vec3 v_monde;
void vertex() { v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float onde = 0.5 + 0.5 * sin(v_monde.y * 9.0 - TIME * 2.6);
	ALBEDO = mix(vec3(0.42, 0.48, 0.98), vec3(0.92, 0.94, 1.0), pow(f, 1.4)) * (0.80 + 0.20 * onde);
	ALPHA = clamp(0.14 + 0.80 * pow(f, 1.7) + 0.06 * onde, 0.0, 0.92) * force;
}
