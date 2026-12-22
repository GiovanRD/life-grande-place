shader_type canvas_item;
// Panneau de l'interface : prune translucide, coins ronds, filet d'or rosé. Net à toutes les tailles.
uniform vec2 taille = vec2(100.0);
uniform float rayon = 20.0;
uniform float bord = 2.2;
uniform vec4 fond_haut : source_color = vec4(0.21, 0.09, 0.25, 0.90);
uniform vec4 fond_bas : source_color = vec4(0.10, 0.04, 0.13, 0.93);
uniform vec4 or_clair : source_color = vec4(0.99, 0.85, 0.66, 1.0);
uniform vec4 or_sombre : source_color = vec4(0.66, 0.43, 0.38, 1.0);
uniform float eclat = 0.0;        // survol ou appui

float boite(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * taille;
	float r = min(rayon, min(taille.x, taille.y) * 0.5);
	float d = boite(p, taille * 0.5 - 1.5, r);
	float f = max(fwidth(d), 0.001);
	float dedans = 1.0 - smoothstep(-f, f, d);
	float filet = dedans * smoothstep(-bord - f, -bord + f, d);
	float double_filet = (1.0 - smoothstep(0.0, 1.6 * f, abs(d + bord + 3.0))) * 0.25;
	vec4 fond = mix(fond_haut, fond_bas, smoothstep(0.0, 1.0, UV.y));
	fond.rgb += eclat * vec3(0.20, 0.10, 0.16) + vec3(0.10, 0.05, 0.12) * exp(-abs(d) * 0.10);
	float l = 0.5 + 0.5 * sin(UV.x * 5.0 + 0.6 - UV.y * 2.2);
	vec4 dore = mix(or_sombre, or_clair, l);
	vec4 c = mix(fond, dore, max(filet, double_filet));
	c.a *= dedans;
	COLOR = c * vec4(1.0, 1.0, 1.0, COLOR.a);
}
