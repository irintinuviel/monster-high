extends "res://game/ui/trial_question.gd"
## Anagram na rozprawie, "Scrambled Stitches": pytanie z polem "word" w game/data/questions.gd.
## Litery są ukryte na guzikach. Co kilka sekund przez ekran przejeżdża snop światła
## i wtedy je widać; trzeba zebrać litery słowa po kolei (w ciemności też wolno).
## Skupienie (Shift / prawy przycisk): dopóki jest wciśnięte, od środka rośnie koło światła i odsłania
## litery. Po puszczeniu albo gdy skończy się energia, szybko się zwija.

const BOARD := preload("res://game/ui/anagram_board.gdshader")
const FIGURE := preload("res://game/ui/anagram_figure.gdshader")
const LIT := preload("res://game/ui/anagram_lit.gdshader")
const FRANKIE := preload("res://art/sprites/FRA/FRA_01_thinking.png")
const COUNT := 20                # ile guzików
const R := 56.0
const FIELD := Rect2(-70, 190, 2060, 800)
const DARK_TIME := 3.6           # przerwa między światłami
const SWEEP := 1.9               # tyle jedzie snop
const DISC_R := 860.0            # największe koło skupienia
const DISC_GROW := 300.0         # px/s na początku, im większe, tym wolniej rośnie
const DISC_SHRINK := 3400.0      # px/s po puszczeniu
const SKULL_COINS := 5           # nagroda za ukrytą skulette
const CELL := 152                # kratka arkusza z gotowymi guzikami
const GOLD := Color("ffd23c")
const RED := Color("ff3f5e")
## guziki w barwach Monster High: róż, błękit, fiolet, magenta, morski, lawenda
## Kolor guzika dla każdej litery A-Z (inny dla każdej), z palety Monster High z folderu inspo:
## róże i magenty, fiolety, błękity i turkusy, limonka Frankie, koral, złoto.
const COLORS := [
	Color("ff2e8b"), Color("2fc4f0"), Color("9a3df0"), Color("8fd14f"), Color("e5442d"), Color("d4157a"),
	Color("14a3b8"), Color("b07cff"), Color("f5a623"), Color("ff6fb5"), Color("2d72e5"), Color("6a1fb0"),
	Color("3fd6b4"), Color("c2185b"), Color("5ec8ff"), Color("e52dce"), Color("a6c93a"), Color("ff8a5c"),
	Color("7b52e0"), Color("0f8a9c"), Color("ff4f6d"), Color("c77dff"), Color("1e9be5"), Color("d9a520"),
	Color("ad2bd6"), Color("4caf8a"),
]
const TITLE_TIME := 1.95
const BURST := 1.05              # wtedy tytuł wybucha kolorem

var _word := ""
var _got := 0                    # ile liter już jest
var _orbs: Array = []            # {at, vel, ch, skull, pop}
var _stage: Control
var _dark: Control               # zakryte guziki
var _lit: Control                # to samo z literami, widoczne tylko w świetle
var _title: Control
var _mats: Array = []
var _sheet: SubViewport          # guziki narysowane raz, potem tylko przesuwane
var _cells := {}                 # litera (albo "" = zakryta, "*" = skulette) -> numer kratki
var _hot := -1                   # guzik pod celownikiem
var _to := Vector2(960, 900)     # dokąd idzie celownik
var _lamp := 0                   # 0 ciemno, 1 jedzie snop
var _disc := 0.0                 # promień koła skupienia
var _spent := false              # energia się skończyła: trzeba puścić i wcisnąć od nowa
var _lamp_t := 0.0
var _lamp_n := 0
var _fly := {}                   # litera lecąca na swoje miejsce
var _mark := ""                  # CORRECT! / WRONG!
var _mark_t := 0.0
var _note_t := -1.0              # tabliczka o ukrytej skulette
var _title_t := -1.0


func _ready() -> void:
	super()
	_stage = _layer(self)
	_stage.show_behind_parent = true             # napisy i celownik (_draw) są nad planszą
	_stage.visible = false
	var board := ColorRect.new()
	board.size = Vector2(1920, 1080)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.material = _material(BOARD)
	_stage.add_child(board)
	var fig := TextureRect.new()
	fig.texture = FRANKIE
	fig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fig.size = FRANKIE.get_size()          # sprite po upscalu 2x (wcześniej rozmiar * 2)
	fig.position = Vector2(170, 60)
	fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fig.material = _material(FIGURE)
	_stage.add_child(fig)
	_dark = _layer(_stage)
	_dark.draw.connect(_draw_orbs.bind(false))
	_lit = _layer(_stage)
	_lit.material = _material(LIT)
	_lit.draw.connect(_draw_orbs.bind(true))
	_sheet = SubViewport.new()
	_sheet.transparent_bg = true
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sheet)
	var pen := Control.new()
	pen.draw.connect(_draw_sheet.bind(pen))
	_sheet.add_child(pen)
	_title = _layer(self)
	_title.draw.connect(_draw_title)


