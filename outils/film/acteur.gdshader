shader_type spatial;
// Acteurs du film : peau, cheveux et étoffes d'un modèle très détaillé. La couleur des sommets dit où sont les yeux (rouge)
// et le tissu noir où traînent des éclats de dentelle (vert).
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : filter_linear_mipmap;       // rugosité
uniform float force_relief = 1.0;
uniform float gain = 1.0;
uniform float yeux = 1.0;                             // 0 : ce modèle n'a pas d'yeux marqués en rouge
uniform float mat = 0.30;                             // la peau ne brille jamais plus que cela
uniform vec3 teinte : source_color = vec3(1.0);
void fragment() {
	vec3 c = texture(image, UV).rgb;
	float oeil = smoothstep(0.4, 0.9, COLOR.r) * yeux;
	float clair = max(c.r, max(c.g, c.b));
	float pale = 1.0 - (clair - min(c.r, min(c.g, c.b))) / max(clair, 0.001);
	c = mix(c, vec3(0.012, 0.010, 0.013), smoothstep(0.02, 0.35, COLOR.g) * yeux * smoothstep(0.03, 0.10, clair) * smoothstep(0.20, 0.34, pale));
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = force_relief * (1.0 - oeil);
	ALBEDO = c * gain * teinte;
	ROUGHNESS = mix(clamp(texture(grain, UV).g * 0.9 + 0.08, mat, 1.0), 0.10, oeil);
	SPECULAR = mix(0.36, 0.65, oeil);
	RIM = 0.38 * (1.0 - oeil) * mix(0.35, 1.0, yeux);
	RIM_TINT = 0.45;
}
