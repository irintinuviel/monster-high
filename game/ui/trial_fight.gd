extends "res://game/ui/trial_question.gd"
## COFFIN CLASH: walka z ujawnionym culpritem w rytm muzyki. Dane: game/data/fights.gd.
## Start: sygnał "fight <id>" (Hud.trial_fight). Dialog czeka do wygranej.
##
## Słowa culprita nadlatują z głębi korytarza. Gdy pierścień zamknie się na przycisku, trzeba
## nacisnąć jego kierunek: strzałki / WASD / krzyżak albo przyciski pada. Długie zdanie na środku
## trzyma się aż do końca pierścienia. Trafienia ładują błyskawicę; pełna + Spacja (RB / LB) =
## OVERCHARGE: przez chwilę pasuje każdy przycisk, a trafienia biją dwa razy mocniej.
## Każde pudło pruje szew; trzy prute szwy to kawałek serca. Po trzech etapach zbroja opada
## i Frankie składa ostatnią odpowiedź z czterech kawałków (FINAL STITCH).
## Rysowanie HUD-u i plansz: game/ui/trial_fight_view.gd.

signal _round_over(kind: String)         # win | dead | time

const FIGHTS := preload("res://game/data/fights.gd")
const TEMPOS := preload("res://game/data/trial_music.gd")
const VIEW := preload("res://game/ui/trial_fight_view.gd")
const HALL := preload("res://game/ui/fight_hall.gdshader")
const WALL := preload("res://art/ui/trial/fight/hall_wall.png")
const FLOOR := preload("res://art/ui/trial/fight/hall_floor.png")
const DIRS := ["left", "up", "right", "down"]
const DIR_COL := [Color("ff4fae"), Color("7dff6a"), Color("ff9a2e"), Color("39d6ff")]
const DIR_VEC := [Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(0, 1)]
const VOLT := Color("ffe95c")
const BAD := Color("ff3355")
const CRIT := 0.07                       # s od idealnej chwili: CRITICAL
const GOOD := 0.17                       # s: zwykłe trafienie
const SEAMS := 3                         # tyle pudeł kosztuje kawałek serca
const MEND := 8                          # tyle trafień z rzędu zszywa jeden szew
const FEVER := 8.0                       # s OVERCHARGE
const BODY_H := 1060.0                   # wysokość sprite'a culprita na ekranie (cały obrazek)
const CARD_TIME := 2.5

var _f := {}
var _arena := Control.new()
var _hall := ColorRect.new()
var _actor := Node2D.new()               # culprit ze zbroją
var _wings: Array = []
var _bits: Array = []
var _body := Sprite2D.new()
var _mask := Sprite2D.new()
var _top: Control                        # słowa, trafienia, HUD (trial_fight_view.gd)
var _card_t := -1.0                      # plansza tytułowa
var _help := false
var _song := 0.0
var _song_off := 0.0
var _per := 0.414                        # s na uderzenie
var _phase := 0.0
var _beat := 0.0
var _stage_i := 0
var _hp := 1.0
var _hp_show := 1.0
var _notes: Array = []
var _line := 0
var _next_beat := 0.0
var _holding := {}
var _held_dir := -1
var _combo := 0
var _combo_t := 9.0
var _seams := SEAMS
var _streak := 0
var _volt := 0.0
var _volt_show := 0.0
var _fever := 0.0
var _hurt := 0.0                         # culprit miga na czerwono
var _ouch := 0.0                         # Frankie obrywa
var _sparks: Array = []                  # iskry i litery rozbitych słów
var _marks: Array = []                   # HIT / CRITICAL / MISS
var _slots: Array = []                   # FINAL STITCH: kierunek -> numer kawałka
var _picked := 0
var _final_t := -1.0
var _band := ""                          # ukośny pas z hasłem
var _band_t := 0.0
var _end_z := 40.0
var _charge := 0.0


func _ready() -> void:
	super()
	_arena.size = Vector2(1920, 1080)
	_arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arena.visible = false
	add_child(_arena)
	move_child(_arena, 0)
	var m := ShaderMaterial.new()
	m.shader = HALL
	m.set_shader_parameter("wall_tex", WALL)
	m.set_shader_parameter("floor_tex", FLOOR)
	_hall.material = m
	_hall.size = Vector2(1920, 1080)
	_hall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arena.add_child(_hall)
	_arena.add_child(_actor)
	_actor.add_child(_body)
	_actor.add_child(_mask)
	_top = VIEW.new()
	_top.g = self
	_arena.add_child(_top)


