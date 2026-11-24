extends CanvasLayer
## iCoffin: telefon-trumienka jako menu gry (jak e-Handbook w Danganronpie).
##
## Dostępny dopiero po odblokowaniu w fabule: zmienna Dialogic {items.icoffin} = true
## (ustawiana w prologu). Otwiera się klawiszem Tab (akcja "open_icoffin") albo
## przyciskiem iCoffin w HUD, tylko w swobodnym zwiedzaniu.
##
## Sterowanie: strzałki / WASD / najechanie myszą = wybór, Enter / Spacja / klik = otwórz,
## Esc / prawy przycisk / fioletowy przycisk z czaszką = wstecz, Tab = zamknij.
##
## Aplikacje: Presents, Regulations, System, Report Cards (lista uczniów z portretami
## -> karta ucznia), Map, Truth Bullets (otwierają istniejące okna HUD).
## Grafiki: art/ui/icoffin/v2/ (generator _backup_placeholdery/icoffin_v2_assets.py).

const INTRO := preload("res://game/ui/character_intro.gd")
const DIR := "res://art/ui/icoffin/v2/"
const FACES := "res://art/ui/icoffin/faces/"
const NUNITO := preload("res://art/ui/fonts/Nunito.ttf")
const CARD_FONT := preload("res://art/ui/fonts/Graduate-Regular.ttf")
const PINK := Color("#ff2084")
const INK := Color("#3b3846")
const HEADER := Color("#93609f")
const STATUS := Color("#2f3e4c")
const SCREEN_BG := Color("#a8d8f5")

const SCALE := 1.25
## ekran w pikselach frame.png (kształt trumny); treść jest przycinana maską screen_mask.png
const SCREEN := Rect2(63, 62, 474, 636)
const STATUS_H := 30.0
const HEADER_H := 70.0
const HOME_BUTTON := Vector2(300, 770)

const APPS := [
	["presents", "Presents"], ["rules", "Regulations"], ["system", "System"],
	["cards", "Report Cards"], ["map", "Map"], ["bullets", "Truth Bullets"],
]
const COLS := 3

## Karty uczniów: uzupełnij według fabuły (puste = "???").
const REPORT := {
	"Frankie": {"likes": "", "dislikes": "", "notes": "That's me! First day at Monster High."},
}

const RULES := [
	"Students must stay inside Monster High at all times. The outside world is not safe. Mother knows best.",
	"Night time lasts from 10 p.m. to 7 a.m. Some areas are off-limits at night, so wandering the halls is... discouraged.",
	"Do not damage the security cameras or the monitors. Mother is always watching.",
	"Violence against Mother is strictly forbidden.",
	"If a student takes the life of a classmate, a Family Meeting will be held after a short investigation.",
	"If the culprit is exposed at the Family Meeting, only the culprit will be punished. If not, the culprit may leave the school and everyone else will be punished.",
	"Mother may add new rules at any time.",
]

var _device: Control
var _screen: Control
var _dim: ColorRect
var _header: Label
var _body: Control
var _bold: FontVariation
var _state := "home"
var _sel := 0
var _items: Array[Control] = []          # wybieralne elementy bieżącego ekranu
var _scroll: ScrollContainer
var _students: Array = []                # [id, pełne imię, tytuł]
var _card_student := ""
var _open := false
var _anim: Tween


func _ready() -> void:
	layer = 20
	visible = false
	_bold = FontVariation.new()
	_bold.base_font = NUNITO
	_bold.variation_embolden = 0.9
	for id in INTRO.INTROS:
		if id == "Holt":
			continue                     # Holt to druga połowa Jacksona
		var data: Array = INTRO.INTROS[id]
		_students.append([id, String(data[0]).replace("\n", " ").capitalize(), data[1]])
	_students.sort_custom(func(a, b): return a[1] < b[1])
	_build()


func is_open() -> bool:
	return _open


static func unlocked() -> bool:
	return GameState.is_true("items.icoffin")


func toggle() -> void:
	if _open:
		close()
	elif unlocked():
		open()


