extends "res://game/ui/icoffin_sheet.gd"
## Truth Bullets: lista zdobytych Kul Prawdy, zdjęcie dowodu i opis.
## Otwierane z iCoffina (aplikacja Truth Bullets) albo klawiszem E w swobodnym zwiedzaniu (HUD).
## Wygląd wspólny z Report Card i Regulations: game/ui/icoffin_sheet.gd.
##
## W / S, strzałki albo klik = wybór Kuli, kółko myszy / PageUp / PageDown = przewijanie opisu.
## Kule: pliki game/data/kule/*.tres (pola title, description, image). Zdjęcie 16:9, np. 1280x720;
## bez zdjęcia widać herb.

const CREST := preload("res://art/ui/icoffin/rules/crest.png")
const TOP := 188.0
const BOTTOM := 1044.0
const LIST := Rect2(20, TOP, 800, BOTTOM - TOP)
const PHOTO := Rect2(848, TOP, 1052, 470)
const ROW_H := 78.0
const ROW_GAP := 6.0

var items: Array[EvidenceItem] = []
var index := 0

var _list: ScrollContainer
var _rows: Array[Panel] = []
var _photo: TextureRect
var _no_photo: Label
var _crest: TextureRect
var _name: Label
var _desc: Label
var _desc_scroll: ScrollContainer


func _ready() -> void:
	_build()


func open() -> void:
	items = GameState.collected_evidence()
	index = clampi(index, 0, maxi(items.size() - 1, 0))
	_fill_list()
	_show(index)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


## Zwraca true, gdy klawisz został obsłużony (woła iCoffin albo HUD).
func handle_input(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed):
		return false
	match event.physical_keycode:
		KEY_W, KEY_UP:
			select(index - 1)
		KEY_S, KEY_DOWN:
			select(index + 1)
		KEY_PAGEUP:
			_desc_scroll.scroll_vertical -= 90
		KEY_PAGEDOWN:
			_desc_scroll.scroll_vertical += 90
		_:
			return false
	return true


func select(i: int) -> void:
	i = clampi(i, 0, maxi(items.size() - 1, 0))
	if i == index or items.is_empty():
		return
	Sfx.play("ui_move", -4.0, 0.05)
	_show(i)


func _show(i: int) -> void:
	index = i
	for k in _rows.size():
		_style_row(k)
	var item: EvidenceItem = items[index] if index < items.size() else null
	_photo.texture = item.image if item else null
	_photo.visible = _photo.texture != null
	_crest.visible = not _photo.visible
	_no_photo.visible = item != null and not _photo.visible
	_name.text = item.title if item else "No Truth Bullets yet"
	_desc.text = item.description if item else "Look around the school and talk to the others. Every clue you find will be saved here."
	_desc_scroll.scroll_vertical = 0
	if index < _rows.size():
		_list.ensure_control_visible.call_deferred(_rows[index])


func _style_row(k: int) -> void:
	var on := k == index
	var sb := StyleBoxFlat.new()
	sb.bg_color = PURPLE if on else GREY_DARK
	sb.border_color = Color.WHITE if on else PURPLE_DARK
	sb.border_width_left = 10
	_rows[k].add_theme_stylebox_override("panel", sb)
	(_rows[k].get_child(0) as Label).add_theme_color_override("font_color", Color.WHITE if on else Color("#a79fb0"))


# ---------- budowa ----------

func _build() -> void:
	_build_sheet("Truth Bullets", null, "MONSTER HIGH CASE FILES", Callable(), false)

	_list = _scroll_area(self, LIST)

	var frame := _glow_frame(PHOTO.position, PHOTO.size)
	_crest = _picture(frame, CREST, PHOTO.size / 2.0 - Vector2(190, 215), Vector2(380, 380))
	_crest.modulate = Color(1, 1, 1, 0.16)
	_no_photo = _label("NO PHOTO ON FILE", Fonts.HEADER, 34, Color(LILAC, 0.7))
	_no_photo.position = Vector2(0, PHOTO.size.y - 66)
	_no_photo.size = Vector2(PHOTO.size.x, 44)
	_no_photo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(_no_photo)
	_photo = _picture(frame, null, Vector2.ZERO, PHOTO.size)
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

	var y := PHOTO.end.y + 9.0
	var head := _panel(Vector2(PHOTO.position.x, y), Vector2(PHOTO.size.x, 72), PURPLE)
	add_child(head)
	_name = _label("", Fonts.HEADER, 50, Color.WHITE)
	_name.add_theme_color_override("font_outline_color", Color("#1c0c26"))
	_name.add_theme_constant_override("outline_size", 10)
	_name.position = Vector2(20, 0)
	_name.size = head.size - Vector2(40, 0)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.clip_text = true
	head.add_child(_name)

	y += 72 + 9.0
	var body := _panel(Vector2(PHOTO.position.x, y), Vector2(PHOTO.size.x, BOTTOM - 54 - y), GREY)
	add_child(body)
	_desc_scroll = _scroll_area(body, Rect2(20, 12, body.size.x - 32, body.size.y - 24))
	_desc = _label("", Fonts.TYPE, 34, Color.WHITE)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size.x = _desc_scroll.size.x - 40
	_desc_scroll.add_child(_desc)

	_build_hint("W / S   Select      Wheel   Scroll      Esc   Return")


func _fill_list() -> void:
	for c in _list.get_children():
		if not c is ScrollBar:
			c.queue_free()
	_rows.clear()
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_theme_constant_override("separation", int(ROW_GAP))
	_list.add_child(v)
	for i in items.size():
		var row := _panel(Vector2.ZERO, Vector2.ZERO, GREY_DARK)
		row.custom_minimum_size = Vector2(LIST.size.x - 28, ROW_H)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				select(i))
		var l := _label(items[i].title, Fonts.HEADER, 46, Color.WHITE)
		l.position = Vector2(40, 0)
		l.size = row.custom_minimum_size - Vector2(60, 0)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		row.add_child(l)
		v.add_child(row)
		_rows.append(row)
