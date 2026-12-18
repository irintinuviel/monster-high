shader_type canvas_item;
// Frankie w tle anagramu: sama sylwetka z poświatą, a w świetle widać rysy.
#include "res://game/ui/anagram_light.gdshaderinc"

uniform vec4 rim : source_color = vec4(0.13, 0.72, 1.0, 1.0);
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float near = 0.0;
	for (int i = 0; i < 12; i++) {
		float t = 6.2831853 * float(i) / 12.0;
		near = max(near, texture(TEXTURE, UV + vec2(cos(t), sin(t)) * TEXTURE_PIXEL_SIZE * 7.0).a);
		near = max(near, texture(TEXTURE, UV + vec2(cos(t), sin(t)) * TEXTURE_PIXEL_SIZE * 3.5).a * 1.4);
	}
	float l = light_at(at);
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 lit = mix(vec3(0.2, 0.05, 0.5), vec3(0.72, 0.6, 1.0), g);
	vec3 body = mix(vec3(0.03, 0.01, 0.085), lit, l);
	float halo = clamp(near, 0.0, 1.4) / 1.4 * 0.75;
	COLOR = vec4(mix(rim.rgb, body, c.a), max(c.a * 0.93, halo) * COLOR.a);
}
