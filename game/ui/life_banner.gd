extends CanvasLayer
## Plansze faz rozdziału (jak w Danganronpie): DAILY LIFE po planszy rozdziału i DEADLY LIFE
## po znalezieniu ciała. Ten sam język co plansza rozdziału (game/ui/chapter_splash.gd):
## kineskop, Monstromi w duotonie po lewej, pływające skulette, paski zakłóceń, wycinane literki.
## Do tego pas w kratę argyle Monster High przez cały ekran, czarna wstęga z napisem i
## różowy szew pod spodem (Frankie szyje).
##   daily:  fiolet i róż; literki DAILY LIFE wskakują po kolei.
##   deadly: najpierw na chwilę DAILY LIFE, potem czerwony błysk i wstrząs: DAILY odpada,
##           wskakuje DEADLY, a cała plansza przechodzi w czerń i krwistą czerwień.
## Użycie: await LifeBanner.new().play("daily", "Chapter 1", "First Bite, Last Sunrise")
## (robi to Hud.life_banner; w dialogu [signal arg="life daily"] / [signal arg="life deadly"]).

signal finished

const CS := preload("res://game/ui/chapter_splash.gd")
const SKULETTE := preload("res://art/ui/present_machine/skulette.png")
## po lewej Monstromi: zadowolona w DAILY, groźna w DEADLY, a po przełączeniu szczerzy zęby
const MON_DAILY := preload("res://art/sprites/MON/MON_03_happy.png")
const MON_DEADLY := preload("res://art/sprites/MON/MON_08_threatening.png")
const MON_SCARY := preload("res://art/sprites/MON/MON_04_scary.png")
## Własna ilustracja rozdziału zamiast Monstromi (przycięta, powiększona, przy lewej krawędzi).
const CHAPTER_ART := {"Chapter 1": "res://art/ui/chapter_art/ch1.png"}
const ART_SCALE := 1.45
## dżingle: plansza trwa tyle, ile słychać muzykę (potem już tylko cichnie)
const MUSIC_DAILY := "res://audio/music/chapter_start.ogg"
const MUSIC_DEADLY := "res://audio/music/chapter_murder.ogg"
const FLIP_AT := 2.4             # DAILY -> DEADLY na mocnym uderzeniu w chapter_murder
const PINK := Color("#ff2e8b")
const BLUE := Color("#3fc1f0")
const INK := Color("#14090f")
const BLOOD := Color("#c4102e")
const RIBBON_Y := 600.0          # środek wstęgi z napisem
const TILT := -0.07              # pochylenie wstęgi i napisu

var _deadly := false
var _chapter := ""
var _title := ""
var _t := 0.0
var _red := 0.0                  # 0 = paleta daily, 1 = paleta deadly
var _flash := 0.0
var _shake := 0.0
var _typed := 0.0                # ile liter tytułu rozdziału już widać
var _ribbon := 0.0               # rozwinięcie wstęgi 0..1
var _stitch := 0.0               # ile szwu już przeszyte 0..1
var _argyle_x := 0.0
var _letters: Array = []         # {ch, pos, rot, font, fs, paper, ink, t0, word, fall_v, fall_r, off}
var _tiles: Array = []
var _bars: Array = []
var _drips: Array = []           # krople spływające z górnej krawędzi w DEADLY
var _skip := false
var _canvas: Control
var _front: Control
var _frankie: TextureRect
var _art_y := 90.0
var _custom_art := false
var _title_tiles: Array = []      # literki tytułu rozdziału: {ch, font, paper, ink, rot, dy}
var _screen: ColorRect


func _ready() -> void:
	layer = 121
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_back)
	add_child(_canvas)
	_frankie = TextureRect.new()
	_frankie.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frankie.size = Vector2(1536, 2752) * 0.40
	_frankie.position = Vector2(40, 90)
	_frankie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = CS.DUOTONE
	_frankie.material = m
	add_child(_frankie)
	_front = Control.new()
	_front.set_anchors_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	_screen = ColorRect.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = CS.SCREEN
	_screen.material = sm
	add_child(_screen)
	for i in 14:
		_tiles.append([Vector2(randf_range(600, 1880), randf_range(0, 1080)), randf_range(36, 86),
				randf_range(12, 36), false])


