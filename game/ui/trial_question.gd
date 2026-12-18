extends "res://game/ui/nonstop_debate.gd"
## Pytanie na rozprawie: odpowiedzi do wyboru na czas (dane: game/data/questions.gd).
## Serca, pomyłki, przegrana i okienko z kwestiami są wspólne z Nonstop Debate (klasa bazowa).
##
## Przebieg: szeroki, przechylony kadr -> pas z odpowiedziami i trumienna klepsydra ->
## dobra odpowiedź: pas znika, zbliżenie na Frankie, panel GOT IT! -> dialog idzie dalej.

signal _answer(i: int)           # -1 = koniec czasu

const QDATA := preload("res://game/data/questions.gd")
const GOT_IT := preload("res://game/ui/got_it_cutin.gd")
const SKULL := preload("res://art/ui/present_machine/skulette.png")
const BOX := preload("res://game/ui/dialog/box_panel_wide.tres")
const TAG := preload("res://game/ui/dialog/name_panel.tres")
const CYAN := Color("39d6ff")
const INK := Color("#150a1e")
const BAND_Y := 300.0
const BAND_H := 392.0
const ROW_H := 66.0
const ROW_X := 600.0
const CONFIRM := Rect2(1400, 712, 520, 66)
const BAR := Rect2(40, 978, 740, 74)         # pasek Confirm / Show question (dowody, spot selection)
const OPEN_TIME := 0.75          # tyle trwa wjazd panelu; dopiero potem można wybierać

var _q := {}
var _pick := -1
var _answered := -1
var _open := 0.0                 # s od otwarcia panelu
var _p := 0.0                    # widoczność panelu 0..1
var _q_left := 20.0
var _q_total := 20.0
var _slide: Array = []           # wysunięcie każdej odpowiedzi 0..1
var _tick := 0
var _asking := false             # pytanie pokazane ponownie (Show question)


func _ready() -> void:
	super()
	_use_profile = true
	_hint.visible = false
	_clock.visible = false
	_hearts.position = Vector2(1890 - _hearts.size.x * 0.6, 112)
	# okienko z kwestiami wygląda tak samo jak okno dialogu
	_box.position = Vector2(0, 790)
	_box.size = Vector2(1920, 290)
	var bg: Panel = _box.get_child(0)
	bg.add_theme_stylebox_override("panel", BOX)
	bg.size = _box.size
	_box_text.position = Vector2(106, 78)
	_box_text.size = Vector2(1690, 180)
	_box_name.add_theme_stylebox_override("normal", TAG)
	_box_name.add_theme_color_override("font_color", Color.WHITE)
	_box_name.add_theme_constant_override("outline_size", 0)
	_box_name.position = Vector2(106, -12)


func _default_time() -> float:
	return 20.0


func _load_question(id: String) -> Dictionary:
	return QDATA.QUESTIONS.get(id, {})


## Całe pytanie; wraca po dobrej odpowiedzi.
func play(id: String) -> void:
	_q = _load_question(id)
	if _q.is_empty():
		push_warning("Nie ma pytania '%s' w game/data/questions.gd" % id)
		return
	Dialogic.paused = true
	if Dialogic.has_subsystem("Voice"):
		Dialogic.Voice.stop_audio()
	var layout = get_tree().get_meta("dialogic_layout_node", null)
	_layout = layout if is_instance_valid(layout) else null
	if is_instance_valid(_layout):
		_layout_was = _layout.visible
		_layout.visible = false
	_scene = get_tree().current_scene
	if _scene != null and not _scene.has_method("trial_command"):
		_scene = null
	if GameState.trial_hp <= 0:
		GameState.trial_hp = GameState.trial_hp_max()
	_q_total = float(_q.get("time", _default_time())) * GameState.trial_time_scale()
	_state = "busy"
	_mood = _q.get("music", "")
	if _mood != "":
		Hud.trial_music(_mood)
	visible = true
	modulate.a = 1.0
	while true:
		var i: int = await _round()
		if i >= 0 and _q.answers[i].get("right", false):
			GameState.trial_mend()
			await _right()
			break
		if not await _mistake(i):
			_quit_to_title = true
			break
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = false
	_state = "off"
	if not _quit_to_title and _mood != "":
		Hud.trial_music_back()
	_mood = ""
	if is_instance_valid(_layout):
		_layout.visible = _layout_was
	if _quit_to_title:
		_quit_to_title = false
		Flow.mode = Flow.Mode.MENU
		Dialogic.end_timeline()
		Router.go_to_menu()


