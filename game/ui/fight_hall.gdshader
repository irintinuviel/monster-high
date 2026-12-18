shader_type canvas_item;
// Korytarz walki z culpritem (game/ui/trial_fight.gd): promień z kamery trafia w ścianę, posadzkę,
// strop albo ścianę na końcu. Grafika: tools/fight_art.py.

uniform sampler2D wall_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D floor_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 vanish = vec2(0.5, 0.44);    // punkt zbiegu (kołysanie kamery)
uniform float scroll = 0.0;               // jak daleko zaszliśmy
uniform float end_z = 40.0;               // odległość ściany na końcu
uniform float beat = 0.0;                 // błysk w rytm 0..1
uniform float charge = 0.0;               // OVERCHARGE 0..1
uniform float light = 0.8;

const float HALF_W = 1.75;
const float UP = 1.0;
const float DOWN = 0.95;

void fragment() {
	vec2 p = (UV - vanish) * vec2(1.7778, 1.0) * 1.35;
	float tx = HALF_W / max(abs(p.x), 1e-4);
	float ty = (p.y < 0.0 ? UP : DOWN) / max(abs(p.y), 1e-4);
	float z = min(min(tx, ty), end_z);
	vec3 col;
	float lod = log2(max(z, 0.4)) + 0.4;
	if (z >= end_z) {
		vec2 q = p * end_z;
		col = textureLod(wall_tex, vec2(q.x / 1.17 + 0.5, (q.y + UP) / (UP + DOWN)), lod).rgb;
	} else if (tx < ty) {
		col = textureLod(wall_tex, vec2((z + scroll) / 1.2, (p.y * z + UP) / (UP + DOWN)), lod).rgb * 0.86;
	} else if (p.y > 0.0) {
		vec2 q = vec2(p.x * z, z + scroll);
		col = textureLod(floor_tex, q * 0.8, lod).rgb;
		float win = abs(fract((z + scroll) / 1.2) - 0.5);      // odblask okien na posadzce
		col += vec3(0.75, 0.2, 0.55) * smoothstep(0.3, 0.0, win) * smoothstep(0.5, 1.75, abs(q.x)) * 0.45;
	} else {
		vec2 q = vec2(p.x * z, z + scroll);
		float f = fract(q.y / 1.2);
		float rib = 1.0 - smoothstep(0.05, 0.09, min(f, 1.0 - f));
		col = mix(vec3(0.09, 0.03, 0.14), vec3(0.3, 0.12, 0.4), rib) * (0.55 + 0.3 * abs(q.x));
	}
	col *= exp(-max(z - 1.4, 0.0) * 0.21) * light * (1.0 + beat * 0.16);
	vec2 c = UV - 0.5;
	col *= 1.0 - dot(c, c) * 0.75;
	// OVERCHARGE: prąd świeci od boków ekranu
	float side = smoothstep(0.22, 0.56, abs(c.x));
	col += charge * side * mix(vec3(0.2, 0.95, 1.0), vec3(1.0, 0.95, 0.35), 0.5 + 0.5 * sin(TIME * 5.0 + UV.y * 3.0)) * (0.5 + 0.2 * beat);
	COLOR = vec4(col, 1.0);
}
