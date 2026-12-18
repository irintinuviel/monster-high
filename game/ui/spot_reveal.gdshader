shader_type canvas_item;
// Spot selection: zdjęcie miejsca wyłania się od środka z fioletowej mgły (game/ui/trial_spot.gd).

uniform float p : hint_range(0.0, 1.0) = 0.0;      // 0 = sama mgła, 1 = czyste zdjęcie
uniform vec4 fog : source_color = vec4(0.36, 0.1, 0.62, 1.0);
uniform vec4 fog_light : source_color = vec4(0.62, 0.2, 0.75, 1.0);

float hash(vec2 v) {
	return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 v) {
	vec2 i = floor(v);
	vec2 f = smoothstep(0.0, 1.0, fract(v));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 col = texture(TEXTURE, UV).rgb;
	float n = noise(UV * vec2(4.0, 3.0) + TIME * 0.35) * 0.65 + noise(UV * vec2(9.0, 7.0) - TIME * 0.5) * 0.35;
	vec3 mist = mix(fog.rgb, fog_light.rgb, n);
	float d = length((UV - 0.5) * vec2(1.25, 1.0)) + (n - 0.5) * 0.25;
	float clear = smoothstep(0.0, 0.45, p * 1.35 - d);
	// obraz najpierw prześwituje zabarwiony mgłą, dopiero na końcu wracają pełne kolory
	vec3 tinted = mix(mist, col * vec3(0.8, 0.7, 1.1), 0.55);
	COLOR = vec4(mix(mist, mix(tinted, col, smoothstep(0.55, 1.0, p)), clear), COLOR.a);
}
