shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Une note de musique en lumière, toujours tournée vers la caméra. INSTANCE_CUSTOM : âge (0 à 1), forme (0 : noire,
// 1 : croche), taille, penché.

varying vec3 v_etat;

void vertex() {
	float t = INSTANCE_CUSTOM.z * (0.55 + 0.45 * smoothstep(0.0, 0.15, INSTANCE_CUSTOM.x));
	float c = cos(INSTANCE_CUSTOM.w);
	float s = sin(INSTANCE_CUSTOM.w);
	vec2 p = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy * t;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX = vec3(p, 0.0);
	v_etat = INSTANCE_CUSTOM.xyz;
}

float trait(vec2 p, vec2 a, vec2 b, float r) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	vec2 q = p - vec2(-0.16, -0.42);
	q = mat2(vec2(0.90, -0.43), vec2(0.43, 0.90)) * q;
	float d = (length(q / vec2(0.25, 0.18)) - 1.0) * 0.18;
	d = min(d, trait(p, vec2(0.06, -0.36), vec2(0.06, 0.50), 0.028));
	float drapeau = min(trait(p, vec2(0.06, 0.50), vec2(0.30, 0.22), 0.045), trait(p, vec2(0.30, 0.22), vec2(0.27, 0.02), 0.022));
	d = min(d, mix(1.0, drapeau, step(0.5, v_etat.y)));
	float plein = smoothstep(0.02, -0.02, d);
	float halo = exp(-max(d, 0.0) * 9.0) * 0.32 * smoothstep(1.0, 0.6, length(p));
	float voile = smoothstep(0.0, 0.10, v_etat.x) * smoothstep(1.0, 0.55, v_etat.x);
	ALBEDO = COLOR.rgb * (plein + halo) * voile;
}
