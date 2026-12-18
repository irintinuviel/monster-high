// Światło w anagramie (game/ui/trial_anagram.gd): ukośny snop jadący przez ekran albo rosnące koło.
uniform vec2 beam = vec2(-9999.0, 1.0);      // x czoła snopa w połowie ekranu, kierunek jazdy (1 albo -1)
uniform vec3 disc = vec3(960.0, 540.0, 0.0); // środek i promień koła
uniform float power : hint_range(0.0, 1.0) = 1.0;

float light_at(vec2 p) {
	float d = (p.x + (p.y - 540.0) * 0.2 - beam.x) * beam.y;
	float b = smoothstep(50.0, -50.0, d) * smoothstep(-640.0, -230.0, d);
	float c = disc.z > 1.0 ? smoothstep(disc.z, disc.z - 5.0, distance(p, disc.xy)) : 0.0;
	return max(b, c) * power;
}
