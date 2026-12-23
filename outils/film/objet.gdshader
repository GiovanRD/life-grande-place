shader_type spatial;
// Objets du film : éclairés par les vraies lampes de la scène. `metal` : l'or reflète un ciel de couchant.
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float metal = 0.0;
uniform float rugueux = 0.5;
uniform float velours = 0.0;
uniform float lueur = 0.0;
uniform float a_plat = 0.0;       // plus de 0 : l'image est posée à plat, vue de dessus
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normale = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 c = texture(image, a_plat > 0.0 ? (v_monde.xz + v_monde.yy * 0.7) * a_plat : UV).rgb * teinte;
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	vec3 n = normalize(v_normale) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 r = reflect(-vue, n);
	vec3 env = mix(vec3(1.55, 0.92, 0.62), vec3(0.62, 0.46, 0.92), smoothstep(0.02, 0.65, r.y));
	env = mix(env, vec3(0.34, 0.13, 0.17), smoothstep(0.05, -0.30, r.y));
	env += vec3(1.6, 1.2, 0.7) * pow(max(dot(r, normalize(vec3(-0.45, 0.62, -0.64))), 0.0), 30.0);
	float bord = pow(1.0 - max(dot(vue, n), 0.0), 2.5);
	ALBEDO = c * mix(1.0, 0.45, metal);
	EMISSION = c * env * 0.62 * metal + c * bord * velours + c * lueur;
	ROUGHNESS = rugueux;
	SPECULAR = mix(0.35, 0.8, metal);
}
