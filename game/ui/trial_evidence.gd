extends "res://game/ui/trial_question.gd"
## Wybór dowodu na rozprawie: pytanie z polem "evidence" w game/data/questions.gd.
## Najpierw pytanie w okienku, potem lista zdobytych Kul Prawdy na bębnie, zdjęcie i opis.
## Czas, serca, pomyłki i panel GOT IT! są wspólne ze zwykłym pytaniem (klasa bazowa).

const CREST := preload("res://art/ui/icoffin/rules/crest.png")
const LIST_X := 150.0
const LIST_Y := 250.0
const LIST_ROW := 78.0
const VISIBLE_ROWS := 8
const DESC := Rect2(850, 742, 960, 296)      # okienko z opisem (przewijane)

var _ui: Control                 # zdjęcie i opis (wjeżdżają z prawej)
var _photo: TextureRect
var _crest: TextureRect
var _no_photo: Label
var _title: Label
var _desc: Label
var _scroll := 0.0               # pierwszy widoczny dowód (płynnie)
var _drum := 0.0
var _shown := -1                 # który dowód jest teraz opisany


func _ready() -> void:
	super()
	_ui = Control.new()
	_ui.size = Vector2(1920, 1080)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.visible = false
	add_child(_ui)
	move_child(_ui, _box.get_index())          # pod okienkiem z kwestiami
	# przekrzywione zdjęcie w białej ramce
	var card := Control.new()
	card.position = Vector2(1330, 214)
	card.size = Vector2(540, 318)
	card.pivot_offset = card.size / 2
	card.rotation_degrees = 4.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.draw.connect(_draw_card.bind(card))
	_ui.add_child(card)
	_crest = _picture(card, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	_crest.texture = CREST
	_crest.size.y -= 48.0                      # miejsce na napis pod herbem
	_crest.modulate = Color(1, 1, 1, 0.28)
	_no_photo = _text(card, Fonts.HEADER, 30, Rect2(0, 262, 540, 40))
	_no_photo.text = "NO PHOTO ON FILE"
	_no_photo.modulate.a = 0.75
	_photo = _picture(card, TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	_title = _text(_ui, Fonts.HEADER, 54, Rect2(850, 650, 1010, 70))
	_title.clip_text = true
	var clip := Control.new()
	clip.position = DESC.position
	clip.size = DESC.size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(clip)
	_desc = _text(clip, Fonts.BODY, 36, Rect2(0, 0, DESC.size.x, 0))
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _picture(parent: Control, mode: TextureRect.StretchMode) -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = mode
	r.position = Vector2(12, 12)
	r.size = parent.size - Vector2(24, 24)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _text(parent: Control, font: Font, fs: int, r: Rect2) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = r.position
	l.size = r.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _default_time() -> float:
	return 60.0


## Odpowiedziami są zdobyte Kule Prawdy; właściwa jest na liście zawsze, żeby nie utknąć.
func _load_question(id: String) -> Dictionary:
	var q: Dictionary = super(id).duplicate(true)
	if q.is_empty():
		return q
	var right: Array = q.evidence if q.evidence is Array else [q.evidence]
	var replies: Dictionary = q.get("wrong", {})
	q.answers = []
	for item in GameState.all_evidence():
		if not item.id in right and not GameState.is_true("kule." + item.id):
			continue
		var a := {"text": item.title, "item": item, "right": item.id in right}
		if replies.has(item.id):
			a.wrong_who = replies[item.id][0]
			a.wrong = replies[item.id][1]
		q.answers.append(a)
	if not q.answers.any(func(a): return a.right):
		push_warning("Pytanie '%s': nie ma Kuli %s w game/data/kule" % [id, right])
		return {}
	return q


func _round() -> int:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_p = 0.0
	_ui.visible = false
	_slide.clear()
	if _scene != null:
		_scene.trial_command(PackedStringArray(["pose", "Frankie", "thinking"]))
	_camera("evidence")
	await _say("", _q.text, true)
	# lista
	_pick = 0
	_shown = -1
	_answered = -1
	_scroll = 0.0
	_asking = false
	_open = 0.0
	_q_left = _q_total
	_tick = 0
	for a in _q.answers:
		_slide.append(0.0)
	_ui.visible = true
	create_tween().tween_property(self, "_p", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Sfx.play("question_evidence")
	_state = "question"
	var i: int = await _answer
	_state = "busy"
	_answered = i
	_box.visible = false
	if i >= 0:
		Sfx.play("question_confirm")
		await get_tree().create_timer(0.22).timeout
	var tw := create_tween()
	tw.tween_property(self, "_p", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw.finished
	_ui.visible = false
	return i


func _process(delta: float) -> void:
	super(delta)
	if not visible or not _ui.visible or _pick < 0:
		return
	_ui.position.x = (1.0 - _p) * 1150.0
	var n: int = _q.answers.size()
	var first := clampi(_pick - VISIBLE_ROWS + 2, 0, maxi(n - VISIBLE_ROWS, 0))
	if _pick < _scroll + 1.0:
		first = clampi(_pick - 1, 0, maxi(n - VISIBLE_ROWS, 0))
	elif _pick <= roundi(_scroll) + VISIBLE_ROWS - 2:
		first = roundi(_scroll)
	_scroll = lerpf(_scroll, first, 1.0 - exp(-16.0 * delta))
	_drum = lerpf(_drum, _pick * TAU / 6.0, 1.0 - exp(-12.0 * delta))
	if _shown != _pick:
		_shown = _pick
		var item: EvidenceItem = _q.answers[_pick].item
		_title.text = item.title
		_desc.text = item.description
		_desc.position.y = 0.0
		_desc.size = Vector2(DESC.size.x, 0)
		_photo.texture = item.image
		_crest.visible = item.image == null
		_no_photo.visible = item.image == null


# ---------------------------------------------------------------- sterowanie

func _row_y(i: int) -> float:
	return LIST_Y + (i - _scroll) * LIST_ROW


func _row_rect(i: int) -> Rect2:
	if i < _scroll - 0.5 or i > _scroll + VISIBLE_ROWS - 0.5:
		return Rect2()
	return Rect2(LIST_X - 20, _row_y(i), 620, LIST_ROW - 8)


func _scroll_desc(by: float) -> void:
	var room := maxf(_desc.get_minimum_size().y - DESC.size.y, 0.0)
	_desc.position.y = clampf(_desc.position.y + by, -room, 0.0)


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
	if _open < 0.35 or event is InputEventMouseMotion or not event.is_pressed() or event.is_echo():
		return
	if _asking:                                # pytanie na wierzchu: dowolny przycisk je chowa
		if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
			_show_question(false)
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if _confirm_rect().has_point(event.position):
					_confirm()
				elif _question_rect().has_point(event.position):
					_show_question(true)
				else:                          # klik wybiera, klik w wybrany zatwierdza
					var was := _pick
					if _choose_at(event.position) and _pick == was:
						_confirm()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				var up: bool = event.button_index == MOUSE_BUTTON_WHEEL_UP
				if event.position.x > 820:
					_scroll_desc(50.0 if up else -50.0)
				else:
					_step(-1 if up else 1)
	elif event is InputEventKey:
		match event.physical_keycode:
			KEY_UP, KEY_W:
				_step(-1)
			KEY_DOWN, KEY_S:
				_step(1)
			KEY_PAGEUP:
				_scroll_desc(90.0)
			KEY_PAGEDOWN:
				_scroll_desc(-90.0)
			KEY_Q:
				_show_question(true)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm()
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_DPAD_UP:
				_step(-1)
			JOY_BUTTON_DPAD_DOWN:
				_step(1)
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER:
				_scroll_desc(90.0)
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER:
				_scroll_desc(-90.0)
			JOY_BUTTON_X:
				_show_question(true)
			JOY_BUTTON_A:
				_confirm()


# ---------------------------------------------------------------- rysowanie

func _draw() -> void:
	if _p <= 0.01 or _slide.is_empty():
		return
	var t := Time.get_ticks_msec() / 1000.0
	var left := (_p - 1.0) * 900.0             # lewa strona wjeżdża z lewej, prawa z prawej
	var right := (1.0 - _p) * 1150.0
	_draw_shards(left, right, t)
	draw_set_transform(Vector2(left, 0))
	_draw_cylinder(Vector2(170, 800), 470.0, _drum, 0.92)
	_draw_list()
	_draw_bar()
	draw_set_transform(Vector2(right, 0))
	_draw_info()
	draw_set_transform(Vector2.ZERO)
	# zegar u góry na środku
	var y := (_p - 1.0) * 130.0
	var plate := PackedVector2Array([Vector2(750, y - 10), Vector2(1170, y - 10), Vector2(1128, y + 82), Vector2(792, y + 82)])
	draw_colored_polygon(plate, Color(INK, 0.92))
	draw_polyline(PackedVector2Array([plate[0], plate[3], plate[2], plate[1]]), PINK, 5)
	for i in 10:
		draw_line(Vector2(812 + i * 30, y + 72), Vector2(828 + i * 30, y + 72), Color(1, 0.75, 0.9, 0.6), 3)
	_draw_time(_p, t, Vector2(846, y + 56))


## Kolorowe trójkąty jak odłamki witraża na brzegach ekranu; powoli zmieniają kolor.
func _draw_shards(left: float, right: float, t: float) -> void:
	var cols := [Color("ff2e8b"), Color("7b2bd6"), Color("19b8e6"), Color("3a1466")]
	var tris := [
		[left, [Vector2(0, 170), Vector2(130, 250), Vector2(0, 420)]], [left, [Vector2(0, 420), Vector2(130, 250), Vector2(60, 620)]],
		[right, [Vector2(1920, 180), Vector2(1800, 250), Vector2(1920, 470)]], [right, [Vector2(1920, 470), Vector2(1800, 250), Vector2(1850, 640)]],
		[right, [Vector2(1920, 470), Vector2(1850, 640), Vector2(1920, 800)]]]
	for i in tris.size():
		var c: Color = cols[i % 4].lerp(cols[(i + 1) % 4], 0.5 + 0.5 * sin(t * 0.9 + i * 1.7))
		var pts := PackedVector2Array()
		for p in tris[i][1]:
			pts.append(p + Vector2(tris[i][0], 0))
		draw_colored_polygon(pts, Color(c, 0.8))
		pts.append(pts[0])
		draw_polyline(pts, Color(1, 0.6, 0.9, 0.8), 2.5)


func _draw_list() -> void:
	var n: int = _q.answers.size()
	# suwak listy
	var y0 := LIST_Y
	var y1 := LIST_Y + VISIBLE_ROWS * LIST_ROW - 10.0
	draw_line(Vector2(92, y0), Vector2(92, y1), Color(INK, 0.9), 9)
	draw_line(Vector2(92, y0), Vector2(92, y1), Color.WHITE, 3)
	draw_circle(Vector2(92, lerpf(y0, y1, float(_pick) / maxf(n - 1.0, 1.0))), 12, PINK)
	if _scroll > 0.4:
		draw_colored_polygon(PackedVector2Array([Vector2(390, y0 - 34), Vector2(412, y0 - 12), Vector2(368, y0 - 12)]), PINK_HI)
	if _scroll < n - VISIBLE_ROWS - 0.4:
		draw_colored_polygon(PackedVector2Array([Vector2(390, y1 + 34), Vector2(412, y1 + 12), Vector2(368, y1 + 12)]), PINK_HI)
	for i in n:
		var a := clampf(i - _scroll + 1.0, 0.0, 1.0) * clampf(_scroll + VISIBLE_ROWS - i, 0.0, 1.0)
		if a <= 0.01:
			continue
		var k: float = _slide[i]
		var on: bool = i == _pick
		var y := _row_y(i)
		var x := LIST_X + 44.0 * k
		var title: String = _q.answers[i].text
		var fs := 38
		var tw := Fonts.BOLD.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if tw > 440.0:
			fs = int(fs * 440.0 / tw)
			tw = 440.0
		var w := tw + 104.0
		var h := 58.0
		# Kula Prawdy: trumienka z numerem i pasek z tytułem zakończony jak nabój
		var body := PackedVector2Array([Vector2(x, y + 5), Vector2(x + w, y + 5)])
		for j in 9:
			var an := -PI / 2 + PI * j / 8.0
			body.append(Vector2(x + w + cos(an) * 30.0, y + 5 + h / 2 + sin(an) * h / 2))
		body.append(Vector2(x, y + 5 + h))
		var bg := Color(INK, 0.93).lerp(PINK, k)
		if _answered == i and int(Time.get_ticks_msec() / 55.0) % 2 == 0:
			bg = Color.WHITE
		draw_colored_polygon(body, Color(bg, bg.a * a))
		body.append(body[0])
		draw_polyline(body, Color(Color.WHITE if on else PINK, a), 5.0 if on else 3.0)
		var cc := Vector2(x + 38, y + 5 + h / 2)
		draw_colored_polygon(_coffin(cc, 36, 44), Color(Color.WHITE if on else PINK, a))
		draw_colored_polygon(_coffin(cc, 24, 32), Color(PINK if on else INK, a))
		var base := Vector2(x + 72, y + 5 + h / 2 + fs * 0.36)
		draw_string_outline(Fonts.BOLD, base, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(INK, a))
		draw_string(Fonts.BOLD, base, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))


## Ciemny panel z ukośnym, przeszytym brzegiem pod tytuł i opis.
func _draw_info() -> void:
	var a := Vector2(800, 668)
	var b := Vector2(1960, 560)
	draw_colored_polygon(PackedVector2Array([a, b, Vector2(1960, 1090), Vector2(760, 1090)]), Color(0.07, 0.02, 0.12, 0.9))
	draw_polyline(PackedVector2Array([Vector2(760, 1090), a, b]), INK, 14)
	draw_polyline(PackedVector2Array([Vector2(760, 1090), a, b]), PINK, 7)
	var d := (b - a).normalized()
	for i in 36:
		var p := a + d * (14.0 + i * 32.0) + Vector2(4, 20)
		draw_line(p, p + d * 17.0, Color(1, 0.75, 0.9, 0.55), 3)
	draw_line(Vector2(850, 726), Vector2(1860, 726), CYAN, 3)
	# suwak opisu, gdy nie mieści się cały
	var full := _desc.get_minimum_size().y
	if full > DESC.size.y + 2.0:
		var h := DESC.size.y * DESC.size.y / full
		draw_rect(Rect2(1846, DESC.position.y, 10, DESC.size.y), Color(1, 1, 1, 0.15))
		draw_rect(Rect2(1846, DESC.position.y - _desc.position.y / full * DESC.size.y, 10, h), PINK)


func _draw_card(card: Control) -> void:
	var r := Rect2(Vector2.ZERO, card.size)
	card.draw_rect(Rect2(Vector2(10, 14), card.size), Color(0, 0, 0, 0.5))
	card.draw_rect(r, Color.WHITE)
	card.draw_rect(r.grow(-12), Color("#2a1438"))
	# taśma na rogach
	for s in [[Vector2(18, 4), -0.7], [Vector2(card.size.x - 18, 4), 0.7]]:
		card.draw_set_transform(s[0], s[1])
		card.draw_rect(Rect2(-52, -15, 104, 30), Color(PINK, 0.85))
		card.draw_set_transform(Vector2.ZERO)
