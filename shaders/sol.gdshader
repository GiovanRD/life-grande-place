shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// La place mouillée : dalles mauves, filets d'or autour de la fontaine, et le reflet du palais étiré par l'eau.
uniform sampler2D image : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D lumiere : filter_linear, repeat_disable;
uniform sampler2D rosace : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D reflet : source_color, filter_linear, repeat_disable;
uniform float force_reflet = 1.0;
uniform vec2 centre_rosace = vec2(-2.05, 12.7);
varying vec3 v_monde;

float filet(float r, float rayon, float largeur, float flou) {
	return 1.0 - smoothstep(largeur, largeur + flou, abs(r - rayon));
}

void vertex() { v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = v_monde.xz;
	vec3 vers = CAMERA_POSITION_WORLD - v_monde;
	float dist = length(vers);
	vec3 vue = vers / dist;
	// Les dalles sont posées de biais par rapport à la vue d'arrivée, comme sur le visuel.
	vec2 uv = mat2(vec2(0.985, 0.174), vec2(-0.174, 0.985)) * p / 4.6;
	vec4 d = texture(image, uv);
	vec2 n = texture(relief, uv).xy * 2.0 - 1.0;
	vec3 l = lumiere_cuite(texture(lumiere, (p + vec2(32.0, 28.0)) / 64.0).rgb);
	vec3 pierre = mix(vec3(dot(d.rgb, vec3(0.33))), d.rgb, 0.55);       // presque grise, à peine mauve
	vec3 c = pierre * pierre * vec3(1.04, 0.96, 1.18);

	// Filets d'or concentriques et motif du papillon.
	float r = length(p);
	float flou = max(dist * 0.0022, 0.006);
	float or_ = filet(r, 8.75, 0.07, flou) + filet(r, 9.10, 0.03, flou) + filet(r, 7.45, 0.045, flou);
	float a = atan(p.x, p.y);
	float onde = 12.7 + 0.16 * sin(a * 34.0);
	or_ += (filet(r, onde, 0.022, flou) + filet(r, 25.4 - onde, 0.022, flou) + filet(r, 13.05, 0.020, flou) + filet(r, 12.35, 0.020, flou)) * 0.8;
	or_ += filet(r, 14.9, 0.025, flou) * 0.6;
	vec2 q = p - centre_rosace;
	vec2 e = normalize(-centre_rosace);
	vec2 qr = vec2(dot(q, vec2(-e.y, e.x)), -dot(q, e));
	vec2 uvr = qr / vec2(1.22, 1.5) * 0.5 + 0.5;
	vec4 m = (uvr.x > 0.0 && uvr.x < 1.0 && uvr.y > 0.0 && uvr.y < 1.0) ? texture(rosace, uvr) : vec4(0.0);
	or_ = clamp(or_, 0.0, 1.0) * (1.0 - m.a);
	vec3 dore = vec3(1.0, 0.55, 0.16);
	vec3 motif = m.rgb * vec3(1.0, 0.70, 0.34);
	c = mix(c, dore * 0.75, or_ * 0.9);
	vec3 fini = c * (l * 0.68 + vec3(0.06, 0.08, 0.16));        // le ciel bleuit les dalles
	fini = mix(fini, motif * (l * 0.55 + 0.62), m.a);
	fini += dore * or_ * (0.6 + 0.4 * sin(a * 90.0)) * 0.7;

	// Reflet : plus l'œil est rasant, plus la pierre fait miroir. L'eau l'étire vers nous.
	float frais = 0.09 + 0.66 * pow(1.0 - clamp(vue.y, 0.0, 1.0), 3.6);
	float mouille = smoothstep(0.30, 0.80, d.a) * (0.72 + 0.5 * texture(image, uv * 0.31).r);
	vec2 s = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	s += vec2(n.x * 0.026, n.y * 0.05);
	float etire = 0.23 * clamp(6.0 / dist + 0.25, 0.25, 1.0);
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	vec3 miroir = vec3(0.0);
	vec3 eclats = vec3(0.0);
	float poids = 0.0;
	for (int i = 0; i < 8; i++) {
		float k = (float(i) + grain * 0.9) / 7.0 - 0.35;
		float w = 1.0 - 0.55 * abs(k);
		vec3 t = texture(reflet, clamp(s + vec2((fract(float(i) * 0.618) - 0.5) * 0.010, k * etire), vec2(0.002), vec2(0.998))).rgb;
		miroir += t * w;
		eclats += max(t - vec3(0.42, 0.26, 0.30), 0.0) * w * clamp((t.r - t.b) * 3.0, 0.15, 1.3);      // seules les lumières chaudes laissent des traînées
		poids += w;
	}
	miroir = miroir / poids;
	miroir = mix(vec3(dot(miroir, vec3(0.33))), miroir, 0.60) * vec3(0.70, 0.72, 0.82);
	vec3 trainees = eclats / poids * vec3(4.0, 2.5, 1.0);
	float f = clamp(frais * mouille * force_reflet, 0.0, 0.85) * (1.0 - 0.75 * m.a);
	fini = mix(fini, fini * 0.5 + miroir, f) + trainees * f;
	// Gouttes qui accrochent la lumière.
	float gemme = step(0.9965, fract(sin(dot(floor(p * 26.0), vec2(41.3, 289.1))) * 4375.85)) * (1.0 - smoothstep(6.0, 16.0, dist));
	gemme *= 1.0 - smoothstep(0.05, 0.28, length(fract(p * 26.0) - 0.5));
	fini += vec3(1.0, 0.72, 0.38) * gemme * (0.4 + 0.6 * sin(TIME * 2.0 + p.x * 9.0 + p.y * 7.0)) * 0.6;
	ALBEDO = finir(fini, dist);
}
