shader_type spatial;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = mundo.xz * 0.07;
	float a = texture(ruido, p + TIME * 0.006).r;
	float b = texture(ruido, p * 2.3 - TIME * 0.01 + a * 0.25).r;
	float crosta = smoothstep(0.42, 0.62, a * 0.6 + b * 0.4);
	vec3 quente = mix(vec3(1.0, 0.75, 0.25), vec3(1.0, 0.22, 0.03), smoothstep(0.25, 0.55, b));
	ALBEDO = mix(vec3(0.05, 0.03, 0.03), vec3(0.2, 0.05, 0.02), 1.0 - crosta);
	EMISSION = quente * (1.0 - crosta) * 4.0 + vec3(0.25, 0.03, 0.0) * crosta;
	ROUGHNESS = 0.8;
}
