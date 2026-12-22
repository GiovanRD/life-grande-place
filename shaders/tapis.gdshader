shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Le tapis rouge : damas, liserés d'or le long des bords (UV en mètres : x en travers, y en long), et le grand papillon.
uniform sampler2D image : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D neon : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float demi = 1.32;
uniform vec4 motifs[3];             // x, z, demi-largeur, demi-longueur
varying vec3 v_monde;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 t = texture(image, UV / 1.7).rgb;
	vec3 l = lumiere_cuite(COLOR.rgb);
	float e = min(demi - abs(UV.x), UV2.x);
	float d = distance(CAMERA_POSITION_WORLD, v_monde);
	float flou = max(d * 0.0016, 0.005);
	float or_ = 0.0;
	or_ = max(or_, 1.0 - smoothstep(0.036, 0.036 + flou, abs(e - 0.075)));
	or_ = max(or_, (1.0 - smoothstep(0.007, 0.007 + flou, abs(e - 0.155))) * 0.9);
	or_ = max(or_, (1.0 - smoothstep(0.009, 0.009 + flou, abs(e - 0.29))) * 0.9);
	float vague = 0.222 + 0.030 * sin(UV.y * 26.0) * step(UV.y, 1e5);
	or_ = max(or_, (1.0 - smoothstep(0.007, 0.007 + flou, abs(e - vague))) * 0.6);
	vec3 c = t * t * vec3(2.0, 3.8, 2.6) + vec3(0.030, 0.008, 0.0);
	vec3 fini = c * (l * 1.15 + 0.10);
	fini = mix(fini, vec3(1.0, 0.56, 0.18) * (l * 0.9 + 0.26), or_ * 0.92);
	for (int i = 0; i < 3; i++) {
		vec2 q = (v_monde.xz - motifs[i].xy) / motifs[i].zw;
		if (abs(q.x) < 1.0 && abs(q.y) < 1.0)
			fini += texture(neon, q * 0.5 + 0.5).rgb * vec3(1.0, 0.86, 0.7) * (0.35 + 0.5 * l);
	}
	ALBEDO = finir(fini, 0.0);
}
