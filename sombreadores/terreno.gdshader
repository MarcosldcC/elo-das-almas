shader_type spatial;
// Mistura chão de mata, terra batida, pedra, lama e basalto com lava.
// COLOR: r = trilha, g = basalto, b = lama, a = piso de pedra. UV2.x = terra seca do cemitério.
uniform sampler2D mata_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mata_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trilha_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trilha_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rocha_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rocha_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lama_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lama_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piso_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piso_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 tom_a = vec3(1.45, 0.98, 0.62);
uniform vec3 tom_b = vec3(1.25, 1.02, 0.72);
uniform float folhas = 1.0;
uniform float claro = 0.0; // achata a foto da mata: neve, areia
uniform float neve_em = 100.0;
uniform vec3 tom_rocha = vec3(1.12, 1.0, 0.92);
uniform float brilho_do_mar = 0.0;
varying vec3 mundo;
varying vec3 normal_mundo;
varying float cova;

vec3 sem_verde(vec3 c, vec3 tom, float forca) {
	return mix(c, dot(c, vec3(0.35, 0.5, 0.15)) * tom, forca);
}
vec3 lado(sampler2D t, vec3 p, vec3 peso, float e) {
	return texture(t, p.zy * e).rgb * peso.x + texture(t, p.xz * e).rgb * peso.y + texture(t, p.xy * e).rgb * peso.z;
}
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = NORMAL;
	cova = UV2.x;
	TANGENT = normalize(cross(NORMAL, vec3(0.0, 0.0, 1.0)) + 1e-5);
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}
void fragment() {
	vec2 uv = mundo.xz;
	float grande = texture(ruido, uv * 0.006).r;
	float medio = texture(ruido, uv * 0.045).r;
	vec3 peso = pow(abs(normal_mundo), vec3(5.0));
	peso /= peso.x + peso.y + peso.z;
	// Duas escalas da mesma foto escondem a repetição.
	vec3 mata = mix(texture(mata_c, uv * 0.24).rgb, texture(mata_c, uv * 0.071 + 0.37).rgb, 0.4);
	mata = sem_verde(mata, mix(tom_a, tom_b, grande), 0.72);
	mata = mix(mata, mix(tom_a, tom_b, grande) * (0.26 + 0.1 * medio + 0.03 * sin(uv.x * 1.7 + uv.y * 0.6 + medio * 9.0)), claro);
	vec3 cor = mata * mix(0.72, 1.15, medio);
	// Folhas caídas, mais densas em manchas.
	for (int i = 0; i < 3; i++) {
		vec2 g = uv * (3.1 + float(i) * 0.9) + float(i) * 17.3;
		vec2 id = floor(g);
		vec3 h = fract(sin(vec3(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)), dot(id, vec2(419.2, 371.9)))) * 43758.5453);
		vec2 q = fract(g) - 0.5 - (h.xy - 0.5) * 0.4;
		float a = h.z * 6.283;
		q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
		float folha = smoothstep(0.21, 0.17, length(q * vec2(1.0, 1.9)) + abs(q.x) * 0.25);
		folha *= step(h.x, smoothstep(0.35, 0.7, medio * 0.5 + grande * 0.6)) * (1.0 - cova);
		vec3 tinta = mix(vec3(0.42, 0.13, 0.04), vec3(0.62, 0.34, 0.08), h.y) * (0.7 + 0.5 * h.x);
		cor = mix(cor, tinta, folha * 0.85 * folhas);
	}
	vec3 seco = texture(lama_c, uv * 0.2).rgb;
	cor = mix(cor, sem_verde(seco, vec3(1.0, 0.94, 0.95), 0.75) * 1.15, cova * 0.85);
	vec3 n = texture(mata_n, uv * 0.24).rgb;
	float aspero = 0.95;

	float t = smoothstep(0.35, 0.65, COLOR.r + (medio - 0.5) * 0.55);
	vec3 trilha = sem_verde(texture(trilha_c, uv * 0.21).rgb, vec3(1.35, 1.08, 0.82), 0.6);
	cor = mix(cor, trilha * 1.12, t);
	n = mix(n, texture(trilha_n, uv * 0.21).rgb, t);

	float l = smoothstep(0.3, 0.7, COLOR.b + (medio - 0.5) * 0.4);
	cor = mix(cor, sem_verde(texture(lama_c, uv * 0.22).rgb, vec3(1.1, 0.95, 0.82), 0.6) * 0.72, l);
	n = mix(n, texture(lama_n, uv * 0.22).rgb, l);
	aspero = mix(aspero, 0.42, l);

	float g = smoothstep(0.3, 0.7, COLOR.g + (medio - 0.5) * 0.5);
	vec3 basalto = sem_verde(texture(rocha_c, uv * 0.19).rgb, vec3(0.42, 0.34, 0.33), 0.9);
	cor = mix(cor, basalto * 0.8, g);
	n = mix(n, texture(rocha_n, uv * 0.19).rgb, g);

	// Encostas mostram a rocha; o alto das montanhas guarda neve.
	float encosta = smoothstep(0.86, 0.66, normal_mundo.y + (medio - 0.5) * 0.16);
	vec3 rocha = sem_verde(lado(rocha_c, mundo, peso, 0.11), tom_rocha, 0.7);
	cor = mix(cor, rocha * mix(1.0, 0.5, g), encosta);
	float neve = smoothstep(neve_em, neve_em + 35.0, mundo.y + medio * 20.0) * smoothstep(0.55, 0.8, normal_mundo.y) * (1.0 - t * 0.7);
	cor = mix(cor, vec3(0.86, 0.88, 0.94), neve);

	float p = smoothstep(0.42, 0.58, COLOR.a + (medio - 0.5) * 0.5);
	cor = mix(cor, sem_verde(texture(piso_c, uv * 0.3).rgb, vec3(1.08, 1.0, 0.94), 0.7), p);
	n = mix(n, texture(piso_n, uv * 0.3).rgb, p);
	aspero = mix(aspero, 0.7, p);

	float veia = abs(texture(ruido, uv * 0.014 + 0.2).r - 0.5) + abs(texture(ruido, uv * 0.07).r - 0.5) * 0.35;
	float lava = smoothstep(0.055, 0.0, veia) * g * (1.0 - encosta) * smoothstep(0.75, 1.0, COLOR.g);
	float pulso = 0.75 + 0.25 * sin(TIME * 1.3 + uv.x * 0.4 + uv.y * 0.3);
	EMISSION = vec3(2.6, 0.55, 0.08) * lava * pulso;
	// Luz que dança no fundo do mar.
	float dan = texture(ruido, uv * 0.05 + TIME * 0.013).r + texture(ruido, uv * 0.07 - TIME * 0.017).r;
	EMISSION += vec3(0.25, 0.5, 0.7) * smoothstep(0.07, 0.0, abs(dan - 1.0)) * brilho_do_mar;
	ALBEDO = cor * mix(1.0, 0.25, smoothstep(0.1, 0.03, veia) * g);
	ROUGHNESS = aspero;
	SPECULAR = 0.3;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = mix(1.1, 0.3, encosta);
}
