shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Un poisson deviné sous la surface : une silhouette sombre qui ondule. La tête est vers +V.
uniform float force = 0.5;
uniform float nage = 6.0;
uniform float decalage = 0.0;
varying vec2 v_p;
void vertex() { v_p = UV * 2.0 - 1.0; }
void fragment() {
	float s = 0.5 - v_p.y * 0.5;                       // 0 : la tête, 1 : le bout de la queue
	float x = v_p.x - sin(TIME * nage + decalage - s * 5.0) * 0.20 * s;
	float corps = 0.34 * pow(max(sin(3.14159 * pow(clamp(s / 0.80, 0.0, 1.0), 0.62)), 0.0), 0.8);
	float queue = 0.30 * smoothstep(0.76, 1.0, s) * step(s, 0.99);
	float nageoire = 0.26 * smoothstep(0.24, 0.34, s) * smoothstep(0.52, 0.36, s);
	float large = max(max(corps, queue), corps + nageoire * 0.7);
	float a = smoothstep(large + 0.10, large - 0.12, abs(x)) * smoothstep(0.0, 0.03, s) * smoothstep(1.0, 0.93, s) * step(0.012, large);
	ALBEDO = vec3(0.004, 0.005, 0.022);
	ALPHA = a * force;
}
