shader_type canvas_item;
// Odkryte naszywki z literami: widać tylko to, co jest w świetle.
#include "res://game/ui/anagram_light.gdshaderinc"

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR.a *= light_at(at);
}
