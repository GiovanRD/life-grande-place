shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Des ronds dans l'eau : ils s'élargissent et s'éteignent. `irise` : l'arc-en-ciel d'une prise rare.
uniform float age = 1.0;
uniform float force = 1.0;
uniform float irise = 0.0;
varying vec2 v_p;
void vertex() { v_p = UV * 2.0 - 1.0; }
void fragment() {
	float r = length(v_p);
	float a = atan(v_p.y, v_p.x);
	float trait = 0.0;
	for (int i = 0; i < 3; i++) {
		float t = age * 1.25 - float(i) * 0.16;
		float ou = sqrt(clamp(t, 0.0, 1.0)) * 0.94;
		float mince = 0.018 + 0.030 * t;
		trait += smoothstep(mince, 0.0, abs(r - ou + 0.010 * sin(a * 3.0 + float(i) * 2.0))) * step(0.0, t) * (1.0 - smoothstep(0.35, 1.0, t)) * (1.0 - 0.25 * float(i));
	}
	vec3 eau = vec3(0.98, 0.80, 0.86);
	vec3 arc = 0.55 + 0.55 * cos(6.2831 * (r * 1.6 + a * 0.159 + age * 0.8 + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(eau, arc * 1.5, irise) * trait * force;
}
