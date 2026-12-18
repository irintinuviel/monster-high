shader_type canvas_item;
// Alarm po strzale w słaby punkt: sala w jaskrawej zieleni, poziome pasy wsuwają się z boków.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float k = 0.0;           // 0..1 wejście

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float l = pow(clamp(dot(c, vec3(0.35, 0.45, 0.2)) * 2.0, 0.0, 1.0), 0.75);
	vec3 green = mix(vec3(0.0, 0.11, 0.09), vec3(0.2, 0.78, 0.36), smoothstep(0.0, 0.6, l));
	green = mix(green, vec3(0.86, 1.0, 0.72), smoothstep(0.55, 1.0, l));
	float row = UV.y * 11.0;
	float odd = mod(floor(row), 2.0);
	float in_x = mix(UV.x, 1.0 - UV.x, odd);
	float on = step(in_x, k * 1.15);
	float band = smoothstep(0.0, 0.06, fract(row)) * smoothstep(0.62, 0.56, fract(row));
	green *= mix(1.0, 0.62, band);
	green *= 0.93 + 0.07 * step(0.5, fract(UV.y * 180.0));       // linie monitora
	COLOR = vec4(mix(c, green, on), 1.0);
}
