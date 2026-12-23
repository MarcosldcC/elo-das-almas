shader_type canvas_item;
uniform sampler2D mapa : filter_linear;
uniform vec2 centro = vec2(0.5);
uniform float zoom = 0.3;
uniform bool redondo = true;
void fragment() {
	vec2 d = UV - 0.5;
	vec3 c = texture(mapa, centro + d * zoom).rgb;
	c = mix(vec3(dot(c, vec3(0.33))), c, 1.05) * 1.02;
	COLOR = vec4(c * vec3(1.05, 0.97, 0.88), redondo ? smoothstep(0.5, 0.49, length(d)) : 1.0);
}