func play(id: String) -> void:
	_f = FIGHTS.FIGHTS.get(id, {})
	if _f.is_empty():
		push_warning("Nie ma walki '%s' w game/data/fights.gd" % id)
		return
	_after = Hud._next_speaker()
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
	Hud.set_frame_visible(false)
	if GameState.trial_hp <= 0:
		GameState.trial_hp = GameState.trial_hp_max()
	_time_total = float(_f.get("time", 420.0)) * GameState.trial_time_scale()
	_time_left = _time_total
	_state = "busy"
	_volt = 0.0
	_combo = 0
	_seams = SEAMS
	_streak = 0
	_hp_show = 1.0
	_end_z = 40.0
	visible = true
	modulate.a = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_mood = _f.get("music", "hope")
	var tempo: Array = TEMPOS.TEMPO.get(_mood, [140.0, 0.0])
	_per = 60.0 / tempo[0]
	_phase = tempo[1]
	_song = 0.0
	_song_off = 0.0
	Hud.trial_music(_mood, 0.3)
	_dress()
	_set_stage(0)
	_hearts.position = Vector2(1120, 1000)
	await _intro()
	var i := 0
	while i <= _f.stages.size():
		var kind := ""
		if i < _f.stages.size():
			kind = await _stage(i)
		else:
			kind = await _final()
		if kind == "win":
			i += 1
			continue
		_arena_show(false)
		if kind == "dead":
			if not await _defeat():
				_quit_to_title = true
				break
		else:
			Sfx.play("debate_timeout")
			await _game_over("TIME'S UP", "The clash went on too long...\nClick to fight again.")
			_time_left = _time_total
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		_seams = SEAMS
		_volt = 0.0
		_combo = 0
		_arena_show(true)                          # od początku tego samego etapu
	if not _quit_to_title:
		GameState.trial_mend()
		await _finish()
	_arena_show(false)
	_notes.clear()
	_sparks.clear()
	_marks.clear()
	_band = ""
	_final_t = -1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = false
	_state = "off"
	_mood = ""
	Hud.set_frame_visible(_frame_was)
	if is_instance_valid(_layout):
		_layout.visible = _layout_was
	if _quit_to_title:
		_quit_to_title = false
		Flow.mode = Flow.Mode.MENU
		Dialogic.end_timeline()
		Router.go_to_menu()
	else:
		Hud.trial_music_back()


## Korytarz zasłania całą salę, więc sala nie musi się wtedy rysować.
func _arena_show(on: bool) -> void:
	_arena.visible = on
	_hearts.visible = on or _state != "off"
	if is_instance_valid(_scene) and _scene is Node3D:
		_scene.visible = not on


# ---------------------------------------------------------------- culprit i zbroja

func _dress() -> void:
	for p in _wings + _bits:
		if is_instance_valid(p):
			p.queue_free()
	_wings = []
	_bits = []
	_actor.modulate.a = 1.0
	var a: Dictionary = _f.get("armor", {})
	if a.has("wing"):
		for s in [1.0, -1.0]:
			var w := Sprite2D.new()
			w.texture = load(a.wing)
			w.centered = false
			var root: Array = a.get("wing_root", [50, 640])
			w.offset = -Vector2(root[0], root[1])    # punkt przy łopatce
			w.position = Vector2(s * 24, -190)
			w.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_actor.add_child(w)
			_actor.move_child(w, 0)
			_wings.append(w)
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mask.texture = load(a.mask) if a.has("mask") else null
	if _mask.texture:
		var body: Vector2 = load(_f.stages[0].sprite).get_size()
		_mask.position = (Vector2(a.eyes[0], a.eyes[1]) - body / 2.0) * BODY_H / body.y
		_mask.scale = Vector2.ONE * float(a.mask_w) * BODY_H / body.y / _mask.texture.get_width()
		_mask.rotation = deg_to_rad(a.get("mask_tilt", 0.0))
		_mask.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mask.visible = _mask.texture != null
	if a.has("bit"):
		for i in 9:
			var b := Sprite2D.new()
			b.texture = load(a.bit)
			_actor.add_child(b)
			_bits.append(b)


func _show_body(path: String) -> void:
	_body.texture = load(path)
	_body.scale = Vector2.ONE * BODY_H / _body.texture.get_height()


