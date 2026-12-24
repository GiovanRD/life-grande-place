shader_type spatial;
render_mode cull_disabled, fog_disabled;
// Peluches, ballons, quilles et boîtes de l'arcade : la couleur est dans les sommets. `poil` : 1 pour une peluche au bord duveteux,
// 0 pour un objet verni. UV2.x : lueur propre.
uniform float poil = 1.0;
varying float v_lueur;
void vertex() {
	v_lueur = UV2.x;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.8));
	float bord = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	ALBEDO = c;
	ROUGHNESS = mix(0.22, 0.95, poil);
	SPECULAR = mix(0.7, 0.1, poil);
	EMISSION = c * (0.26 + v_lueur * 0.95) + (c * 0.75 + vec3(0.06, 0.03, 0.05)) * pow(bord, 2.5) * mix(0.25, 0.70, poil);
}