func play(kind: String, chapter: String, title: String) -> void:
	_deadly = kind == "deadly"
	_chapter = chapter
	_title = title if title != "" else String(CS.TITLES.get(chapter, ""))
	_frankie.texture = MON_DEADLY if _deadly else MON_DAILY
	if CHAPTER_ART.has(chapter):
		var art: Texture2D = load(CHAPTER_ART[chapter])
		_frankie.texture = art
		_frankie.size = art.get_size() * ART_SCALE
		_art_y = 0.0                   # górna krawędź ekranu tuż nad uszami Monstromi
		_custom_art = true
	_build_title_tiles()
	_set_palette(0.0)
	# tylko dżingiel, żadnych innych dźwięków
	var stream: AudioStream = load(MUSIC_DEADLY if _deadly else MUSIC_DAILY)
	Hud.play_music(stream)
	var total := 7.6
	_canvas.modulate.a = 0.0
	_frankie.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_canvas, "modulate:a", 1.0, 0.35)
	tw.tween_property(_frankie, "modulate:a", 1.0, 0.6)
	tw.tween_property(_frankie, "position:x", 0.0 if _custom_art else 60.0, total).from(-120.0 if _custom_art else -60.0)
	tw.tween_method(func(v): _ribbon = v, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.25)
	tw.tween_method(func(v): _typed = v, 0.0, float(_title.length()) + 0.5, 0.9).set_delay(0.4)
	_layout_word("DAILY", 0, 0.55)
	_layout_word("LIFE", 1, 0.55 + 5 * 0.09 + 0.12)
	var stitch_at := 0.55 + 9 * 0.09 + 0.2
	tw.tween_method(func(v): _stitch = v, 0.0, 1.0, 0.7).set_delay(stitch_at)
	if _deadly:
		await _until(FLIP_AT - 0.25)
		_turn_deadly()
	await _until(total - 0.7)
	var out := create_tween().set_parallel()
	for n in [_canvas, _frankie, _front, _screen]:
		out.tween_property(n, "modulate:a", 0.0, 0.6)
	await _until(total)
	if _skip:
		Hud.play_music(null, 0.5)
	finished.emit()
	queue_free()


## DAILY odpada, wskakuje DEADLY: błysk, wstrząs, zmiana barw.
func _turn_deadly() -> void:
	if not _custom_art:
		_frankie.texture = MON_SCARY
	_flash = 1.0
	_shake = 1.0
	for L in _letters:
		if L.word == 0:
			L.fall_v = Vector2(randf_range(-260, 260), randf_range(-520, -260))
			L.fall_r = randf_range(-6, 6)
	var tw := create_tween().set_parallel()
	tw.tween_method(_set_palette, 0.0, 1.0, 0.5)
	tw.tween_method(func(v): _flash = v, 1.0, 0.0, 0.6)
	tw.tween_method(func(v): _shake = v, 1.0, 0.0, 0.8)
	var t0 := _t + 0.25
	_layout_word("DEADLY", 2, t0)
	for i in 10:
		_drips.append([randf_range(560, 1880), randf_range(0.0, 1.2), randf_range(60, 200), randf_range(10, 22)])


func _set_palette(v: float) -> void:
	_red = v
	var mat := _frankie.material as ShaderMaterial
	mat.set_shader_parameter("dark", Color(0.10, 0.03, 0.16).lerp(Color(0.10, 0.0, 0.02), v))
	mat.set_shader_parameter("light", Color(1.0, 0.55, 0.85).lerp(Color(1.0, 0.25, 0.3), v))