func _layer(parent: Control) -> Control:
	var c := Control.new()
	c.size = Vector2(1920, 1080)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _material(s: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = s
	_mats.append(m)
	return m


func _default_time() -> float:
	return 300.0


## Cały anagram; wraca, gdy słowo jest ułożone.
func play(id: String) -> void:
	_q = _load_question(id)
	_word = String(_q.get("word", "")).to_upper()
	if _word.strip_edges() == "":
		push_warning("Nie ma anagramu '%s' w game/data/questions.gd" % id)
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
	_frame_was = Hud._frame.visible
	if GameState.trial_hp <= 0:
		GameState.trial_hp = GameState.trial_hp_max()
	_q_total = float(_q.get("time", _default_time())) * GameState.trial_time_scale()
	_state = "busy"
	_got = 0
	_p = 0.0
	_focus = 1.0
	_hearts.visible = false
	visible = true
	modulate.a = 1.0
	if _scene != null:
		_scene.trial_command(PackedStringArray(["pose", "Frankie", "thinking"]))
	_camera("evidence")
	await _say("", _q.text, true)
	Hud.set_frame_visible(false)
	_deal()
	_mood = _q.get("music", "anagram")
	Hud.trial_music(_mood, 0.4)
	await _show_title()
	while _got < _word.length():
		_state = "question"
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		var i: int = await _answer
		_state = "busy"
		if i >= 0 and _orbs[i].skull:
			await _found_skulette(i)
		elif i >= 0 and _orbs[i].ch == _word[_got]:
			await _take(i)
		elif not await _miss(i):
			_quit_to_title = true
			break
	if not _quit_to_title:
		GameState.trial_mend()
		await _complete()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = false
	modulate.a = 1.0
	_stage.visible = false
	_hearts.visible = true
	_asking = false
	_focusing = false
	_state = "off"
	if not _quit_to_title:
		Hud.trial_music_back()
	_mood = ""
	Hud.set_frame_visible(_frame_was)
	if is_instance_valid(_layout):
		_layout.visible = _layout_was
	if _quit_to_title:
		_quit_to_title = false
		Flow.mode = Flow.Mode.MENU
		Dialogic.end_timeline()
		Router.go_to_menu()


# ---------------------------------------------------------------- guziki

## Rozkłada guziki: litery słowa po równo, "extra" to litery-zmyłki, jeden guzik ma skulette.
func _deal() -> void:
	_orbs.clear()
	var pool := []
	for ch in _word:
		if ch != " ":
			pool.append(ch)
	for ch in String(_q.get("extra", "")).to_upper():
		if ch != " ":
			pool.append(ch)
	_skip_spaces()
	for i in COUNT:
		var at := Vector2.ZERO
		for attempt in 40:                       # możliwie daleko od siebie
			at = Vector2(randf_range(60, 1860), randf_range(FIELD.position.y + R, FIELD.end.y - R))
			if _orbs.all(func(o): return o.at.distance_to(at) > 2.3 * R):
				break
		_orbs.append({"at": at, "vel": _drift(), "ch": pool[i % pool.size()], "skull": i == COUNT - 1, "pop": 0.0})
	_enough()
	_cells = {"": 0, "*": 1}
	for ch in pool:
		if not _cells.has(ch):
			_cells[ch] = _cells.size()
	_sheet.size = Vector2i(CELL * _cells.size(), CELL)
	_sheet.get_child(0).queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	_lamp = 0
	_lamp_t = DARK_TIME - 0.9                    # pierwszy snop rusza prawie od razu
	_lamp_n = 0
	_disc = 0.0
	_q_left = _q_total
	_tick = 0
	_to = Vector2(960, 900)
	_reticle = _to


func _drift() -> Vector2:
	return Vector2(randf_range(26, 60) * (1.0 if randf() < 0.5 else -1.0), randf_range(-26, 26))


func _skip_spaces() -> void:
	while _got < _word.length() and _word[_got] == " ":
		_got += 1


## Na planszy są zawsze co najmniej dwa guziki z następną literą. Zmieniają się tylko te,
## których litera nie będzie już potrzebna, żeby nie psuć tego, co gracz zapamiętał.
func _enough() -> void:
	if _got >= _word.length():
		return
	var need := _word[_got]
	var have := _orbs.filter(func(o): return not o.skull and o.ch == need).size()
	var rest := _word.substr(_got)
	for strict in [true, false]:
		for o in _orbs:
			if have >= 2:
				return
			if not o.skull and o.ch != need and (not strict or not rest.contains(o.ch)):
				o.ch = need
				have += 1


## Zebrany guzik odchodzi, nowy wpływa zza brzegu ekranu.
func _replace(i: int, ch: String) -> void:
	var left := randf() < 0.5
	var v := _drift()
	v.x = absf(v.x) * (1.0 if left else -1.0)
	_orbs[i] = {"at": Vector2(FIELD.position.x if left else FIELD.end.x, randf_range(260, 920)), "vel": v, "ch": ch, "skull": false, "pop": 0.0}
	_hot = -1


func _move_orbs(dt: float) -> void:
	for o in _orbs:
		o.at += o.vel * dt
		if o.at.x < FIELD.position.x and o.vel.x < 0.0:
			o.at.x = FIELD.end.x
		elif o.at.x > FIELD.end.x and o.vel.x > 0.0:
			o.at.x = FIELD.position.x
		if o.at.y < FIELD.position.y + R:
			o.vel.y = absf(o.vel.y)
		elif o.at.y > FIELD.end.y - R:
			o.vel.y = -absf(o.vel.y)
	for i in _orbs.size():                       # rozpychają się łagodnie
		for j in range(i + 1, _orbs.size()):
			var d: Vector2 = _orbs[j].at - _orbs[i].at
			var gap := d.length()
			if gap < 2.15 * R and gap > 0.1:
				var push := d / gap * (2.15 * R - gap) * minf(dt * 3.0, 0.5)
				_orbs[i].at -= push
				_orbs[j].at += push


# ---------------------------------------------------------------- światło

func _run_lamp(dt: float) -> void:
	_lamp_t += dt
	match _lamp:
		0:
			if _lamp_t >= DARK_TIME:
				_lamp_n += 1
				_lamp = 1
				_lamp_t = 0.0
				Sfx.play("anagram_light")
		1:
			if _lamp_t >= SWEEP:
				_lights_out()


func _lights_out() -> void:
	_lamp = 0
	_lamp_t = 0.0


func _set_light() -> void:
	var beam := Vector2(-9999, 1)
	var disc := Vector3(960, 560, _disc)
	if _lamp == 1:
		var dir := 1.0 if _lamp_n % 2 == 1 else -1.0      # raz z lewej, raz z prawej
		beam = Vector2(960.0 + dir * lerpf(-1150.0, 1750.0, _lamp_t / SWEEP), dir)
	for m in _mats:
		m.set_shader_parameter("beam", beam)
		m.set_shader_parameter("disc", disc)


# ---------------------------------------------------------------- co się dzieje po wybraniu

## Dobra litera: guzik leci na swoje miejsce, potem CORRECT! (przy ostatniej od razu COMPLETE!).
func _take(i: int) -> void:
	var o: Dictionary = _orbs[i]
	_lights_out()
	Sfx.play("anagram_pick")
	_fly = {"from": o.at, "to": _slot_rect(_got).get_center(), "ch": o.ch, "k": 0.0}
	var next := _got + 1
	while next < _word.length() and _word[next] == " ":
		next += 1
	_replace(i, _word[next] if next < _word.length() else o.ch)
	var tw := create_tween()
	tw.tween_method(func(v): _fly.k = v, 0.0, 1.0, 0.36)
	await tw.finished
	_fly = {}
	_got = next
	_enough()
	if _got < _word.length():
		Sfx.play("anagram_right")
		await _show_mark("CORRECT!")


## Zła litera albo koniec czasu. Zwraca false, gdy gracz po przegranej wraca do menu.
func _miss(i: int) -> bool:
	if i >= 0:
		_orbs[i].pop = 0.01                      # pruje się i odpada
		Sfx.play("anagram_wrong")
		_hearts.lose_piece()
		GameState.trial_mistakes += 1
		_voice(DATA.FRANKIE_VOICES[randi() % DATA.FRANKIE_VOICES.size()])
		await _show_mark("WRONG!")
		_replace(i, _orbs[i].ch)
		if GameState.trial_hp > 0:
			return true
	await _board(false)
	var go_on: bool = await _defeat() if i >= 0 else await _mistake(-1)
	if not go_on:
		return false
	_q_left = _q_total
	_tick = 0
	_lights_out()
	await _board(true)
	return true


func _found_skulette(i: int) -> void:
	Sfx.play("anagram_skulette")
	GameState.add_coins(SKULL_COINS, "hidden skulette")
	_note_t = 0.0
	_replace(i, _word[_got])
	await get_tree().create_timer(1.3).timeout
	_note_t = -1.0


func _show_mark(text: String) -> void:
	_mark = text
	_mark_t = 0.0
	await get_tree().create_timer(1.0).timeout
	_mark = ""


## Plansza gaśnie na czas rozmowy i wraca po niej.
func _board(on: bool) -> void:
	_asking = false
	_show_hall(true)
	if on:
		_stage.visible = true
	var tw := create_tween()
	tw.tween_property(self, "_p", 1.0 if on else 0.0, 0.25)
	await tw.finished
	_stage.visible = on
	_show_hall(not on)


## Sali pod planszą i tak nie widać, więc się nie rysuje.
func _show_hall(on: bool) -> void:
	if _scene is Node3D:
		_scene.visible = on


## Ostatnia litera: błysk, plansza pęka jak szyba, na czarnym tle świeci COMPLETE!, potem GOT IT!
func _complete() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var shot := ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	_stage.visible = false
	_hearts.visible = false
	_p = 0.0
	Hud.trial_music("stop", 0.25)
	Sfx.play("anagram_complete")
	if _scene != null:
		_scene.trial_command(PackedStringArray(["pose", "Frankie", "determined"]))
	_show_hall(true)
	_shatter(shot)                               # napis świeci już nad lecącymi odłamkami
	await _break_word(CYAN, "COMPLETE!")
	Sfx.play("question_right")                   # jak po dobrej odpowiedzi na pytanie
	_voice("res://audio/voice/FRA/FRA_THAT_FILPPED_A_SWITCH.wav")
	var cut := GOT_IT.new()
	add_child(cut)
	await cut.play()
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, 0.3)
	await out.finished


