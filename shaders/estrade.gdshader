shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Le plancher ciré de la scène du théâtre : la pierre, sa lumière, et le reflet du rideau du fond. Le rideau est redessiné
// par le calcul (lueur d'ambre au milieu, pieds de projecteurs violets et ambre) : pas besoin d'un second rendu.
uniform sampler2D image : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform mat4 vers_scene;              // du monde au repère de la scène
uniform vec2 rideau = vec2(-3.3, 0.9);  // z du rideau, hauteur du plancher
uniform vec3 teinte : source_color = vec3(0.80, 0.46, 0.27);
uniform float echelle = 0.33;
uniform float gain = 1.0;
uniform float force = 1.0;
varying vec3 v_monde;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 c = texture(image, v_monde.xz * echelle).rgb * teinte;
	vec3 l = lumiere_cuite(COLOR.rgb);
	vec3 vue = normalize(v_monde - CAMERA_POSITION_WORLD);
	vec3 p = (vers_scene * vec4(v_monde, 1.0)).xyz;
	vec3 r = (vers_scene * vec4(reflect(vue, vec3(0.0, 1.0, 0.0)), 0.0)).xyz;
	float onde = texture(bruit, v_monde.xz * 0.9).g - 0.5;
	r.x += onde * 0.05;
	float t = (rideau.x - p.z) / min(r.z, -0.05);
	vec2 q = p.xy + r.xy * t;
	float h = q.y - rideau.y;
	float dedans = step(r.z, -0.05) * smoothstep(5.2, 4.2, abs(q.x)) * smoothstep(4.6, 3.6, h);
	vec3 fond = vec3(0.16, 0.02, 0.09) + vec3(1.0, 0.42, 0.13) * exp(-dot(q - vec2(0.45, 3.4), q - vec2(0.45, 3.4)) * 0.42) * 0.9;
	float pas = 8.2 / 7.0;
	float i = clamp(round((q.x + 4.1) / pas), 0.0, 7.0);
	float ambre = step(abs(i - 1.0), 0.1) + step(abs(i - 4.0), 0.1) + step(abs(i - 6.0), 0.1);
	float d = q.x + 4.1 - i * pas;
	fond += mix(vec3(0.62, 0.20, 1.0), vec3(1.0, 0.46, 0.14), ambre) * exp(-d * d * 5.0 - h * 0.9) * 1.25;
	float rasant = mix(0.16, 0.62, pow(1.0 - clamp(-vue.y, 0.0, 1.0), 3.0));
	ALBEDO = finir(c * l * gain + fond * dedans * rasant * force, distance(CAMERA_POSITION_WORLD, v_monde));
}
