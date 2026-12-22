shader_type spatial;
render_mode unshaded, fog_disabled;
#include "commun.gdshaderinc"
// Les instruments : laque, bois verni, ivoire, or, acier, velours. UV2.x dit quelle matière ; une seule matière Godot
// suffit donc pour tout l'orchestre. Les reflets suivent l'instrument quand un musicien le porte.
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform float eclat = 1.0;
varying vec3 v_monde;
varying vec3 v_normale;
varying flat int v_matiere;

// Couleur (linéaire), puis métal ou non.
const vec4 TEINTES[16] = {
	vec4(0.010, 0.008, 0.012, 0.0),   // 0 laque noire
	vec4(0.86, 0.80, 0.68, 0.0),      // 1 ivoire
	vec4(0.022, 0.014, 0.012, 0.0),   // 2 ébène
	vec4(1.00, 0.62, 0.22, 1.0),      // 3 or
	vec4(0.78, 0.76, 0.74, 1.0),      // 4 acier
	vec4(0.42, 0.115, 0.030, 0.0),    // 5 vernis roux
	vec4(0.80, 0.46, 0.19, 0.0),      // 6 épicéa
	vec4(0.30, 0.095, 0.040, 0.0),    // 7 palissandre
	vec4(0.82, 0.76, 0.68, 0.0),      // 8 peau de tambour
	vec4(0.16, 0.022, 0.12, 0.0),     // 9 velours prune
	vec4(0.27, 0.045, 0.34, 0.0),     // 10 laque prune nacrée
	vec4(0.95, 0.60, 0.20, 1.0),      // 11 bronze des cymbales
	vec4(0.75, 0.66, 0.60, 0.0),      // 12 feutre
	vec4(0.030, 0.024, 0.030, 0.0),   // 13 cuir noir
	vec4(0.62, 0.05, 0.05, 0.0),      // 14 corde rouge
	vec4(0.10, 0.16, 0.42, 0.0)       // 15 corde bleue
};
// Vernis (force du reflet), veines du bois.
const vec2 GRAIN[16] = { vec2(1.0, 0.0), vec2(0.45, 0.0), vec2(0.30, 0.0), vec2(1.0, 0.0), vec2(1.0, 0.0), vec2(0.80, 0.26), vec2(0.45, 0.20), vec2(0.60, 0.36),
	vec2(0.10, 0.0), vec2(0.0, 0.0), vec2(0.90, 0.0), vec2(1.0, 0.0), vec2(0.0, 0.0), vec2(0.14, 0.0), vec2(0.2, 0.0), vec2(0.2, 0.0) };

void vertex() {
	v_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normale = mat3(MODEL_MATRIX) * NORMAL;
	v_matiere = int(UV2.x + 0.5);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}

void fragment() {
	vec4 t = TEINTES[clamp(v_matiere, 0, 15)];
	vec2 g = GRAIN[clamp(v_matiere, 0, 15)];
	vec3 l = lumiere_cuite(COLOR.rgb);
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_monde);
	vec3 n = normalize(v_normale);
	if (dot(n, vue) < 0.0) n = -n;
	vec3 r = reflect(-vue, n);
	// Ce que reflète la scène : l'or des projecteurs au-dessus, le rideau prune derrière, le couchant devant.
	float devant = clamp(r.z * 0.5 - r.x * 0.3 + 0.5, 0.0, 1.0);
	vec3 horizon = mix(vec3(0.42, 0.10, 0.34), vec3(1.55, 0.80, 0.48), devant);
	vec3 env = mix(horizon, vec3(0.52, 0.30, 0.44), smoothstep(0.05, 0.60, r.y));
	env += vec3(1.9, 1.05, 0.45) * smoothstep(0.90, 0.985, r.y) * 0.5;
	env = mix(env, vec3(0.62, 0.20, 0.09), smoothstep(0.02, -0.30, r.y));      // le plancher, tout orangé
	float lampe = pow(max(dot(r, normalize(vec3(0.46, 0.62, 0.64))), 0.0), 90.0) + 0.7 * pow(max(dot(r, normalize(vec3(-0.35, 0.70, 0.30))), 0.0), 60.0);
	float veine = 0.0;
	if (g.y > 0.0) {
		vec2 p = vec2(UV.x * 26.0, UV.y * 1.7);
		veine = texture(bruit, p * 0.13).r - 0.5 + 0.6 * (texture(bruit, p * vec2(0.42, 0.09)).r - 0.5);
	}
	vec3 couleur = t.rgb * (1.0 + 1.7 * g.y * veine);
	vec3 c;
	if (t.a > 0.5) {
		float cercles = v_matiere == 11 ? 0.86 + 0.20 * texture(bruit, vec2(length(UV) * 9.0, 0.3)).r : 1.0;
		c = couleur * l * 0.42 + couleur * env * (0.34 + 0.55 * clamp(dot(l, vec3(0.4)), 0.0, 1.5)) * 0.72 * cercles + vec3(1.0, 0.82, 0.55) * lampe * 1.5;
	} else {
		float f = (v_matiere == 0 ? 0.20 : 0.05) + 0.70 * pow(1.0 - max(dot(n, vue), 0.0), 4.0);
		if (v_matiere == 10) couleur *= 1.0 + 0.9 * texture(bruit, UV * 5.0 + vue.xy * 0.3).r;
		c = couleur * l * 1.05;
		c += env * f * g.x * ((v_matiere == 0 ? 0.85 : 0.45) + 0.6 * clamp(dot(l, vec3(0.4)), 0.0, 1.2)) + vec3(1.0, 0.80, 0.55) * lampe * g.x * 0.55;
		if (v_matiere == 9) c += t.rgb * l * 1.4 * pow(1.0 - max(dot(n, vue), 0.0), 2.0);
	}
	ALBEDO = finir(c * eclat, distance(CAMERA_POSITION_WORLD, v_monde));
}