func _set_stage(i: int) -> void:
	_stage_i = i
	var st: Dictionary = _f.stages[i]
	_show_body(st.sprite)
	_hp = st.hp
	_notes.clear()
	_holding = {}
	_fever = 0.0
	_line = 0


func _intro() -> void:
	_card_t = 0.0
	_arena_show(true)
	_hearts.visible = false
	Sfx.play("fight_start")
	await get_tree().create_timer(CARD_TIME).timeout
	_card_t = -1.0
	_help = true
	_state = "talk"
	await _advance
	_state = "busy"
	_help = false
	_hearts.visible = true
	_arena.modulate = Color.BLACK
	var tw := create_tween()
	tw.tween_property(_arena, "modulate", Color.WHITE, 0.5)
	await tw.finished


func _stage(i: int) -> String:
	_set_stage(i)
	_next_beat = ceilf((_beat + float(_f.stages[i].flight) + 1.0) / 4.0) * 4.0
	_state = "fight"
	var kind: String = await _round_over
	_state = "busy"
	_held_dir = -1
	_holding = {}
	_fever = 0.0
	if _volt < 1.0 and kind == "win":
		_volt = minf(_volt, 0.9)
	for n in _notes:
		if n.state in ["", "hold"]:
			n.state = "gone"
			n.t = 0.0
	if kind == "win":
		await _break_armor(i)
	return kind


## Koniec etapu: kolejny kawałek zbroi rozpada się i odlatuje.
func _break_armor(i: int) -> void:
	Sfx.play("fight_armor")
	_voice(_f.stages[i].get("voice", ""))
	_hurt = 1.0
	for k in 26:
		_spark(_actor.position + Vector2(randf_range(-420, 420), randf_range(-420, 300)), [PINK, Color.WHITE, CYAN][k % 3], 3)
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.7)
	flash.size = Vector2(1920, 1080)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	create_tween().tween_property(flash, "color:a", 0.0, 0.45).finished.connect(flash.queue_free)
	var parts: Array = []
	if i == 0:
		parts = _bits
		_bits = []
	elif i == 1:
		parts = _wings
		_wings = []
	elif _mask.visible:
		parts = [_mask.duplicate()]
		_actor.add_child(parts[0])
		_mask.visible = false
	for p in parts:
		var side := signf(p.position.x) if absf(p.position.x) > 1.0 else 1.0
		var tw := create_tween().set_parallel()
		tw.tween_property(p, "position", p.position + Vector2(side * randf_range(250, 700), randf_range(500, 900)), 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "rotation", p.rotation + randf_range(-4, 4), 1.1)
		tw.tween_property(p, "modulate:a", 0.0, 0.4).set_delay(0.7)
		tw.finished.connect(p.queue_free)
	_show_body(_f.stages[i + 1].sprite if i + 1 < _f.stages.size() else _f.final.sprite)
	await get_tree().create_timer(1.25).timeout


# ---------------------------------------------------------------- rytm

## Zegar liczony z muzyki; po zapętleniu utworu uderzenia liczą się dalej bez przeskoku.
func _tick_song(delta: float) -> void:
	_song += delta
	var m: AudioStreamPlayer = Hud._music
	if m.playing:
		var pos := m.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		var d := pos + _song_off - _song
		if absf(d) > 0.5:
			_song_off -= roundf(d / _per) * _per
			d = pos + _song_off - _song
		_song += d * (1.0 - exp(-6.0 * delta))
	_beat = (_song - _phase) / _per


func _spawn_line() -> void:
	var st: Dictionary = _f.stages[_stage_i]
	var l: Dictionary = st.lines[_line % st.lines.size()]
	_line += 1
	var at := _next_beat
	if l.has("hold"):
		_add_note(l.hold, 1, Vector2(960, 560), at, float(l.get("beats", 4)))
		at += float(l.get("beats", 4))
	else:
		var n: int = l.words.size()
		for i in n:
			var d: int = DIRS.find(l.dirs[i] if l.has("dirs") else l.dir)
			var row := 190.0 + i * 600.0 / maxf(n - 1, 2)
			var col := 450.0 + i * 1000.0 / maxf(n - 1, 2)
			var p: Vector2 = [Vector2(390, row), Vector2(col, 190), Vector2(1500, row - 20.0), Vector2(col, 850)][d]
			_add_note(l.words[i], d, p, at + i * float(st.step))
		at += (n - 1) * float(st.step)
	_next_beat = ceilf((at + 3.0) / 2.0) * 2.0


