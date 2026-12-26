extends CanvasLayer
## Plansza początku i końca rozdziału (wzór: plansza rozdziału z Danganronpy V3, w stylu Monster High).
## Ekran jak stary kineskop z zaokrąglonymi rogami; po lewej Frankie w różowo-fioletowym filtrze,
## przecięta u góry na wysokości twarzy; pływające półprzezroczyste kwadraty i skulette,
## migające paski zakłóceń, tytuł rozdziału wypisywany pionowo literka po literce.
##   start: na końcu świecący napis "CHAPTER 01" / "PROLOGUE", potem plansza znika i gra leci dalej.
##   end:   na środku wjeżdża świecące "END", ekran gaśnie do czerni, zostaje samo END i też gaśnie.
## Użycie: await ChapterSplash.new().play("Chapter 1", "First Bite, Last Sunrise", false) (robi to Hud.chapter_card).

signal finished

const SKULETTE := preload("res://art/ui/present_machine/skulette.png")
const FRANKIE := preload("res://art/sprites/FRA/FRA_00_neutral.png")
const PINK := Color("#ff2e8b")
const LILAC := Color("#e9ddff")
const END_MUSIC := "res://audio/music/1-03.-Chapter-B.mp3"        # koniec prologu
const CHAPTER_END_MUSIC := "res://audio/music/chapter_end.ogg"    # koniec rozdziałów

## Pełne tytuły rozdziałów do planszy END (sygnał "title Prologue|End" nie niesie tytułu).
const TITLES := {
	"Prologue": "Welcome to Your New Home!",
	"Chapter 1": "First Bite, Last Sunrise",
}

const DUOTONE := """
shader_type canvas_item;
uniform vec4 dark : source_color = vec4(0.10, 0.03, 0.16, 1.0);
uniform vec4 light : source_color = vec4(1.0, 0.55, 0.85, 1.0);
uniform float glitch = 0.0;
void fragment() {
	vec2 uv = UV;
	float band = floor(uv.y * 40.0 + floor(TIME * 9.0) * 7.0);
	float r = fract(sin(band * 12.9898) * 43758.5453);
	uv.x += (r > 0.86 ? (r - 0.93) * 0.12 : 0.0) * glitch;
	vec4 c = texture(TEXTURE, uv);
	float l = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	vec3 col = mix(dark.rgb, light.rgb, smoothstep(0.05, 0.95, l));
	col *= 0.88 + 0.12 * sin(SCREEN_UV.y * 900.0);
	COLOR = vec4(col, c.a * 0.92);
}
"""

const SCREEN := """
shader_type canvas_item;
// kineskop: zaokrąglone rogi, ciemny brzeg, ziarno i linie
uniform float dim = 0.0;
float rbox(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1920.0, 1080.0);
	float d = rbox(p, vec2(900.0, 500.0), 120.0);
	float edge = smoothstep(-90.0, 30.0, d);
	float n = fract(sin(dot(UV * 1000.0 + TIME, vec2(12.9898, 78.233))) * 43758.5453);
	float lines = 0.06 * step(0.5, fract(UV.y * 270.0));
	COLOR = vec4(0.0, 0.0, 0.0, clamp(edge + lines + (n - 0.5) * 0.08 + dim, 0.0, 1.0));
}
"""

var _t := 0.0
var _mode_end := false
var _title := ""
var _chapter := ""
var _typed := 0.0          # ile liter tytułu już widać
var _letters: Array = []   # wycięte literki tytułu: {ch, i, pos, rot, font, fs, paper, ink}
var _big_a := 0.0          # jasność napisu CHAPTER / END
var _big_glitch := 1.0
var _bg_a := 1.0           # tło (gaśnie na końcu planszy END)
var _tiles: Array = []     # [pozycja, rozmiar, prędkość, skulette?]
var _bars: Array = []
var _canvas: Control
var _frankie: TextureRect
var _screen: ColorRect
var _skip := false
var _sfx: AudioStreamPlayer


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_back)
	add_child(_canvas)
	_frankie = TextureRect.new()
	_frankie.texture = FRANKIE
	_frankie.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frankie.size = Vector2(756, 1344) * 2.1
	_frankie.position = Vector2(-60, -690)         # twarz ucięta u góry ekranu, jak w oryginale
	_frankie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = DUOTONE
	_frankie.material = m
	add_child(_frankie)
	var front := Control.new()
	front.set_anchors_preset(Control.PRESET_FULL_RECT)
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.draw.connect(_draw_front.bind(front))
	add_child(front)
	_screen = ColorRect.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SCREEN
	_screen.material = sm
	add_child(_screen)
	for i in 16:
		_tiles.append([Vector2(randf_range(560, 1880), randf_range(0, 1080)), randf_range(40, 95),
				randf_range(10, 34), i % 4 == 0])


