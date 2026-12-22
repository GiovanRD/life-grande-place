shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Un dé rouge translucide à points d'ivoire. Les faces : 1 dessus, 6 dessous, 2 à droite, 5 à gauche, 3 devant, 4 derrière.
varying vec3 v_n;
varying vec3 v_monde_n;
varying vec3 v_monde;
void vertex() {
	v_n = NORMAL;
	v_monde_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float point(vec2 p, vec2 c) { return 1.0 - smoothstep(0.085, 0.105, length(p - c)); }
void fragment() {
	vec3 n = v_n;
	int face = n.y > 0.5 ? 1 : (n.y < -0.5 ? 6 : (n.x > 0.5 ? 2 : (n.x < -0.5 ? 5 : (n.z > 0.5 ? 3 : 4))));
	vec2 p = fract(UV * vec2(3.0, 2.0)) - 0.5;            // BoxMesh range ses six faces en trois colonnes, deux rangées
	float d = 0.27;
	float r = 0.0;
	if (face % 2 == 1) r += point(p, vec2(0.0));
	if (face >= 2) r += point(p, vec2(-d, d)) + point(p, vec2(d, -d));
	if (face >= 4) r += point(p, vec2(d, d)) + point(p, vec2(-d, -d));
	if (face == 6) r += point(p, vec2(-d, 0.0)) + point(p, vec2(d, 0.0));
	float bord = smoothstep(0.38, 0.50, max(abs(p.x), abs(p.y)));
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	float haut = clamp(v_monde_n.y * 0.5 + 0.55, 0.0, 1.0);
	vec3 c = mix(vec3(0.62, 0.02, 0.05), vec3(1.0, 0.92, 0.80), clamp(r, 0.0, 1.0));
	c *= 0.45 + 0.75 * haut;
	c += vec3(1.0, 0.55, 0.40) * (bord * 0.16 + pow(1.0 - abs(dot(v_monde_n, vue)), 3.0) * 0.25);
	ALBEDO = finir(c, 0.0);
}
