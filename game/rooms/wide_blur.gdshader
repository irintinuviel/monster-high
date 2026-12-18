shader_type canvas_item;
// Przejście "trial wide" (game/rooms/trial_hall.gd): sala wyłania się z czerni i łapie ostrość.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float radius = 0.0;      // promień rozmycia w px przy ekranie o wysokości 1080
uniform float light = 1.0;       // 0 = czerń, 1 = normalna jasność

void fragment() {
	vec2 px = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0) / 1080.0 * radius;
	float lod = clamp(log2(max(radius, 1.0) * 0.3), 0.0, 3.0);
	vec3 sum = vec3(0.0);
	float total = 0.0;
	for (int i = 0; i < 40; i++) {
		float r = sqrt(float(i) / 40.0);
		float a = float(i) * 2.39996;
		float w = exp(-1.4 * r * r);
		sum += textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a)) * r * px, lod).rgb * w;
		total += w;
	}
	COLOR = vec4(sum / total * light, 1.0);
}
