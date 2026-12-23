shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Une arche entre deux lieux : on aperçoit l'autre côté à travers un voile qui ondule. UV : -1 à 1 depuis le centre.
uniform sampler2D image : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 lisere = vec3(0.72, 0.38, 1.0);
uniform float clarte = 1.25;
varying vec3 v_monde;
varying vec3 v_oeil;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_oeil = (transpose(mat3(MODEL_MATRIX)) * (v_monde - CAMERA_POSITION_WORLD));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec2 p = UV * vec2(1.0, 1.0);
	float bord = max(abs(UV.x) / 0.645, length(vec2(UV.x / 0.645, max(UV.y - 0.35, 0.0) / 0.645)));
	float n = texture(bruit, UV * 0.22 + vec2(TIME * 0.018, -TIME * 0.026)).b;
	float m = texture(bruit, UV * 0.35 - vec2(TIME * 0.022, TIME * 0.012)).g;
	vec3 o = normalize(v_oeil);
	float sens = FRONT_FACING ? -1.0 : 1.0;
	// L'autre côté est loin derrière l'arche : il glisse quand on se déplace.
	vec2 q = vec2(p.x * sens / 0.645, -p.y) * 0.40 + 0.5;
	q += vec2(o.x * sens, -o.y) / max(abs(o.z), 0.35) * vec2(0.09, 0.05);
	q += (vec2(n, m) - 0.5) * mix(0.020, 0.10, smoothstep(0.55, 1.0, bord));
	vec3 c = texture(image, clamp(q, 0.01, 0.99)).rgb * clarte;
	float brume = smoothstep(0.42, 0.80, n * 0.6 + m * 0.5) * 0.30 + smoothstep(0.62, 1.02, bord) * 0.75;
	c = mix(c, lisere * (0.45 + 0.75 * m), brume);
	c += lisere * exp(-pow((1.0 - bord) * 9.0, 2.0)) * (0.55 + 0.10 * sin(TIME * 1.3));
	ALBEDO = c;
}
