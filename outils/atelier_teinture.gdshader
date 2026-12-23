shader_type canvas_item;
render_mode blend_disabled;
// La soie des murs du château : le damas du tapis, reteint en prune, ses rinceaux en vieux rose doré.
uniform sampler2D source : filter_linear;
void fragment() {
	vec4 t = texture(source, UV);
	float v = clamp((t.g - 0.055) / 0.16, 0.0, 1.0);
	float ombre = 0.72 + 0.5 * t.a;
	COLOR = vec4(mix(vec3(0.30, 0.075, 0.25), vec3(0.56, 0.24, 0.36), v) * ombre, t.a);
}
