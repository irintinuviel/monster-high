extends MenuWindow
## Backlog: ostatnie kwestie dialogów (GameState.backlog) na cały ekran. Każda kwestia to wiersz:
## pasek z imieniem, tekst i portret mówiącego (art/ui/trial/faces); myśli Frankie są bez imienia
## i portretu. Wybrany wiersz świeci kolorem postaci. Otwiera się na najnowszej kwestii.
## Strzałki / gałka / kółko myszy przewijają (Page Up / Down, Home, End też), Esc / B zamyka.

const FACES := "res://art/ui/trial/faces/"
const PATTERN := preload("res://art/ui/bars/default.png")
const TOP := 128.0               # pod nagłówkiem zaczyna się lista
const ROW_H := 238.0
const STRIP := 56.0              # pasek z imieniem
const TEXT_X := 150.0
const TEXT_W := 1330.0
const TEXT_FS := 44
const FACE_X := 1540.0
const BAR_X := 1862.0
const VIEW_H := 1080.0 - TOP
const DEEP := Color("150a1e")

var _sel := 0
var _scroll := 0.0               # przesunięcie listy (px)
var _rows: Array = []            # pula wierszy; każdy pokazuje kwestię nr row.index
var _list: Control
var _bar: Control
var _hold := 0.0                 # powtarzanie przy trzymanej strzałce
var _tapped := 0                 # ruch zrobiony już w _input (krótkie stuknięcie klawisza)
var _ids := {}                   # wyświetlane imię -> nazwa postaci (zapisy sprzed portretów)
var _drag := false


func _build() -> void:
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var back := Control.new()
	back.size = Vector2(1920, 1080)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	back.draw.connect(_draw_back.bind(back))
	add_child(back)
	_list = Control.new()
	_list.position = Vector2(0, TOP)
	_list.size = Vector2(1920, VIEW_H)
	_list.clip_contents = true
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_list)
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_bar.visible = not GameState.backlog.is_empty()
	add_child(_bar)
	var head := label("Backlog", 74, Color.WHITE, Fonts.HEADER)
	head.position = Vector2(TEXT_X - 60, 14)
	add_child(head)
	var b := Button.new()
	b.text = "Back"
	style_button(b)
	b.pressed.connect(close)
	add_child(b)
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(1660, 26)
	b.size.x = 170
	if GameState.backlog.is_empty():
		var none := label("Nothing has been said yet.", 40, Color(LILAC, 0.7), Fonts.HAND)
		none.position = Vector2(TEXT_X, TOP + 60)
		add_child(none)
		return
	for id in DialogicResourceUtil.get_character_directory():
		var ch = DialogicResourceUtil.get_character_resource(id)
		if ch != null:
			_ids[ch.display_name if ch.display_name != "" else id] = id
	for i in int(ceil(VIEW_H / ROW_H)) + 1:
		var r := Row.new()
		_list.add_child(r)
		_rows.append(r)
	_sel = GameState.backlog.size() - 1
	_scroll = _want()
	_refresh()


## Wybrany wiersz jest drugi od góry; na początku i końcu listy lista się zatrzymuje.
func _want() -> float:
	var most := maxf(GameState.backlog.size() * ROW_H - VIEW_H + 24.0, 0.0)
	return clampf((_sel - 1.2) * ROW_H, 0.0, most)


func _move(by: int) -> void:
	var now := clampi(_sel + by, 0, maxi(GameState.backlog.size() - 1, 0))
	if now != _sel:
		_sel = now
		Sfx.play("ui_move", -4.0, 0.05)


func _process(delta: float) -> void:
	if _rows.is_empty():
		return
	if not Hud.is_confirm_open():
		var dir := int(Input.is_action_pressed("ui_down")) - int(Input.is_action_pressed("ui_up"))
		if dir == 0:
			_hold = 0.0
		else:
			if _hold == 0.0 and _tapped != dir:         # gałka
				_move(dir)
			_hold += delta
			if _hold > 0.42:
				_hold -= 0.07
				_move(dir)
		_tapped = 0
	_scroll = lerpf(_scroll, _want(), 1.0 - exp(-16.0 * delta))
	_refresh()


