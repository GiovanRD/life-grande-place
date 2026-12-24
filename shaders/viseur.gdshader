shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, blend_add;
// Le viseur des fléchettes : deux cercles et quatre traits de lumière.
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float l = smoothstep(0.09, 0.03, abs(r - 0.62)) + smoothstep(0.10, 0.04, r);
	float croix = min(abs(p.x), abs(p.y));
	l += smoothstep(0.05, 0.02, croix) * step(0.42, r) * step(r, 0.92);
	ALBEDO = vec3(1.0, 0.82, 0.42) * 1.2;
	ALPHA = clamp(l, 0.0, 1.0) * 0.95;
}
