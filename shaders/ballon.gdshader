shader_type spatial;
render_mode fog_disabled;
// Les balles de l'arcade. `sorte` : 0 le ballon de basket et ses coutures, 1 la boule de lune de la rampe, 2 la boule de quilles
// marbrée d'or, 3 la balle du chamboule-tout.
uniform int sorte = 0;
uniform float rayon = 0.1;
varying vec3 v_local;
void vertex() {
	v_local = VERTEX / rayon;
}
float trait(float x, float large) {
	return smoothstep(large, large * 0.45, abs(x));
}
void fragment() {
	vec3 p = normalize(v_local);
	vec3 c;
	float brille = 0.55;
	float lueur = 0.24;
	if (sorte == 0) {
		c = vec3(0.86, 0.28, 0.045) * (0.90 + 0.10 * sin(p.x * 60.0) * sin(p.y * 60.0) * sin(p.z * 60.0));
		float couture = max(trait(p.x, 0.045), trait(p.y, 0.045));
		couture = max(couture, trait(abs(p.x) - 0.60 + 0.30 * p.z * p.z, 0.045));
		c = mix(c, vec3(0.05, 0.02, 0.02), couture);
	} else if (sorte == 1) {
		c = mix(vec3(0.42, 0.16, 0.86), vec3(0.95, 0.40, 0.78), 0.5 + 0.5 * p.y);
		c = mix(c, vec3(1.0, 0.72, 0.28), max(trait(p.y, 0.10), trait(length(p.xz) - 0.35, 0.05)));
		brille = 0.18;
		lueur = 0.40;
	} else if (sorte == 2) {
		float n = sin(p.x * 7.0 + 3.0 * sin(p.y * 5.0)) * sin(p.z * 6.0 + 2.0 * sin(p.x * 4.0));
		c = mix(vec3(0.10, 0.03, 0.20), vec3(0.46, 0.12, 0.62), smoothstep(-0.2, 0.7, n));
		c = mix(c, vec3(1.0, 0.70, 0.28), smoothstep(0.06, 0.0, abs(n - 0.12)) * 0.85);
		float trous = min(length(p - normalize(vec3(0.10, 0.96, 0.10))), min(length(p - normalize(vec3(-0.12, 0.96, 0.10))), length(p - normalize(vec3(0.0, 0.96, -0.16)))));
		c = mix(vec3(0.0), c, smoothstep(0.06, 0.085, trous));
		brille = 0.08;
	} else {
		c = mix(vec3(0.95, 0.85, 0.72), vec3(0.82, 0.05, 0.10), smoothstep(0.02, -0.02, sin(atan(p.x, p.z) * 4.0)));
	}
	ALBEDO = c;
	ROUGHNESS = brille;
	SPECULAR = 0.6;
	EMISSION = c * lueur;
}
