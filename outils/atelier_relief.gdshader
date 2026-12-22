shader_type canvas_item;
render_mode blend_disabled;
// Carte de relief à partir de la hauteur rangée dans l'alpha de la source.
uniform sampler2D source : repeat_enable, filter_linear;
void fragment() {
	vec2 e = 1.0 / vec2(textureSize(source, 0));
	float g = texture(source, UV - vec2(e.x, 0)).a; float d = texture(source, UV + vec2(e.x, 0)).a;
	float h = texture(source, UV - vec2(0, e.y)).a; float b = texture(source, UV + vec2(0, e.y)).a;
	vec3 n = normalize(vec3((g - d) * 3.0, (h - b) * 3.0, 1.0));
	COLOR = vec4(n * 0.5 + 0.5, 1.0);
}
