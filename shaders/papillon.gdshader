shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Papillon d'or : une grille plate dont les deux moitiés battent. Chaque exemplaire a son rythme (INSTANCE_CUSTOM).
uniform sampler2D image : source_color, filter_linear_mipmap;
uniform float amplitude = 0.35;
uniform float repos = 0.45;
uniform float cadence = 1.6;
uniform float force = 1.5;
varying vec3 v_monde;
void vertex() {
	float phase = INSTANCE_CUSTOM.x * 6.28;
	float a = repos + amplitude * sin(TIME * cadence * (0.8 + 0.4 * INSTANCE_CUSTOM.x) + phase);
	float x = VERTEX.x;
	VERTEX.x = x * cos(a);
	VERTEX.z += abs(x) * sin(a);
	v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 t = texture(image, UV);
	if (t.a < 0.4) discard;
	t.rgb *= mix(vec3(0.85, 0.38, 0.14), vec3(1.15, 0.88, 0.56), smoothstep(0.15, 0.75, t.g));       // ambre, plus sombre dans les creux
	vec3 c = t.rgb * force;
	c += t.rgb * t.rgb * 0.35 * (0.7 + 0.3 * sin(TIME * 1.3 + v_monde.x));
	ALBEDO = finir(c, distance(CAMERA_POSITION_WORLD, v_monde) * 0.5);
}
