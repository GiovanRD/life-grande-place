shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Pavé de l'ancienne ruine, 4 m x 4 m : de grandes dalles brisées, usées, aux joints pleins de mousse. A = hauteur.
void fragment() {
	const float N = 7.0;
	vec2 p = UV * N + (fbm(UV * 9.0, vec2(9.0), 4) - 0.5) * 0.35;
	vec2 i = floor(p); float d1 = 9.0; float d2 = 9.0; vec2 la = vec2(0.0); vec2 centre = vec2(0.0);
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
		vec2 c = i + vec2(float(x), float(y));
		vec2 q = c + 0.5 + (hasard2(mod(c, vec2(N)) + 2.0) - 0.5) * 0.85;
		float d = length(p - q);
		if (d < d1) { d2 = d1; d1 = d; la = mod(c, vec2(N)); centre = q; } else if (d < d2) { d2 = d; }
	}
	float bord = d2 - d1;
	float joint = smoothstep(0.05, 0.16, bord + 0.05 * (fbm(UV * 40.0, vec2(40.0), 3) - 0.5));
	float id = hasard(la + 11.0);
	float usure = fbm(UV * 11.0 + id * 7.0, vec2(11.0), 6);
	float grain = fbm(UV * 90.0, vec2(90.0), 3);
	float fente = 0.6 * smoothstep(0.018, 0.0, abs(fbm(UV * 6.0 + 40.0, vec2(6.0), 6) - 0.5)) * step(0.55, id) * smoothstep(0.42, 0.55, usure);
	vec3 c = mix(vec3(0.36, 0.31, 0.38), vec3(0.62, 0.55, 0.60), 0.25 + 0.55 * id) * (0.62 + 0.70 * usure) * (0.88 + 0.24 * grain);
	c *= 1.0 - 0.55 * fente;
	vec3 mousse = mix(vec3(0.10, 0.12, 0.08), vec3(0.30, 0.36, 0.16), fbm(UV * 50.0, vec2(50.0), 3));
	float envahi = smoothstep(0.55, 0.72, fbm(UV * 5.0 + 13.0, vec2(5.0), 6)) * 0.7;
	c = mix(mousse, mix(c, mousse, envahi), joint);
	float h = mix(0.16, 0.56 + 0.16 * id + 0.16 * (usure - 0.5) + 0.06 * (grain - 0.5) - 0.18 * fente + 0.05 * smoothstep(0.16, 0.6, bord), joint);
	COLOR = vec4(c, clamp(h, 0.02, 1.0));
}
