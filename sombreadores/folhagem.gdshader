shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley;
// Folhas e capim: a cor vem de cada planta (INSTANCE), a textura só dá o desenho.
uniform sampler2D desenho : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float vento = 0.1;
uniform float corte = 0.4;
uniform bool capim = false;
uniform bool arbusto = false;
varying vec3 tom;
void vertex() {
	vec3 raiz = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float alto = capim || arbusto ? VERTEX.y : max(VERTEX.y - 1.0, 0.0) * 0.18;
	float rajada = sin(TIME * 0.9 + raiz.x * 0.12 + raiz.z * 0.09) * 0.6 + 0.4;
	float tremor = sin(TIME * 2.6 + raiz.x + VERTEX.x * 1.7 + VERTEX.z * 1.3);
	VERTEX.x += (rajada + tremor * 0.35) * vento * alto;
	VERTEX.z += tremor * 0.4 * vento * alto;
	tom = COLOR.rgb;
	if (capim) {
		NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.75));
	} else {
		// Normais apontando para fora da copa dão volume em vez de cartelas soltas.
		NORMAL = normalize(mix(NORMAL, normalize(VERTEX - vec3(0.0, arbusto ? 0.3 : 3.5, 0.0)), 0.7));
	}
}
void fragment() {
	vec4 d = texture(desenho, UV);
	ALBEDO = mix(vec3(capim ? 0.42 : 0.16), vec3(1.0), d.rgb) * tom * 1.05;
	// De longe a média da transparência some com as folhas: compensa por nível.
	ALPHA = clamp(d.a * (1.0 + max(textureQueryLod(desenho, UV).y, 0.0) * 0.2), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = corte;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = tom * 0.6;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
