shader_type spatial;
render_mode cull_disabled, fog_disabled;
// Les poissons du lac et ses trésors : la couleur est dans les sommets, la peau est mouillée. UV2.x : lueur propre ;
// UV2.y : bord souple des nageoires. `fretille` : il se débat, la queue plus que la tête.
uniform float fretille = 0.0;
varying float v_lueur;
void vertex() {
	float loin = smoothstep(0.30, -0.50, VERTEX.z);
	VERTEX.x += sin(TIME * 17.0 + VERTEX.z * 7.0) * 0.13 * loin * fretille;
	VERTEX.x += sin(TIME * 3.0 + VERTEX.y * 9.0 + VERTEX.z * 6.0) * 0.012 * UV2.y;
	v_lueur = UV2.x;
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = pow(COLOR.rgb, vec3(1.7));
	ALBEDO = c;
	ROUGHNESS = 0.26;
	SPECULAR = 0.65;
	RIM = 0.55;
	RIM_TINT = 0.35;
	EMISSION = c * (v_lueur * 0.9 + 0.22);
}
