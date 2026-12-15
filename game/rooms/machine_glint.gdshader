shader_type canvas_item;
render_mode blend_add;
// Błysk przesuwający się po szklanej kuli automatu (game/rooms/present_machine.gd).
uniform float period = 5.5;
uniform float strength = 0.30;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float mask = smoothstep(1.0, 0.82, dot(p, p)) * smoothstep(1.0, 0.9, UV.y);
	float t = mod(TIME, period) / period * 3.2 - 1.0;
	float band = smoothstep(0.10, 0.0, abs(UV.x * 0.8 + UV.y * 0.6 - t));
	float soft = smoothstep(0.35, 0.0, abs(UV.x * 0.8 + UV.y * 0.6 - t)) * 0.25;
	COLOR = vec4(1.0, 0.92, 1.0, (band + soft) * mask * strength);
}
