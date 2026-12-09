shader_type canvas_item;
// mesma água do mapa alagado, mas só aparece onde o nível (0..1) já chegou

uniform vec4 cor_brilho : source_color = vec4(0.659, 0.549, 0.431, 1.0);
uniform vec2 tamanho = vec2(656.0, 384.0);
uniform sampler2D nivel : filter_nearest;
uniform float altura = 1.0;
uniform vec4 cor_espuma : source_color = vec4(0.78, 0.67, 0.52, 0.92);
uniform vec4 cor_raso : source_color = vec4(0.57, 0.42, 0.29, 0.86);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = floor(UV * tamanho);

	if (distance(c.rgb, cor_brilho.rgb) < 0.02) {
		float h = hash(vec2(floor(p.x / 8.0), p.y));
		float s = sin(TIME * 1.5 + h * 6.28) * 0.5 + 0.5;
		c.rgb = mix(c.rgb * 0.82, c.rgb * 1.12, s);
	}
	if (c.a > 0.999 && mod(p.y, 7.0) == 3.0) {
		float h = hash(vec2(floor(p.y / 7.0), 1.0));
		float lado = h > 0.5 ? 1.0 : -1.0;
		float x = p.x + floor(TIME * (5.0 + h * 6.0)) * lado + h * 300.0;
		if (fract(x / 37.0) < 0.11) {
			c.rgb = mix(c.rgb, cor_brilho.rgb, 0.55);
		}
	}

	if (altura < 0.999) {
		float r = texture(nivel, UV).r;
		float n = r * 255.0 / 250.0;
		if (r > 0.99 || n >= altura) {
			discard;
		}
		float borda = altura - n;
		float onda = sin(TIME * 2.0 + p.x * 0.15 + p.y * 0.1) * 0.004;
		if (borda < 0.01 + onda) {
			c = cor_espuma;
		} else if (borda < 0.04) {
			c = vec4(mix(c.rgb, cor_raso.rgb, 0.6), cor_raso.a);
		}
	}
	COLOR = c;
}
