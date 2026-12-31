extends "res://game/ui/icoffin_sheet.gd"
## Presents: wszystkie prezenty z numerem i liczbą sztuk, obrazek i opis.
## Wygląd wspólny z resztą iCoffina: game/ui/icoffin_sheet.gd.
##
## W / S, strzałki albo klik = wybór, Q / E (PageUp / PageDown) = o stronę, kółko = przewijanie.
## Pasek po lewej to cała lista w miniaturze: różowe kreski = prezenty, które masz,
## turkusowa strzałka = wybrany; klik w pasek przeskakuje w to miejsce.
## Prezenty dopisuje się w game/data/presents.gd.

const DATA := preload("res://game/data/presents.gd")
const GLYPH := preload("res://art/ui/icoffin/v2/glyph_presents.png")
const TOP := 188.0
const BOTTOM := 1044.0
const MINI := Rect2(44, TOP, 24, BOTTOM - TOP)
const LIST := Rect2(78, TOP, 876, BOTTOM - TOP)
const IMAGE := Rect2(972, TOP, 928, 500)
const DESC := Rect2(972, 698, 928, 292)
const ROW_H := 100.0
const ROW_GAP := 8.0
const NUM_W := 116.0
const PAGE := 7

var index := 0

## Tryb wręczania prezentu (Free Time, game/ui/present_picker.gd): ten sam ekran,
## Enter / klik w zaznaczony = daj, Esc / prawy przycisk = bez prezentu.
signal picked(id: String)
var pick_for := ""
var _hint_label: Label
var _head_label: Label
var _corner_label: Label

var _entries: Array = []             # [id, nazwa, opis, sztuki]; id "" = jeszcze nie wymyślony
var _list: ScrollContainer
var _rows: Array[Control] = []
var _mini: Control
var _picture_rect: TextureRect
var _glyph: TextureRect
var _desc: Label
var _desc_scroll: ScrollContainer


func _ready() -> void:
	_build()


func open() -> void:
	_entries.clear()
	for i in maxi(DATA.SLOTS, DATA.LIST.size()):
		if i < DATA.LIST.size():
			var p: Array = DATA.LIST[i]
			if GameState.presents.has(p[0]):       # dostany choć raz (nawet jeśli już oddany)
				_entries.append([p[0], p[1], p[2], GameState.present_count(p[0])])
			else:                                  # jeszcze nie wypadł z automatu: nazwa ukryta
				_entries.append(["", "???", "", 0])
		else:
			_entries.append(["", "???", "", 0])
	index = clampi(index, 0, _entries.size() - 1)
	_fill_list()
	_show(index)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


## Zwraca true, gdy klawisz został obsłużony (woła iCoffin).
func handle_input(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed):
		return false
	match event.physical_keycode:
		KEY_W, KEY_UP:
			select(index - 1)
		KEY_S, KEY_DOWN:
			select(index + 1)
		KEY_Q, KEY_PAGEUP:
			select(index - PAGE)
		KEY_E, KEY_PAGEDOWN:
			select(index + PAGE)
		_:
			return false
	return true


func select(i: int) -> void:
	i = clampi(i, 0, _entries.size() - 1)
	if i == index:
		return
	Sfx.play("ui_move", -4.0, 0.05)
	_show(i)


func _show(i: int) -> void:
	var old := index
	index = i
	_style_row(old)
	_style_row(index)
	var e: Array = _entries[index]
	_picture_rect.texture = DATA.image(e[0]) if e[0] != "" else null
	_glyph.visible = _picture_rect.texture == null
	_desc.text = e[2] if e[2] != "" else "???"
	_desc_scroll.scroll_vertical = 0
	_mini.queue_redraw()
	_list.ensure_control_visible.call_deferred(_rows[index])