## Jedno podejście; zwraca numer odpowiedzi albo -1, gdy skończył się czas.
func _round() -> int:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pick = -1
	_answered = -1
	_open = 0.0
	_q_left = _q_total
	_tick = 0
	_slide.clear()
	for a in _q.answers:
		_slide.append(0.0)
	_camera("question")
	_box_name.visible = false                   # pytanie to myśl Frankie: bez imienia
	_box_text.text = _q.text
	_box_text.add_theme_color_override("font_color", THOUGHT)
	_box_text.visible_ratio = 0.0
	_box.visible = true
	create_tween().tween_property(_box_text, "visible_ratio", 1.0, String(_q.text).length() * 0.016)
	create_tween().tween_property(self, "_p", 1.0, 0.16)
	Sfx.play("question_open")
	_state = "question"
	var i: int = await _answer
	_state = "busy"
	_answered = i
	if i >= 0:
		Sfx.play("question_confirm")
		await get_tree().create_timer(0.22).timeout       # wybrana odpowiedź mignie
	var tw := create_tween()
	tw.tween_property(self, "_p", 0.0, 0.2)
	await tw.finished
	_box.visible = false
	return i


func _camera(kind: String) -> void:
	if _scene != null:
		_scene.trial_command(PackedStringArray(["shot", kind]))
		_scene.focus("Frankie")


func _right() -> void:
	if _scene != null:
		_scene.trial_command(PackedStringArray(["pose", "Frankie", "determined"]))
	_camera("answer")
	_hearts.visible = false
	await get_tree().create_timer(0.75).timeout
	Sfx.play("question_right")
	_voice("res://audio/voice/FRA/FRA_THAT_FILPPED_A_SWITCH.wav")
	var cut := GOT_IT.new()
	add_child(cut)
	await cut.play()
	await get_tree().create_timer(0.45).timeout
	_hearts.visible = true


## Pomyłka albo koniec czasu. Zwraca false, gdy gracz po przegranej wraca do menu.
func _mistake(i: int) -> bool:
	var who: String = _q.get("wrong_who", "Ghoulia")
	var line := ""
	if i < 0:
		Sfx.play("debate_timeout")
		var l: Array = QDATA.TIME_UP_LINES[randi() % QDATA.TIME_UP_LINES.size()]
		who = l[0]
		line = l[1]
	else:
		Sfx.play("question_wrong")
		var a: Dictionary = _q.answers[i]
		who = a.get("wrong_who", who)
		line = a.get("wrong", DATA.WRONG_LINES[randi() % DATA.WRONG_LINES.size()])
	if _scene != null:
		_scene.focus(who)
	await _say(who, line)
	if _scene != null:
		_scene.trial_command(PackedStringArray(["pose", "Frankie", "troubled"]))
		_scene.focus("Frankie")
		_scene.trial_command(PackedStringArray(["shake"]))
	_hearts.lose_piece()
	GameState.trial_mistakes += 1
	var k := randi() % DATA.FRANKIE_LINES.size()
	_voice(DATA.FRANKIE_VOICES[k % DATA.FRANKIE_VOICES.size()])
	await _say("Frankie", DATA.FRANKIE_LINES[k])
	if GameState.trial_hp <= 0 and not await _defeat():
		return false
	if _scene != null:
		_scene.trial_command(PackedStringArray(["pose", "Frankie", "thinking"]))
	return true


