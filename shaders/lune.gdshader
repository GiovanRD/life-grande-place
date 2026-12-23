shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, fog_disabled, shadows_disabled;
// La pleine lune, très loin derrière les arbres, et son halo mauve. UV : -1 à 1 ; le disque tient dans 0,30.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float force = 1.0;
void vertex() {
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	float r = length(UV) / 0.30;
	float z = sqrt(max(1.0 - r * r, 0.0));
	vec2 p = UV / 0.30 / (0.65 + 0.35 * z);
	float mers = texture(bruit, p * 0.115 + vec2(0.31, 0.62)).r * 0.6 + texture(bruit, p * 0.26 + vec2(0.12, 0.45)).g * 0.4;
	float grain = texture(bruit, p * 0.62 + 0.2).b;
	float crateres = 0.0;
	for (int i = 0; i < 9; i++) {
		float h = float(i) * 2.399;
		vec2 o = vec2(cos(h), sin(h)) * (0.22 + 0.075 * float(i));
		float d = length(p - o) / (0.07 + 0.06 * fract(sin(float(i) * 12.7) * 43.7));
		crateres += (smoothstep(1.15, 0.95, d) * smoothstep(0.70, 1.0, d) - 0.55 * smoothstep(1.0, 0.4, d)) * 0.5;
	}
	vec3 c = mix(vec3(0.62, 0.42, 0.62), vec3(1.0, 0.86, 0.86), smoothstep(0.36, 0.62, mers));
	c *= 0.86 + 0.28 * grain + 0.10 * crateres;
	c *= 0.80 + 0.20 * z;
	float disque = smoothstep(1.0, 0.975, r);
	float halo = exp(-max(r - 1.0, 0.0) * 1.9) * 0.40 + exp(-max(r - 1.0, 0.0) * 0.62) * 0.20;
	halo *= smoothstep(3.33, 2.0, r);
	ALBEDO = (c * disque + vec3(0.62, 0.36, 0.84) * halo * (1.0 - disque)) * force;
	ALPHA = disque;
}
