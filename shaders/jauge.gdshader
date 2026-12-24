shader_type canvas_item;
// La jauge de force autour du bouton A : trois quarts de tour, la zone verte, et le remplissage qui monte. `COTE` est le côté du carré.
uniform float jauge = 0.0;
uniform float ideale = 0.7;
const float COTE = 230.0;
const float R = 97.0;

void fragment() {
	vec2 p = (UV - 0.5) * COTE;
	float f = max(fwidth(p.x), 0.001);
	float t = mod(atan(p.y, p.x) - 2.35619449, 6.28318531) / 4.71238898;
	float d = abs(length(p) - R);
	float dedans = step(t, 1.0);
	vec4 c = vec4(0.06, 0.02, 0.10, 0.80 * dedans * (1.0 - smoothstep(8.5 - f, 8.5 + f, d)));
	float ecart = abs(t - ideale);
	float trait = 1.0 - smoothstep(6.5 - f, 6.5 + f, d);
	c = mix(c, vec4(0.435, 0.863, 0.478, 1.0), trait * step(ecart, 0.055));
	c = mix(c, vec4(0.957, 1.0, 0.847, 1.0), trait * step(ecart, 0.012));
	vec3 plein = abs(jauge - ideale) < 0.055 ? vec3(1.0, 0.941, 0.627) : mix(vec3(1.0, 0.706, 0.353), vec3(1.0, 0.353, 0.478), jauge);
	c = mix(c, vec4(plein, 1.0), (1.0 - smoothstep(3.0 - f, 3.0 + f, d)) * step(t, jauge) * step(0.001, jauge));
	float a = 2.35619449 + jauge * 4.71238898;
	c = mix(c, vec4(1.0), (1.0 - smoothstep(9.0 - f, 9.0 + f, length(p - vec2(cos(a), sin(a)) * R))) * step(0.001, jauge));
	COLOR = c;
}
