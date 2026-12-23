shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "commun.gdshaderinc"
// Une porte ouverte sur une autre pièce : l'image est une vraie photo de l'intérieur, tenue loin derrière le seuil.
// En marchant, on la voit donc glisser comme si la salle était là. (La porte regarde vers +Z.)
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 oeil = vec3(3.3, 1.87, -24.1);    // d'où la photo a été prise, dans ce monde-ci
uniform float loin = 16.0;                     // à quelle distance de l'œil on tient l'image
uniform float ouverture = 0.8391;              // tangente du demi-angle de la photo
uniform float force = 1.0;
varying vec3 v_monde;
void vertex() {
	v_monde = hors_du_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_monde, 1.0);
}
void fragment() {
	vec3 d = v_monde - CAMERA_POSITION_WORLD;
	vec3 q = CAMERA_POSITION_WORLD + d * ((oeil.z - loin - CAMERA_POSITION_WORLD.z) / min(d.z, -0.05));
	vec2 uv = (q.xy - oeil.xy) / (loin * ouverture) * vec2(0.5, -0.5) + 0.5;
	ALBEDO = texture(image, clamp(uv, 0.002, 0.998)).rgb * force;
}
