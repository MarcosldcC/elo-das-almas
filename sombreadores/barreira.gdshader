shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = UV * vec2(2.4, 1.6);
	float a = texture(ruido, p * 0.5 + vec2(TIME * 0.02, -TIME * 0.05)).r;
	float b = texture(ruido, p * 1.1 - vec2(TIME * 0.03, TIME * 0.02)).r;
	float fio = smoothstep(0.05, 0.0, abs(a - b));
	float borda = pow(abs(UV.y * 3.0 - 1.0 - 0.5) * 1.2, 3.0) * 0.15;
	ALBEDO = vec3(1.0, 0.32, 0.14) * (0.1 + fio * 1.3 + a * a * 0.35 + borda);
	ALPHA = clamp(0.2 + fio * 0.7 + a * 0.2, 0.0, 0.85);
}
