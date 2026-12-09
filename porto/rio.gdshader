shader_type canvas_item;

uniform vec4 cor_brilho : source_color = vec4(0.46, 0.62, 0.58, 1.0);
uniform vec2 tamanho = vec2(656.0, 384.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = floor(UV * tamanho);

	if (distance(c.rgb, cor_brilho.rgb) < 0.02) {
		float h = hash(vec2(floor(p.x / 8.0), p.y));
		float s = sin(TIME * 1.5 + h * 6.28) * 0.5 + 0.5;
		c.rgb = mix(c.rgb * 0.85, c.rgb * 1.12, s);
	}

	// correnteza descendo o rio (norte -> sul)
	if (c.a > 0.999 && mod(p.x, 6.0) == 2.0) {
		float h = hash(vec2(floor(p.x / 6.0), 3.0));
		float y = p.y - floor(TIME * (6.0 + h * 5.0)) + h * 300.0;
		if (fract(y / 41.0) < 0.1) {
			c.rgb = mix(c.rgb, cor_brilho.rgb, 0.5);
		}
	}
	COLOR = c;
}
