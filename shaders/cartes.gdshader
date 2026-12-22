shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Les cartes posées sur une table, un exemplaire par carte. INSTANCE_CUSTOM.x : la carte (0 à 51, sur 64). La face est
// sur le dessus du rectangle, le dos dessous : retourner la carte suffit à la cacher.
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat int v_carte;
void vertex() {
	v_carte = int(INSTANCE_CUSTOM.x * 64.0 + 0.5);
}
void fragment() {
	vec2 q = clamp(UV, 0.004, 0.996);
	vec2 dx = dFdx(UV) / vec2(13.0, 5.0);
	vec2 dy = dFdy(UV) / vec2(13.0, 5.0);
	vec2 place = FRONT_FACING ? vec2(float(v_carte % 13), float(v_carte / 13)) : vec2(0.0, 4.0);
	vec4 t = textureGrad(image, (place + q) / vec2(13.0, 5.0), dx, dy);
	if (t.a < 0.5) discard;
	ALBEDO = finir(t.rgb * vec3(0.86, 0.76, 0.66), 0.0);
}