func _add_note(word: String, dir: int, pos: Vector2, beat: float, hold := 0.0) -> void:
	_notes.append({"word": word, "dir": dir, "pos": pos, "beat": beat, "hold": hold, "state": "", "t": 0.0})


## Ile sekund do danego uderzenia.
func _left(beat: float) -> float:
	return (beat - _beat) * _per


func _process(delta: float) -> void:
	if not visible or not _arena.visible:
		return
	_tick_song(delta)
	if _card_t >= 0.0:
		_card_t += delta
	if _final_t >= 0.0:
		_final_t += delta
	if _state in ["fight", "final"]:
		_time_left = maxf(_time_left - delta, 0.0)
		if _time_left <= 0.0:
			_round_over.emit("time")
	if _state == "fight":
		if _fever > 0.0:
			_fever = maxf(_fever - delta, 0.0)
			_volt = _fever / FEVER
		_step_notes()
	for n in _notes:
		if n.state != "" and n.state != "hold":
			n.t += delta
	_notes = _notes.filter(func(n): return n.t < 0.5)
	for b in _sparks:
		b.pos += b.vel * delta
		b.vel.y += 900.0 * delta
		b.rot += b.spin * delta
		b.life -= delta
	_sparks = _sparks.filter(func(b): return b.life > 0.0)
	for m in _marks:
		m.t += delta
	_marks = _marks.filter(func(m): return m.t < 0.7)
	_combo_t += delta
	_band_t += delta
	_hurt = maxf(_hurt - delta * 3.5, 0.0)
	_ouch = maxf(_ouch - delta * 2.5, 0.0)
	_hp_show = lerpf(_hp_show, _total_hp(), 1.0 - exp(-9.0 * delta))
	_volt_show = lerpf(_volt_show, _volt, 1.0 - exp(-10.0 * delta))
	_animate(delta)
	_top.queue_redraw()


func _step_notes() -> void:
	if _left(_next_beat) < float(_f.stages[_stage_i].flight) * _per:
		_spawn_line()
	for n in _notes.duplicate():
		if n.state == "" and _left(n.beat) < -GOOD:
			_miss(n)
		elif n.state == "hold" and _left(n.beat + n.hold) < -GOOD:
			_holding = {}
			_good(n, false)                     # puszczone za późno: zwykłe trafienie
		if _state != "fight":
			return


func _press(d: int) -> void:
	if not _holding.is_empty():
		return
	var best := {}
	for n in _notes:
		if n.state == "" and (best.is_empty() or n.beat < best.beat):
			best = n
	if best.is_empty() or _left(best.beat) > GOOD:
		return                                      # za wcześnie: nic się nie dzieje
	if best.hold > 0.0:
		best.state = "hold"
		_holding = best
		_held_dir = d
		Sfx.play("fight_word")
	elif _fever <= 0.0 and best.dir != d:
		_miss(best)
	else:
		_good(best, absf(_left(best.beat)) < CRIT)


func _release(d: int) -> void:
	if _holding.is_empty() or d != _held_dir:
		return
	var n := _holding
	_holding = {}
	var left := _left(n.beat + n.hold)
	if left > GOOD:
		_miss(n)
	else:
		_good(n, absf(left) < CRIT * 1.6)


func _good(n: Dictionary, crit: bool) -> void:
	n.state = "hit"
	n.t = 0.0
	_combo += 1
	_combo_t = 0.0
	_streak += 1
	if _streak % MEND == 0:
		_seams = mini(_seams + 1, SEAMS)
	var power := (1.5 if crit else 1.0) * (1.0 + minf(_combo, 30) / 60.0)
	if n.hold > 0.0:
		power *= 4.0
	if _fever > 0.0:
		power *= 2.0
	elif _volt < 1.0:
		_volt = minf(_volt + (0.075 if crit else 0.05) * (2.0 if n.hold > 0.0 else 1.0), 1.0)
		if _volt >= 1.0:
			Sfx.play("fight_ready")
	Sfx.play("fight_critical" if crit else "fight_hit")
	_marks.append({"text": "CRITICAL!" if crit else "HIT!", "pos": n.pos, "t": 0.0, "col": CYAN if crit else VOLT})
	_letters(n)
	_spark(n.pos, VOLT if _fever > 0.0 else DIR_COL[n.dir], 22 if crit else 12)
	_hurt = 1.0
	_hp -= power
	if _hp <= 0.0:
		_hp = 0.0
		_round_over.emit("win")


