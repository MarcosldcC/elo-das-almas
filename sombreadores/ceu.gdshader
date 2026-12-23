shader_type sky;
uniform vec3 alto : source_color = vec3(0.16, 0.31, 0.6);
uniform vec3 horizonte : source_color = vec3(0.86, 0.76, 0.68);
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
float nuvem(vec2 p) {
	return texture(ruido, p * 0.09).r * 0.55 + texture(ruido, p * 0.21 + 0.3).r * 0.28 + texture(ruido, p * 0.55).r * 0.17;
}
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 cor = mix(horizonte, alto, pow(y, 0.42));
	float sol = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	cor += vec3(1.0, 0.62, 0.3) * (pow(sol, 6.0) * 0.22 + pow(sol, 60.0) * 0.45);
	if (EYEDIR.y > 0.02) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.18) * 1.1 + TIME * vec2(0.006, 0.002);
		float d = nuvem(p);
		float corpo = smoothstep(0.5, 0.72, d);
		float luz = clamp((d - nuvem(p + LIGHT0_DIRECTION.xz * 0.35)) * 4.0 + 0.55, 0.0, 1.0);
		vec3 tinta = mix(vec3(0.5, 0.46, 0.55), vec3(1.0, 0.86, 0.72), luz) * (0.9 + pow(sol, 4.0) * 0.5);
		cor = mix(cor, tinta, corpo * smoothstep(0.02, 0.2, EYEDIR.y) * 0.9);
	}
	cor += vec3(1.0, 0.85, 0.65) * smoothstep(0.9994, 0.9998, sol) * 8.0;
	COLOR = mix(cor, horizonte * 0.55, smoothstep(0.0, -0.25, EYEDIR.y));
}
