shader_type sky;
uniform vec3 alto : source_color = vec3(0.16, 0.31, 0.6);
uniform vec3 horizonte : source_color = vec3(0.86, 0.76, 0.68);
uniform float fechado = 0.0; // 0 = céu aberto, 1 = tempestade
uniform float clarao = 0.0;
uniform float noite = 0.0;
uniform float com_nuvens = 1.0;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
float nuvem(vec2 p) {
	return texture(ruido, p * 0.09).r * 0.55 + texture(ruido, p * 0.21 + 0.3).r * 0.28 + texture(ruido, p * 0.55).r * 0.17;
}
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 cor = mix(horizonte, alto, pow(y, 0.42));
	float sol = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	cor += vec3(1.0, 0.62, 0.3) * (pow(sol, 6.0) * 0.22 + pow(sol, 60.0) * 0.45);
	if (EYEDIR.y > 0.02 && com_nuvens > 0.5) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.18) * 1.1 + TIME * vec2(0.006, 0.002);
		float d = nuvem(p);
		float corpo = smoothstep(mix(0.5, 0.12, fechado), mix(0.72, 0.42, fechado), d);
		float luz = clamp((d - nuvem(p + LIGHT0_DIRECTION.xz * 0.35)) * 4.0 + 0.55, 0.0, 1.0);
		vec3 tinta = mix(vec3(0.5, 0.46, 0.55), vec3(1.0, 0.86, 0.72), luz) * (0.9 + pow(sol, 4.0) * 0.5);
		tinta = mix(tinta, vec3(0.26, 0.27, 0.32) * (0.55 + d), fechado * 0.9);
		cor = mix(cor, tinta, corpo * smoothstep(0.02, 0.2, EYEDIR.y) * 0.9);
	}
	cor = mix(cor, vec3(0.33, 0.34, 0.39), fechado * 0.6);
	cor += vec3(0.7, 0.78, 1.0) * clarao * 0.8;
	cor += (1.0 - fechado) * vec3(1.0, 0.85, 0.65) * smoothstep(0.9994, 0.9998, sol) * 8.0;
	vec3 escuro = mix(vec3(0.035, 0.05, 0.11), vec3(0.008, 0.012, 0.035), pow(y, 0.5)) + cor * vec3(0.035, 0.045, 0.075);
	vec2 e = EYEDIR.xz / (EYEDIR.y + 0.35) * 90.0;
	vec2 casa = floor(e);
	vec3 h = fract(sin(vec3(dot(casa, vec2(127.1, 311.7)), dot(casa, vec2(269.5, 183.3)), dot(casa, vec2(419.2, 371.9)))) * 43758.5453);
	float estrela = step(0.965, h.z) * smoothstep(0.16, 0.0, length(fract(e) - 0.3 - h.xy * 0.4)) * smoothstep(0.02, 0.25, EYEDIR.y);
	escuro += vec3(0.9, 0.93, 1.0) * estrela * (0.7 + 0.3 * sin(TIME * 2.0 + h.x * 40.0)) * (1.0 - fechado);
	escuro += vec3(0.85, 0.9, 1.0) * (1.0 - fechado) * (smoothstep(0.9991, 0.9994, sol) * 1.6 + pow(sol, 90.0) * 0.12);
	cor = mix(cor, escuro + vec3(0.7, 0.78, 1.0) * clarao * 0.6, noite);
	COLOR = mix(cor, horizonte * 0.55 * (1.0 - noite * 0.96), smoothstep(0.0, -0.25, EYEDIR.y));
}
