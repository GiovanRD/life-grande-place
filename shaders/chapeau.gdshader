shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Le chapeau d'une maison de Psykoria : une peau sombre où des lignes de couleur s'enroulent, avec de grosses taches claires.
// UV.x : le tour (0 à 1), UV.y : du bord (0) au sommet (1).
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 sombre : source_color = vec3(0.3, 0.05, 0.3);
uniform vec3 vif : source_color = vec3(1.0, 0.3, 0.75);
uniform float lueur = 0.0;              // les champignons géants luisent d'eux-mêmes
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
	float ecume = texture(bruit, vec2(UV.x * 2.0, UV.y * 0.7)).b;
	float tour = UV.x * 4.0 + pow(UV.y, 0.8) * 1.6 + (ecume - 0.5) * 0.5 - TIME * 0.012;
	float f = abs(fract(tour) - 0.5) * 2.0;
	float ligne = smoothstep(0.24, 0.06, f) * smoothstep(1.0, 0.85, UV.y);
	float fine = smoothstep(0.10, 0.02, abs(fract(tour * 3.0 + 0.5) - 0.5) * 2.0) * 0.45;
	// Les taches : une par case, au hasard, plus petites vers le haut.
	vec2 g = vec2(UV.x * 11.0, UV.y * 4.2);
	vec2 i = floor(g);
	vec2 h = fract(sin(vec2(dot(i, vec2(127.1, 311.7)), dot(i, vec2(269.5, 183.3)))) * 43758.5453);
	vec2 q = (fract(g) - 0.3 - 0.4 * h) * vec2(1.0 - 0.55 * UV.y, 0.72) * 2.0;
	float rayon = (0.26 + 0.20 * h.x) * step(0.42, h.y);
	float tache = smoothstep(rayon, rayon - 0.10, length(q)) * smoothstep(0.97, 0.88, UV.y);
	vec3 l = lumiere_cuite(COLOR.rgb);
	vec3 c = mix(sombre, vif * 0.55, smoothstep(0.35, 0.75, ecume) * 0.35) * (0.45 + 1.1 * l);
	c += mix(sombre, vif, 0.30 + 0.45 * smoothstep(0.35, 0.75, ecume)) * lueur * (0.40 + 0.60 * smoothstep(0.75, 0.0, UV.y));
	c += vif * (ligne * 0.55 + fine * 0.30) * (1.0 - lueur * 0.75) * (0.85 + 0.15 * sin(TIME * 0.8 + UV.x * 12.0));
	c = mix(c, mix(vif, vec3(1.0, 0.94, 0.98), 0.72) * (0.38 + 0.55 * l + 0.16), tache);
	c += vif * pow(1.0 - face, 2.6) * 0.42;                                   // la lumière du dedans passe par les bords
	c += vif * smoothstep(0.10, 0.0, UV.y) * 0.45;
	ALBEDO = finir(c, distance(CAMERA_POSITION_WORLD, v_monde) * 0.7);
}
