extends Control
## Plansza "Who's left?" (jak w Danganronpie): u góry rozdział i jego tytuł, w środku pas
## z czarnymi sylwetkami wszystkich uczniów w całej postaci (pełne sprite'y) - zmarli różowi,
## na dole "Surviving Students" i liczba. Kto odpadł wcześniej (GameState.trial_absent), jest od razu
## różowy; wymienieni w play() zmieniają kolor teraz, po kolei, a liczba spada.
## play() czeka na kliknięcie / Enter. W osi czasu:  [signal arg="whos_left Lagoona Draculaura"]
## Rozdział i tytuł: z ostatniej planszy rozdziału ([signal arg="title Chapter 1|First Bite, Last Sunrise"]).

const SPRITES := "res://art/sprites/"
const BAND := preload("res://art/ui/free_time/band.png")
## środek band.png bez gradientu i bez uciętych motywów - kafelkuje się w pionie bez szwu
const PATTERN := preload("res://art/ui/whos_left_pattern.png")
const CARDS := preload("res://game/data/report_cards.gd")
## imię -> folder z pełnymi sprite'ami (art/sprites/<KOD>/<KOD>_00_neutral.png)
const CODES := {"Abbey": "ABB", "Clawd": "CWD", "Clawdeen": "CLD", "Cleo": "CLE", "Deuce": "DEU",
		"Draculaura": "DRA", "Frankie": "FRA", "Ghoulia": "GHO", "Heath": "HEA", "Jackson": "JAC",
		"Lagoona": "LAG", "Operetta": "OPE", "Rochelle": "ROC", "Scarah": "SCA", "Spectra": "SPE",
		"Toralei": "TOR"}
const ROSTER := ["Abbey", "Clawd", "Clawdeen", "Cleo", "Deuce", "Draculaura", "Frankie", "Ghoulia",
		"Heath", "Jackson", "Lagoona", "Operetta", "Rochelle", "Scarah", "Spectra", "Toralei"]
const PINK := Color("#ff2e8b")
const INK := Color("#1d1024")
const ALIVE := Color.BLACK
const BAND_TOP := 330.0
const BAND_H := 400.0
const FIG_BASE := 712.0
const OVERLAP := 0.08      # o ile sąsiednie sylwetki na siebie nachodzą (część szerokości)

signal _closed

var _figs := {}          # imię -> TextureRect (sylwetka)
var _chapter: Label
var _subtitle: Label
var _caption: Label
var _count: Label
var _hint: Label
var _band: Control
var _bg: Control
var _t := 0.0
var _can_close := false
var _left := 0
var _shader: Shader


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_shader = Shader.new()
	_shader.code = """shader_type canvas_item;
uniform vec4 fill : source_color = vec4(0.08, 0.04, 0.11, 1.0);
void fragment() { COLOR = vec4(fill.rgb, texture(TEXTURE, UV).a * fill.a); }"""
	# tło: ciemny fiolet ze wzorem z planszy FREE TIME (czaszki, nietoperze, serca) i winietą
	_bg = Control.new()
	_bg.size = size
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.draw.connect(_draw_bg)
	add_child(_bg)
	# pas z sylwetkami: jasny lawendowy środek, u góry i u dołu pasek argyle
	_band = Control.new()
	_band.position = Vector2(0, BAND_TOP)
	_band.size = Vector2(1920, BAND_H)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.draw.connect(_draw_band)
	add_child(_band)
	_chapter = _label("", Fonts.NAME, 120, Color.WHITE, 18)
	_chapter.position = Vector2(0, 40)
	_chapter.size = Vector2(1920, 150)
	add_child(_chapter)
	_subtitle = _label("", Fonts.HEADER, 62, Color("#ffd1e8"), 12)
	_subtitle.position = Vector2(0, 190)
	_subtitle.size = Vector2(1920, 90)
	add_child(_subtitle)
	_caption = _label("Surviving Students:", Fonts.HEADER, 52, Color.WHITE, 10)
	_caption.position = Vector2(0, 765)
	_caption.size = Vector2(1920, 70)
	add_child(_caption)
	_count = _label("", Fonts.NAME, 150, PINK, 20)
	_count.position = Vector2(0, 820)
	_count.size = Vector2(1920, 180)
	_count.pivot_offset = Vector2(960, 90)
	add_child(_count)
	_hint = _label("Click to continue", Fonts.HAND, 30, Color("#b9a6cf"), 0)
	_hint.position = Vector2(0, 1022)
	_hint.size = Vector2(1920, 50)
	add_child(_hint)
	_build_figures()


