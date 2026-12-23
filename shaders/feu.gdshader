shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// Les flammes d'une cheminée : du bruit qui monte et se resserre. UV.y : 1 au pied, 0 en haut.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 v_monde;
void vertex() {
	v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (CAMERA_POSITION_WORLD.y < 0.0) v_monde.y = max(v_monde.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	float h = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float dec = v_monde.x * 0.7 + v_monde.z * 0.9;
	float a = texture(bruit, vec2(UV.x * 0.55 + dec, UV.y * 0.50 + TIME * 0.62)).b;
	float b = texture(bruit, vec2(UV.x * 1.10 - dec, UV.y * 0.90 + TIME * 1.05)).g;
	x += (a - 0.5) * 1.1 * h;
	float corps = 1.0 - smoothstep(0.0, 1.0, abs(x) / max(0.95 * (1.0 - h * 0.85), 0.02));
	float feu = corps * (0.40 + 0.95 * a + 0.55 * b) - h * 0.92;
	feu = smoothstep(0.04, 0.62, feu) * smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.94, UV.x);
	vec3 c = mix(vec3(0.95, 0.16, 0.02), vec3(1.0, 0.62, 0.16), smoothstep(0.15, 0.7, feu));
	c = mix(c, vec3(1.0, 0.90, 0.55), smoothstep(0.72, 1.0, feu) * 0.7);
	ALBEDO = c * feu * 0.95;
}