## Litery słowa jako wycięte karteczki wzdłuż wstęgi. word: 0 = DAILY, 1 = LIFE, 2 = DEADLY.
func _layout_word(word_text: String, word: int, t0: float) -> void:
	var fonts: Array[Font] = [Fonts.FASHION]       # jedna, czytelna czcionka
	var cell := 104.0
	# DAILY/DEADLY kończy się przed spacją, LIFE stoi zawsze w tym samym miejscu
	var life_x := 1395.0
	var x0: float
	if word == 1:
		x0 = life_x
	else:
		x0 = life_x - 60.0 - word_text.length() * cell
	for i in word_text.length():
		var local := Vector2(x0 + (i + 0.5) * cell - 1180.0, 0)
		var pos := Vector2(1180, RIBBON_Y) + local.rotated(TILT) + Vector2(randf_range(-4, 4), randf_range(-10, 10))
		var paper: Color
		var ink: Color
		if word == 2:
			var pick := [[BLOOD, Color.WHITE], [INK, Color("#ff3b4f")], [Color.WHITE, BLOOD]]
			var p: Array = pick[randi() % pick.size()]
			paper = p[0]
			ink = p[1]
		else:
			var pick := [[PINK, Color.WHITE], [INK, Color("#ff5fae")], [Color.WHITE, INK], [BLUE, INK], [Color("#ffd1ea"), Color("#c2105f")]]
			var p: Array = pick[randi() % pick.size()]
			paper = p[0]
			ink = p[1]
		_letters.append({"ch": word_text[i], "pos": pos, "rot": TILT + randf_range(-0.2, 0.2),
				"font": fonts[randi() % fonts.size()], "fs": 112, "paper": paper,
				"ink": ink, "t0": t0 + i * 0.09, "word": word, "fall_v": Vector2.ZERO, "fall_r": 0.0,
				"off": Vector2.ZERO, "spin": 0.0})


func _until(t: float) -> void:
	while _t < t and not _skip:
		await get_tree().process_frame


func _input(e: InputEvent) -> void:
	if _t > 0.8 and (e.is_action_pressed("ui_accept") or (e is InputEventMouseButton and e.pressed)):
		_skip = true
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_t += delta
	_argyle_x += delta * (18.0 if _red < 0.5 else 8.0)
	for tl in _tiles:
		tl[0].y -= tl[2] * delta * (1.0 - 1.6 * _red)        # w DEADLY skulette opadają
		if tl[0].y < -120:
			tl[0] = Vector2(randf_range(600, 1880), 1180)
		elif tl[0].y > 1200:
			tl[0] = Vector2(randf_range(600, 1880), -100)
	for L in _letters:
		if L.fall_v != Vector2.ZERO:
			L.fall_v.y += 1500.0 * delta
			L.off += L.fall_v * delta
			L.spin += L.fall_r * delta
	for d in _drips:
		d[1] += delta
	if randf() < 0.25:
		_bars.clear()
		for i in randi_range(0, 2 + int(_red * 3)):
			_bars.append([randf_range(0, 1080), randf_range(3, 26), randf_range(0.05, 0.22)])
	(_frankie.material as ShaderMaterial).set_shader_parameter("glitch", 1.0 if randf() < 0.12 + 0.2 * _shake else 0.2)
	var sh := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 26.0 * _shake
	_canvas.position = sh * 0.4
	_front.position = sh
	_frankie.position.y = _art_y + sh.y
	_canvas.queue_redraw()
	_front.queue_redraw()


func _mix(a: Color, b: Color) -> Color:
	return a.lerp(b, _red)


