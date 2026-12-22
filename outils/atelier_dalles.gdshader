shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Grandes dalles de la place, 8 m x 8 m : rangs inégaux, joints fins, quelques fêlures. RVB = teinte, A = hauteur.
const float RANGS[7] = float[](0.0, 1.35, 2.35, 3.8, 5.0, 6.5, 8.0);
void fragment() {
	vec2 p = UV * 8.0;
	p += (vec2(fbm(UV * 16.0, vec2(16.0), 3), fbm(UV * 16.0 + 7.0, vec2(16.0), 3)) - 0.45) * 0.05;
	p = mod(p, 8.0);
	int r = 0;
	for (int i = 0; i < 6; i++) { if (p.y >= RANGS[i]) r = i; }
	float dy = min(p.y - RANGS[r], RANGS[r + 1] - p.y);
	// Dalles du rang : 4 à 5 par rang, largeurs tirées au hasard.
	float n = 4.0 + floor(hasard(vec2(float(r), 3.0)) * 2.0);
	float x = p.x / 8.0 * n + hasard(vec2(float(r), 9.0)) * 0.9;
	float k = floor(x);
	float g = k + (hasard(vec2(mod(k, n), float(r) + 20.0)) - 0.5) * 0.5;
	float dr = k + 1.0 + (hasard(vec2(mod(k + 1.0, n), float(r) + 20.0)) - 0.5) * 0.5;
	if (x < g) { k -= 1.0; dr = g; g = k + (hasard(vec2(mod(k, n), float(r) + 20.0)) - 0.5) * 0.5; }
	else if (x > dr) { k += 1.0; g = dr; dr = k + 1.0 + (hasard(vec2(mod(k + 1.0, n), float(r) + 20.0)) - 0.5) * 0.5; }
	float dx = min(x - g, dr - x) * 8.0 / n;
	float d = min(dx, dy);
	vec2 id = vec2(mod(k, n), float(r));
	float joint = smoothstep(0.003, 0.020, d);
	float bord = smoothstep(0.0, 0.14, d);
	float ton = hasard(id + 5.0);
	float tache = fbm(UV * 8.0 + ton * 0.0, vec2(8.0), 6);
	float grain = fbm(UV * 64.0, vec2(64.0), 4);
	// Fêlures : lignes où deux bruits se croisent, sur une dalle sur quatre.
	float f = abs(fbm(UV * 12.0 + 3.0, vec2(12.0), 5) - 0.47);
	float fele = (1.0 - smoothstep(0.0, 0.006, f)) * step(0.72, hasard(id + 31.0));
	vec3 c = mix(vec3(0.56, 0.47, 0.63), vec3(0.74, 0.65, 0.78), ton);
	c = mix(c, vec3(0.80, 0.68, 0.74), step(0.8, hasard(id + 77.0)) * 0.5);
	c *= 0.72 + 0.5 * tache + 0.12 * (grain - 0.5);
	c *= mix(0.86, 1.0, bord);
	c = mix(vec3(0.34, 0.25, 0.38), c, joint);
	c *= 1.0 - 0.35 * fele;
	float h = 0.45 + 0.4 * joint + 0.06 * bord + 0.06 * (tache - 0.5) + 0.03 * (grain - 0.5) + (ton - 0.5) * 0.05 - 0.15 * fele;
	COLOR = vec4(c, clamp(h, 0.02, 1.0));
}
