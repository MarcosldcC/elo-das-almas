shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 cor : source_color = vec3(0.6, 0.8, 1.0);
float r(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(r(i), r(i + vec2(1, 0)), f.x), mix(r(i + vec2(0, 1)), r(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float raio = length(p * vec2(1.0, 0.92));
	float a = atan(p.y, p.x);
	float giro = n(vec2(a * 1.6 + raio * 5.0 - TIME * 0.7, raio * 4.0 - TIME * 0.9));
	giro += n(p * 5.0 + TIME * 0.4) * 0.5;
	float borda = smoothstep(1.0, 0.72, raio);
	ALBEDO = mix(cor * 0.5, vec3(1.0), smoothstep(0.9, 1.4, giro)) * (0.6 + giro * 0.8);
	ALPHA = borda * (0.35 + giro * 0.35);
}