func _draw_back() -> void:
	var c := _canvas
	c.draw_rect(Rect2(-40, -40, 2000, 1160), Color.BLACK)
	for i in 18:
		var t := i / 17.0
		var daily := Color(0.20 + 0.12 * t, 0.07 + 0.03 * t, 0.30 + 0.1 * t)
		var deadly := Color(0.10 + 0.14 * t, 0.0, 0.02 + 0.02 * t)
		c.draw_rect(Rect2(-40, i * 60 - 20, 2000, 62), _mix(daily, deadly))
	c.draw_circle(Vector2(1250, 560), 560, Color(_mix(PINK, BLOOD), 0.10))
	c.draw_circle(Vector2(1250, 560), 320, Color(_mix(PINK, BLOOD), 0.08))
	# pas argyle Monster High pod wstęgą
	_draw_argyle(c)
	for tl in _tiles:
		var s: float = tl[1]
		var r := Rect2(tl[0] - Vector2(s, s) / 2.0, Vector2(s, s))
		if tl[3]:
			c.draw_texture_rect(SKULETTE, r.grow(10), false, Color(_mix(Color(1, 0.75, 0.92), Color(1, 0.3, 0.35)), 0.24))
		else:
			c.draw_rect(r, Color(_mix(Color(1.0, 0.7, 0.92), Color(0.9, 0.15, 0.2)), 0.15))
			c.draw_rect(r.grow(-6), Color(1, 1, 1, 0.10), false, 2.0)


