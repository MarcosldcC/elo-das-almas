shader_type spatial;
render_mode blend_mix, depth_draw_always, shadows_disabled;
uniform vec4 cor : source_color = vec4(0.35, 0.75, 1.0, 1.0);
void fragment() {
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fio = 0.5 + 0.5 * sin(p.y * 9.0 - TIME * 3.0);
	ALBEDO = cor.rgb * 0.25;
	EMISSION = cor.rgb * (0.12 + borda * 1.5 + fio * 0.08);
	ROUGHNESS = 0.4;
	ALPHA = clamp(0.22 + borda * 0.75 + fio * 0.06, 0.0, 0.95);
}