func _miss(n: Dictionary) -> void:
	n.state = "miss"
	n.t = 0.0
	_combo = 0
	_streak = 0
	if _fever <= 0.0:
		_volt = maxf(_volt - 0.12, 0.0)
	_bad("MISS", n.pos)
	_seams -= 1
	if _seams <= 0:
		_seams = SEAMS
		_lose_heart()


func _bad(text: String, at: Vector2) -> void:
	_ouch = 1.0
	Sfx.play("fight_miss")
	_marks.append({"text": text, "pos": at, "t": 0.0, "col": BAD})


func _lose_heart() -> void:
	_hearts.lose_piece()
	GameState.trial_mistakes += 1
	if GameState.trial_hp <= 0:
		_round_over.emit("dead")


func _overcharge() -> void:
	if _volt < 1.0 or _fever > 0.0:
		return
	_fever = FEVER
	Sfx.play("fight_overcharge")
	_voice("res://audio/voice/FRA/FRA_EXCITED_VOLTAGE.wav")
	for i in 40:
		_spark(Vector2(randf() * 1920, randf() * 1080), VOLT if i % 2 else CYAN, 1)


func _spark(at: Vector2, col: Color, n: int) -> void:
	for i in n:
		_sparks.append({"pos": at, "vel": Vector2.from_angle(randf() * TAU) * randf_range(150, 760), "rot": randf() * TAU,
				"spin": randf_range(-9, 9), "size": randf_range(6, 18), "col": col, "life": randf_range(0.3, 0.75), "ch": ""})


## Słowo rozpada się na litery.
func _letters(n: Dictionary) -> void:
	var w: String = n.word
	for i in w.length():
		if w[i] == " ":
			continue
		var x := (i - (w.length() - 1) / 2.0) * (38.0 if n.hold <= 0.0 else 28.0)
		_sparks.append({"pos": n.pos + Vector2(x, 0), "vel": Vector2(x * 5.0 + randf_range(-120, 120), randf_range(-420, -60)), "rot": 0.0,
				"spin": randf_range(-7, 7), "size": 56.0, "col": Color.WHITE, "life": randf_range(0.4, 0.65), "ch": w[i]})


# ---------------------------------------------------------------- FINAL STITCH

func _final() -> String:
	_notes.clear()
	_hp = 0.0
	_band = "FINAL STITCH!"
	_band_t = 0.0
	Sfx.play("fight_final")
	await get_tree().create_timer(1.7).timeout
	_band = ""
	_deal_slots()
	_final_t = 0.0
	_state = "final"
	var kind: String = await _round_over
	_state = "busy"
	if kind == "win":
		await get_tree().create_timer(0.7).timeout
	_final_t = -1.0
	return kind


func _deal_slots() -> void:
	_picked = 0
	_slots = [0, 1, 2, 3]
	_slots.shuffle()


func _final_press(d: int) -> void:
	if _final_t < 0.4 or _slots[d] < _picked:
		return
	if _slots[d] == _picked:
		_picked += 1
		Sfx.play("fight_word")
		_spark(_slot_pos(d), DIR_COL[d], 14)
		if _picked >= 4:
			_round_over.emit("win")
		return
	_bad("WRONG", _slot_pos(d))
	_deal_slots()
	_final_t = 0.0
	_lose_heart()


func _slot_pos(d: int) -> Vector2:
	return Vector2(960, 540) + DIR_VEC[d] * Vector2(700, 390)


## Ostatni cios: GOT IT!, culprit opada, ekran pęka i BREAK!
func _finish() -> void:
	_hearts.visible = false
	_voice("res://audio/voice/FRA/FRA_THAT_FILPPED_A_SWITCH.wav")
	Sfx.play("question_right")
	var cut := GOT_IT.new()
	add_child(cut)
	await cut.play()
	Hud.trial_music("stop", 0.3)
	Sfx.play("fight_armor")
	_hurt = 1.0
	_state = "down"
	_voice(_f.final.get("voice", ""))
	_show_body(_f.final.down)
	_actor.position.x = 960.0
	create_tween().tween_property(_actor, "position:y", 700.0, 0.8).from(430.0).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	var shot := ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	await _shatter(shot)
	_arena_show(false)
	_hearts.visible = false
	await _break_word(PINK)
	await _leave_black()
	_hearts.visible = true


