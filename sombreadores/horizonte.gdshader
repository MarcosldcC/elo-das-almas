shader_type spatial;
// Relevo distante do reino inteiro. Afunda onde os pedaços detalhados já existem.
// COLOR: r = mata, g = basalto, b = terra morta.
uniform vec2 centro;
uniform float raio = 200.0;
varying float alto;
varying float reto;
void vertex() {
	vec2 d = abs(VERTEX.xz - centro);
	alto = VERTEX.y;
	reto = NORMAL.y;
	VERTEX.y -= 80.0 * step(max(d.x, d.y), raio);
}
void fragment() {
	vec3 cor = mix(vec3(0.24, 0.15, 0.08), vec3(0.25, 0.12, 0.045), COLOR.r);
	cor = mix(cor, vec3(0.2, 0.17, 0.16), COLOR.b * 0.8);
	cor = mix(cor, vec3(0.06, 0.05, 0.05), COLOR.g);
	cor = mix(cor, vec3(0.19, 0.16, 0.14), smoothstep(0.9, 0.7, reto));
	cor = mix(cor, vec3(0.8, 0.83, 0.9), smoothstep(110.0, 170.0, alto) * smoothstep(0.45, 0.75, reto));
	ALBEDO = cor;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
