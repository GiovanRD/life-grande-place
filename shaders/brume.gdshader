shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// Halos doux : embruns éclairés de la fontaine et des cascades.
void vertex() {
	vec4 v = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	v.xy += UV * UV2.x * 1.6 * (0.94 + 0.06 * sin(TIME * 0.9 + UV2.y * 30.0));
	v.xyz *= 1.0 - 0.6 / length(v.xyz);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float r = length(UV);
	float a = max(1.0 - r, 0.0);
	ALBEDO = COLOR.rgb * a * a;
}
