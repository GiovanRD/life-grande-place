shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Les sols du château : marbre incrusté, parquet ou dalles, cirés. La lumière reçue vient d'une image calculée par
// outils/batir.gd ; le miroir, du reflet commun à tous les lieux.
uniform sampler2D image : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lumiere : filter_linear, repeat_disable;
uniform sampler2D reflet : source_color, filter_linear, repeat_disable;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec4 cadre = vec4(-26.0, -47.0, 50.0, 66.0);      // ce que couvre l'image de lumière : x, z, largeur, longueur
uniform float echelle = 0.25;
uniform float biais = 0.0;          // 1 : posé en diagonale
uniform vec3 teinte : source_color = vec3(1.0);
uniform float gain = 1.0;
uniform float poli = 1.0;
varying vec3 v_monde;

void vertex() { v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = v_monde.xz;
	vec3 vers = CAMERA_POSITION_WORLD - v_monde;
	float dist = length(vers);
	vec2 q = mix(p, vec2(p.x + p.y, p.y - p.x) * 0.70711, biais);
	vec4 d = texture(image, q * echelle);
	vec3 l = texture(lumiere, (p - cadre.xy) / cadre.zw).rgb;
	l = l * l * 4.0;
	vec3 c = d.rgb * teinte * l * gain;

	// Le miroir : net au loin, un peu brouillé à nos pieds ; les lustres s'y étirent.
	float frais = 0.16 + 0.64 * pow(1.0 - clamp(vers.y / dist, 0.0, 1.0), 2.8);
	vec2 onde = texture(bruit, p * 0.23).rg - 0.5;
	vec2 s = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + onde * vec2(0.005, 0.009) * clamp(5.0 / dist, 0.3, 1.3);
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	float etire = 0.075 * clamp(5.0 / dist + 0.15, 0.2, 1.0);
	vec3 miroir = vec3(0.0);
	vec3 eclats = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec3 t = texture(reflet, clamp(s + vec2(0.0, ((float(i) + grain) / 3.0 - 0.92) * etire), vec2(0.002), vec2(0.998))).rgb;
		miroir += t * 0.25;
		eclats += max(t - vec3(0.62, 0.42, 0.42), 0.0) * 0.25;
	}
	float f = frais * d.a * poli;
	c = c * (1.0 - 0.72 * f) + miroir * f * vec3(1.0, 0.92, 0.95) + eclats * f * vec3(1.1, 0.75, 0.6);
	ALBEDO = finir(c, 0.0);
}