func open() -> void:
	_open = true
	visible = true
	Hud.hide_tooltip()
	_show_home()
	if _anim:
		_anim.kill()
	_device.position.y = 1100
	_dim.modulate.a = 0.0
	_anim = create_tween().set_parallel()
	_anim.tween_property(_device, "position:y", 8.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim.tween_property(_dim, "modulate:a", 1.0, 0.2)


func close() -> void:
	if not _open:
		return
	_open = false
	if _anim:
		_anim.kill()
	_anim = create_tween().set_parallel()
	_anim.tween_property(_device, "position:y", 1100.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_anim.tween_property(_dim, "modulate:a", 0.0, 0.2)
	_anim.chain().tween_callback(func(): visible = _open)


# ---------- budowa urządzenia ----------

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.0, 0.08, 0.55)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)

	var frame_tex: Texture2D = load(DIR + "frame.png")
	_device = Control.new()
	_device.scale = Vector2.ONE * SCALE
	_device.size = frame_tex.get_size()
	_device.position = Vector2(960 - frame_tex.get_width() * SCALE / 2.0, 8)
	_device.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_device)

	# ekran: wszystko przycinane do trumiennego kształtu
	var mask := TextureRect.new()
	mask.texture = load(DIR + "screen_mask.png")
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_device.add_child(mask)
	_screen = Control.new()
	_screen.position = SCREEN.position
	_screen.size = SCREEN.size
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_child(_screen)
	_rect(_screen, Vector2.ZERO, SCREEN.size, SCREEN_BG)
	_body = Control.new()
	_body.position = Vector2(0, STATUS_H + HEADER_H)
	_body.size = SCREEN.size - Vector2(0, STATUS_H + HEADER_H)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_body)
	# pasek statusu (wifi, bateria) i fioletowy nagłówek
	_rect(_screen, Vector2.ZERO, Vector2(SCREEN.size.x, STATUS_H), STATUS)
	var status := TextureRect.new()
	status.texture = load(DIR + "status.png")
	status.position = Vector2(SCREEN.size.x - 150, 0)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(status)
	_rect(_screen, Vector2(0, STATUS_H), Vector2(SCREEN.size.x, HEADER_H), HEADER)
	_rect(_screen, Vector2(90, STATUS_H + HEADER_H - 12), Vector2(SCREEN.size.x - 180, 2), Color(1, 1, 1, 0.8))
	_header = _label("", 34, Color.WHITE)
	_header.add_theme_color_override("font_shadow_color", Color(0.25, 0.12, 0.3, 0.8))
	_header.add_theme_constant_override("shadow_offset_y", 2)
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_header.position = Vector2(0, STATUS_H)
	_header.size = Vector2(SCREEN.size.x, HEADER_H - 10)
	_screen.add_child(_header)
	# odblask szyby na wierzchu
	for g in [[Vector2(0, 420), Vector2(474, 230), Vector2(474, 262), Vector2(0, 452)],
			[Vector2(0, 520), Vector2(474, 330), Vector2(474, 342), Vector2(0, 532)]]:
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array(g)
		p.color = Color(1, 1, 1, 0.12)
		_screen.add_child(p)

	# ramka nad ekranem (ekran w ramce jest przezroczysty)
	var frame := TextureRect.new()
	frame.texture = frame_tex
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_device.add_child(frame)
	# fioletowy przycisk z czaszką = wstecz / zamknij
	var home := Button.new()
	home.flat = true
	home.focus_mode = Control.FOCUS_NONE
	home.size = Vector2(80, 80)
	home.position = HOME_BUTTON - home.size / 2.0
	for st in ["normal", "hover", "pressed"]:
		home.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	home.pressed.connect(_back)
	_device.add_child(home)