func _label(text: String, font: Font, fsize: int, color: Color, outline: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _draw_bg() -> void:
	_bg.draw_rect(Rect2(Vector2.ZERO, size), Color("#12081a"))
	# wzór z band.png (bez pasków argyle), kafelkowany, przyciemniony
	var src := Rect2(Vector2.ZERO, PATTERN.get_size())
	var th := src.size.y * 1.49
	var tw := src.size.x * th / src.size.y
	var off := fmod(_t * 18.0, tw)
	var y := 0.0
	while y < size.y:
		var x := -off
		while x < size.x:
			_bg.draw_texture_rect_region(PATTERN, Rect2(x, y, tw, th), src, Color(1, 1, 1, 0.55))
			x += tw
		y += th
	for i in 14:                                   # winieta
		var a := 0.05 * (i + 1)
		_bg.draw_rect(Rect2(-i * 6.0, -i * 6.0, size.x + i * 12.0, size.y + i * 12.0), Color(0, 0, 0, 0.0), false, 40.0)
	for i in 24:                                   # góra i dół płynnie ciemnieją (bez twardej krawędzi)
		var a := 0.32 * (1.0 - i / 24.0)
		_bg.draw_rect(Rect2(0, i * 7.0, size.x, 7), Color(0, 0, 0, a))
		_bg.draw_rect(Rect2(0, size.y - (i + 1) * 7.0, size.x, 7), Color(0, 0, 0, a))


func _draw_band() -> void:
	var w := _band.size.x
	_band.draw_rect(Rect2(0, 0, w, BAND_H), Color("#cdb6e3"))
	# delikatny połysk w środku pasa
	for i in 8:
		_band.draw_rect(Rect2(0, 40 + i * 30, w, 30), Color(1, 1, 1, 0.035 * (4 - absf(i - 3.5))))
	# paski argyle z band.png (góra i dół)
	var strip_h := 40.0
	var src_top := Rect2(0, 0, BAND.get_width(), 50)
	var src_bot := Rect2(0, BAND.get_height() - 50, BAND.get_width(), 50)
	var sw := src_top.size.x * strip_h / src_top.size.y
	var x := 0.0
	while x < w:
		_band.draw_texture_rect_region(BAND, Rect2(x, -strip_h + 6, sw, strip_h), src_top)
		_band.draw_texture_rect_region(BAND, Rect2(x, BAND_H - 6, sw, strip_h), src_bot)
		x += sw


func _height_cm(who: String) -> float:
	var h: String = CARDS.CARDS.get(who, {}).get("height", "")
	return float(h) if h.is_valid_float() else 170.0


func _build_figures() -> void:
	# szerokości sylwetek przy wysokości bazowej; potem skala tak, by rząd zmieścił się w pasie
	var info := []
	var total := 0.0
	for who in ROSTER:
		var code: String = CODES[who]
		var tex: Texture2D = load(SPRITES + code + "/" + code + "_00_neutral.png")
		var used := tex.get_image().get_used_rect()
		var h := 360.0 * _height_cm(who) / 190.0
		var w := used.size.x * h / float(used.size.y)
		info.append([who, tex, used, h, w])
		total += w * (1.0 - OVERLAP)
	var f := minf(1.0, 1760.0 / total)
	var x := 960.0 - total * f / 2.0
	for it in info:
		var h: float = it[3] * f
		var w: float = it[4] * f
		var at := AtlasTexture.new()
		at.atlas = it[1]
		at.region = Rect2(it[2])
		var spr := TextureRect.new()
		spr.texture = at
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.size = Vector2(w, h)
		spr.position = Vector2(x - w * OVERLAP / 2.0, FIG_BASE - h)
		spr.pivot_offset = Vector2(w / 2, h)
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("fill", ALIVE)
		spr.material = m
		spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(spr)
		_figs[it[0]] = spr
		x += w * (1.0 - OVERLAP)


func _fill(who: String, c: Color) -> void:
	(_figs[who].material as ShaderMaterial).set_shader_parameter("fill", c)


func _eliminate(who: String) -> void:
	var spr: TextureRect = _figs[who]
	Sfx.play("whos_left_mark")
	# biały błysk, drżenie, potem różowy
	_fill(who, Color.WHITE)
	var base := spr.position
	var tw := create_tween()
	for k in 6:
		tw.tween_property(spr, "position", base + Vector2(randf_range(-8, 8), randf_range(-3, 3)), 0.04)
	tw.tween_property(spr, "position", base, 0.04)
	await tw.finished
	Sfx.play("whos_left_cross")
	var tc := create_tween()
	tc.tween_method(func(v: float): _fill(who, Color.WHITE.lerp(PINK, v)), 0.0, 1.0, 0.45)
	tc.parallel().tween_property(spr, "scale", Vector2(1.06, 1.06), 0.15)
	tc.tween_property(spr, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	await tc.finished
	_left -= 1
	_update_count(true)


func _update_count(bump: bool) -> void:
	_count.text = "%02d" % _left
	if bump:
		_count.scale = Vector2.ONE * 1.3
		create_tween().tween_property(_count, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)


func _spaced(t: String) -> String:
	return " ".join(t.to_upper().split(""))


## newly: kto odpada teraz (dopisywany do GameState.trial_absent).
## chapter / subtitle: napisy u góry (puste = z ostatniej planszy rozdziału).
func play(newly: Array, chapter := "", subtitle := "") -> void:
	_chapter.text = _spaced(chapter)
	_subtitle.text = subtitle
	_left = 0
	for who in ROSTER:
		var dead: bool = GameState.trial_absent.get(who, false) and not who in newly
		_fill(who, PINK if dead else ALIVE)
		_figs[who].modulate.a = 0.0
		if not dead:
			_left += 1
	_update_count(false)
	_can_close = false
	_hint.modulate.a = 0.0
	for l in [_chapter, _subtitle, _caption, _count]:
		l.modulate.a = 0.0
	_band.scale = Vector2(1, 0)
	_band.pivot_offset = Vector2(960, BAND_H / 2)
	modulate.a = 0.0
	show()
	Sfx.play("whos_left")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.3)
	tw.tween_property(_band, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_chapter, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(_subtitle, "modulate:a", 1.0, 0.3).set_delay(0.15)
	# sylwetki pojawiają się od lewej do prawej
	for who in ROSTER:
		tw.tween_property(_figs[who], "modulate:a", 1.0, 0.07)
	tw.tween_property(_caption, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(_count, "modulate:a", 1.0, 0.25)
	tw.tween_interval(0.6)
	await tw.finished
	for who in newly:
		if not _figs.has(who):
			push_warning("whos_left: unknown student " + str(who))
			continue
		await _eliminate(who)
		GameState.trial_absent[who] = true
		await get_tree().create_timer(0.4).timeout
	create_tween().tween_property(_hint, "modulate:a", 1.0, 0.4)
	_can_close = true
	await _closed
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, 0.3)
	await out.finished
	hide()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_bg.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _can_close:
		_closed.emit()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _can_close and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
		_closed.emit()
		get_viewport().set_input_as_handled()
