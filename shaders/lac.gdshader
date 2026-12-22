shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Le lac au couchant : une eau sombre, bleu nuit et violette, striée de rides fines, où les lumières s'étirent en
// longues traînées d'or vers celui qui regarde.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D reflet : source_color, filter_linear, repeat_disable;
uniform vec3 fond : source_color = vec3(0.10, 0.17, 0.32);
uniform float calme = 1.0;
varying vec3 v_monde;
void vertex() { v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = v_monde.xz;
	vec3 vers = CAMERA_POSITION_WORLD - v_monde;
	float dist = length(vers);
	vec3 vue = vers / dist;
	// Rides en travers du regard : `r` avance vers nous, `t` va de côté. Trois échelles, de plus en plus fines.
	vec2 av = normalize(vers.xz + vec2(0.0001));
	av = normalize(mix(vec2(0.0, 1.0), av, 0.35));
	vec2 q = vec2(dot(p, vec2(av.y, -av.x)) * 0.17, dot(p, av));
	vec2 a = texture(bruit, q * 0.050 + vec2(TIME * 0.004, TIME * 0.010)).gb - 0.5;
	vec2 b = texture(bruit, q * 0.230 - vec2(TIME * 0.009, TIME * 0.015)).bg - 0.5;
	vec2 c = texture(bruit, q * 0.900 + vec2(TIME * 0.016, -TIME * 0.040)).bg - 0.5;
	float proche = 1.0 / (1.0 + dist * 0.045);
	vec2 n = (a * 0.36 + b * 0.52 + c * 0.55 * (0.20 + 0.80 * proche)) * calme;
	// L'éloignement des ronds d'eau autour de l'îlot.
	float r = length(p);
	n.y += sin(r * 3.2 - TIME * 1.7) * 0.08 * exp(-max(r - 9.4, 0.0) * 0.18) * step(9.0, r);
	vec2 s = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	vec3 miroir = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		float k = (float(i) + 0.30 * grain) / 3.0 - 0.4;
		miroir += texture(reflet, clamp(s + n * vec2(0.016, 0.060) + vec2(0.0, k * 0.11), vec2(0.002), vec2(0.998))).rgb;
	}
	miroir *= 0.25;
	// Les lumières chaudes coulent loin vers nous : on va les chercher plus haut dans l'image renversée.
	vec3 eclats = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float k = (float(i) + 0.5 + 0.55 * grain) / 6.0;
		vec3 t = texture(reflet, clamp(s + vec2(n.x * 0.020, n.y * 0.03 + k * 0.40), vec2(0.002), vec2(0.998))).rgb;
		float chaud = clamp((t.r - t.b) * 2.6 - 0.35, 0.0, 1.0) * clamp((t.g - t.b) * 5.0 - 0.62, 0.0, 1.0);
		eclats += max(t - vec3(0.22, 0.10, 0.04), 0.0) * chaud * (1.15 - k * 0.7);
	}
	eclats /= 6.0;
	float pente = clamp(vue.y + n.y * 0.20, 0.0, 1.0);
	float frais = 0.10 + 0.84 * pow(1.0 - pente, 3.3);
	vec3 prof = mix(fond, fond * vec3(1.5, 1.05, 1.15), 0.5 + a.x);
	vec3 fini = mix(prof, miroir * vec3(0.84, 0.68, 0.90), clamp(frais, 0.0, 0.92));
	float ride = smoothstep(-0.02, 0.22, n.y + n.x * 0.25);
	fini *= 0.80 + 0.30 * ride;
	fini += eclats * vec3(9.4, 3.8, 0.60) * (0.40 + 0.70 * ride) * (0.45 + 0.7 * frais);
	// Quelques crêtes prennent le rose du ciel.
	fini += vec3(0.95, 0.50, 0.62) * smoothstep(0.20, 0.42, n.y) * 0.10 * (0.4 + frais);
	ALBEDO = finir(fini, dist * 0.8);
}
