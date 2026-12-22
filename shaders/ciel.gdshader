shader_type sky;
// Le ciel peint (textures/ciel.png) enroulé autour du monde ; il dérive très lentement.
uniform sampler2D image : source_color, filter_linear, repeat_enable;
uniform float decalage = 0.0;
void sky() {
	float u = atan(EYEDIR.x, -EYEDIR.z) / 6.2831853 + 0.5 + decalage + TIME * 0.00012;
	float v = 1.0 - asin(clamp(EYEDIR.y, -1.0, 1.0)) / 1.5707963;
	COLOR = textureLod(image, vec2(u, clamp(v, 0.004, 0.996)), 0.0).rgb;
}