func _say(who: String, text: String, thought := false) -> void:
	_box_name.text = who
	_box_name.reset_size()
	await super(who, text, thought)


# ------------------------------------------- pasek Confirm / Show question (ekrany potomne)

func _confirm_rect() -> Rect2:
	return Rect2(BAR.position, Vector2(BAR.size.x * 0.45, BAR.size.y))


func _question_rect() -> Rect2:
	return Rect2(BAR.position + Vector2(BAR.size.x * 0.45, 0), Vector2(BAR.size.x * 0.55, BAR.size.y))


func _show_question(on: bool) -> void:
	_asking = on
	_box_name.visible = false
	_box_text.text = _q.text
	_box_text.add_theme_color_override("font_color", THOUGHT)
	_box_text.visible_ratio = 1.0
	_box.visible = on
	Sfx.play("ui_click" if on else "ui_back")


func _draw_bar() -> void:
	var r := BAR
	var pts := PackedVector2Array([Vector2(-20, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x - 42, r.end.y), Vector2(-20, r.end.y)])
	draw_colored_polygon(pts, Color(INK, 0.95))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3]]), CYAN, 5)
	_hint_key(Vector2(_confirm_rect().position.x + 16, r.position.y), "A" if _pad else "ENTER", "Confirm")
	_hint_key(Vector2(_question_rect().position.x + 6, r.position.y), "X" if _pad else "Q", "Show question")


