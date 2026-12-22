shader_type canvas_item;
// Icône de l'interface : le blanc prend un dégradé doré, le noir devient le prune des boutons.
uniform vec4 haut : source_color = vec4(1.0, 0.95, 0.83, 1.0);
uniform vec4 bas : source_color = vec4(0.92, 0.73, 0.50, 1.0);
uniform vec4 creux : source_color = vec4(0.17, 0.07, 0.21, 1.0);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float y = fract(UV.y * 4.0);
	COLOR = vec4(mix(creux.rgb, mix(haut.rgb, bas.rgb, smoothstep(0.15, 0.85, y)), t.r), t.a) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
