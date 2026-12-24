shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// La voûte étoilée au-dessus de l'allée de l'arcade. UV en mètres ; UV2.x : 0 au bord, 1 au sommet. L'image se répète en miroir.
uniform sampler2D image : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 uv = abs(fract(UV / 17.0) * 2.0 - 1.0) * 0.76 + 0.12;
	vec3 c = texture(image, uv).rgb;
	float vif = smoothstep(0.45, 0.95, max(c.r, c.b));
	float s = texture(bruit, UV * 0.31 + vec2(TIME * 0.013, -TIME * 0.009)).b;
	c *= vec3(0.70, 0.60, 1.05) * (1.0 + vif * (s - 0.4) * 2.8);
	// Les néons des arches se posent sur les bords.
	c += mix(vec3(0.62, 0.16, 0.50), vec3(0.20, 0.08, 0.42), UV2.x) * pow(1.0 - UV2.x, 2.0) * 0.55;
	ALBEDO = finir(c, 0.0);
}
