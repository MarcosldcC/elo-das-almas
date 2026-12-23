shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Árvore distante: duas fotos em cruz. INSTANCE_CUSTOM: x = qual árvore, y = giro.
uniform sampler2D fotos : source_color, filter_linear_mipmap;
uniform float lados[16];
uniform float perto = 60.0;
varying vec3 tom;
varying vec2 onde;
void vertex() {
	int qual = int(INSTANCE_CUSTOM.x + 0.5);
	vec3 raiz = MODEL_MATRIX[3].xyz;
	// Perto da câmera aparece a árvore inteira; esta some.
	float some = step(perto, distance(raiz.xz, MAIN_CAM_INV_VIEW_MATRIX[3].xz));
	float s = sin(INSTANCE_CUSTOM.y);
	float c = cos(INSTANCE_CUSTOM.y);
	VERTEX.xz = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xz;
	VERTEX *= lados[qual] * some;
	onde = UV * 2.0 - 1.0;
	UV = (vec2(float(qual % 4), float(qual / 4)) + clamp(UV, 0.01, 0.99)) * 0.25;
	tom = COLOR.rgb;
	vec3 para_fora = normalize(vec3(VERTEX.x, 0.0, VERTEX.z) + 1e-4);
	NORMAL = normalize(para_fora * 0.6 * abs(onde.x) + vec3(0.0, 0.75, 0.0));
}
void fragment() {
	vec4 f = texture(fotos, UV);
	ALBEDO = f.rgb * tom;
	ALPHA = clamp(f.a * (1.0 + textureQueryLod(fotos, UV).y * 0.25), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	BACKLIGHT = tom * 0.35;
}
