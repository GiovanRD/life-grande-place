// Bruits qui se raccordent d'un bord à l'autre (période donnée), communs aux textures calculées.
float hasard(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 hasard2(vec2 p) { return vec2(hasard(p), hasard(p + 17.17)); }
float bruit(vec2 p, vec2 periode) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = hasard(mod(i, periode)); float b = hasard(mod(i + vec2(1, 0), periode));
	float c = hasard(mod(i + vec2(0, 1), periode)); float d = hasard(mod(i + vec2(1, 1), periode));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float fbm(vec2 p, vec2 periode, int octaves) {
	float s = 0.0; float a = 0.5;
	for (int i = 0; i < octaves; i++) { s += a * bruit(p, periode); p *= 2.0; periode *= 2.0; a *= 0.5; }
	return s;
}
