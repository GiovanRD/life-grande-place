shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Les champignons de lune : une chair translucide qui luit d'elle-même et respire lentement.
uniform vec3 teinte : source_color = vec3(0.08, 0.72, 0.80);
uniform vec3 clair : source_color = vec3(0.70, 1.0, 1.0);
uniform float force = 1.0;
uniform float stries = 0.0;             // lames sous le chapeau
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 v_monde;
varying vec3 v_normale;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_normale = NORMAL;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	float face = abs(dot(normalize(v_normale), vue));
	float vie = 0.90 + 0.10 * sin(TIME * 0.9 + v_monde.x * 1.3 + v_monde.z * 1.7);
	float tache = texture(bruit, v_monde.xz * 1.9 + v_monde.y * 1.3).b;
	float raies = 0.5 + 0.5 * sin(UV.x * 62.0 + tache * 5.0);
	vec3 c = mix(clair, teinte, pow(face, 0.75) * 0.86);
	c = mix(c, teinte * 0.62, face * clamp(v_normale.y, 0.0, 1.0) * (0.45 + 0.35 * raies) * (1.0 - step(0.5, stries)));
	c = mix(c, clair, smoothstep(0.60, 0.72, tache) * 0.35 * (1.0 - stries));
	if (stries > 0.0) c = mix(teinte * 0.9, clair, 0.35 + 0.65 * pow(abs(sin(UV.x * stries)), 1.5));
	ALBEDO = finir(c * force * vie * (0.75 + 0.35 * v_normale.y * (1.0 - step(0.5, stries))), distance(CAMERA_POSITION_WORLD, v_monde) * 0.5);
}
