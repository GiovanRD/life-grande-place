shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// Un signe gravé qui luit (croissants, trois lunes) : le dessin vient de la transparence de l'image.
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 teinte : source_color = vec3(1.0, 0.70, 0.95);
uniform float force = 0.8;
varying vec3 v_monde;
void vertex() {
	v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (CAMERA_POSITION_WORLD.y < 0.0) v_monde.y = max(v_monde.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec4 t = texture(image, UV);
	float halo = textureLod(image, UV, 4.5).a;
	float vie = 0.88 + 0.12 * sin(TIME * 1.1 + v_monde.x * 2.0 + v_monde.z);
	ALBEDO = teinte * (t.rgb * t.a + halo * 0.28) * force * vie;
}
