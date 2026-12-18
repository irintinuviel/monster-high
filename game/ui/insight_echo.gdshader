shader_type canvas_item;
// Przejście "ważne odkrycie": powidoki całego obrazu (także tekstu) rozchodzące się od środka.
// Sumowanie kopii prześwietla jasne miejsca do bieli, a czerń zostaje czarna.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float power = 0.0;       // 0 = czysty obraz, 1 = pełny efekt
uniform vec2 center = vec2(0.5, 0.42);

void fragment() {
	vec3 sum = texture(screen, SCREEN_UV).rgb;
	float w = power * 0.62;
	float s = 1.0;
	for (int i = 1; i <= 6; i++) {
		s *= 1.0 + 0.038 * (0.35 + 0.65 * power);
		vec2 uv = center + (SCREEN_UV - center) / s;
		sum += texture(screen, uv).rgb * w;
		w *= 0.68;
	}
	COLOR = vec4(min(sum, vec3(1.0)), 1.0);
}