func _rect(parent: Control, pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _clear_body() -> void:
	for c in _body.get_children():
		c.queue_free()
	_items.clear()
	_scroll = null
	_sel = 0


func _style(bg: Color, border: Color, width: int, radius := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	return s


func _label(text: String, size: int, color := INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font else _bold)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ---------- ekrany ----------

func _show_home() -> void:
	_state = "home"
	_clear_body()
	var tile_px := 112.0
	var gap := 22.0
	var x0 := (SCREEN.size.x - (COLS * tile_px + (COLS - 1) * gap)) / 2.0
	for i in APPS.size():
		var tile := Control.new()
		tile.position = Vector2(x0 + (i % COLS) * (tile_px + gap), 50 + (i / COLS) * (tile_px + 34))
		tile.size = Vector2(tile_px, tile_px)
		tile.pivot_offset = tile.size / 2.0
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		tile.mouse_entered.connect(_select.bind(i))
		tile.gui_input.connect(_on_item_input.bind(i))
		var bg := TextureRect.new()
		bg.texture = load(DIR + "tile.png")
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.size = tile.size
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(bg)
		var glyph := TextureRect.new()
		glyph.texture = load(DIR + "glyph_%s.png" % APPS[i][0])
		glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glyph.size = tile.size * 0.82
		glyph.position = tile.size * 0.09 - Vector2(0, 3)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(glyph)
		_body.add_child(tile)
		_items.append(tile)
	_select(0)


func _show_cards() -> void:
	_state = "cards"
	_header.text = "Report Cards"
	_clear_body()
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(0, 14)
	_scroll.size = _body.size - Vector2(0, 14)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_body.add_child(_scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	list.custom_minimum_size.x = _body.size.x
	_scroll.add_child(list)
	for i in _students.size():
		var row := Control.new()
		row.custom_minimum_size = Vector2(_body.size.x, 88)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.mouse_entered.connect(_select.bind(i))
		row.gui_input.connect(_on_item_input.bind(i))
		var banner := TextureRect.new()             # różowy pas z serduszkami (tylko wybrany)
		banner.texture = load(DIR + "banner.png")
		banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		banner.position = Vector2(150, 14)
		banner.size = Vector2(318, 56)
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.visible = false
		row.add_child(banner)
		_rect(row, Vector2(70, 84), Vector2(330, 2), Color("#b886c4"))
		var frame := Panel.new()                    # ciemna, lekko przekrzywiona ramka portretu
		frame.add_theme_stylebox_override("panel", _style(Color(0.12, 0.1, 0.14), Color(0.12, 0.1, 0.14), 0, 2))
		frame.position = Vector2(70, 6)
		frame.size = Vector2(78, 78)
		frame.pivot_offset = frame.size / 2.0
		frame.rotation = deg_to_rad(-3)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(frame)
		var face := TextureRect.new()
		face.texture = load(FACES + "%s.png" % _students[i][0])
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.position = Vector2(4, 4)
		face.size = Vector2(70, 70)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(face)
		var l := _label(_students[i][1], 28)
		l.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.6))
		l.add_theme_constant_override("outline_size", 4)
		l.position = Vector2(160, 20)
		l.size = Vector2(300, 46)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		row.add_child(l)
		list.add_child(row)
		_items.append(row)
	_select(0)


func _show_card(student: Array) -> void:
	_state = "card"
	_card_student = student[0]
	_header.text = "Report Card"
	_clear_body()
	var v := VBoxContainer.new()
	v.position = Vector2(70, 20)
	v.size = Vector2(_body.size.x - 140, 0)
	v.add_theme_constant_override("separation", 8)
	_body.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	v.add_child(top)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _style(Color(0.12, 0.1, 0.14), PINK, 4, 2))
	top.add_child(frame)
	var face := TextureRect.new()
	face.texture = load(FACES + "%s.png" % student[0])
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.custom_minimum_size = Vector2(140, 140)
	frame.add_child(face)
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(names)
	for part in String(student[1]).split(" "):
		names.add_child(_label(part.to_upper(), 26, PINK, CARD_FONT))
	var title := _label(student[2], 22, INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = _body.size.x - 140
	v.add_child(title)
	var line := ColorRect.new()
	line.color = Color("#b886c4")
	line.custom_minimum_size = Vector2(_body.size.x - 140, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(line)
	var info: Dictionary = REPORT.get(student[0], {})
	for field in [["Likes", "likes"], ["Dislikes", "dislikes"], ["Notes", "notes"]]:
		var val: String = info.get(field[1], "")
		var l := _label("%s: %s" % [field[0], val if val != "" else "???"], 20)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = _body.size.x - 140
		v.add_child(l)


func _show_text_list(title: String, lines: Array, numbered: bool) -> void:
	_header.text = title
	_clear_body()
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(60, 16)
	_scroll.size = Vector2(_body.size.x - 120, _body.size.y - 30)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_body.add_child(_scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_scroll.add_child(v)
	for i in lines.size():
		var p := PanelContainer.new()
		var st := _style(Color(1, 1, 1, 0.55), Color("#b886c4"), 2, 10)
		st.content_margin_left = 10
		st.content_margin_right = 10
		st.content_margin_top = 6
		st.content_margin_bottom = 6
		p.add_theme_stylebox_override("panel", st)
		p.custom_minimum_size.x = _scroll.size.x
		v.add_child(p)
		var l := _label(("%d. " % (i + 1) if numbered else "") + lines[i], 19)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = _scroll.size.x - 20
		p.add_child(l)


func _show_system() -> void:
	_state = "system"
	_header.text = "System"
	_clear_body()
	var v := VBoxContainer.new()
	v.position = Vector2(80, 30)
	v.add_theme_constant_override("separation", 14)
	_body.add_child(v)
	for spec in [["Music", "Music"], ["Sound", "Master"]]:
		v.add_child(_label(spec[0], 24))
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.custom_minimum_size = Vector2(_body.size.x - 160, 24)
		var bus := AudioServer.get_bus_index(spec[1])
		s.value = db_to_linear(AudioServer.get_bus_volume_db(bus)) if bus >= 0 else 1.0
		s.value_changed.connect(func(val: float): AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(val, 0.0001))))
		v.add_child(s)
		_items.append(s)
	var fs := CheckButton.new()
	fs.text = "Fullscreen"
	fs.add_theme_font_override("font", _bold)
	fs.add_theme_font_size_override("font_size", 24)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		fs.add_theme_color_override(c, INK)
	fs.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fs.toggled.connect(func(on: bool):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED))
	v.add_child(fs)
	_items.append(fs)
	var title := Button.new()
	title.text = "Return to Title"
	title.add_theme_font_override("font", _bold)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_stylebox_override("normal", _style(HEADER, HEADER, 0, 10))
	for st in ["hover", "focus", "pressed"]:
		title.add_theme_stylebox_override(st, _style(PINK, PINK, 0, 10))
	title.pressed.connect(func():
		close()
		Flow.mode = Flow.Mode.MENU
		Router.go_to_menu())
	v.add_child(title)
	_items.append(title)
	_items[0].grab_focus()


