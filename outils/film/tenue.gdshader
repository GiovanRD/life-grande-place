shader_type spatial;
// La tenue papillon : le drap vert du modèle devient prune, ses broderies deviennent de l'or.
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
varying float haut;
void vertex() { haut = VERTEX.y; }
void fragment() {
	vec3 c = texture(image, UV).rgb;
	float fort = max(c.r, max(c.g, c.b));
	float lum = dot(c, vec3(0.3, 0.55, 0.15));
	float vert = smoothstep(0.004, 0.030, c.g - max(c.r, c.b)) ;
	float vif = (fort - min(c.r, min(c.g, c.b))) / max(fort, 0.001);
	float clair = smoothstep(0.16, 0.30, lum) * smoothstep(0.66, 0.50, vif);
	float dore = smoothstep(0.02, 0.10, c.r - c.b) * smoothstep(0.03, 0.12, lum) * (1.0 - vert) * smoothstep(0.42, 0.52, haut) * (1.0 - clair);
	vec3 prune = vec3(0.36, 0.085, 0.46) * (0.30 + 7.5 * lum);
	vec3 cuir = vec3(0.17, 0.060, 0.20) * (0.35 + 6.0 * lum);
	vec3 or_ = vec3(1.0, 0.66, 0.26) * (0.35 + 2.4 * lum);
	vec3 t = mix(cuir, prune, vert);
	t = mix(t, or_, dore);
	t = mix(t, vec3(0.92, 0.82, 0.88) * (0.22 + 0.95 * lum), clair);
	NORMAL_MAP = texture(relief, UV).rgb;
	ALBEDO = t;
	EMISSION = or_ * dore * (1.0 - clair) * 0.22;
	ROUGHNESS = mix(0.62, 0.34, dore);
	SPECULAR = mix(0.35, 0.7, dore);
	RIM = 0.55;
	RIM_TINT = 0.55;
}