## Tytuł: ciemne litery w poświacie nad gasnącą salą, potem wybuch koloru i wjazd planszy.
func _show_title() -> void:
	_open = 0.0
	_title_t = 0.0
	Sfx.play("anagram_start")
	await get_tree().create_timer(BURST).timeout
	_stage.visible = true
	_show_hall(false)
	_hearts.visible = true
	_p = 1.0
	await get_tree().create_timer(TITLE_TIME - BURST).timeout
	_title_t = -1.0
	_title.queue_redraw()


# ---------------------------------------------------------------- sterowanie

func _process(delta: float) -> void:
	if not visible:
		return
	var live := _state == "question"
	if _title_t >= 0.0:
		_title_t += delta
		_title.queue_redraw()
	var want := live and (Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
			or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4)
	if not want:
		_spent = false
	if want and not _spent and _focus > 0.02:
		if not _focusing:
			Sfx.play("debate_focus")
		_focusing = true
		_focus = maxf(_focus - FOCUS_DRAIN * (0.6 if GameState.has_skill("focus_long") else 1.0) * delta, 0.0)
		_disc = minf(_disc + DISC_GROW * (1.0 - 0.8 * _disc / DISC_R) * delta, DISC_R)
		_spent = _focus <= 0.02
	else:
		_focusing = false
		_disc = maxf(_disc - DISC_SHRINK * delta, 0.0)
		_focus = minf(_focus + FOCUS_REGEN * (2.0 if GameState.has_skill("focus_fast") else 1.0) * delta, 1.0)
	if _stage.visible:
		_open += delta
		if _fly.is_empty():
			_move_orbs(delta)
		if live:
			_run_lamp(delta)
			_q_left = maxf(_q_left - delta, 0.0)
			if _q_left <= 5.0 and _q_left > 0.0 and int(ceil(_q_left)) != _tick:
				_tick = int(ceil(_q_left))
				Sfx.play("question_tick")
			var dir := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
			if dir.length() < 0.2:
				dir = Vector2.ZERO
			else:
				_pad = true
			dir.x += _held([KEY_D, KEY_RIGHT], JOY_BUTTON_DPAD_RIGHT) - _held([KEY_A, KEY_LEFT], JOY_BUTTON_DPAD_LEFT)
			dir.y += _held([KEY_S, KEY_DOWN], JOY_BUTTON_DPAD_DOWN) - _held([KEY_W, KEY_UP], JOY_BUTTON_DPAD_UP)
			_aim_to(_to + dir.limit_length() * 820.0 * delta)
		_reticle = _reticle.lerp(_to, 1.0 - exp(-30.0 * delta))
		_hot = _orb_at(_reticle)
		for o in _orbs:
			if o.pop > 0.0:
				o.pop += delta
		_set_light()
		_stage.modulate.a = _p
		_dark.queue_redraw()
		_lit.visible = _lamp != 0 or _disc > 0.0
		_lit.queue_redraw()
	_mark_t += delta
	if _note_t >= 0.0:
		_note_t += delta
	queue_redraw()
	if live and _q_left <= 0.0:
		_answer.emit(-1)


