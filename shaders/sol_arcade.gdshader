shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Le marbre noir de l'arcade : un miroir où les lampes s'étirent en longues traînées, et des papillons d'or incrustés.
uniform sampler2D image : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D neon : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D reflet : source_color, filter_linear, repeat_disable;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec4 papillons[8];          // x, z, envergure, angle
uniform float force_reflet = 1.0;
varying vec3 v_monde;

void vertex() { v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = v_monde.xz;
	vec3 vers = CAMERA_POSITION_WORLD - v_monde;
	float dist = length(vers);
	vec3 vue = vers / dist;
	// Les dalles, posées de biais comme sur le visuel : 1,35 m de côté.
	vec2 uv = mat2(vec2(0.940, 0.342), vec2(-0.342, 0.940)) * p / 5.4;
	vec4 d = texture(image, uv);
	vec3 c = d.rgb * d.rgb;
	vec2 onde = (texture(bruit, p * 0.21).rg - 0.5) + (texture(bruit, p * 0.9).gb - 0.5) * 0.35;
	// Les lumières de la salle : chaudes au milieu, violettes près de la cascade et des machines.
	vec3 l = vec3(1.0, 0.62, 0.36) * 1.15 + vec3(0.30, 0.14, 0.62) * smoothstep(6.5, 1.5, distance(p, vec2(-7.0, -2.0)));
	vec3 fini = c * l;

	vec3 or_ = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		vec2 q = p - papillons[i].xy;
		float t = papillons[i].z * 0.5;
		if (dot(q, q) < t * t * 2.0) {
			float a = radians(papillons[i].w);
			q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
			or_ += texture(neon, q / vec2(t, t * 1.35) * 0.5 + 0.5).rgb;
		}
	}

	// Le miroir : plus l'œil est rasant, plus il est net ; la lumière s'étire vers nous.
	float frais = 0.38 + 0.56 * pow(1.0 - clamp(vue.y, 0.0, 1.0), 2.6);
	vec2 s = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + onde * vec2(0.006, 0.016) * clamp(5.0 / dist, 0.35, 1.4);
	float etire = 0.13 * clamp(5.0 / dist + 0.20, 0.22, 1.0);
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	vec3 miroir = vec3(0.0);
	vec3 eclats = vec3(0.0);
	float poids = 0.0;
	for (int i = 0; i < 7; i++) {
		float k = (float(i) + grain * 0.9) / 6.0 - 0.30;
		float w = 1.0 - 0.7 * abs(k);
		vec3 t = texture(reflet, clamp(s + vec2(0.0, k * etire), vec2(0.002), vec2(0.998))).rgb;
		miroir += t * w;
		eclats += max(t - vec3(0.55, 0.36, 0.42), 0.0) * w;
		poids += w;
	}
	vec3 net = texture(reflet, clamp(s, vec2(0.002), vec2(0.998))).rgb;
	miroir = mix(miroir / poids, net, 0.55);
	float f = frais * (0.55 + 0.45 * d.a) * force_reflet;
	fini = fini * (1.0 - 0.5 * f) + miroir * f * vec3(0.92, 0.80, 0.86) + eclats / poids * vec3(1.5, 0.95, 1.1) * f;
	fini += or_ * 0.95;
	ALBEDO = finir(fini, 0.0);
}
