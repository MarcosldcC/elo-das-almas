shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_always, diffuse_burley;
// Mar de nuvens embaixo das ilhas.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 mundo;
varying float alto;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = mundo.xz;
	alto = textureLod(ruido, p * 0.0016 + TIME * 0.0012, 0.0).r + textureLod(ruido, p * 0.005 - TIME * 0.002, 0.0).r * 0.4;
	VERTEX.y += alto * 34.0;
}
void fragment() {
	float d = texture(ruido, mundo.xz * 0.008 + TIME * 0.003).r * 0.6 + texture(ruido, mundo.xz * 0.03 - TIME * 0.004).r * 0.4;
	float e = 0.02;
	float dx = texture(ruido, mundo.xz * 0.008 + vec2(e, 0.0) + TIME * 0.003).r - texture(ruido, mundo.xz * 0.008 + TIME * 0.003).r;
	float dz = texture(ruido, mundo.xz * 0.008 + vec2(0.0, e) + TIME * 0.003).r - texture(ruido, mundo.xz * 0.008 + TIME * 0.003).r;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-dx * 5.0, 1.0, -dz * 5.0)), 0.0)).xyz);
	ALBEDO = mix(vec3(0.72, 0.74, 0.86), vec3(1.0, 0.97, 0.93), smoothstep(0.35, 0.65, d));
	BACKLIGHT = vec3(0.35, 0.32, 0.3);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