func _held(keys: Array, button: JoyButton) -> float:
	return 1.0 if keys.any(func(k): return Input.is_physical_key_pressed(k)) or Input.is_joy_button_pressed(0, button) else 0.0


func _aim_to(pos: Vector2) -> void:
	_to = pos.clamp(Vector2(20, 20), Vector2(1900, 1060))


func _orb_at(pos: Vector2) -> int:
	var best := -1
	var far := R + 6.0
	for i in _orbs.size():
		var d: float = _orbs[i].at.distance_to(pos)
		if d < far and _orbs[i].pop == 0.0:
			far = d
			best = i
	return best


func _confirm() -> void:
	if _state != "question":
		return
	_reticle = _to
	var i := _orb_at(_reticle)
	if i >= 0:
		_answer.emit(i)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.physical_keycode >= KEY_F1 and event.physical_keycode <= KEY_F12:
		return
	if event is InputEventMouseMotion and _stage.visible:
		_aim_to(event.position)
	if _state != "question":
		super(event)
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadButton:
		_pad = true
	elif event is InputEventKey or event is InputEventMouse:
		_pad = false
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_aim_to(event.position)
		_confirm()
	elif event is InputEventKey:
		match event.physical_keycode:
			KEY_Q:
				_flip_question()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm()
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_X:
				_flip_question()
			JOY_BUTTON_A:
				_confirm()


