shader_type canvas_item;
// Osadza wyciętą postać w oświetleniu pokoju:
//  - kolor światła pokoju (tint),
//  - przyciemnienie ku stopom (podłoga nie odbija tyle światła co góra),
//  - „mgła” w kolorze pomieszczenia dla postaci stojących dalej (depth = 0).
// Parametry ustawia cast.gd (grupa „Światło i głębia” w inspektorze).

uniform vec4 tint : source_color = vec4(0.88, 0.85, 0.98, 1.0);
uniform float floor_shade = 0.28;
uniform vec4 haze_color : source_color = vec4(0.30, 0.26, 0.48, 1.0);
uniform float haze = 0.22;
uniform float depth = 1.0; // 0 = najdalej, 1 = najbliżej

// COLOR w fragment() zawiera już kolor tekstury, więc modulate (podświetlenie,
// błysk przy strzale) bierzemy osobno z vertex().
varying vec4 modulate_color;

void vertex() {
	modulate_color = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 col = c.rgb * tint.rgb;
	col *= 1.0 - smoothstep(0.55, 1.0, UV.y) * floor_shade;
	float far = 1.0 - depth;
	col = mix(col, haze_color.rgb, far * haze);
	col *= 1.0 - far * 0.12;
	COLOR = vec4(col, c.a) * modulate_color;
}
