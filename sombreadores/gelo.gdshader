shader_type spatial;
// Lago congelado: rachaduras e profundidade falsa.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 raso : source_color = vec3(0.62, 0.76, 0.88);
uniform vec3 fundo : source_color = vec3(0.2, 0.38, 0.55);
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = texture(ruido, mundo.xz * 0.02).r;
	float risco = abs(texture(ruido, mundo.xz * 0.035 + 0.3).r - 0.5) + abs(texture(ruido, mundo.xz * 0.11).r - 0.5) * 0.4;
	ALBEDO = mix(fundo, raso, smoothstep(0.35, 0.65, a));
	ALBEDO = mix(ALBEDO, vec3(0.92, 0.96, 1.0), smoothstep(0.03, 0.0, risco) * 0.8 + smoothstep(0.62, 0.8, a) * 0.5);
	ROUGHNESS = mix(0.08, 0.5, smoothstep(0.55, 0.75, a));
	SPECULAR = 0.7;
}