# ---------------------------------------------------------------- sterowanie

func _dir_of(event: InputEvent) -> int:
	if event is InputEventKey:
		match event.physical_keycode:
			KEY_LEFT, KEY_A:
				return 0
			KEY_UP, KEY_W:
				return 1
			KEY_RIGHT, KEY_D:
				return 2
			KEY_DOWN, KEY_S:
				return 3
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_X:
				return 0
			JOY_BUTTON_DPAD_UP, JOY_BUTTON_Y:
				return 1
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_B:
				return 2
			JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A:
				return 3
	return -1


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.physical_keycode >= KEY_F1 and event.physical_keycode <= KEY_F12:
		return
	if not _state in ["fight", "final"]:
		super(event)
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadButton:
		_pad = true
	elif event is InputEventKey:
		_pad = false
	else:
		return
	if event.is_echo():
		return
	var d := _dir_of(event)
	if _state == "final":
		if d >= 0 and event.is_pressed():
			_final_press(d)
	elif d >= 0:
		if event.is_pressed():
			_press(d)
		else:
			_release(d)
	elif event.is_pressed() and ((event is InputEventKey and event.physical_keycode == KEY_SPACE)
			or (event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER])):
		_overcharge()


# ---------------------------------------------------------------- ruch postaci i korytarza

## Puls w rytm: 1 w chwili uderzenia, potem szybko gaśnie.
func _pulse() -> float:
	return pow(1.0 - fposmod(_beat, 1.0), 3.0)


func _total_hp() -> float:                   # 0..1 przez wszystkie etapy
	var sum := 0.0
	var left := _hp
	for i in _f.stages.size():
		sum += _f.stages[i].hp
		if i > _stage_i:
			left += _f.stages[i].hp
	return left / sum


func _animate(delta: float) -> void:
	var t := _song
	var sway := Vector2(sin(t * 0.55) * 0.022, sin(t * 0.8) * 0.012)
	var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 0.008 * _ouch
	_end_z = lerpf(_end_z, 40.0 if _stage_i < 2 else 3.4, 1.0 - exp(-3.0 * delta))     # w ostatnim etapie nie ma już dokąd uciekać
	_charge = move_toward(_charge, 1.0 if _fever > 0.0 else 0.0, delta * 3.0)
	var m: ShaderMaterial = _hall.material
	m.set_shader_parameter("vanish", Vector2(0.5, 0.44) + sway + shake)
	m.set_shader_parameter("beat", _pulse())
	m.set_shader_parameter("scroll", t * 0.28)
	m.set_shader_parameter("end_z", _end_z)
	m.set_shader_parameter("charge", _charge)
	if _state != "down":
		_actor.position = Vector2(960 - sway.x * 900.0 + randf_range(-9, 9) * _hurt, 590 + sin(t * 1.7) * 12.0 - _pulse() * 6.0)
	_body.modulate = Color.WHITE.lerp(Color(1.0, 0.42, 0.42), _hurt * 0.75)
	_mask.modulate = _body.modulate
	var flap := sin(t * TAU / (_per * 4.0))
	for i in _wings.size():
		var s := 1.0 if i == 0 else -1.0
		var armor: Dictionary = _f.armor
		var big: float = armor.get("wing_scale", 0.78)
		_wings[i].rotation = s * (deg_to_rad(armor.get("wing_tilt", 0.0)) + flap * 0.1)
		_wings[i].scale = Vector2(s * big * (1.0 + flap * 0.08), big)
		_wings[i].modulate = _body.modulate
	for i in _bits.size():
		var a := t * 0.9 + TAU * i / _bits.size()
		var depth := sin(a)
		var size_k := 0.62 + 0.2 * depth
		_bits[i].position = Vector2(cos(a) * 540.0, depth * 130.0 + sin(a * 2.0 + i) * 60.0 - 40.0)
		_bits[i].scale = Vector2(size_k, size_k * (0.8 + 0.3 * sin(t * 15.0 + i * 2.0)))
		_bits[i].modulate = Color.WHITE.darkened(0.35 - 0.35 * depth)
		var at: int = _bits[i].get_index()              # z tyłu chowają się za postacią
		if depth > 0.0 and at < _body.get_index():
			_actor.move_child(_bits[i], -1)
		elif depth <= 0.0 and at > _body.get_index():
			_actor.move_child(_bits[i], _body.get_index())