func _flip_question() -> void:
	_asking = not _asking
	Sfx.play("ui_click" if _asking else "ui_back")


# ---------------------------------------------------------------- rysowanie planszy

func _color_of(ch: String) -> Color:
	var c := ch.to_upper().unicode_at(0) - 65                  # A=0 ... Z=25
	return COLORS[c] if c >= 0 and c < COLORS.size() else COLORS[ch.unicode_at(0) % COLORS.size()]


func _draw_orbs(lit: bool) -> void:
	var c := _lit if lit else _dark
	for o in _orbs:
		if o.pop > 0.0:                          # zły guzik: pęka na dwie połówki
			if not lit:
				_torn(c, o)
			continue
		var i: int = _cells["" if not lit else "*" if o.skull else o.ch]
		c.draw_texture_rect_region(_sheet.get_texture(), Rect2(o.at - Vector2(CELL, CELL) / 2.0, Vector2(CELL, CELL)), Rect2(i * CELL, 0, CELL, CELL))


func _draw_sheet(pen: Control) -> void:
	for ch in _cells:
		var at := Vector2((_cells[ch] + 0.5) * CELL, CELL / 2.0)
		if ch == "":
			_patch(pen, at, R, Color("2c2533"), "", false)
		elif ch == "*":
			_patch(pen, at, R, Color("17101f"), "", true)
		else:
			_patch(pen, at, R, _color_of(ch), ch, false)


## Guzik: wypukły rant, wklęsły środek i cztery dziurki. Zakryty jest przyszyty nicią na krzyż,
## odkryty ma na środku literę (albo skulette).
func _patch(c: Control, at: Vector2, r: float, col: Color, ch: String, skull: bool, a := 1.0) -> void:
	c.draw_circle(at + Vector2(5, 7), r, Color(0, 0, 0, 0.4 * a), true, -1.0, true)
	c.draw_circle(at, r, Color(col.darkened(0.5), a), true, -1.0, true)            # obrys rantu
	c.draw_circle(at - Vector2(1.0, 1.5), r * 0.94, Color(col, a), true, -1.0, true)
	c.draw_arc(at, r * 0.84, PI * 1.05, PI * 1.75, 20, Color(col.lightened(0.5), 0.75 * a), r * 0.09, true)
	c.draw_circle(at, r * 0.72, Color(col.darkened(0.2), a), true, -1.0, true)     # wklęsły środek
	c.draw_arc(at, r * 0.7, PI * 1.1, PI * 1.9, 20, Color(col.darkened(0.55), 0.6 * a), r * 0.07, true)
	c.draw_arc(at, r * 0.7, PI * 0.1, PI * 0.9, 20, Color(col.lightened(0.3), 0.5 * a), r * 0.05, true)
	var holes := []
	for k in 4:
		holes.append(at + Vector2.from_angle(PI / 4.0 + k * PI / 2.0) * r * 0.5)
	if ch == "" and not skull:                       # zakryty: nić na krzyż przez dziurki
		var thread := Color(col.lightened(0.55), a)
		c.draw_line(holes[0], holes[2], Color(0, 0, 0, 0.35 * a), r * 0.13, true)
		c.draw_line(holes[1], holes[3], Color(0, 0, 0, 0.35 * a), r * 0.13, true)
		c.draw_line(holes[0], holes[2], thread, r * 0.09, true)
		c.draw_line(holes[1], holes[3], thread, r * 0.09, true)
	for h in holes:
		c.draw_circle(h, r * 0.085, Color(INK, a), true, -1.0, true)
		c.draw_circle(h + Vector2(0.6, 1.0), r * 0.04, Color(col.darkened(0.3), a), true, -1.0, true)
	if skull:
		c.draw_texture_rect(SKULL, Rect2(at - Vector2(r, r) * 0.55, Vector2(r, r) * 1.1), false, Color(1, 1, 1, a))
	elif ch != "":
		var fs := int(r * 1.1)
		var w := Fonts.CREEPY.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var base := at + Vector2(-w / 2.0, fs * 0.34)
		c.draw_string_outline(Fonts.CREEPY, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(r * 0.18), Color(INK, 0.9 * a))
		c.draw_string(Fonts.CREEPY, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))


