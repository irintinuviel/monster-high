extends "res://game/ui/icoffin_sheet.gd"
## Regulamin w iCoffinie (aplikacja Regulations): pełny ekran, jedna zasada na slajd.
## Wygląd wspólny z kartą ucznia: game/ui/icoffin_sheet.gd.
##
## Q / E, strzałki, kółko myszy, klik w numer na pasku albo w różową strzałkę = zmiana zasady.
## Esc albo prawy przycisk myszy = wstecz.
## Treść zasad: stała RULES w game/ui/icoffin.gd. Herb: tools/regulations_ui.py.

const DIR := "res://art/ui/icoffin/rules/"
const VIEW := Rect2(20, 286, 1880, 486)            # okienko z herbem
const TEXT := Rect2(20, 782, 1880, 262)            # fioletowe pole z treścią
const EMBLEM := 452.0

var rules: Array = []
var index := 0

var _strip: Control
var _tiles: Array[Control] = []
var _slide: Control          # herb z numerem (przesuwa się przy zmianie slajdu)
var _number: Label
var _text: Label
var _arrows: Array[Button] = []
var _tween: Tween
var _t := 0.0


func _ready() -> void:
	_build()


func open(list: Array, i := 0) -> void:
	rules = list
	index = clampi(i, 0, rules.size() - 1)
	for c in _strip.get_children():
		c.queue_free()
	_tiles = _build_tiles(_strip, rules.size(), show_rule)
	for k in _tiles.size():
		var n := _label(str(k + 1), Fonts.NAME, 56, Color.WHITE)
		n.size = _tiles[k].size
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_tiles[k].add_child(n)
	_fill()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


## Przejście o dir slajdów (-1 / 1); na końcach się zatrzymuje.
func step(dir: int) -> void:
	show_rule(index + dir)


func show_rule(i: int) -> void:
	i = clampi(i, 0, rules.size() - 1)
	if i == index:
		return
	var dir := signi(i - index)
	index = i
	Sfx.play("ui_move", -4.0, 0.05)
	if _tween:
		_tween.kill()
	_fill()
	_slide.position.x = 130.0 * dir
	_slide.modulate.a = 0.0
	_text.position.x = 60 + 90.0 * dir
	_text.modulate.a = 0.0
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_slide, "position:x", 0.0, 0.28)
	_tween.tween_property(_slide, "modulate:a", 1.0, 0.2)
	_tween.tween_property(_text, "position:x", 60.0, 0.28)
	_tween.tween_property(_text, "modulate:a", 1.0, 0.2)


## PageUp / PageDown to LB / RB na padzie.
func handle_input(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed):
		return false
	match event.physical_keycode:
		KEY_Q, KEY_LEFT, KEY_PAGEUP:
			step(-1)
		KEY_E, KEY_RIGHT, KEY_PAGEDOWN:
			step(1)
		_:
			return false
	return true


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			step(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			step(1)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta                                  # strzałki lekko "oddychają" na boki
	var d := sin(_t * 4.0) * 5.0
	_arrows[0].position.x = 960 - 370 - d
	_arrows[1].position.x = 960 + 370 - _arrows[1].size.x + d


func _fill() -> void:
	_number.text = str(index + 1)
	_text.text = str(rules[index])
	_arrows[0].visible = index > 0
	_arrows[1].visible = index < rules.size() - 1
	_style_tiles(_tiles, index)


func _build() -> void:
	_build_sheet("Regulations", load(DIR + "crest.png"), "MONSTER HIGH STUDENT RULES", step, false)
	_strip = Control.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)

	# okienko: gładka poświata, znak wodny z herbu i herb z numerem zasady zamiast monogramu
	var frame := _glow_frame(VIEW.position, VIEW.size)
	var mark := _picture(frame, load(DIR + "crest.png"), VIEW.size / 2.0 - Vector2(450, 450), Vector2(900, 900))
	mark.modulate = Color(1, 1, 1, 0.07)
	_slide = Control.new()
	_slide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_slide)
	var c := VIEW.size / 2.0
	_picture(_slide, load(DIR + "emblem.png"), c - Vector2.ONE * EMBLEM / 2.0, Vector2.ONE * EMBLEM)
	_number = _label("1", Fonts.NAME, 150, Color.WHITE)
	_number.size = Vector2(220, 180)
	_number.position = c + Vector2(-8, 10) - _number.size / 2.0
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_slide.add_child(_number)
	for dir in [-1, 1]:
		_arrows.append(_arrow(dir))

	var box := _panel(TEXT.position, TEXT.size, PURPLE)
	box.clip_contents = true
	add_child(box)
	_text = _label("", Fonts.BODY, 48, Color.WHITE)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.position = Vector2(60, 10)
	_text.size = TEXT.size - Vector2(120, 20)
	box.add_child(_text)


func _arrow(dir: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.size = Vector2(90, 110)
	b.position.y = VIEW.get_center().y - 55
	b.pressed.connect(step.bind(dir))
	b.draw.connect(func():
		var col := Color("#ff8cc0") if b.is_hovered() else PINK
		var pts := PackedVector2Array([Vector2(45 - 14 * dir, 25), Vector2(45 + 14 * dir, 55), Vector2(45 - 14 * dir, 85)])
		b.draw_polyline(pts, col, 17.0, true)
		for p in pts:                        # zaokrąglone końce i czubek
			b.draw_circle(p, 8.5, col, true, -1.0, true))
	add_child(b)
	return b
