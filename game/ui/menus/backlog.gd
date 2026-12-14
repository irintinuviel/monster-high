extends MenuWindow
## Backlog: ostatnie kwestie dialogów (GameState.backlog). Otwiera się przewinięty na dół.
## Strzałki / gałka / kółko myszy przewijają, Esc / B zamyka.

var _scroll: ScrollContainer


func _build() -> void:
	title("Backlog")
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(1300, 640)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.focus_mode = Control.FOCUS_ALL
	body.add_child(_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 18)
	_scroll.add_child(list)
	if GameState.backlog.is_empty():
		var none := label("Nothing has been said yet.", 34, Color(LILAC, 0.7), Fonts.HAND)
		list.add_child(none)
	for entry in GameState.backlog:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		list.add_child(row)
		if entry[0] != "":
			row.add_child(label(entry[0], 34, PINK, Fonts.NAME))
		var t := RichTextLabel.new()
		t.bbcode_enabled = true
		t.fit_content = true
		t.scroll_active = false
		t.text = entry[1]
		t.custom_minimum_size.x = 1260
		t.add_theme_font_override("normal_font", Fonts.BODY)
		t.add_theme_font_size_override("normal_font_size", 30)
		t.add_theme_color_override("default_color", INK if entry[0] != "" else Hud.THOUGHT_COLOR)
		row.add_child(t)
	var back := button("Back", close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size.x = 260
	_scroll.grab_focus.call_deferred()
	_to_bottom.call_deferred()


func _to_bottom() -> void:
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func _input(event: InputEvent) -> void:
	super(event)
	if event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_down", true):
		_scroll.scroll_vertical += -70 if event.is_action_pressed("ui_up", true) else 70
		get_viewport().set_input_as_handled()