func _hint_key(at: Vector2, key: String, label: String) -> void:
	var kw := Fonts.BOLD.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 28.0
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color.WHITE
	plate.set_corner_radius_all(8)
	draw_style_box(plate, Rect2(at + Vector2(0, 18), Vector2(kw, 38)))
	draw_string(Fonts.BOLD, at + Vector2(14, 46), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
	draw_string(Fonts.BOLD, at + Vector2(kw + 16, 50), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color.WHITE)


# ---------------------------------------------------------------- sterowanie

func _process(delta: float) -> void:
	if not visible:
		return
	if _state == "question":
		_open += delta
		if _open > OPEN_TIME:
			_q_left = maxf(_q_left - delta, 0.0)
			if _q_left <= 5.0 and _q_left > 0.0 and int(ceil(_q_left)) != _tick:
				_tick = int(ceil(_q_left))
				Sfx.play("question_tick")
			if _q_left <= 0.0:
				_answer.emit(-1)
	for i in _slide.size():
		_slide[i] = lerpf(_slide[i], 1.0 if i == _pick else 0.0, 1.0 - exp(-18.0 * delta))
	queue_redraw()


func _row_y(i: int) -> float:
	return BAND_Y + BAND_H / 2.0 - _q.answers.size() * ROW_H / 2.0 + i * ROW_H + 6.0


func _row_rect(i: int) -> Rect2:
	return Rect2(ROW_X - 60, _row_y(i), 1920 - ROW_X + 60, ROW_H)


func _choose(i: int) -> void:
	if i != _pick:
		_pick = i
		Sfx.play("ui_move")


## Następna / poprzednia odpowiedź; gdy nic nie wybrano, zaczyna od pierwszej albo ostatniej.
func _step(dir: int) -> void:
	var n: int = _q.answers.size()
	if _pick < 0:
		_choose(0 if dir > 0 else n - 1)
	else:
		_choose(posmod(_pick + dir, n))


func _confirm() -> void:
	if _pick >= 0 and _state == "question":
		_answer.emit(_pick)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _state != "question":
		super(event)
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadButton:
		_pad = true
	elif event is InputEventKey or event is InputEventMouse:
		_pad = false
	if _open < OPEN_TIME:
		return
	if event is InputEventMouseMotion:
		_choose_at(event.position)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if _choose_at(event.position) or CONFIRM.has_point(event.position):
					_confirm()
			MOUSE_BUTTON_WHEEL_UP:
				_step(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_step(1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var num: int = event.physical_keycode - KEY_1
		if num >= 0 and num < _q.answers.size():
			_choose(num)
		match event.physical_keycode:
			KEY_UP, KEY_W:
				_step(-1)
			KEY_DOWN, KEY_S:
				_step(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP:
				_step(-1)
			JOY_BUTTON_DPAD_DOWN:
				_step(1)
			JOY_BUTTON_A:
				_confirm()


func _choose_at(pos: Vector2) -> bool:
	for i in _q.answers.size():
		if _row_rect(i).has_point(pos):
			_choose(i)
			return true
	return false


# ---------------------------------------------------------------- rysowanie

func _draw() -> void:
	if _p <= 0.01 or _q.is_empty():
		return
	var a := _p
	var t := Time.get_ticks_msec() / 1000.0
	var y1 := BAND_Y + BAND_H
	# pas: ciemny fiolet w delikatną kratę, przeszyte różowe brzegi
	draw_rect(Rect2(0, BAND_Y, 1920, BAND_H), Color(0.07, 0.02, 0.12, 0.88 * a))
	for i in 32:
		draw_rect(Rect2(i * 60.0, BAND_Y, 22, BAND_H), Color(0.75, 0.2, 0.75, 0.05 * a))
	for i in 7:
		draw_rect(Rect2(0, BAND_Y + i * 60.0, 1920, 22), Color(0.3, 0.6, 1.0, 0.045 * a))
	for y in [BAND_Y, y1]:
		draw_line(Vector2(0, y), Vector2(1920, y), Color(INK, a), 14)
		draw_line(Vector2(0, y), Vector2(1920, y), Color(PINK, a), 7)
		var off: float = 20.0 if y == BAND_Y else -20.0
		for i in 60:
			draw_line(Vector2(i * 32.0, y + off), Vector2(i * 32.0 + 17.0, y + off), Color(1, 0.75, 0.9, 0.55 * a), 3)
	_draw_rows(a, t)
	_draw_tab(a, t)
	_draw_glass(a, t)
	_draw_time(a, t)
	_draw_confirm(a)


## Przycisk Confirm; przygaszony, dopóki nic nie wybrano.
func _draw_confirm(a: float) -> void:
	var slide := (1.0 - ease(clampf(_open / 0.22, 0.0, 1.0), 0.3)) * 560.0
	var r := CONFIRM
	var ca := a * (1.0 if _pick >= 0 else 0.6)
	var x := r.position.x + slide
	var pts := PackedVector2Array([Vector2(x, r.position.y), Vector2(2500, r.position.y), Vector2(2500, r.end.y), Vector2(x + 38, r.end.y)])
	draw_colored_polygon(pts, Color(INK, 0.92 * a))
	draw_polyline(PackedVector2Array([pts[1], pts[0], pts[3], pts[2]]), Color(CYAN, ca), 5)
	var key := "A" if _pad else "ENTER"
	var kw := Fonts.BOLD.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 28.0
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(1, 1, 1, ca)
	plate.set_corner_radius_all(8)
	draw_style_box(plate, Rect2(x + 62, r.position.y + 14, kw, 38))
	draw_string(Fonts.BOLD, Vector2(x + 76, r.position.y + 42), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(INK, ca))
	draw_string(Fonts.BOLD, Vector2(x + 62 + kw + 20, r.position.y + 47), "Confirm", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(1, 1, 1, ca))


func _coffin(c: Vector2, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(-w * 0.28, -h / 2), c + Vector2(w * 0.28, -h / 2), c + Vector2(w / 2, -h * 0.2),
			c + Vector2(w * 0.28, h / 2), c + Vector2(-w * 0.28, h / 2), c + Vector2(-w / 2, -h * 0.2)])


func _draw_rows(a: float, t: float) -> void:
	for i in _q.answers.size():
		var show := clampf((_open - 0.4 - i * 0.07) / 0.14, 0.0, 1.0) * a
		var y := _row_y(i)
		var k: float = _slide[i]
		var x := ROW_X - 60.0 * k + (1.0 - show) * 60.0
		var on: bool = i == _pick
		# ciemny pasek, na nim różowy dla wybranej (znika ku prawej krawędzi)
		draw_colored_polygon(PackedVector2Array([Vector2(ROW_X + 22, y + 3), Vector2(1920, y + 3), Vector2(1920, y + ROW_H - 3), Vector2(ROW_X, y + ROW_H - 3)]),
				Color(1, 1, 1, 0.07 * a))
		if k > 0.02:
			var c := PINK.darkened(0.12)
			if _answered == i and int(t * 18.0) % 2 == 0:
				c = Color.WHITE
			var solid := Color(c, a * k)
			var end := lerpf(x + 500.0, 1660.0, k)
			draw_polygon(PackedVector2Array([Vector2(x + 22, y + 2), Vector2(end - 260, y + 2), Vector2(end + 200, y + 2),
					Vector2(end + 200, y + ROW_H - 2), Vector2(end - 260, y + ROW_H - 2), Vector2(x, y + ROW_H - 2)]),
					PackedColorArray([solid, solid, Color(c, 0), Color(c, 0), solid, solid]))
			for j in 30:                                          # przeszycie wybranej odpowiedzi
				var sx := x + 108 + j * 34.0
				if sx < end - 250:
					draw_line(Vector2(sx, y + ROW_H - 9), Vector2(sx + 18, y + ROW_H - 9), Color(1, 0.85, 0.95, 0.75 * a * k), 2.5)
		# numer w trumience
		var cc := Vector2(x + 56, y + ROW_H / 2)
		draw_colored_polygon(_coffin(cc, 50, 58), Color(Color.WHITE if on else PINK, show))
		draw_colored_polygon(_coffin(cc, 40, 48), Color(PINK if on else INK, show))
		var num := str(i + 1)
		var nw := Fonts.CREEPY.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		draw_string(Fonts.CREEPY, cc + Vector2(-nw / 2, 12), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1, 1, 1, show))
		var base := Vector2(x + 108, y + ROW_H / 2 + 14)
		draw_string_outline(Fonts.BOLD, base, _q.answers[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 8, Color(INK, show))
		draw_string(Fonts.BOLD, base, _q.answers[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1, 1, 1, show))


## Neonowa plakietka ANSWER nad pasem; co jakiś czas mruga jak zepsuty neon.
func _draw_tab(a: float, t: float) -> void:
	var show := clampf((_open - 0.45) / 0.1, 0.0, 1.0) * a
	if show <= 0.0:
		return
	var y := BAND_Y
	var plate := PackedVector2Array([Vector2(436, y + 4), Vector2(470, y - 72), Vector2(790, y - 72), Vector2(824, y + 4)])
	draw_colored_polygon(plate, Color(INK, show))
	draw_polyline(plate, Color(PINK, show), 6)
	var f := fmod(t, 2.6)
	var lit := 0.25 if (f > 2.1 and f < 2.2) or (f > 2.28 and f < 2.42) else 1.0
	var w := Fonts.CREEPY.get_string_size("ANSWER", HORIZONTAL_ALIGNMENT_LEFT, -1, 68).x
	var at := Vector2(630 - w / 2.0, y - 12)
	draw_string_outline(Fonts.CREEPY, at, "ANSWER", HORIZONTAL_ALIGNMENT_LEFT, -1, 68, 24, Color(CYAN, 0.2 * show * lit))
	draw_string_outline(Fonts.CREEPY, at, "ANSWER", HORIZONTAL_ALIGNMENT_LEFT, -1, 68, 8, Color(CYAN, 0.8 * show * lit))
	draw_string(Fonts.CREEPY, at, "ANSWER", HORIZONTAL_ALIGNMENT_LEFT, -1, 68, Color(0.95, 1, 1, show * maxf(lit, 0.4)))


func _glass_w(y: float) -> float:            # połowa szerokości szkła na wysokości y (-150..150)
	var d := absf(y)
	return lerpf(9.0, 92.0, d / 96.0) if d < 96.0 else lerpf(92.0, 58.0, (d - 96.0) / 54.0)


func _sand(from_y: float, to_y: float, inset := 7.0) -> PackedVector2Array:
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	for i in 13:
		var y := lerpf(from_y, to_y, i / 12.0)
		var w := maxf(_glass_w(y) - inset, 2.0)
		l.append(Vector2(-w, y))
		r.append(Vector2(w, y))
	r.reverse()
	l.append_array(r)
	return l


## Klepsydra z dwóch trumiennych komór; wjeżdżając, robi pełny obrót.
func _draw_glass(a: float, t: float) -> void:
	var e := 1.0 - pow(1.0 - clampf(_open / 0.42, 0.0, 1.0), 3.0)
	var low := _q_left <= 5.0
	var wob := sin(t * 26.0) * 0.035 if low and _state == "question" else 0.0
	draw_set_transform(Vector2(345, BAND_Y + BAND_H / 2.0 + 12), 0.26 - TAU * (1.0 - e) + wob, Vector2.ONE * lerpf(0.6, 1.0, e))
	var f := _q_left / _q_total
	draw_colored_polygon(_sand(-150, 150, 0.0), Color(0.2, 0.45, 0.75, 0.3 * a))
	var sand := Color("ff3f5e") if low else PINK
	if f > 0.02:
		draw_colored_polygon(_sand(lerpf(-8.0, -126.0, f), -1.0), Color(sand, a))
	if f < 0.98:
		draw_colored_polygon(_sand(lerpf(142.0, 40.0, 1.0 - f), 147.0), Color(sand, a))
	if f > 0.01 and f < 0.999:
		draw_line(Vector2.ZERO, Vector2(0, 144), Color(sand, a), 5)
	var shape := PackedVector2Array([Vector2(-58, -150), Vector2(58, -150), Vector2(92, -96), Vector2(9, 0), Vector2(92, 96), Vector2(58, 150),
			Vector2(-58, 150), Vector2(-92, 96), Vector2(-9, 0), Vector2(-92, -96), Vector2(-58, -150)])
	draw_polyline(shape, Color(CYAN, 0.28 * a), 16)
	draw_polyline(shape, Color(CYAN, a), 6)
	for s in [-1.0, 1.0]:                        # słupki i przeszyte listwy
		draw_line(Vector2(114 * s, -158), Vector2(114 * s, 158), Color(INK, a), 14)
		draw_line(Vector2(114 * s, -158), Vector2(114 * s, 158), Color(PINK, a), 7)
		draw_rect(Rect2(-134, 164 * s - 13, 268, 26), Color(INK, a))
		draw_rect(Rect2(-130, 164 * s - 9, 260, 18), Color(PINK, a))
		for j in 8:
			draw_line(Vector2(-117 + j * 32, 164 * s), Vector2(-101 + j * 32, 164 * s), Color(1, 0.85, 0.95, a), 3)
	draw_set_transform(Vector2.ZERO)


## Zegar 00:19:462; cyfry mają stałą szerokość, więc nie skaczą.
func _draw_time(a: float, t: float, at := Vector2(520, BAND_Y + BAND_H + 18)) -> void:
	var ms := int(_q_left * 1000.0)
	var text := "%02d:%02d:%03d" % [ms / 60000, (ms / 1000) % 60, ms % 1000]
	var vis := int(clampf((_open - 0.2) / 0.3, 0.0, 1.0) * text.length())
	var col := Color("ffd23c")
	if _q_left <= 5.0:
		col = Color("ff4f6e").lerp(Color.WHITE, 0.5 + 0.5 * sin(t * 14.0))
	var x := at.x
	for i in text.length():
		var adv := 18.0 if text[i] == ":" else 32.0
		if i >= text.length() - vis:
			var w := Fonts.STAMP.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
			var p := Vector2(x + (adv - w) / 2.0, at.y)
			draw_string_outline(Fonts.STAMP, p, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 50, 16, Color(INK, a))
			draw_string(Fonts.STAMP, p, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color(col, a))
		x += adv
