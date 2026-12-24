shader_type canvas_item;
// Plan piętra: podświetla pokój pod kursorem i pulsuje pokojem, w którym jest gracz.
// ids: jeden piksel na komórkę planu = numer pokoju (0 tło, 1 korytarz, 2+ pokoje).

uniform sampler2D ids : filter_nearest;
uniform int hovered = -1;
uniform int hovered2 = -1;          // druga część tego samego miejsca (np. korytarz akademika)
uniform bool hover_ok = true;
uniform int current = -1;
uniform int current2 = -1;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	int id = int(round(texture(ids, UV).r * 255.0));
	if (id > 0 && (id == current || id == current2)) {
		float p = 0.5 + 0.5 * sin(TIME * 4.0);
		c.rgb = mix(c.rgb, vec3(1.0, 0.36, 0.68), 0.30 + 0.22 * p);
	}
	if (id > 0 && (id == hovered || id == hovered2)) {
		// pokoje się rozjaśniają, jasne korytarze barwią na liliowo (inaczej nie byłoby widać)
		bool pale = dot(c.rgb, vec3(0.333)) > 0.85;
		vec3 hi = pale ? vec3(0.72, 0.5, 1.0) : vec3(1.0, 0.93, 1.0);
		c.rgb = hover_ok ? mix(c.rgb, hi, pale ? 0.6 : 0.45) : mix(c.rgb, vec3(0.55, 0.5, 0.6), 0.55);
	}
	COLOR = c * COLOR;               // COLOR niesie przezroczystość mapy (modulate)
}
