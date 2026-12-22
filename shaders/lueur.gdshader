shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// Toutes les ampoules : un point vif, un halo doré, et une étoile à quatre branches pour les plus grosses.
varying float v_grosse;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (CAMERA_POSITION_WORLD.y < 0.0) m.y = max(m.y, 0.0);
	vec4 v = VIEW_MATRIX * vec4(m, 1.0);
	float d = length(v.xyz);
	v_grosse = smoothstep(0.2, 0.6, UV2.x);
	float vie = 0.86 + 0.14 * sin(TIME * (1.2 + UV2.y * 2.0) + UV2.y * 40.0);
	float t = max(UV2.x * 1.7, d * 0.0019) * vie;
	v.xyz *= 1.0 - min(0.25 + UV2.x * 0.3, d * 0.5) / d;
	v.xy += UV * t;
	// Les petites n'ont pas toutes la même force : des étincelles plutôt qu'une ligne de points.
	float force = mix(0.30 + 0.95 * UV2.y * UV2.y, 1.0, v_grosse);
	COLOR.rgb *= clamp(1.25 - d * 0.0045, 0.5, 1.2) * force;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float r = length(UV);
	float coeur = exp(-r * r * mix(22.0, 60.0, v_grosse));
	float halo = pow(max(1.0 - r, 0.0), 3.0) * mix(0.42, 0.34, v_grosse);
	vec2 q = abs(UV);
	float etoile = (exp(-q.x * 34.0) * max(1.0 - q.y, 0.0) + exp(-q.y * 34.0) * max(1.0 - q.x, 0.0)) * max(1.0 - r, 0.0) * 0.5 * v_grosse;
	ALBEDO = COLOR.rgb * (halo + etoile) + mix(COLOR.rgb, vec3(1.0, 0.90, 0.66) * max(COLOR.r, 0.2), 0.55) * coeur;
}
