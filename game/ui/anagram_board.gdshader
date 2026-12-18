shader_type canvas_item;
// Tło anagramu: ciemna krata, jaśniejsza w świetle; w skupieniu fioletowe pasy.
#include "res://game/ui/anagram_light.gdshaderinc"

uniform float focus : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * vec2(1920.0, 1080.0);
	float l = light_at(p);
	vec3 col = mix(vec3(0.085, 0.03, 0.22), vec3(0.42, 0.16, 0.86), l);
	// krata: szerokie pasy i cienkie nitki
	vec2 w = step(fract(p / 96.0), vec2(0.36));
	vec2 n = step(fract((p + 30.0) / 96.0), vec2(0.04));
	float k = mix(0.5, 1.0, l);
	col += (w.x * vec3(0.09, 0.02, 0.1) + w.y * vec3(0.0, 0.05, 0.11)) * k;
	col += (n.x * vec3(0.2, 0.04, 0.16) + n.y * vec3(0.02, 0.14, 0.2)) * k;
	// skupienie
	float s = 0.5 + 0.5 * sin(p.y * 0.09 - TIME * 3.0);
	col = mix(col, mix(vec3(0.3, 0.05, 0.42), vec3(0.5, 0.12, 0.62), s * 0.7), focus * 0.75);
	// przyciemnione brzegi
	vec2 e = min(p, vec2(1920.0, 1080.0) - p);
	col *= smoothstep(-40.0, 130.0, min(e.x, e.y)) * 0.75 + 0.25;
	COLOR = vec4(col, COLOR.a);
}
