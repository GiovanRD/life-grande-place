shader_type canvas_item;
// Le développement du film : fondus entre les plans, halo des lumières, couleurs, bords assombris, paupières.
render_mode unshaded, blend_disabled;
uniform sampler2D ici : filter_linear_mipmap, repeat_disable;
uniform sampler2D avant : filter_linear_mipmap, repeat_disable;
uniform float melange = 1.0;                // 0 : l'image d'avant ; 1 : celle-ci
uniform float ferme = 0.0;                  // paupières : 0 ouvertes, 1 fermées
uniform float trouble = 0.0;                // la vue qui se fait, au réveil
uniform float blanc = 0.0;                  // éblouissement
uniform float noir = 0.0;
uniform float fige = 0.0;                   // secondes depuis l'arrêt sur image
uniform float titre = 0.0;                  // l'image s'efface derrière le titre
uniform float zoom = 1.0;

vec3 lire(sampler2D s, vec2 uv, float flou) {
	if (flou < 0.02) return texture(s, uv).rgb;
	vec2 px = exp2(flou) / vec2(textureSize(s, 0));
	vec3 c = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.399963;
		c += textureLod(s, uv + vec2(cos(a), sin(a)) * px * sqrt((float(i) + 0.5) / 12.0) * 1.3, flou * 0.8).rgb;
	}
	return c / 12.0;
}

vec3 image(vec2 uv, float flou) {
	vec3 c = lire(ici, uv, flou);
	return melange < 0.999 ? mix(lire(avant, uv, flou), c, melange) : c;
}

vec3 halo(vec2 uv) {
	vec3 c = vec3(0.0);
	for (int n = 0; n < 3; n++) {
		float f = 3.2 + float(n) * 1.3;
		vec3 h = image(uv, f);
		c += h * h * smoothstep(0.42, 1.0, max(h.r, max(h.g, h.b))) * (0.42 - 0.09 * float(n));
	}
	return c;
}

void fragment() {
	vec2 uv = (UV - 0.5) / zoom + 0.5;
	vec2 p = UV * 2.0 - 1.0;
	float flou = trouble + titre * 3.6;
	vec3 c = image(uv, flou);
	c += halo(uv) * vec3(1.0, 0.86, 0.78) * 0.30;
	// Les couleurs : des ombres prune, des lumières d'or, un léger contraste ; les rouges se retiennent.
	float l = dot(c, vec3(0.30, 0.59, 0.11));
	float rouge = clamp((c.r - max(c.g, c.b)) * 1.6, 0.0, 1.0);
	c = mix(c, vec3(l), 0.16 * rouge);
	c += vec3(0.020, 0.0, 0.036) * (1.0 - smoothstep(0.0, 0.35, l));
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.22 * step(max(c.r, max(c.g, c.b)), 1.0));
	c = 1.0 - exp(-c * 1.02 - c * c * 0.52 - c * c * c * 0.95);          // les hautes lumières s'arrondissent
	c *= 1.0 - 0.30 * pow(clamp(length(p * vec2(0.80, 0.92)), 0.0, 1.5), 3.2);
	// L'arrêt sur image : un éclat, puis une lumière d'or qui balaie la lettre.
	if (fige > 0.0) {
		float balai = (UV.x + (UV.y - 0.5) * 0.35) - (fige - 0.25) * 0.85;
		c += vec3(1.0, 0.78, 0.45) * exp(-balai * balai * 90.0) * 0.30 * l;
		c += vec3(1.0, 0.90, 0.74) * exp(-fige * 5.5) * 0.55;
	}
	c = mix(c, vec3(0.085, 0.030, 0.130) + c * 0.20, titre);
	c = mix(c, vec3(1.0, 0.965, 0.91), blanc);
	// Les paupières : deux courbes douces, presque noires.
	if (ferme > 0.001) {
		float haut = mix(-1.75, 0.10, ferme) + 0.42 * p.x * p.x * (1.0 - ferme * 0.75);
		float bas = mix(1.65, 0.12, ferme) - 0.30 * p.x * p.x * (1.0 - ferme * 0.75);
		float bord = mix(0.42, 0.10, ferme);
		float vu = smoothstep(haut - bord * 0.4, haut + bord, p.y) * smoothstep(bas + bord * 0.4, bas - bord, p.y);
		c = mix(vec3(0.030, 0.008, 0.016), c, vu * (1.0 - smoothstep(0.90, 1.0, ferme)));
	}
	c *= 1.0 - noir;
	float g = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(c + (g - 0.5) / 255.0, 1.0);
}