func play(chapter: String, subtitle: String, end: bool) -> void:
	_mode_end = end
	_chapter = chapter
	_title = TITLES.get(chapter, subtitle) if end else subtitle
	# plansza trwa dokładnie tyle, co jej muzyka (start: dżingiel chapter_card, koniec: "Chapter B")
	var stream: AudioStream
	if end:
		stream = load(END_MUSIC if chapter == "Prologue" else CHAPTER_END_MUSIC)
		Hud.play_music(stream)
	else:
		stream = Sfx.stream_for("chapter_card")
		# w rozdziałach plansza startu jest cicha - zaraz po niej Daily Life gra chapter_start
		if chapter == "Prologue":
			_sfx = Sfx.play("chapter_card")
	var total := maxf(stream.get_length() if stream else 6.0, 6.0)
	var root: Control = _canvas
	root.modulate.a = 0.0
	_frankie.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(root, "modulate:a", 1.0, 0.5)
	tw.tween_property(_frankie, "modulate:a", 1.0, 0.9)
	tw.tween_property(_frankie, "position:x", -10.0, total).from(-60.0)
	_layout_letters()
	var type_time := clampf(total * 0.3, 1.2, 0.09 * _letters.size() + 0.4)
	tw.tween_method(func(v): _typed = v, 0.0, float(_letters.size()) + 0.5, type_time).set_delay(0.8)
	# wielki napis wchodzi z zakłóceniem ok. 1/3 utworu
	await _until(maxf(1.2 + type_time, total * 0.33))
	var big := create_tween().set_parallel()
	big.tween_method(func(v): _big_a = v, 0.0, 1.0, 0.35)
	big.tween_method(func(v): _big_glitch = v, 1.0, 0.0, 0.7)
	if _mode_end:
		# ekran gaśnie do czerni, zostaje samo END; END gaśnie razem z końcem muzyki
		await _until(total - 4.0)
		var out := create_tween().set_parallel()
		out.tween_method(func(v): _bg_a = v, 1.0, 0.0, 1.6)
		out.tween_property(_frankie, "modulate:a", 0.0, 1.4)
		await _until(total - 1.6)
		var gone := create_tween()
		gone.tween_method(func(v): _big_a = v, _big_a, 0.0, 1.5)
		await _until(total)
	else:
		await _until(total - 1.0)
		var out := create_tween().set_parallel()
		for n in [_canvas, _frankie, _screen]:
			out.tween_property(n, "modulate:a", 0.0, 0.9)
		await _until(total)
		_big_a = 0.0
	if _skip:
		if _mode_end:
			Hud.play_music(null, 0.6)
		elif _sfx:
			Sfx.fade_out(_sfx, stream, 0.4)
	finished.emit()
	queue_free()


## Czeka, aż od początku planszy minie t sekund (albo gracz ją pominie).
func _until(t: float) -> void:
	while _t < t and not _skip:
		await get_tree().process_frame


func _wait(t: float) -> void:
	var left := t
	while left > 0.0 and not _skip:
		await get_tree().process_frame
		left -= get_process_delta_time()


func _input(e: InputEvent) -> void:
	if _t > 1.0 and (e.is_action_pressed("ui_accept") or (e is InputEventMouseButton and e.pressed)):
		_skip = true
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_t += delta
	for tl in _tiles:
		tl[0].y -= tl[2] * delta
		if tl[0].y < -120:
			tl[0] = Vector2(randf_range(560, 1880), 1180)
	if randf() < 0.25:
		_bars.clear()
		for i in randi_range(0, 3):
			_bars.append([randf_range(0, 1080), randf_range(3, 26), randf_range(0.05, 0.22)])
	(_frankie.material as ShaderMaterial).set_shader_parameter("glitch", 1.0 if randf() < 0.15 else 0.2)
	_canvas.queue_redraw()
	for c in get_children():
		if c is Control and c != _canvas and c != _frankie and c != _screen:
			c.queue_redraw()


func _draw_back() -> void:
	var c := _canvas
	c.draw_rect(Rect2(0, 0, 1920, 1080), Color.BLACK)
	if _bg_a <= 0.0:
		return
	var a := _bg_a
	# fioletowe tło z różową poświatą po prawej
	for i in 18:
		var t := i / 17.0
		c.draw_rect(Rect2(0, i * 60, 1920, 61), Color(0.20 + 0.12 * t, 0.07 + 0.03 * t, 0.30 + 0.1 * t, a))
	c.draw_circle(Vector2(1300, 520), 520, Color(PINK, 0.10 * a))
	c.draw_circle(Vector2(1300, 520), 300, Color(PINK, 0.08 * a))
	# pływające kwadraty i skulette
	for tl in _tiles:
		var s: float = tl[1]
		var r := Rect2(tl[0] - Vector2(s, s) / 2.0, Vector2(s, s))
		if tl[3]:
			c.draw_texture_rect(SKULETTE, r.grow(10), false, Color(1, 0.75, 0.92, 0.22 * a))
		else:
			c.draw_rect(r, Color(1.0, 0.7, 0.92, 0.16 * a))
			c.draw_rect(r.grow(-6), Color(1, 1, 1, 0.10 * a), false, 2.0)


