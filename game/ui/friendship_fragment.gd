extends Control
## Plansza po udanym prezencie w czasie Free Time: "Friendship Fragment obtained!"
## Serce z Report Card (game/ui/friendship_heart.gd) dostaje jeden nowy kawałek:
## najpierw widać stary poziom, potem nowy kawałek wskakuje z błyskiem.
## play(imię, stary_poziom, nowy_poziom) czeka, aż gracz kliknie / naciśnie Enter.

const HEART := preload("res://game/ui/friendship_heart.gd")
const SKULETTES := "res://art/ui/skulettes/"
const PINK := Color("#ff2e8b")
const INK := Color("#1d1024")
const HEART_AT := Vector2(960, 520)

signal _closed

var _panel: Control
var _heart: Control
var _title: Label
var _name: Label
var _level: Label
var _hint: Label
var _skull: TextureRect
var _lv := 0
var _fresh := -1
var _glow := 0.0
var _pop := 1.0
var _t := 0.0
var _can_close := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.0, 0.07, 0.7)
	dim.size = size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_panel = Control.new()
	_panel.size = size
	_panel.pivot_offset = HEART_AT
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	var glow := Control.new()                 # różowa poświata za sercem
	glow.size = size
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.draw.connect(func():
		for i in 10:
			glow.draw_circle(HEART_AT, 300.0 - i * 26.0, Color(1, 0.18, 0.55, 0.035)))
	_panel.add_child(glow)

	_title = _label("FRIENDSHIP FRAGMENT", Fonts.NAME, 92, PINK, 18)
	_title.position = Vector2(0, 110)
	_title.size = Vector2(1920, 120)
	_panel.add_child(_title)
	var sub := _label("obtained!", Fonts.CREEPY, 60, Color.WHITE, 12)
	sub.position = Vector2(0, 205)
	sub.size = Vector2(1920, 80)
	_panel.add_child(sub)

	_heart = Control.new()
	_heart.position = HEART_AT
	_heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heart.draw.connect(_draw_heart)
	_panel.add_child(_heart)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.position = Vector2(0, 760)
	row.size = Vector2(1920, 90)
	_panel.add_child(row)
	_skull = TextureRect.new()
	_skull.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_skull.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_skull.custom_minimum_size = Vector2(84, 84)
	row.add_child(_skull)
	_name = _label("", Fonts.NAME, 64, Color.WHITE, 14)
	row.add_child(_name)
	_level = _label("", Fonts.HEADER, 54, Color("#ffd1e8"), 10)
	row.add_child(_level)

	_hint = _label("Report Card updated", Fonts.HAND, 34, Color("#b9a6cf"), 0)
	_hint.position = Vector2(0, 865)
	_hint.size = Vector2(1920, 60)
	_panel.add_child(_hint)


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


func play(who: String, old_level: int, new_level: int) -> void:
	_name.text = who
	_level.text = "Lv %d" % new_level
	var sk := SKULETTES + who + ".png"
	_skull.texture = load(sk) if ResourceLoader.exists(sk) else null
	_lv = old_level
	_fresh = -1
	_glow = 0.0
	_pop = 1.0
	_can_close = false
	_hint.modulate.a = 0.0
	modulate.a = 0.0
	_panel.scale = Vector2(0.85, 0.85)
	show()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(_panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.45)
	await tw.finished
	# nowy kawałek wskakuje
	_lv = new_level
	_fresh = new_level - 1
	_glow = 1.0
	_pop = 1.18
	_play_sfx("friendship_up", "present_get")
	var t2 := create_tween()
	t2.tween_property(self, "_glow", 0.0, 0.7)
	t2.parallel().tween_property(self, "_pop", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.parallel().tween_property(_hint, "modulate:a", 1.0, 0.4).set_delay(0.3)
	t2.parallel().tween_callback(Sfx.play.bind("report_card_updated")).set_delay(0.3)
	await t2.finished
	_can_close = true
	await _closed
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, 0.25)
	await out.finished
	hide()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_heart.queue_redraw()


func _draw_heart() -> void:
	var pulse := 1.0 + 0.025 * sin(_t * 3.0)
	HEART.paint(_heart, _lv, 10.0 * pulse * _pop, _fresh, _glow)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _can_close:
		_closed.emit()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _can_close and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
		_closed.emit()
		get_viewport().set_input_as_handled()


func _play_sfx(slot: String, fallback: String) -> void:
	if Sfx.stream_for(slot) == null and fallback != "":
		slot = fallback
	Sfx.play(slot)
