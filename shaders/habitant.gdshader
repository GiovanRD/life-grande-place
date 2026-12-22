shader_type spatial;
// Habitants, en une seule pièce (voir outils/fusionner.gd) : peau et costume photographiés, robe de satin teintée, qui
// vole quand la dame tourne. Couleur des sommets : rouge = jupe, vert = bas de la jupe, bleu = corps, tête ou cheveux.
render_mode cull_disabled, shadows_disabled, diffuse_lambert_wrap;
uniform sampler2D corps : source_color, filter_linear_mipmap;
uniform sampler2D tete : source_color, filter_linear_mipmap;
uniform sampler2D cheveux : source_color, filter_linear_mipmap;
uniform vec3 robe : source_color = vec3(0.4, 0.1, 0.5);
uniform vec3 ruban : source_color = vec3(0.85, 0.60, 0.28);
uniform vec3 peau = vec3(1.0);
uniform bool dame = false;
uniform float tourne = 0.0;        // radians par seconde
uniform vec2 elan = vec2(0.0);     // vitesse vue du corps, m/s
uniform float serre = 0.0;         // 1 : elle danse contre quelqu'un
uniform float phase = 0.0;
uniform float efface = 0.0;        // 1 : invisible (il bouche la vue de la caméra)
varying float jupe;
varying float bas;
varying float piece;

void vertex() {
	jupe = COLOR.r;
	bas = COLOR.g;
	piece = COLOR.b;
	if (jupe > 0.5) {
		float a = atan(VERTEX.x, VERTEX.z);
		float vif = min(abs(tourne), 5.0);
		VERTEX.xz *= 1.0 + bas * bas * (0.075 * vif + 0.020 * sin(a * 3.0 + TIME * 1.7 + phase));
		VERTEX.y += bas * bas * 0.030 * vif;
		float s = -clamp(tourne, -5.0, 5.0) * 0.13 * bas;                  // le tissu a un temps de retard
		VERTEX.xz = mat2(vec2(cos(s), -sin(s)), vec2(sin(s), cos(s))) * VERTEX.xz;
		VERTEX.xz -= elan * 0.13 * bas * bas;
		VERTEX.z -= serre * bas * 0.26 * smoothstep(0.02, 0.40, VERTEX.z);   // contre son cavalier, le devant recule
		VERTEX.y = max(VERTEX.y, 0.012);
	}
}

void fragment() {
	if (efface > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < efface) discard;
	vec3 c;
	ROUGHNESS = 0.62;
	if (piece > 0.75) {
		vec4 t = texture(cheveux, UV);
		if (t.a < 0.45) discard;
		c = t.rgb;
		ROUGHNESS = 0.55;
	} else if (piece > 0.25) {
		c = texture(tete, UV).rgb * peau;
	} else if (jupe > 0.5) {
		float pli = cos(UV.x * 6.28318 * 11.0);
		c = robe * (0.80 + 0.26 * pli * bas) * (1.05 - 0.25 * bas);
		c = mix(c, ruban, 1.0 - smoothstep(0.075, 0.085, UV.y));
		ROUGHNESS = 0.42;
	} else {
		c = texture(corps, UV).rgb;
		float fort = max(c.r, max(c.g, c.b));
		float vif = (fort - min(c.r, min(c.g, c.b))) / max(fort, 0.001);
		if (dame) {
			c = mix(c * peau, robe * (0.35 + 0.95 * fort), 1.0 - smoothstep(0.10, 0.20, vif));
		} else {
			// Le drap sombre prend la couleur du costume ; chemise, cravate et peau restent.
			c = mix(c * mix(vec3(1.0), peau, smoothstep(0.30, 0.45, vif)), robe * (0.55 + 9.0 * fort), 1.0 - smoothstep(0.045, 0.10, fort));
		}
	}
	ALBEDO = FRONT_FACING ? c : c * 0.35;
	SPECULAR = 0.32;
	RIM = 0.45;
	RIM_TINT = 0.45;
}