func _refresh() -> void:
	var first := int(_scroll / ROW_H)
	for k in _rows.size():
		var i := first + k
		var r: Row = _rows[i % _rows.size()]           # ten sam wiersz zostaje przy swojej kwestii
		r.visible = i < GameState.backlog.size()
		if not r.visible:
			continue
		if r.index != i:
			r.index = i
			var e: Array = GameState.backlog[i]
			r.fill(e[0], e[1], e[2] if e.size() > 2 else _ids.get(e[0], ""))
		r.position.y = i * ROW_H - _scroll
		r.select(i == _sel)
	_bar.queue_redraw()


func _input(event: InputEvent) -> void:
	super(event)
	if is_queued_for_deletion() or Hud.is_confirm_open() or _rows.is_empty():
		return
	if event.is_action("ui_up") or event.is_action("ui_down"):
		get_viewport().set_input_as_handled()           # trzymanie i gałka są w _process
		if event.is_pressed() and not event.is_echo() and not event is InputEventJoypadMotion:
			_tapped = 1 if event.is_action("ui_down") else -1
			_move(_tapped)
	elif event is InputEventKey and event.pressed:
		var step: int = {KEY_PAGEUP: -4, KEY_PAGEDOWN: 4, KEY_HOME: -99999, KEY_END: 99999}.get(event.keycode, 0)
		if step != 0:
			_move(step)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_move(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_drag = event.pressed and event.position.y > TOP and event.position.x > BAR_X - 24.0
			if _drag:
				_drag_to(event.position.y)
			elif event.pressed and event.position.y > TOP:
				_move(int((event.position.y - TOP + _scroll) / ROW_H) - _sel)
	elif event is InputEventMouseMotion and _drag:
		_drag_to(event.position.y)


func _drag_to(y: float) -> void:
	var k := clampf((y - TOP - 30.0) / (VIEW_H - 60.0), 0.0, 1.0)
	_move(roundi(k * (GameState.backlog.size() - 1)) - _sel)


# ---------------------------------------------------------------- rysowanie

func _draw_back(c: Control) -> void:
	c.draw_rect(Rect2(0, 0, 1920, 1080), Color(DEEP, 0.97))
	c.draw_texture_rect(PATTERN, Rect2(0, 0, 1920, 1080), true, Color(1, 1, 1, 0.06))
	c.draw_rect(Rect2(0, 0, 1920, TOP), Color(0.07, 0.02, 0.1, 0.85))
	c.draw_line(Vector2(0, TOP - 2), Vector2(1920, TOP - 2), PINK, 4)
	c.draw_dashed_line(Vector2(0, TOP - 12), Vector2(1920, TOP - 12), Color(PINK, 0.55), 2, 12)


func _draw_bar() -> void:
	var y0 := TOP + 24.0
	var h := VIEW_H - 48.0
	_bar.draw_rect(Rect2(BAR_X, y0, 12, h), Color(1, 1, 1, 0.1))
	var n := GameState.backlog.size()
	var grip := clampf(h * VIEW_H / maxf(n * ROW_H, 1.0), 44.0, h)
	var k := _sel / float(n - 1) if n > 1 else 0.0
	_bar.draw_rect(Rect2(BAR_X - 3, y0 + (h - grip) * k, 18, grip), PINK)


class Row extends Control:
	var index := -1
	var _name := ""
	var _tint := Color.WHITE
	var _face: Texture2D
	var _text: RichTextLabel
	var _on := false

	func _init() -> void:
		size = Vector2(1920, ROW_H)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_text = RichTextLabel.new()
		_text.bbcode_enabled = true
		_text.scroll_active = false
		_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_text.position = Vector2(TEXT_X, STRIP + 10)
		_text.size = Vector2(TEXT_W, ROW_H - STRIP - 14)
		_text.add_theme_font_override("normal_font", Fonts.BODY)
		_text.add_theme_constant_override("line_separation", -4)
		add_child(_text)

	func fill(who: String, text: String, id: String) -> void:
		_name = who
		var thought := who == ""
		var ch = DialogicResourceUtil.get_character_resource(id) if id != "" else null
		_tint = Hud.THOUGHT_COLOR if thought else (ch.color if ch != null else PINK)
		if _tint.get_luminance() < 0.3:               # ciemne imię na pasku musi być czytelne
			_tint = _tint.lerp(Color.WHITE, 0.35)
		var path := FACES + id + ".png"
		_face = load(path) if id != "" and not thought and ResourceLoader.exists(path) else null
		_text.add_theme_color_override("default_color", Hud.THOUGHT_COLOR if thought else Color.WHITE)
		_text.text = text
		var fs := TEXT_FS                             # długa kwestia: mniejsze litery, żeby się zmieściła
		_text.add_theme_font_size_override("normal_font_size", fs)
		while fs > 22 and _text.get_content_height() > _text.size.y:
			fs -= 2
			_text.add_theme_font_size_override("normal_font_size", fs)
		queue_redraw()

	func select(on: bool) -> void:
		if on == _on and _text.modulate.a < 1.01 and has_meta("set"):
			return
		set_meta("set", true)
		_on = on
		_text.modulate = Color.WHITE if on else Color(0.72, 0.7, 0.78)
		queue_redraw()

	func _draw() -> void:
		var w := 1920.0
		if _on:
			draw_polygon(PackedVector2Array([Vector2(0, STRIP), Vector2(w, STRIP), Vector2(w, ROW_H - 4), Vector2(0, ROW_H - 4)]),
					PackedColorArray([Color(_tint, 0.2), Color(_tint, 0.2), Color(_tint, 0.46), Color(_tint, 0.46)]))
			draw_rect(Rect2(0, 0, w, STRIP), _tint)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(62, 0), Vector2(w, 0), Vector2(w, STRIP), Vector2(98, STRIP)]), Color(0.05, 0.01, 0.08, 0.9))
		var line := _tint if _on else Color(LILAC, 0.35)
		draw_line(Vector2(0, ROW_H - 3), Vector2(w, ROW_H - 3), line, 3)
		var ink := DEEP if _on else Color(_tint, 0.5)
		# szew wzdłuż paska i trzy ukośne cięcia przed portretem
		var x0 := TEXT_X
		if _name != "":
			x0 += Fonts.NAME.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 30.0
		draw_dashed_line(Vector2(x0, STRIP / 2.0), Vector2(FACE_X - 150, STRIP / 2.0), Color(ink, 0.45), 2, 12)
		for i in 3:
			var x := FACE_X - 118 + i * 28
			draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 11, 0), Vector2(x + 47, STRIP), Vector2(x + 36, STRIP)]), Color(ink, 0.8 if _on else 0.35))
		if _name != "":
			draw_string(Fonts.NAME, Vector2(TEXT_X, 45), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, DEEP if _on else LILAC)
		if _face != null:
			_draw_face()

	func _draw_face() -> void:
		var box := Rect2(FACE_X, 6, 272, ROW_H - 16)
		var pts := PackedVector2Array([box.position, box.position + Vector2(236, 0), box.end, box.position + Vector2(36, box.size.y)])
		draw_colored_polygon(pts, DEEP.lerp(_tint, 0.45 if _on else 0.2))
		var h := 480.0 * box.size.y / box.size.x            # wysokość wycinka z pliku 480 x 660
		var uv := PackedVector2Array()
		for p in pts:
			uv.append(Vector2((p.x - box.position.x) / box.size.x, (118.0 + (p.y - box.position.y) / box.size.y * h) / 660.0))
		draw_colored_polygon(pts, Color.WHITE if _on else Color(0.62, 0.58, 0.7), uv, _face)
		var edge := pts.duplicate()
		edge.append(pts[0])
		draw_polyline(edge, Color.WHITE if _on else Color(_tint, 0.6), 4, true)
