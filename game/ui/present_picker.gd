extends Control
## Okno wyboru prezentu dla ucznia w czasie Free Time (game/data/gifts.gd).
## Lista posiadanych prezentów (nazwa, ×ile).
## pick(imię) zwraca id prezentu albo CANCEL (Esc / prawy przycisk = rezygnacja z prezentu).

const PRESENTS := preload("res://game/data/presents.gd")
const CANCEL := "#cancel"
const PINK := Color("#ff2e8b")

signal _chosen(id: String)

var _title: Label
var _desc: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _image: TextureRect


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.02, 0.08, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1d1426")
	sb.border_color = PINK
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(34)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 18
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(1000, 0)
	panel.position = Vector2(460, 130)
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	_title = Label.new()
	_title.add_theme_font_override("font", Fonts.MARKER)
	_title.add_theme_font_size_override("font_size", 46)
	_title.add_theme_color_override("font_color", Color.WHITE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	box.add_child(row)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(600, 520)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)

	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(300, 0)
	side.add_theme_constant_override("separation", 16)
	row.add_child(side)
	var frame := PanelContainer.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color("#2b1d38")
	fs.border_color = Color("#7a4f99")
	fs.set_border_width_all(3)
	fs.set_corner_radius_all(10)
	frame.add_theme_stylebox_override("panel", fs)
	frame.custom_minimum_size = Vector2(300, 240)
	side.add_child(frame)
	_image = TextureRect.new()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(_image)
	_desc = Label.new()
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(300, 0)
	_desc.add_theme_font_override("font", Fonts.BODY)
	_desc.add_theme_font_size_override("font_size", 26)
	_desc.add_theme_color_override("font_color", Color("#e9ddff"))
	side.add_child(_desc)

	var hint := Label.new()
	hint.text = "Enter / Click - give     Esc - no present"
	hint.add_theme_font_override("font", Fonts.HAND)
	hint.add_theme_font_size_override("font_size", 28)
	hint.add_theme_color_override("font_color", Color("#b9a6cf"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)


func pick(who: String) -> String:
	_title.text = "Choose a present for %s" % who
	for c in _list.get_children():
		c.queue_free()
	var first: Button = null
	for p in PRESENTS.LIST:
		var n := GameState.present_count(p[0])
		if n > 0:
			var b := _row("%s  ×%02d" % [p[1], n], p[0], p[2])
			if first == null:
				first = b
	show()
	_scroll.scroll_vertical = 0
	await get_tree().process_frame
	if first:
		first.grab_focus()
	var id: String = await _chosen
	hide()
	return id


func _row(text: String, id: String, desc: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_font_override("font", Fonts.BOLD)
	b.add_theme_font_size_override("font_size", 30)
	for st in ["normal", "hover", "focus", "pressed"]:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(8)
		s.set_border_width_all(3)
		s.border_color = PINK if st != "normal" else Color("#4b2a63")
		s.bg_color = PINK if st in ["focus", "hover", "pressed"] else Color("#2b1d38")
		s.content_margin_left = 20
		b.add_theme_stylebox_override(st, s)
	b.add_theme_color_override("font_color", Color("#ffd1e8"))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func():
		_desc.text = desc
		_image.texture = PRESENTS.image(id) if id != "" else null
		_scroll.ensure_control_visible(b))
	b.pressed.connect(func(): _chosen.emit(id))
	_list.add_child(b)
	return b


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_chosen.emit(CANCEL)
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		_chosen.emit(CANCEL)
		get_viewport().set_input_as_handled()
