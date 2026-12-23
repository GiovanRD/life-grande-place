shader_type spatial;
render_mode cull_disabled, fog_disabled;
// Les métamorphoses du chaudron et les capes : la couleur est dans les sommets. UV2.x : lueur propre ; UV2.y : souplesse.
uniform float balance = 0.0;
varying float v_lueur;
void vertex() {
	float t = TIME * 2.1 + VERTEX.y * 2.6;
	VERTEX.x += sin(t) * balance * UV2.y;
	VERTEX.z += cos(t * 0.8 + 1.0) * balance * 0.6 * UV2.y;
	v_lueur = UV2.x;
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = pow(COLOR.rgb, vec3(1.65));
	ALBEDO = c;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	RIM = 0.45;
	RIM_TINT = 0.4;
	EMISSION = c * (v_lueur + 0.20) * (0.92 + 0.08 * sin(TIME * 3.1));
}
