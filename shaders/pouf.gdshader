shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
// Un nuage qui éclate : chaque panneau part dans sa direction (NORMAL), grossit et se dissipe. UV : -1 à 1 ; UV2.y : hasard.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(0.80, 0.42, 1.0);
uniform float age = 0.0;                // de 0 à 1
uniform float taille = 1.0;
varying float v_h;
varying vec2 v_uv;
void vertex() {
	float h = UV2.y;
	float e = 1.0 - pow(1.0 - age, 3.0);
	vec3 m = (MODEL_MATRIX * vec4(NORMAL * e * taille * (0.55 + 0.75 * h) + vec3(0.0, age * age * 0.5 * taille, 0.0), 1.0)).xyz;
	vec4 v = VIEW_MATRIX * vec4(m, 1.0);
	float a = h * 40.0 + age * (h - 0.5) * 2.0;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * UV;
	v.xy += q * taille * (0.20 + 0.42 * e) * (0.7 + 0.6 * h);
	v_h = h;
	v_uv = UV;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float r = length(v_uv);
	float n = textureLod(bruit, v_uv * 0.12 + v_h * 3.0, 1.5).b;
	float a = smoothstep(1.0, 0.25, r + (n - 0.5) * 0.9);
	a *= smoothstep(1.0, 0.45, age) * smoothstep(0.0, 0.05, age);
	vec3 c = mix(teinte * 0.55, vec3(1.0, 0.92, 1.0), clamp(n * 1.3 - 0.25 + 0.25 * v_uv.y, 0.0, 1.0));
	ALBEDO = mix(c, teinte, 0.35);
	ALPHA = a * 0.72;
}