func _torn(c: Control, o: Dictionary) -> void:
	var k := clampf(o.pop / 0.8, 0.0, 1.0)
	var col := _color_of(o.ch)
	for s in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for i in 13:
			pts.append(Vector2.from_angle(-PI / 2.0 + s * PI * i / 12.0) * R)
		for i in 6:                              # postrzępiony brzeg
			pts.append(Vector2(6.0 * (1 if i % 2 == 0 else -1), R - (i + 1) * R * 2.0 / 7.0))
		c.draw_set_transform(o.at + Vector2(s * 70.0 * k, -60.0 * k + 320.0 * k * k), s * k * 1.4, Vector2.ONE)
		c.draw_colored_polygon(pts, Color(col.darkened(0.5), 1.0 - k))            # połówki pękniętego guzika
		var inner := PackedVector2Array()
		for q in pts:
			inner.append(q * 0.9)
		c.draw_colored_polygon(inner, Color(col, 1.0 - k))
	c.draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- napisy, celownik, tytuł

func _slot_rect(i: int) -> Rect2:
	var side := minf(84.0, 1180.0 / _word.length() - 12.0)
	return Rect2(Vector2(84 + i * (side + 12.0), 44 + (84.0 - side) / 2.0), Vector2(side, side))


func _draw() -> void:
	if _p <= 0.01 or not _stage.visible:
		return
	var t := Time.get_ticks_msec() / 1000.0
	_draw_frame(t)
	_draw_slots(t)
	_draw_focus()
	if _asking:
		_draw_question()
	if _mark != "":
		_draw_mark()
	elif not _fly.is_empty():
		_draw_fly()
	else:
		_draw_aim(t)
	if _note_t >= 0.0:
		_draw_note()


## Neonowe ramki z iskrą biegnącą po nitce, zegar i podpowiedzi.
func _draw_frame(t: float) -> void:
	var a := _p
	for l in [[Vector2(0, 150), Vector2(1240, 150), CYAN], [Vector2(56, 0), Vector2(56, 1080), CYAN], [Vector2(1864, 0), Vector2(1864, 1080), PINK],
			[Vector2(1320, 176), Vector2(1920, 176), PINK], [Vector2(0, 1010), Vector2(620, 1010), CYAN]]:
		draw_line(l[0], l[1], Color(l[2], 0.18 * a), 14)
		draw_line(l[0], l[1], Color(l[2], 0.85 * a), 3)
		var spark: Vector2 = l[0].lerp(l[1], fmod(t * 0.35 + l[0].x * 0.0007, 1.0))
		draw_circle(spark, 9, Color(l[2], 0.35 * a))
		draw_circle(spark, 4, Color(1, 1, 1, a))
	_neon_text("ANAGRAM", Vector2(86, 190), 34, CYAN, a)
	_neon_text("TIME", Vector2(86, 962), 34, CYAN, a)
	_draw_time(a, t, Vector2(180, 1000))
	# podpowiedzi w prawym dolnym rogu wjeżdżają z boku
	var x := 1120.0 + (1.0 - a) * 900.0
	var plate := PackedVector2Array([Vector2(x + 42, 978), Vector2(2900, 978), Vector2(2900, 1052), Vector2(x, 1052)])
	draw_colored_polygon(plate, Color(INK, 0.95))
	draw_polyline(PackedVector2Array([plate[1], plate[0], plate[3], plate[2]]), PINK, 5)
	_hint_key(Vector2(x + 64, 978), "LT" if _pad else "SHIFT", "Focus")
	_hint_key(Vector2(x + 336, 978), "X" if _pad else "Q", "Hide question" if _asking else "Show question")


func _neon_text(text: String, at: Vector2, fs: int, col: Color, a: float) -> void:
	draw_string_outline(Fonts.CREEPY, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 16, Color(col, 0.22 * a))
	draw_string_outline(Fonts.CREEPY, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(INK, a))
	draw_string(Fonts.CREEPY, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, a))


func _draw_slots(t: float) -> void:
	for i in _word.length():
		if _word[i] == " ":
			continue
		var r := _slot_rect(i)
		var on := i == _got and _fly.is_empty()
		var done := i < _got
		var col := PINK if done else GOLD if on else Color("5b3a86")
		if on:
			draw_rect(r.grow(7), Color(GOLD, (0.16 + 0.12 * sin(t * 6.0)) * _p))
		draw_rect(r, Color(PINK.darkened(0.25) if done else INK, 0.95 * _p))
		draw_rect(r, Color(col, _p), false, 5)
		var ch := _word[i] if done else "?"
		var fs := int(r.size.x * 0.82)
		var w := Fonts.CREEPY.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(Fonts.CREEPY, r.get_center() + Vector2(-w / 2.0, fs * 0.34), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Color.WHITE if done else col, _p))


