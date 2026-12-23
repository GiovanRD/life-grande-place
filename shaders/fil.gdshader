shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// Le fil de pêche : un ruban tendu de `de` à `a` (dans le monde), face à la caméra, qui garde la même finesse à l'écran.
// `mou` : de combien il pend au milieu.
uniform vec3 de = vec3(0.0);
uniform vec3 a = vec3(0.0, 1.0, 0.0);
uniform float mou = 0.0;
uniform vec3 teinte : source_color = vec3(1.0);
void vertex() {
	float t = VERTEX.x;
	vec3 p = mix(de, a, t) - vec3(0.0, mou * 4.0 * t * (1.0 - t), 0.0);
	vec3 sens = (a - de) - vec3(0.0, mou * 4.0 * (1.0 - 2.0 * t), 0.0);
	vec3 vue = p - CAMERA_POSITION_WORLD;
	vec3 cote = cross(normalize(sens + vec3(0.0, 0.0001, 0.0)), vue);
	p += normalize(cote + vec3(0.00001)) * VERTEX.y * max(length(vue) * 0.00085, 0.0011);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}
void fragment() { ALBEDO = teinte * 1.05; }
