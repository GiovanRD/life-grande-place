shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_lambert_wrap;
// Tenue complète d'un habitant : la couleur du sommet choisit une teinte de la palette ; robes et basques se balancent.
uniform vec3 palette[8] : source_color;
uniform float phase = 0.0;
uniform float ampleur = 0.05;
uniform float echelle = 0.01;      // le squelette est cent fois plus petit que le personnage
uniform bool plastron = false;
varying flat int role;
varying float devant;
void vertex() {
	devant = COLOR.g;
	role = int(COLOR.r * 8.0 + 0.5);
	float a = UV.x * 6.28318;
	float b = UV.y * UV.y * ampleur * echelle;
	VERTEX += NORMAL * (sin(TIME * 2.6 + phase) * cos(a) * 0.6 + sin(TIME * 4.1 + a * 3.0 + phase) * 0.5) * b;
}
void fragment() {
	vec3 c = palette[role];
	float pli = 0.70 + 0.30 * cos(UV.x * 6.28318 * 10.0);
	c *= mix(1.0, pli, UV.y * 0.8) * (1.0 - 0.22 * UV.y);
	if (plastron && role == 0 && devant > 0.56) {       // chemise blanche en V et nœud papillon
		float x = abs(UV2.x);
		float v = 0.012 + max(UV2.y - 1.14, 0.0) * 0.17;
		c = mix(c, palette[6], (1.0 - smoothstep(v, v + 0.004, x)) * step(1.14, UV2.y));
		c = mix(c, palette[5], step(x, 0.012 + 0.030 * step(0.008, x)) * step(abs(UV2.y - 1.435), 0.006 + x * 0.35));
	}
	ALBEDO = FRONT_FACING ? c : c * 0.35;
	ROUGHNESS = role == 0 ? 0.48 : 0.75;
	SPECULAR = 0.35;
	RIM = 0.65;
	RIM_TINT = 0.45;
}
