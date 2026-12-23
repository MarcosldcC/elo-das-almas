shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D fundo_tela : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 raso : source_color = vec3(0.32, 0.42, 0.52);
uniform vec3 fundo : source_color = vec3(0.03, 0.07, 0.14);
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = texture(fundo_tela, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float coluna = max(VERTEX.z - v.z / v.w, 0.0);
	vec2 a = mundo.xz * 0.09 + TIME * vec2(0.012, 0.007);
	vec2 b = mundo.xz * 0.17 - TIME * vec2(0.009, 0.014);
	float e = 0.02;
	float h = texture(ruido, a).r + texture(ruido, b).r;
	float hx = texture(ruido, a + vec2(e, 0.0)).r + texture(ruido, b + vec2(e, 0.0)).r;
	float hz = texture(ruido, a + vec2(0.0, e)).r + texture(ruido, b + vec2(0.0, e)).r;
	vec3 n = normalize(vec3((h - hx) * 0.55, 1.0, (h - hz) * 0.55));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = mix(raso, fundo, 1.0 - exp(-coluna * 0.7));
	float espuma = smoothstep(0.35, 0.0, coluna) * smoothstep(0.85, 1.15, h);
	ALBEDO = mix(ALBEDO, vec3(0.85, 0.88, 0.92), espuma * 0.35);
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
	METALLIC = 0.1;
	ALPHA = clamp(0.35 + coluna * 0.6, 0.0, 0.96) * smoothstep(0.0, 0.08, coluna);
}
