// Commun à toutes les matières du décor. L'éclairage vient des sommets (calculé par outils/batir.gd).
// L'air du lieu (voir Lieu.AIRS) : sa couleur, où il commence à voiler (m), à quelle vitesse, et le contraste de l'image.
uniform vec3 air = vec3(0.62, 0.36, 0.62);
uniform vec3 air_loin = vec3(18.0, 0.0042, 0.65);

vec3 lumiere_cuite(vec3 c) { return c * c * 4.0; }

// Voile mauve au loin, puis épaule douce : les très hautes lumières gardent leur teinte dorée.
vec3 finir(vec3 c, float distance_vue) {
	c = mix(c, air, 1.0 - exp(-max(distance_vue - air_loin.x, 0.0) * air_loin.y));
	vec3 h = max(c - 0.62, 0.0);
	c = min(c, 0.62) + h / (1.0 + h * 1.55);
	// Contraste d'image peinte : les creux plongent, les lumières ressortent.
	vec3 g = sqrt(clamp(c, 0.0, 1.0));
	g = mix(g, g * g * (3.0 - 2.0 * g), air_loin.z);
	g *= g;
	return mix(vec3(dot(g, vec3(0.30, 0.58, 0.12))), g, 0.88);
}

// Vue par le reflet du sol, la partie sous l'eau est ramenée à la surface : elle ne masque rien.
vec3 hors_du_sol(vec3 monde, vec3 camera) {
	if (camera.y < 0.0) monde.y = max(monde.y, 0.0);
	return monde;
}
