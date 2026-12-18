shader_type canvas_item;
// Kolorowa poświata dookoła sylwetki (próbkowanie przezroczystości po okręgu).
uniform vec4 glow : source_color = vec4(1.0, 0.25, 0.75, 1.0);
uniform float radius = 22.0;      // w pikselach obrazka

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float a = 0.0;
	for (int r = 1; r <= 3; r++) {
		for (int i = 0; i < 16; i++) {
			float t = 6.2831853 * float(i) / 16.0;
			vec2 uv = UV + vec2(cos(t), sin(t)) * TEXTURE_PIXEL_SIZE * radius * float(r) / 3.0;
			if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0)
				a = max(a, texture(TEXTURE, uv).a * (1.15 - float(r) * 0.15));
		}
	}
	COLOR = vec4(mix(glow.rgb, c.rgb, c.a), max(c.a, a * glow.a));
}
