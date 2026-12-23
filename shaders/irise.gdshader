shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
// Par-dessus un personnage : un reflet de nacre aux mille couleurs (arcenciel = 1), ou un voile de lune.
uniform float force = 1.0;
uniform float arcenciel = 1.0;
varying vec3 v_monde;
void vertex() { v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float t = v_monde.y * 0.62 + f * 0.70 + 0.10 * sin(v_monde.x * 5.0 + v_monde.z * 4.0) - TIME * 0.30;
	vec3 roue = 0.60 + 0.40 * cos(6.28318 * (t + vec3(0.0, 0.33, 0.67)));
	roue = mix(roue, vec3(1.0), 0.75 * pow(0.5 + 0.5 * sin(v_monde.y * 5.0 + f * 6.0 - TIME * 2.2), 8.0));
	vec3 lune = mix(vec3(0.45, 0.55, 1.0), vec3(1.0), 0.5 + 0.5 * sin(v_monde.y * 14.0 - TIME * 3.0));
	ALBEDO = mix(lune, roue, arcenciel);
	ALPHA = mix(0.10 + 0.60 * pow(f, 2.0), 0.34 + 0.52 * pow(f, 1.4), arcenciel) * force;
}
