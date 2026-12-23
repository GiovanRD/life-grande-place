shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
// La potion est ratée : une couche de suie grise par plaques, avec quelques braises qui s'éteignent.
uniform float force = 1.0;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float n = texture(bruit, UV * 2.3).b;
	float g = texture(bruit, UV * 5.0 + 0.3).g;
	float braise = smoothstep(0.74, 0.84, g) * (0.35 + 0.65 * abs(sin(TIME * 2.4 + n * 40.0)));
	vec3 c = mix(vec3(0.010, 0.009, 0.012), vec3(0.075, 0.068, 0.080), smoothstep(0.35, 0.70, n)) + vec3(0.10, 0.085, 0.12) * pow(f, 2.5);
	ALBEDO = mix(c, vec3(1.0, 0.30, 0.05), braise);
	ALPHA = clamp(0.62 + 0.42 * smoothstep(0.30, 0.60, n) + braise, 0.0, 0.97) * force;
}