## Skupienie: pięć błyskawic pod sercami.
func _draw_focus() -> void:
	for i in 5:
		var at := Vector2(1640 + i * 50, 208)
		var pts := PackedVector2Array()
		for p in [Vector2(6, -24), Vector2(-14, 4), Vector2(-2, 4), Vector2(-7, 24), Vector2(14, -5), Vector2(2, -5)]:
			pts.append(at + p)
		var k := clampf(_focus * 5.0 - (4 - i), 0.0, 1.0)
		draw_colored_polygon(pts, Color(Color(0.16, 0.08, 0.24).lerp(Color("d9a6ff") if _focusing else GOLD, k), _p))
		pts.append(pts[0])
		draw_polyline(pts, Color(INK if k > 0.5 else Color("7a52a8"), _p), 3)


## Pytanie w małym okienku; gra toczy się dalej.
func _draw_question() -> void:
	var h := Fonts.BOLD.get_multiline_string_size(_q.text, HORIZONTAL_ALIGNMENT_LEFT, 660, 32).y
	var r := Rect2(1140, 942 - h - 44, 724, h + 44)
	draw_rect(r, Color(INK, 0.95))
	draw_rect(r, CYAN, false, 4)
	draw_multiline_string(Fonts.BOLD, r.position + Vector2(32, 52), _q.text, HORIZONTAL_ALIGNMENT_LEFT, 660, 32, -1, THOUGHT)


## Celownik: przeszyte kółko z krzyżykiem; nad guzikiem rośnie i zmienia kolor.
func _draw_aim(t: float) -> void:
	var on := _hot >= 0
	var col := GOLD if on else CYAN
	var r := 44.0 + 3.0 * sin(t * 8.0) if on else 30.0
	for pass_i in 2:
		var c := Color(INK, 0.7 * _p) if pass_i == 0 else Color(col, _p)
		var w := 9.0 if pass_i == 0 else 4.0
		for i in 6:
			var a0 := t * 1.4 + i * TAU / 6.0
			draw_arc(_reticle, r, a0, a0 + 0.66, 8, c, w, true)
		draw_arc(_reticle, r * 0.52, 0, TAU, 24, c, w, true)
		for d in [Vector2(9, 0), Vector2(0, 9)]:
			draw_line(_reticle - d, _reticle + d, c, w)


## Litera leci łukiem w górę ekranu i zostawia za sobą smugę guzików.
func _draw_fly() -> void:
	var k: float = _fly.k
	var col := _color_of(_fly.ch)
	for i in range(14, -1, -1):
		var at := k - i * 0.035
		if at < 0.0:
			continue
		var e := at * at * (3.0 - 2.0 * at)
		var p: Vector2 = _fly.from.lerp(_fly.to, e)
		var r := R * lerpf(1.0, 0.62, e) * (1.0 + 0.45 * sin(at * PI))
		if i == 0:
			_patch(self, p, r, col, _fly.ch, false)
		else:
			draw_circle(p, r * (1.0 - i * 0.03), Color(col.darkened(i * 0.045), 0.75), true, -1.0, true)


## CORRECT! / WRONG!: neonowa trumna, dwie linie przez ekran i napis na czarnym pasku.
func _draw_mark() -> void:
	var inn := clampf(_mark_t / 0.14, 0.0, 1.0)
	var out := clampf((_mark_t - 0.78) / 0.22, 0.0, 1.0)
	var a := inn * (1.0 - out)
	var col := CYAN if _mark == "CORRECT!" else RED
	var c := Vector2(960, 540)
	if _mark == "WRONG!":
		c += Vector2(sin(_mark_t * 90.0), cos(_mark_t * 70.0)) * 22.0 * maxf(1.0 - _mark_t / 0.35, 0.0)
		draw_rect(Rect2(0, 0, 1920, 1080), Color(RED, 0.4 * maxf(1.0 - _mark_t / 0.3, 0.0)))
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.02, 0.0, 0.05, 0.5 * a))
	var k := lerpf(0.75, 1.0, inn) + 0.35 * out + 0.02 * sin(_mark_t * 9.0)
	var ring := _coffin(c, 420 * k, 560 * k)
	ring.append(ring[0])
	ring.append(ring[1])                         # ostatni róg też ma być domknięty
	draw_polyline(ring, Color(col, 0.2 * a), 78)
	draw_polyline(ring, Color(col.darkened(0.15), a), 44)
	draw_polyline(ring, Color(col.lightened(0.55), a), 8)
	draw_rect(Rect2(0, c.y - 62, 1920, 124), Color(0.02, 0.0, 0.05, 0.85 * a))
	var run := 1920.0 * inn
	draw_line(Vector2(0, c.y - 62), Vector2(run, c.y - 62), Color(col, a), 5)
	draw_line(Vector2(1920 - run, c.y + 62), Vector2(1920, c.y + 62), Color(col, a), 5)
	var w := Fonts.CREEPY.get_string_size(_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 120).x
	var at := c + Vector2(-w / 2.0, 42)
	var slip := (1.0 - clampf(_mark_t / 0.3, 0.0, 1.0)) * 90.0
	for s in [-1.0, 1.0]:                        # powidoki zjeżdżają się w jeden napis
		draw_string(Fonts.CREEPY, at + Vector2(s * slip, 0), _mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Color(col, 0.35 * a))
	draw_string_outline(Fonts.CREEPY, at, _mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 120, 22, Color(col, 0.35 * a))
	draw_string_outline(Fonts.CREEPY, at, _mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 120, 8, Color(col, a))
	draw_string(Fonts.CREEPY, at, _mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Color(1, 1, 1, a))


