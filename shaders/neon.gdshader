shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// Papillons de néon et broderies d'or : le noir de l'image ne se voit pas. UV2.x : force.
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 v_monde;
void vertex() {
	v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (CAMERA_POSITION_WORLD.y < 0.0) v_monde.y = max(v_monde.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 t = texture(image, UV).rgb;
	float vie = 0.93 + 0.07 * sin(TIME * 1.7 + v_monde.x * 3.0 + v_monde.z);
	ALBEDO = t * UV2.x * vie;
}
