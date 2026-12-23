shader_type canvas_item;
render_mode blend_disabled;
#include "res://outils/atelier_outils.gdshaderinc"
// Pierre des ruines et des rochers, 1,5 m x 1,5 m : rongée, piquée, tachée de lichen. A = hauteur.
void fragment() {
	float gros = fbm(UV * 4.0, vec2(4.0), 6);
	float moyen = fbm(UV * 13.0 + 3.0, vec2(13.0), 5);
	float grain = fbm(UV * 85.0, vec2(85.0), 3);
	float trou = smoothstep(0.60, 0.74, fbm(UV * 30.0 + 8.0, vec2(30.0), 3));
	float fente = 0.45 * smoothstep(0.012, 0.0, abs(fbm(UV * 5.0 + 60.0, vec2(5.0), 6) - 0.52)) * smoothstep(0.45, 0.62, moyen);
	float h = clamp(0.32 + 0.40 * (gros - 0.2) + 0.32 * (moyen - 0.5) + 0.10 * (grain - 0.5) - 0.22 * trou - 0.26 * fente, 0.02, 1.0);
	vec3 c = mix(vec3(0.34, 0.29, 0.34), vec3(0.74, 0.66, 0.66), smoothstep(0.15, 0.68, h));
	c *= 0.82 + 0.36 * grain;
	c = mix(c, vec3(0.60, 0.56, 0.44), smoothstep(0.62, 0.74, fbm(UV * 9.0 + 17.0, vec2(9.0), 5)) * 0.4);
	c = mix(c, vec3(0.24, 0.29, 0.15) * (0.6 + 0.8 * grain), smoothstep(0.56, 0.72, fbm(UV * 5.0 + 29.0, vec2(5.0), 6)) * 0.55);
	COLOR = vec4(c * (1.0 - 0.5 * fente), h);
}