func _draw_note() -> void:
	var a := clampf(_note_t / 0.12, 0.0, 1.0) * clampf((1.3 - _note_t) / 0.2, 0.0, 1.0)
	var text := "Hidden Skulette found!   +%d coins" % SKULL_COINS
	var w := Fonts.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	var r := Rect2(960 - w / 2.0 - 110, 490, w + 160, 100)
	draw_rect(r, Color(INK, 0.95 * a))
	draw_rect(r, Color(PINK, a), false, 5)
	var x := r.position.x + 16
	while x < r.end.x - 24:
		for y in [r.position.y + 12, r.end.y - 12]:
			draw_line(Vector2(x, y), Vector2(x + 16, y), Color(1, 0.8, 0.95, 0.7 * a), 3)
		x += 30
	draw_texture_rect(SKULL, Rect2(r.position + Vector2(18, 16), Vector2(68, 68)), false, Color(1, 1, 1, a))
	draw_string(Fonts.BOLD, Vector2(r.position.x + 104, 555), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1, 1, 1, a))


func _draw_title() -> void:
	if _title_t < 0.0:
		return
	var t := _title_t
	var burst := clampf((t - BURST) / 0.07, 0.0, 1.0)
	var out := clampf((t - BURST - 0.12) / (TITLE_TIME - BURST - 0.15), 0.0, 1.0)
	var a := clampf(t / 0.12, 0.0, 1.0) * pow(1.0 - out, 1.5)
	if burst < 1.0:                              # sala gaśnie do czerni
		_title.draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, lerpf(0.55, 1.0, clampf((t - 0.3) / 0.6, 0.0, 1.0)) * clampf(t / 0.1, 0.0, 1.0)))
	else:
		_title.draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 0.8 * (1.0 - out)))
	var c := Vector2(960, 540)
	if burst > 0.0 and out < 1.0:                # promienie od środka
		for i in 22:
			var dir := Vector2.from_angle(i * TAU / 22.0 + sin(i * 7.3) * 0.12)
			var far := 420.0 + 900.0 * (t - BURST) * 2.2
			_title.draw_line(c + dir * far * 0.35, c + dir * (far + 260.0 * absf(sin(i * 3.1))), Color(0.7, 0.95, 1.0, 0.75 * (1.0 - out)), 3 + i % 3 * 2)
	var zoom := 1.0 + 0.04 * t + 0.28 * out
	for row in 2:
		var text: String = ["SCRAMBLED", "STITCHES"][row]
		var fs := 330
		var total := Fonts.CREEPY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x := -total / 2.0
		for i in text.length():
			var w := Fonts.CREEPY.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var hop := sin(i * 2.3 + row * 1.7)
			var at := Vector2(x + w / 2.0, (-205.0 if row == 0 else 205.0) + hop * 34.0)
			x += w
			_title.draw_set_transform(c + at * zoom, hop * 0.09, Vector2.ONE * zoom)
			var glow := PINK if (i + row) % 4 == 0 else CYAN
			var base := Vector2(-w / 2.0, fs * 0.34)
			for ring in [[60, 0.12], [36, 0.28], [14, 0.95]]:
				_title.draw_string_outline(Fonts.CREEPY, base, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ring[0], Color(glow, ring[1] * a))
			_title.draw_string(Fonts.CREEPY, base, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK.lerp(glow.lightened(0.3), burst), a))
	_title.draw_set_transform(Vector2.ZERO)
	var band := clampf((t - 0.08) / 0.15, 0.0, 1.0) * (1.0 - out)
	_title.draw_rect(Rect2(960 - 960 * band, 496, 1920 * band, 88), Color(INK, 0.85 * band))
	for y in [496, 584]:
		_title.draw_line(Vector2(960 - 960 * band, y), Vector2(960 + 960 * band, y), Color(PINK, band), 4)
	_title.draw_string(Fonts.BOLD, Vector2(0, 558), "Scrambled Stitches  START!", HORIZONTAL_ALIGNMENT_CENTER, 1920, 50, Color(1, 1, 1, band))
