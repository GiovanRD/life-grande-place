shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never;
#include "commun.gdshaderinc"
// Le papillon d'or brodé au dos : fil d'or, plus clair là où le tissu regarde la lumière.
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 v_normale;
void vertex() { v_normale = NORMAL; }
void fragment() {
	vec4 t = texture(image, UV);
	float dedans = step(0.0, UV.x) * step(UV.x, 1.0) * step(0.0, UV.y) * step(UV.y, 1.0);
	float fil = 0.86 + 0.14 * sin((UV.x * 1.0 + UV.y * 1.7) * 420.0);
	vec3 n = normalize(v_normale);
	float l = 0.42 + 0.50 * clamp(dot(n, normalize(vec3(-0.5, 0.6, -0.6))), 0.0, 1.0);
	vec3 or_ = mix(vec3(0.34, 0.15, 0.04), vec3(1.0, 0.66, 0.28), smoothstep(0.12, 0.85, dot(t.rgb, vec3(0.3, 0.6, 0.1))));
	ALBEDO = finir(or_ * l * fil * 1.25, 0.0);
	ALPHA = smoothstep(0.35, 0.65, t.a) * dedans;
}
