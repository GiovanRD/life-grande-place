shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
// Ombre douce sous les pieds.
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.07, 0.02, 0.10);
	ALPHA = pow(clamp(1.0 - r, 0.0, 1.0), 1.4) * 0.75;
}
