shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// Faisceaux des projecteurs : des rubans qui font face à la caméra et s'évasent (voir Lieu._faire_rubans). COLOR : couleur,
// UV2.y : hasard. `force` et `danse` suivent la musique ; la poussière dorée passe lentement dedans.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float force = 1.0;
uniform float danse = 0.0;          // 1 : les faisceaux se balancent
varying vec3 v_monde;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cote = normalize(cross(NORMAL, CAMERA_POSITION_WORLD - m));
	float a = sin(TIME * (0.7 + UV2.y * 0.6) + UV2.y * 40.0) * danse;
	m += cote * ((UV.x * 2.0 - 1.0) * UV2.x + a * UV.y * 1.1);
	v_monde = m;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float a = pow(max(1.0 - x * x, 0.0), 1.6) * (1.0 - smoothstep(0.35, 1.0, UV.y)) * smoothstep(0.0, 0.03, UV.y);
	a *= mix(1.0, 0.34, smoothstep(0.0, 0.5, UV.y));
	float poudre = texture(bruit, v_monde.xy * 0.22 + vec2(TIME * 0.010, -TIME * 0.014)).g;
	ALBEDO = COLOR.rgb * a * force * (0.62 + 0.75 * poudre);
}