func _draw_front(c: Control) -> void:
	# paski zakłóceń
	if _bg_a > 0.0:
		for b in _bars:
			c.draw_rect(Rect2(0, b[0], 1920, b[1]), Color(1, 0.85, 0.95, b[2] * _bg_a))
	# tytuł z wyciętych literek (jak naklejki z gazet): każda na swojej karteczce, krzywo
	for L in _letters:
		var k := clampf((_typed - float(L.i)) * 5.0, 0.0, 1.0)
		if k <= 0.0:
			continue
		var pop := k * (1.0 + 0.25 * sin(k * PI))
		var a := maxf(_bg_a, 0.0)
		c.draw_set_transform(L.pos, L.rot, Vector2(pop, pop))
		var f: Font = L.font
		var fs: int = L.fs
		var sz := f.get_string_size(L.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var tile := Rect2(-sz.x / 2.0 - 10, -fs * 0.62, sz.x + 20, fs * 1.0)
		c.draw_rect(Rect2(tile.position + Vector2(5, 6), tile.size), Color(0, 0, 0, 0.45 * a))
		c.draw_rect(tile, Color(L.paper, a))
		c.draw_string(f, Vector2(-sz.x / 2.0, fs * 0.28), L.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(L.ink, a))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# wielki napis
	if _big_a <= 0.0:
		return
	var big := "END" if _mode_end else _chapter_label()
	var bf: Font = Fonts.DISPLAY
	var bfs := 150 if _mode_end else 120
	var w := bf.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs).x
	var pos := Vector2(960 - w / 2.0, 600) if _mode_end else Vector2(1400, 760)
	if not _mode_end:
		pos.x = clampf(pos.x, 1380.0, 1840.0 - w)
	var jit := Vector2(randf_range(-1, 1) * 30.0 * _big_glitch, 0)
	for g in [46, 30, 18]:
		c.draw_string_outline(bf, pos + jit, big, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs, g, Color(PINK, 0.12 * _big_a))
	if _big_glitch > 0.05:
		c.draw_string(bf, pos + jit + Vector2(-8, 0), big, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs, Color(0.3, 0.9, 1.0, 0.5 * _big_a * _big_glitch))
	c.draw_string_outline(bf, pos + jit, big, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs, 6, Color(PINK, _big_a))
	c.draw_string(bf, pos + jit, big, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs, Color(1, 0.92, 0.97, _big_a))
	c.draw_line(Vector2(pos.x - 40, pos.y + 34), Vector2(pos.x + w + 40, pos.y + 34), Color(PINK, 0.7 * _big_a), 3.0)


func _chapter_label() -> String:
	var parts := _chapter.split(" ")
	if parts.size() == 2 and parts[1].is_valid_int():
		return "%s %02d" % [parts[0].to_upper(), int(parts[1])]
	return _chapter.to_upper()


## Rozkład tytułu: słowa w krzywych linijkach (po ok. 11 znaków), cały blok przechylony,
## każda literka inna karteczka, krój i kolor (różowy / czarny / biały / błękitny jak argyle MH).
func _layout_letters() -> void:
	_letters.clear()
	var rows: Array[String] = []
	var cur := ""
	for word in _title.split(" ", false):
		if cur != "" and (cur + " " + word).length() > 11:
			rows.append(cur)
			cur = word
		else:
			cur = word if cur == "" else cur + " " + word
	if cur != "":
		rows.append(cur)
	var fonts: Array[Font] = [Fonts.NAME, Fonts.MARKER, Fonts.HEADER, Fonts.STAMP, Fonts.FASHION, Fonts.VARSITY]
	var papers := [[Color("#ff2e8b"), Color.WHITE], [Color("#14090f"), Color("#ff5fae")], [Color.WHITE, Color("#14090f")],
			[Color("#3fc1f0"), Color("#14090f")], [Color("#ffd1ea"), Color("#c2105f")], [Color("#14090f"), Color.WHITE]]
	var tilt := -0.14
	var cell := 56.0
	var line_h := 92.0
	var origin := Vector2(1500, 330 - (rows.size() - 1) * line_h / 2.0)
	var idx := 0
	for r in rows.size():
		var row: String = rows[r]
		var w := row.length() * cell
		for ci in row.length():
			var ch := row[ci]
			if ch == " ":
				continue
			var local := Vector2(-w / 2.0 + (ci + 0.5) * cell, r * line_h)
			var pos := origin + local.rotated(tilt) + Vector2(randf_range(-5, 5), randf_range(-8, 8))
			var p: Array = papers[randi() % papers.size()]
			_letters.append({"ch": ch, "i": idx, "pos": pos, "rot": tilt + randf_range(-0.28, 0.28),
					"font": fonts[randi() % fonts.size()], "fs": randi_range(54, 70), "paper": p[0], "ink": p[1]})
			idx += 1