func _style_row(k: int) -> void:
	var on := k == index
	var owned: bool = _entries[k][3] > 0
	for part in [["num", Color("#b36ae0") if on else Color("#cfc6d6")], ["body", PURPLE if on else GREY_DARK]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = part[1]
		_rows[k].get_node(part[0]).add_theme_stylebox_override("panel", sb)
	_rows[k].get_node("num/text").add_theme_color_override("font_color", Color.WHITE if on else GREY_DARK)
	var c := Color.WHITE if on or owned else Color("#a79fb0")
	_rows[k].get_node("body/name").add_theme_color_override("font_color", c)
	_rows[k].get_node("body/count").add_theme_color_override("font_color", c)


# ---------- budowa ----------

func _build() -> void:
	_build_sheet("Presents", GLYPH, "MONSTER HIGH GIFT LOCKER", Callable(), false)
	_list = _scroll_area(self, LIST)
	_list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_mini = Control.new()
	_mini.position = Vector2(MINI.position.x - 34, MINI.position.y)
	_mini.size = Vector2(MINI.size.x + 34, MINI.size.y)
	_mini.draw.connect(_draw_mini)
	_mini.gui_input.connect(_on_mini_input)
	add_child(_mini)

	var frame := _glow_frame(IMAGE.position, IMAGE.size)
	_glyph = _picture(frame, GLYPH, IMAGE.size / 2.0 - Vector2(190, 180), Vector2(380, 380))
	_glyph.modulate = Color(1, 1, 1, 0.14)
	_picture_rect = _picture(frame, null, Vector2(60, 50), IMAGE.size - Vector2(120, 80))
	_tag(frame, "IMAGE", 150)

	var body := _panel(DESC.position, DESC.size, GREY)
	add_child(body)
	_tag(body, "DESCRIPTION", 220)
	_desc_scroll = _scroll_area(body, Rect2(26, 50, DESC.size.x - 38, DESC.size.y - 62))
	_desc = _label("", Fonts.TYPE, 34, Color.WHITE)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size.x = _desc_scroll.size.x - 30
	_desc_scroll.add_child(_desc)
	_build_hint("W / S   Select      Q / E   Page      Esc   Return")
	for l in find_children("*", "Label", true, false):
		match (l as Label).text:
			"W / S   Select      Q / E   Page      Esc   Return": _hint_label = l
			"Presents": _head_label = l
			"MONSTER HIGH GIFT LOCKER": _corner_label = l


## Wybór prezentu dla ucznia: zwraca id albo cancel_id.
func pick(who: String, cancel_id: String) -> String:
	pick_for = who
	_head_label.text = "Give a Present"
	_corner_label.text = "FOR " + who.to_upper()
	_hint_label.text = "W / S   Select      Enter   Give      Esc   No present"
	open()
	# od razu na pierwszym prezencie, który masz
	for i in _entries.size():
		if _entries[i][3] > 0:
			_show(i)
			break
	var id: String = await picked
	pick_for = ""
	return id if id != "" else cancel_id


func _give() -> void:
	if _entries[index][3] <= 0:
		Sfx.play("ui_back")                  # tego nie masz: nie da się dać
		return
	Sfx.play("ui_click")
	picked.emit(_entries[index][0])


func _input(event: InputEvent) -> void:
	if pick_for == "" or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel") \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		get_viewport().set_input_as_handled()
		Sfx.play("ui_back")
		picked.emit("")
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_give()
	elif event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		select(index - 1)
	elif event.is_action_pressed("ui_down"):
		get_viewport().set_input_as_handled()
		select(index + 1)
	elif handle_input(event):
		get_viewport().set_input_as_handled()


func _fill_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	_rows.clear()
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_theme_constant_override("separation", int(ROW_GAP))
	_list.add_child(v)
	for i in _entries.size():
		var row := Control.new()
		row.custom_minimum_size = Vector2(LIST.size.x, ROW_H)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				if pick_for != "" and i == index:
					_give()                        # drugi klik w zaznaczony prezent = daj
				else:
					select(i))
		var num := _panel(Vector2.ZERO, Vector2(NUM_W, ROW_H), GREY_DARK)
		num.name = "num"
		row.add_child(num)
		_cell(num, "text", "%03d" % (i + 1), Fonts.BOLD, 30, Vector2.ZERO, num.size, HORIZONTAL_ALIGNMENT_CENTER)
		var body := _panel(Vector2(NUM_W + 4, 0), Vector2(LIST.size.x - NUM_W - 4, ROW_H), GREY_DARK)
		body.name = "body"
		row.add_child(body)
		_cell(body, "name", _entries[i][1], Fonts.HEADER, 48, Vector2(26, 0), Vector2(body.size.x - 200, ROW_H), HORIZONTAL_ALIGNMENT_LEFT)
		_cell(body, "count", "×%02d" % _entries[i][3], Fonts.BOLD, 42, Vector2(body.size.x - 166, 0), Vector2(140, ROW_H), HORIZONTAL_ALIGNMENT_RIGHT)
		v.add_child(row)
		_rows.append(row)
		_style_row(i)


func _cell(parent: Control, id: String, text: String, font: Font, size_px: int, pos: Vector2, area: Vector2, align: HorizontalAlignment) -> void:
	var l := _label(text, font, size_px, Color.WHITE)
	l.name = id
	l.position = pos
	l.size = area
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	# za długa nazwa: mniejsza czcionka zamiast ucięcia
	while size_px > 24 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > area.x - 4:
		size_px -= 2
	l.add_theme_font_size_override("font_size", size_px)
	parent.add_child(l)


## Ciemna ścięta etykieta w lewym górnym rogu okienka.
func _tag(parent: Control, text: String, width: float) -> void:
	var tag := Control.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.draw.connect(func():
		tag.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(width, 0), Vector2(width - 34, 36), Vector2(0, 36)]), Color("#130a1c")))
	parent.add_child(tag)
	var l := _label(text, Fonts.HEADER, 28, LILAC)
	l.position = Vector2(8, 0)
	l.size = Vector2(width, 34)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_child(l)


# ---------- miniatura listy ----------

func _draw_mini() -> void:
	var n := _entries.size()
	if n == 0:
		return
	var h := MINI.size.y / n
	_mini.draw_rect(Rect2(34, 0, MINI.size.x, MINI.size.y), Color("#cfc6d6"))
	for i in n:
		if _entries[i][3] > 0:
			_mini.draw_rect(Rect2(34, i * h, MINI.size.x, maxf(h - 1.5, 2.0)), PINK)
	_mini.draw_rect(Rect2(34, index * h, MINI.size.x, maxf(h, 5.0)), CYAN)
	var y := clampf((index + 0.5) * h, 13.0, MINI.size.y - 13.0)
	_mini.draw_colored_polygon(PackedVector2Array([Vector2(6, y - 13), Vector2(30, y), Vector2(6, y + 13)]), CYAN)


func _on_mini_input(event: InputEvent) -> void:
	var held: bool = event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT
	if held or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		select(int(event.position.y / MINI.size.y * _entries.size()))
