extends MenuWindow
## Opcje: głośność (ogólna / muzyka / efekty / głosy), szybkość tekstu, pełny ekran.
## Zmiany działają od razu i zapisują się w Settings (user://settings.cfg).

const ROWS := [["master", "Master Volume"], ["music", "Music"], ["sfx", "Sound Effects"],
		["voice", "Voices"]]
const VOICE_SAMPLE := "res://audio/voice/DRA/DRA_FANGTASTIC.wav"   # próbka przy suwaku głosów

var _first: Control
var _voice: AudioStreamPlayer


func _build() -> void:
	title("Options")
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"Voice"
	if ResourceLoader.exists(VOICE_SAMPLE):
		_voice.stream = load(VOICE_SAMPLE)
	add_child(_voice)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 22)
	body.add_child(grid)
	for r in ROWS:
		grid.add_child(label(r[1], 34))
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = Settings.volume[r[0]]
		s.custom_minimum_size = Vector2(520, 44)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_style_slider(s)
		var key: String = r[0]
		s.value_changed.connect(func(v: float):
			Settings.set_volume(key, v)
			if key == "voice":
				if not _voice.playing:
					_voice.play()
			elif key != "music":
				Sfx.play("ui_move"))
		s.mouse_entered.connect(s.grab_focus)
		grid.add_child(s)
		if _first == null:
			_first = s
	grid.add_child(label("Text Speed", 34))
	grid.add_child(_cycle(func(step: int) -> String:
		if step != 0:
			Settings.set_text_speed(Settings.text_speed + step)
		return Settings.text_speed_name()))
	grid.add_child(label("Fullscreen", 34))
	grid.add_child(_cycle(func(step: int) -> String:
		if step != 0:
			Settings.set_fullscreen(not Settings.fullscreen)
		return "On" if Settings.fullscreen else "Off"))
	var back := button("Back", close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size.x = 260
	_first.grab_focus.call_deferred()


## Przycisk z wartością „◀ Normal ▶”: klik / Enter = następna, strzałki = w lewo / w prawo.
func _cycle(change: Callable) -> Button:
	var b := Button.new()
	style_button(b, 30)
	b.custom_minimum_size = Vector2(520, 0)
	var refresh := func(step: int): b.text = "◀   %s   ▶" % change.call(step)
	refresh.call(0)
	b.pressed.connect(func():
		Sfx.play("ui_click")
		refresh.call(1))
	b.gui_input.connect(func(e: InputEvent):
		if e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
			refresh.call(-1 if e.is_action_pressed("ui_left") else 1)
			Sfx.play("ui_move")
			b.accept_event())
	return b


func _style_slider(s: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = DARK
	track.set_corner_radius_all(8)
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	var fill := StyleBoxFlat.new()
	fill.bg_color = PINK
	fill.set_corner_radius_all(8)
	fill.content_margin_top = 8
	fill.content_margin_bottom = 8
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var knob := _knob(Color.WHITE)
	s.add_theme_icon_override("grabber", knob)
	s.add_theme_icon_override("grabber_highlight", _knob(Color("#ffd0e6")))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color.WHITE
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(10)
	focus.set_expand_margin_all(6)
	s.add_theme_stylebox_override("focus", focus)


func _knob(c: Color) -> Texture2D:
	var img := Image.create(30, 30, false, Image.FORMAT_RGBA8)
	for y in 30:
		for x in 30:
			var d := Vector2(x - 14.5, y - 14.5).length()
			if d < 14.5:
				img.set_pixel(x, y, PINK.darkened(0.3) if d > 11.5 else c)
	return ImageTexture.create_from_image(img)
