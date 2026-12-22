shader_type canvas_item;
// Portrait rond, bord adouci et filet d'or.
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float f = max(fwidth(r), 0.001);
	vec4 t = texture(TEXTURE, UV);
	t.rgb *= 1.0 - 0.35 * smoothstep(0.6, 1.0, r);
	t.rgb = mix(t.rgb, vec3(0.93, 0.74, 0.55), smoothstep(0.955 - f, 0.955 + f, r));
	COLOR = vec4(t.rgb, COLOR.a * (1.0 - smoothstep(1.0 - 2.0 * f, 1.0, r)));
}
