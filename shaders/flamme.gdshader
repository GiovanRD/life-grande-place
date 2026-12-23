shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// Les flammes des bougies : une goutte de lumière qui vacille, tournée vers la caméra. UV : -1 à 1 ; UV2 : taille, hasard.
varying float v_h;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 vers = CAMERA_POSITION_WORLD - m;
	vec2 c = normalize(vec2(vers.z, -vers.x) + vec2(0.0001));
	float t = TIME * (5.0 + 2.0 * UV2.y) + UV2.y * 40.0;
	float vif = 1.0 + 0.10 * sin(t) + 0.06 * sin(t * 2.3);
	m += vec3(c.x, 0.0, c.y) * (UV.x * UV2.x * 0.46 + 0.10 * UV2.x * (UV.y * 0.5 + 0.5) * sin(t * 0.63));
	m.y += (UV.y * 0.5 + 0.42) * UV2.x * 2.0 * vif;
	v_h = UV2.y;
	if (CAMERA_POSITION_WORLD.y < 0.0) m.y = max(m.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}
void fragment() {
	float y = UV.y * 0.5 + 0.5;
	float large = 0.92 * sqrt(clamp(y, 0.0, 1.0)) * pow(1.0 - y, 0.80) * 1.75;
	float x = abs(UV.x) / max(large, 0.001);
	float corps = smoothstep(1.0, 0.45, x);
	vec3 c = mix(vec3(1.0, 0.92, 0.62), vec3(1.0, 0.46, 0.10), smoothstep(0.25, 1.0, y * 0.75 + x * 0.35));
	c = mix(vec3(0.35, 0.30, 0.95), c, smoothstep(0.02, 0.22, y));
	ALBEDO = c * corps * 1.15;
}
