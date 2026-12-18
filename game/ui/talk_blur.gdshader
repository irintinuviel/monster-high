shader_type canvas_item;
// Lekkie rozmycie tła (pokoju) podczas rozmowy z postacią. Siłę ustawia hud.gd (TALK_BLUR).

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float radius = 0.0;      // promień rozmycia w px przy ekranie o wysokości 1080

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * (1.0 / SCREEN_PIXEL_SIZE.y) / 1080.0 * radius;
	float lod = min(radius * 0.2, 1.5);
	vec3 sum = textureLod(screen, SCREEN_UV, lod).rgb;
	float total = 1.0;
	// 24 próbki w spirali, coraz słabsze ku brzegowi
	for (int i = 1; i <= 24; i++) {
		float r = sqrt(float(i) / 24.0);
		float a = float(i) * 2.39996;
		float w = exp(-2.0 * r * r);
		sum += textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a)) * r * px, lod).rgb * w;
		total += w;
	}
	COLOR = vec4(sum / total, 1.0);
}
