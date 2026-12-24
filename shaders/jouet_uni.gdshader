shader_type spatial;
render_mode fog_disabled;
// Une matière vernie d'une seule couleur : câble de la pince, palet, maillets.
uniform vec3 ton : source_color = vec3(1.0, 0.8, 0.4);
uniform float lueur = 0.3;
void fragment() {
	ALBEDO = ton;
	ROUGHNESS = 0.25;
	SPECULAR = 0.7;
	float bord = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	EMISSION = ton * (lueur + 0.35 * bord * bord);
}