func _draw_argyle(c: Control) -> void:
	var h := 300.0 * _ribbon
	if h <= 1.0:
		return
	c.draw_set_transform(Vector2(1180, RIBBON_Y), TILT, Vector2.ONE)
	var cols := [_mix(PINK, BLOOD), _mix(INK, Color(0.05, 0, 0)), _mix(BLUE, Color(0.35, 0.02, 0.06)), _mix(INK, Color(0.05, 0, 0))]
	var dw := 120.0
	var dh := 150.0
	var x := -1400.0 - fmod(_argyle_x, dw * 4.0)
	var i := 0
	while x < 1400.0:
		var col: Color = cols[i % 4]
		for row in [-1, 0, 1]:
			var cy: float = row * dh
			if absf(cy) > h:
				continue
			var cx := x + (dw / 2.0 if row != 0 else 0.0)
			var pts := PackedVector2Array([Vector2(cx, cy - dh / 2), Vector2(cx + dw / 2, cy), Vector2(cx, cy + dh / 2), Vector2(cx - dw / 2, cy)])
			c.draw_colored_polygon(pts, Color(col, 0.85))
		x += dw
		i += 1
	# białe brzegi pasa
	c.draw_rect(Rect2(-1500, -h - 4, 3000, 8), Color(1, 1, 1, 0.75))
	c.draw_rect(Rect2(-1500, h - 4, 3000, 8), Color(1, 1, 1, 0.75))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_front() -> void:
	var c := _front
	# czerwone krople spływające z góry (DEADLY)
	for d in _drips:
		var k := clampf((d[1] - 0.0) / 1.2, 0.0, 1.0)
		var len: float = d[2] * k
		c.draw_rect(Rect2(d[0] - d[3] / 2.0, 0, d[3], len), Color(BLOOD, 0.85))
		c.draw_circle(Vector2(d[0], len), d[3] * 0.75, Color(BLOOD, 0.85))
	# paski zakłóceń
	for b in _bars:
		c.draw_rect(Rect2(0, b[0], 1920, b[1]), Color(_mix(Color(1, 0.85, 0.95), Color(1, 0.4, 0.4)), b[2]))
	# czarna wstęga pod napisem
	c.draw_set_transform(Vector2(1180, RIBBON_Y), TILT, Vector2.ONE)
	var rw := 1500.0 * _ribbon
	if rw > 1.0:
		var r := Rect2(-rw / 2.0, -92, rw, 184)
		c.draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.5))
		c.draw_rect(r, INK)
		c.draw_rect(r.grow(-10), Color(_mix(PINK, BLOOD), 0.9), false, 4.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# mały nagłówek: CHAPTER 01 i tytuł rozdziału
	var head := _chapter_label()
	var hp := Vector2(930, 330)
	c.draw_set_transform(hp, TILT, Vector2.ONE)
	var a := clampf(_t * 3.0, 0.0, 1.0)
	c.draw_string_outline(Fonts.DISPLAY, Vector2.ZERO, head, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, 10, Color(INK, a))
	c.draw_string(Fonts.DISPLAY, Vector2.ZERO, head, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(_mix(Color("#ffd1ea"), Color("#ffb3b3")), a))
	# tytuł rozdziału: wycinane literki jak dawniej DAILY LIFE, pojawiają się po kolei
	var tx := 4.0
	for i in mini(int(_typed), _title_tiles.size()):
		var T: Dictionary = _title_tiles[i]
		var fs := 42
		if T.ch == " ":
			tx += 18.0
			continue
		var f: Font = T.font
		var sz := f.get_string_size(T.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var w := sz.x + 12.0
		c.draw_set_transform(hp + Vector2(tx + w / 2.0, 66 + T.dy).rotated(TILT) - Vector2(0, 0), TILT + T.rot, Vector2.ONE)
		var tile := Rect2(-w / 2.0, -fs * 0.62, w, fs * 1.0)
		c.draw_rect(Rect2(tile.position + Vector2(4, 5), tile.size), Color(0, 0, 0, 0.5 * a))
		var paper: Color = T.paper
		var ink: Color = T.ink
		if _red > 0.0:
			paper = paper.lerp(Color(paper.v * 0.85, paper.v * 0.12, paper.v * 0.2), _red * 0.8)
			ink = ink.lerp(Color(ink.v, ink.v * 0.3, ink.v * 0.35), _red * 0.6)
		c.draw_rect(tile, Color(paper, a))
		c.draw_string(f, Vector2(-sz.x / 2.0, fs * 0.28), T.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(ink, a))
		tx += w + 2.0
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# literki DAILY / LIFE / DEADLY
	for L in _letters:
		var k := clampf((_t - float(L.t0)) * 7.0, 0.0, 1.0)
		if k <= 0.0:
			continue
		if L.off.y > 1400.0:
			continue
		var pop := k * (1.0 + 0.35 * sin(k * PI))
		c.draw_set_transform(L.pos + L.off, L.rot + L.spin, Vector2(pop, pop))
		var f: Font = L.font
		var fs: int = L.fs
		var sz := f.get_string_size(L.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var tile := Rect2(-sz.x / 2.0 - 12, -fs * 0.62, sz.x + 24, fs * 1.0)
		c.draw_rect(Rect2(tile.position + Vector2(6, 8), tile.size), Color(0, 0, 0, 0.5))
		var paper: Color = L.paper
		var ink: Color = L.ink
		if L.word == 1 and _red > 0.0:      # LIFE też przechodzi w czerwień
			paper = paper.lerp(Color(paper.v * 0.85, paper.v * 0.12, paper.v * 0.2), _red * 0.8)
			ink = ink.lerp(Color(ink.v, ink.v * 0.3, ink.v * 0.35), _red * 0.6)
		c.draw_rect(tile, paper)
		c.draw_rect(tile, Color(1, 1, 1, 0.5), false, 2.0)
		c.draw_string(f, Vector2(-sz.x / 2.0, fs * 0.28), L.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# błysk
	if _flash > 0.0:
		c.draw_rect(Rect2(-40, -40, 2000, 1160), Color(1, 0.85, 0.85, _flash * 0.55))


func _build_title_tiles() -> void:
	var fonts: Array[Font] = [Fonts.CREEPY]         # Creepster
	var pick := [[PINK, Color.WHITE], [INK, Color("#ff5fae")], [Color.WHITE, INK], [BLUE, INK], [Color("#ffd1ea"), Color("#c2105f")]]
	_title_tiles.clear()
	for ch in _title:
		var p: Array = pick[randi() % pick.size()]
		_title_tiles.append({"ch": ch, "font": fonts[randi() % fonts.size()], "paper": p[0], "ink": p[1],
				"rot": randf_range(-0.12, 0.12), "dy": randf_range(-5, 5)})


func _chapter_label() -> String:
	var parts := _chapter.split(" ")
	if parts.size() == 2 and parts[1].is_valid_int():
		return "%s %02d" % [parts[0].to_upper(), int(parts[1])]
	return _chapter.to_upper()
