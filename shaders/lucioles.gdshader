shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// Les lucioles d'ambre : elles flânent et s'allument l'une après l'autre. UV : -1 à 1 ; UV2 : taille, hasard.
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = UV2.y;
	float t = TIME * (0.16 + 0.20 * h) + h * 91.0;
	m += vec3(sin(t * 1.3) + 0.5 * sin(t * 2.9 + h * 9.0), 0.55 * sin(t * 1.9 + 2.0), cos(t) + 0.5 * cos(t * 2.3 + h * 17.0)) * 0.55;
	vec4 v = VIEW_MATRIX * vec4(m, 1.0);
	float vie = smoothstep(-0.55, 0.45, sin(TIME * (0.7 + 0.8 * h) + h * 60.0));
	v.xy += UV * max(UV2.x, length(v.xyz) * 0.0030) * (0.55 + 0.45 * vie);
	COLOR.rgb *= vie * smoothstep(0.25, 0.9, length(v.xyz));
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float r = length(UV);
	ALBEDO = COLOR.rgb * (exp(-r * r * 26.0) * 1.5 + pow(max(1.0 - r, 0.0), 3.0) * 0.40);
}