# ---------- wybór i sterowanie ----------

func _select(i: int) -> void:
	if _items.is_empty():
		return
	_sel = clampi(i, 0, _items.size() - 1)
	match _state:
		"home":
			_header.text = APPS[_sel][1]
			for k in _items.size():
				var on := k == _sel
				var bg: TextureRect = _items[k].get_child(0)
				bg.texture = load(DIR + ("tile_sel.png" if on else "tile.png"))
				_items[k].scale = Vector2.ONE * (1.06 if on else 1.0)
		"cards":
			for k in _items.size():
				var on := k == _sel
				_items[k].get_child(0).visible = on                      # różowy pas
				var name_label: Label = _items[k].get_child(3)
				name_label.add_theme_color_override("font_color", Color.WHITE if on else INK)
				name_label.add_theme_constant_override("outline_size", 0 if on else 4)
			if _scroll:
				_scroll.ensure_control_visible.call_deferred(_items[_sel])
		"system":
			_items[_sel].grab_focus()


func _activate() -> void:
	match _state:
		"home":
			match APPS[_sel][0]:
				"map":
					close()
					Hud.toggle_map()
				"bullets":
					close()
					Hud.toggle_evidence()
				"presents":
					_state = "presents"
					_show_text_list("Presents", ["You don't have any presents yet."], false)
				"cards":
					_show_cards()
				"rules":
					_state = "rules"
					_show_text_list("Regulations", RULES, true)
				"system":
					_show_system()
		"cards":
			_show_card(_students[_sel])
		"system":
			var item := _items[_sel]
			if item is BaseButton:
				if item is CheckButton:
					item.button_pressed = not item.button_pressed
				else:
					item.pressed.emit()


func _back() -> void:
	match _state:
		"home":
			close()
		"card":
			var idx := 0
			for i in _students.size():
				if _students[i][0] == _card_student:
					idx = i
			_show_cards()
			_select(idx)
		_:
			var app := 0
			for i in APPS.size():
				if APPS[i][0] == _state:
					app = i
			_show_home()
			_select(app)


func _move(dir: String) -> void:
	match _state:
		"home":
			var d := {"up": -COLS, "down": COLS, "left": -1, "right": 1}[dir] as int
			_select(posmod(_sel + d, _items.size()))
		"cards", "system":
			if dir == "up":
				_select(_sel - 1)
			elif dir == "down":
				_select(_sel + 1)
			elif _state == "system" and _items[_sel] is HSlider:
				_items[_sel].value += 0.05 if dir == "right" else -0.05
		"rules", "presents", "card":
			if _scroll:
				_scroll.scroll_vertical += 50 if dir == "down" else -50


func _on_item_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(i)
		_activate()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close()       # klik obok urządzenia zamyka iCoffin


func _input(event: InputEvent) -> void:
	if not _open:
		return
	var handled := true
	if event.is_action_pressed("open_icoffin"):
		close()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		_back()
	elif event.is_action_pressed("ui_accept") and _state != "system":
		_activate()
	elif event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		if k in [KEY_UP, KEY_W]:
			_move("up")
		elif k in [KEY_DOWN, KEY_S]:
			_move("down")
		elif k in [KEY_LEFT, KEY_A]:
			_move("left")
		elif k in [KEY_RIGHT, KEY_D]:
			_move("right")
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and _state == "system":
			_activate()
		else:
			handled = false
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()
