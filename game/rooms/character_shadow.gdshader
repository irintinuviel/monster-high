shader_type canvas_item;
// Rzucony cień postaci na podłogę: rozmyta, ciemna sylwetka (sprite jest
// spłaszczony i odwrócony w npc.gd). Najmocniejszy przy stopach, zanika ku głowie.

uniform float opacity = 0.38;
uniform float blur_px = 7.0;
uniform vec4 shadow_color : source_color = vec4(0.06, 0.02, 0.10, 1.0);

varying vec4 modulate_color;

void vertex() {
	modulate_color = COLOR;
}

void fragment() {
	float a = 0.0;
	for (int i = -2; i <= 2; i++) {
		for (int j = -2; j <= 2; j++) {
			a += texture(TEXTURE, UV + vec2(float(i), float(j)) * TEXTURE_PIXEL_SIZE * blur_px).a;
		}
	}
	a /= 25.0;
	float fade = smoothstep(0.15, 1.0, UV.y);
	COLOR = vec4(shadow_color.rgb, a * opacity * fade * modulate_color.a);
}
