shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// La vapeur du chaudron : des volutes qui montent et s'enroulent. Panneau debout tourné vers la caméra ;
// UV.x : -1 à 1 en travers ; UV.y : 0 au pied, 1 en haut ; UV2 : demi-largeur, hauteur.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(0.78, 0.26, 1.0);
uniform vec3 clair : source_color = vec3(1.0, 0.66, 1.0);
uniform float force = 1.0;
uniform float agite = 1.0;
varying vec2 v_uv;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 vers = CAMERA_POSITION_WORLD - m;
	vec2 c = normalize(vec2(vers.z, -vers.x) + vec2(0.0001));
	m += vec3(c.x, 0.0, c.y) * UV.x * UV2.x;
	m.y += UV.y * UV2.y;
	if (CAMERA_POSITION_WORLD.y < 0.0) m.y = max(m.y, 0.0);
	v_uv = UV;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}
float volute(vec2 p, float dec) {
	float t = TIME * 0.11 * agite;
	vec2 w = vec2(textureLod(bruit, vec2(p.x * 0.10 + dec, p.y * 0.13 - t * 0.7), 3.0).r, textureLod(bruit, vec2(p.x * 0.11 - dec, p.y * 0.14 - t * 0.8), 3.0).g) - 0.5;
	float f = textureLod(bruit, vec2(p.x * 0.15, p.y * 0.060 - t * 0.45) + w * 0.34 + dec, 2.6).b;
	float filet = pow(1.0 - smoothstep(0.0, 0.060, abs(f - 0.5)), 1.5);       // des filets fins, comme de la soie
	float voile = smoothstep(0.46, 0.66, f);
	return filet * 1.05 + voile * 0.28;
}
void fragment() {
	float y = v_uv.y;
	float large = mix(0.62, 0.30, smoothstep(0.0, 0.35, y)) + 0.42 * smoothstep(0.30, 1.0, y);
	float balance = 0.16 * sin(y * 5.0 - TIME * 0.7 * agite) * y;
	float x = (v_uv.x - balance) / large;
	float corps = exp(-x * x * 2.2);
	float a = volute(vec2(v_uv.x * 1.2, y * 2.0), 0.0) + 0.7 * volute(vec2(v_uv.x * 1.7, y * 2.8), 0.37);
	a = a * corps * smoothstep(1.0, 0.30, y) * smoothstep(-0.02, 0.10, y);
	float lueur = exp(-x * x * 1.6) * exp(-y * 4.5) * 0.55;
	ALBEDO = (mix(teinte, clair, clamp(a * 0.8, 0.0, 1.0)) * a * 0.62 + teinte * lueur) * force * smoothstep(1.0, 0.85, abs(v_uv.x));
}
