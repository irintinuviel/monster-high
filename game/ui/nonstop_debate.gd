extends Control
## Nonstop Debate: wypowiedzi przelatują przez ekran, a gracz strzela Kulami Prawdy
## w świecące punkty. Pomarańczowe = sprzeciw (No, that's wrong!), niebieskie = zgoda (I agree!).
## Część punktów to wabiki. Dane debat: game/data/debates.gd. Start: sygnał "debate <id>".
##
## Mysz = celownik, lewy klik / Enter = strzał, kółko myszy / Q / E = wybór Kuli.
## Pad: gałka (lewa lub prawa) = celownik, A = strzał / dalej, LB / RB lub krzyżak = wybór Kuli,
## LT (trzymać) = Skupienie, RT (trzymać) = przyspieszenie.
## Shift / prawy przycisk myszy (trzymać) = Skupienie: zwalnia debatę, zużywa pasek skupienia,
## który powoli się odnawia. Spacja (trzymać) = przyspieszenie. Zegar w lewym górnym rogu
## odlicza czas debaty ("time" w debates.gd). Gdy przelecą wszystkie wypowiedzi, Frankie
## myśli na głos (THINK_LINES) i debata czeka na kliknięcie, potem leci od początku.
## Po błędzie mówiący zwraca Frankie uwagę, ekran się trzęsie, Frankie traci kawałek serca
## (game/ui/trial_hearts.gd) i debata zaczyna się od nowa. Gdy serca się skończą: Try again.

signal _advance
signal _done

const DATA := preload("res://game/data/debates.gd")
const HEARTS := preload("res://game/ui/trial_hearts.gd")
const AGREE := preload("res://game/ui/agree_cutin.gd")
const C_COUNTER := Color("ff9a1f")
const C_AGREE := Color("3fc4ff")
const ENTER := 0.35
const EXIT := 0.3
const SHOT_TIME := 0.4            # ile sekund Kula leci do tekstu
const SHOT_COOLDOWN := 1.2       # przerwa między strzałami (s, liczona od wystrzału)
const FOCUS_SCALE := 0.35        # tempo debaty w Skupieniu
const FAST_SCALE := 3.2          # tempo przy przyspieszeniu
const FOCUS_DRAIN := 0.25        # zużycie paska na sekundę
const FOCUS_REGEN := 0.07        # odnawianie na sekundę, gdy nie skupiamy się
const THOUGHT := Color("8ff0ff")
const PINK := Color("ff4fae")
const PINK_HI := Color("ff9fd2")
const CARD := 0.76               # wielkość karty z imieniem mówiącego (prawy dolny róg)
const FOCUS_COL := Color("b45cff")      # pasek skupienia (fiolet jak poświata Skupienia)
const FOCUS_HI := Color("d9a6ff")
const DARK := Color(0.1, 0.0, 0.14, 0.92)
const INTRO_STEP := 0.28         # odstęp między kulami w pokazie na starcie
const INTRO_HOLD := 1.5          # ile pokaz stoi po załadowaniu ostatniej kuli
const SKUL_DIR := "res://art/ui/skulettes/"
const PAD_AIM := 1250.0          # prędkość celownika na gałce (px/s)
const PAD_DEAD := 0.18
const SWAY := Vector2(34, 26)    # jak daleko celownik sam odpływa, gdy nikt nim nie rusza (px)
const SWAY_SPEED := 1.0          # tempo tego pływania
const SWAY_DELAY := 0.12         # po ilu sekundach bez ruchu zaczyna pływać
const CENTERS := [Vector2(960, 430), Vector2(900, 560), Vector2(1010, 390), Vector2(950, 600)]

var _type := "counter"
var _stmts: Array = []        # [{who, pose, text, wrong, wrong_who, node, life, preset, center}]
var _bullets: Array = []      # [{id, title}]
var _sel := 0
var _idx := -1
var _t := 0.0
var _state := "off"           # off | play | busy | talk | over
var _paused_ui := false       # pauza po błędzie / po okrążeniu: bez bębna z Kulami, kamera dalej
var _scene: Node
var _hearts: Control
var _reticle := Vector2(960, 540)   # gdzie naprawdę jest celownik (_aim + pływanie)
var _aim := Vector2(960, 540)       # gdzie celuje mysz / gałka
var _sway_t := 0.0
var _sway_k := 0.0                  # siła pływania 0..1
var _still := 0.0                   # ile sekund celownik nie był ruszany
var _hover := -1
var _shot := {}               # lecąca Kula: {from, to, t, bullet}
var _cooldown := 0.0          # ile sekund do następnego strzału
var _shards: Array = []
var _box: Control
var _after := ""                 # kto odezwie się w dialogu zaraz po tej próbie
var _mood := ""                  # muzyka tej próby (game/data/trial_music.gd)
var _box_name: Label
var _profile: TrialProfile       # twarz i imię mówiącego, jak w zwykłym dialogu rozprawy
var _use_profile := false        # w samej debacie go nie ma; włączają go pytania (trial_question.gd)
var _box_text: Label
var _cut: Control
var _over: Control
var _layout: Node                # warstwy Dialogic (chowane na czas debaty)
var _layout_was := true
var _quit_to_title := false
var _choice: Control             # wybór Yes / No po przegranej
var _choice_sel := 0
signal _chosen(yes: bool)
var _hint: Label
var _time_left := 300.0
var _time_total := 300.0
var _focus := 1.0               # pasek skupienia 0..1
var _focusing := false
var _fast := false
var _ts := 1.0                  # tempo debaty (Skupienie / przyspieszenie)
var _tint: ColorRect
var _clock: Label
var _scene_bob = null
var _frame_was := true
var _intro_t := 0.0
var _cyl_rot := 0.0             # obrót bębna (animowany przy zmianie Kuli)
var _cyl_to := 0.0
var _pad := false               # ostatnio używany pad (zmienia podpowiedzi przy przyciskach)
var _skul := {}                 # skulette mówiących (portret w prawym dolnym rogu)


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hearts = HEARTS.new()
	add_child(_hearts)
	_hearts.scale = Vector2(0.6, 0.6)               # małe serca nad paskiem skupienia (prawy górny róg)
	_hearts.position = Vector2(1800 - _hearts.size.x * 0.6, 96)
	_build_box()
	_hint = Label.new()
	_hint.text = "Mouse - aim     Click - shoot     Q / E / wheel - change Truth Bullet"
	_hint.add_theme_font_override("font", Fonts.BOLD)
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	_hint.add_theme_color_override("font_outline_color", Color(0.1, 0.0, 0.12))
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(0, 118)
	_hint.size = Vector2(1920, 40)
	add_child(_hint)
	_tint = ColorRect.new()                     # fioletowa poświata Skupienia
	_tint.color = Color(0.45, 0.1, 0.75, 0.0)
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tint)
	move_child(_tint, 0)
	_clock = Label.new()
	_clock.add_theme_font_override("font", Fonts.STAMP)
	_clock.add_theme_font_size_override("font_size", 58)
	_clock.add_theme_color_override("font_color", Color.WHITE)
	_clock.add_theme_color_override("font_outline_color", Color(0.12, 0.0, 0.16))
	_clock.add_theme_constant_override("outline_size", 14)
	_clock.position = Vector2(1400, 22)
	_clock.size = Vector2(420, 80)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_clock)


func is_running() -> bool:
	return _state != "off"


## Cała debata; wraca, gdy gracz trafi właściwy punkt właściwą Kulą.
func play(id: String) -> void:
	var data: Dictionary = DATA.DEBATES.get(id, {})
	if data.is_empty():
		push_warning("Nie ma debaty '%s' w game/data/debates.gd" % id)
		return
	_type = data.get("type", "counter")
	_after = Hud._next_speaker()
	_time_total = float(data.get("time", 300.0)) * GameState.trial_time_scale()
	_time_left = _time_total
	_focus = 1.0
	_load_bullets(data.get("bullets", []))
	_load_statements(data.get("statements", []))
	if _stmts.is_empty():
		return
	for s in _stmts:                                     # miny do sceny zgody wczytane przed debatą
		for p in s.node.points:
			if p.type == "agree" and not p.answers.is_empty():
				AGREE.preload_pose("Frankie")
				AGREE.preload_pose(s.who)
	Dialogic.paused = true
	if Dialogic.has_subsystem("Voice"):
		Dialogic.Voice.stop_audio()            # kwestia sprzed debaty nie może wrócić po wznowieniu
	# okno dialogu Dialogic (np. z ostatnią kwestią Frankie) nie może prześwitywać pod okienkiem debaty
	var layout = get_tree().get_meta("dialogic_layout_node", null)
	_layout = layout if is_instance_valid(layout) else null
	if is_instance_valid(_layout):
		_layout_was = _layout.visible
		_layout.visible = false
	_scene = get_tree().current_scene
	if _scene != null and not _scene.has_method("focus"):
		_scene = null
	if _scene != null:
		_scene_bob = _scene.get("talk_bob")
		_scene.set("talk_bob", false)            # mówiący nie podskakuje w czasie debaty
		_scene.set("close_shot", true)           # kamera bliżej mówiącego
	_frame_was = Hud._frame.visible
	Hud.set_frame_visible(false)
	if GameState.trial_hp <= 0:
		GameState.trial_hp = GameState.trial_hp_max()
	if _scene != null:
		_mood = data.get("music", "heat")
		Hud.trial_music(_mood, 0.3)
		await _scene.spin(2.9, 1.75, "NONSTOP DEBATE", 1.5, 12.0, _seat_angle(_stmts[0].who))
		Dialogic.paused = true
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_aim = get_global_mouse_position()
	_reticle = _aim
	_sway_k = 0.0
	_still = 0.0
	await _bullet_showcase()
	_restart()
	await _done
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Hud.set_frame_visible(_frame_was)
	if is_instance_valid(_scene) and _scene_bob != null:
		_scene.set("talk_bob", _scene_bob)
		_scene.set("close_shot", false)
		_scene.set("mid_shot", false)
	_tint.color.a = 0.0
	for s in _stmts:
		if is_instance_valid(s.node):
			s.node.queue_free()
	_stmts.clear()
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


func _load_bullets(ids: Array) -> void:
	_bullets.clear()
	var all := {}
	for item in GameState.all_evidence():
		all[item.id] = item.title
	for bid in ids:
		_bullets.append({"id": bid, "title": all.get(bid, bid)})
	_sel = 0


func _load_statements(list: Array) -> void:
	_stmts.clear()
	for i in list.size():
		var d: Dictionary = list[i]
		var node := Statement.new()
		node.setup(d.get("text", ""), _type)
		node.visible = false
		add_child(node)
		move_child(node, 0)
		var chars := String(d.get("text", "")).length()
		_stmts.append({
			"who": d.get("who", ""), "pose": d.get("pose", ""),
			"wrong": d.get("wrong", ""), "wrong_who": d.get("wrong_who", ""),
			"node": node, "life": clampf(2.2 + chars * 0.045, 3.2, 7.0),
			"preset": i % 4, "center": CENTERS[(i * 3) % CENTERS.size()],
		})


## Pauza w debacie (błąd, koniec okrążenia): chowa bęben z Kulami i odsuwa kamerę od mówiącego.
func _enter_pause() -> void:
	_paused_ui = true
	if _scene != null:
		_scene.set("mid_shot", true)
	queue_redraw()


func _restart() -> void:
	if _paused_ui:
		_paused_ui = false
		if _scene != null:
			_scene.set("mid_shot", false)
			_scene.trial_command(PackedStringArray(["pose", "Frankie", "neutral"]))
	_idx = -1
	_shot = {}
	_cooldown = 0.0
	_state = "play"
	_next()


## Pokaz Kul Prawdy na starcie: bęben po lewej, Kule wjeżdżają po kolei. Klik pomija.
func _bullet_showcase() -> void:
	_state = "intro"
	_intro_t = 0.0
	_cyl_rot = 0.0
	_cyl_to = 0.0
	var total := INTRO_STEP * _bullets.size() + 0.35 + INTRO_HOLD
	var loaded := -1
	while _intro_t < total and _state == "intro":
		await get_tree().process_frame
		_intro_t += get_process_delta_time()
		var k := int((_intro_t - 0.35) / INTRO_STEP)
		if k > loaded and k < _bullets.size() and _intro_t >= 0.35:
			loaded = k
			_cyl_to -= TAU / 6.0
			Sfx.play("debate_load")
	_state = "busy"


## Wszystkie wypowiedzi przeleciały: Frankie myśli na głos, debata czeka na kliknięcie.
func _loop_pause() -> void:
	_state = "busy"
	var node: Control = _stmts[_idx].node
	var tw := create_tween()
	tw.tween_property(node, "modulate:a", 0.0, 0.25)
	await tw.finished
	_enter_pause()
	if _scene != null:
		_scene.focus("Frankie")
		_scene.trial_command(PackedStringArray(["pose", "Frankie", "thinking"]))
	await _say("", DATA.THINK_LINES[randi() % DATA.THINK_LINES.size()], true)
	_restart()


## Skończył się czas: jak przy pękniętym sercu - ekran końca i debata od nowa z pełnym zegarem.
func _time_up() -> void:
	_state = "busy"
	Sfx.play("debate_timeout")
	for s in _stmts:
		s.node.visible = false
	await _game_over("TIME'S UP", "The debate went on too long...\nClick to try the debate again.")
	_time_left = _time_total
	_restart()


func _next() -> void:
	_idx = (_idx + 1) % _stmts.size()
	for j in _stmts.size():
		_stmts[j].node.visible = j == _idx
	_t = 0.0
	var s: Dictionary = _stmts[_idx]
	s.node.visible = true
	if _scene != null:
		if s.pose != "" and _scene.has_method("_set_pose"):
			_scene.call("_set_pose", s.who, s.pose)
		_scene.focus(s.who)


func _seat_angle(who: String) -> float:
	if _scene == null:
		return NAN
	var seats = _scene.get("_seats")
	var shared: Dictionary = _scene.get_script().get_script_constant_map().get("SHARED", {})
	var seat: String = shared.get(who, who)
	if seats is Dictionary and seats.has(seat):
		return seats[seat].angle
	return NAN


# ---------------------------------------------------------------- ruch wypowiedzi

func _process(delta: float) -> void:
	if not visible:
		return
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	var stick2 := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick2.length() > stick.length():
		stick = stick2
	if stick.length() > PAD_DEAD:
		_pad = true
		var k := (stick.length() - PAD_DEAD) / (1.0 - PAD_DEAD)
		_aim += stick.normalized() * k * k * PAD_AIM * delta
		_aim = _aim.clamp(Vector2(20, 20), Vector2(1900, 1060))
		_still = 0.0
	_update_speed(delta)
	_update_sway(delta)
	if _state == "play":
		_t += delta * _ts
		_time_left = maxf(_time_left - delta, 0.0)
		if _time_left <= 0.0:
			_time_up()
		elif _t >= _stmts[_idx].life:
			if _idx == _stmts.size() - 1:
				_loop_pause()
			else:
				_next()
	_cyl_rot = lerpf(_cyl_rot, _cyl_to, 1.0 - exp(-14.0 * delta))
	var cs := int(_time_left * 100.0)
	_clock.text = "%02d:%02d:%02d" % [cs / 6000, (cs / 100) % 60, cs % 100]
	_clock.add_theme_color_override("font_color", Color("ff4f6e") if _time_left < 30.0 else Color.WHITE)
	if _idx >= 0 and _state in ["play", "busy"]:
		_place(_stmts[_idx])
	_hover = -1
	if _state == "play" and _idx >= 0:
		_hover = _point_at(_reticle)
	_cooldown = maxf(_cooldown - delta, 0.0)
	if not _shot.is_empty():
		_shot.t += delta / SHOT_TIME
		if _shot.t >= 1.0:
			var landed := _shot
			_shot = {}
			_on_impact(landed.to, landed.bullet)
	for sh in _shards:
		sh.pos += sh.vel * delta
		sh.vel.y += 900.0 * delta
		sh.rot += sh.vrot * delta
		sh.life -= delta
	_shards = _shards.filter(func(sh): return sh.life > 0.0)
	queue_redraw()


## Celownik nieruszany myszką ani gałką sam delikatnie pływa, żeby trudniej było trafić.
## Ruch szybko (ale płynnie) go uspokaja, w Skupieniu pływa wolniej.
func _update_sway(delta: float) -> void:
	_still += delta
	var on := _state == "play" and _still > SWAY_DELAY
	_sway_k = lerpf(_sway_k, 1.0 if on else 0.0, 1.0 - exp((-2.5 if on else -14.0) * delta))
	_sway_t += delta * SWAY_SPEED * minf(_ts, 1.0)
	var off := Vector2(
			sin(_sway_t * 1.7) * 0.65 + sin(_sway_t * 2.9 + 1.3) * 0.35,
			sin(_sway_t * 2.1 + 0.8) * 0.65 + sin(_sway_t * 3.7 + 2.1) * 0.35)
	_reticle = (_aim + off * SWAY * _sway_k * (0.3 if GameState.has_skill("steady") else 1.0)).clamp(Vector2(20, 20), Vector2(1900, 1060))


## Skupienie (Shift / prawy przycisk) i przyspieszenie (Spacja) - tylko w trakcie debaty.
func _update_speed(delta: float) -> void:
	var playing := _state == "play"
	var lt := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4
	var rt := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4
	var want_focus := playing and (Input.is_key_pressed(KEY_SHIFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or lt)
	var want_fast := playing and (Input.is_key_pressed(KEY_SPACE) or rt) and not want_focus
	if want_focus and _focus > 0.0:
		if not _focusing:
			Sfx.play("debate_focus")
		_focusing = true
		_focus = maxf(_focus - FOCUS_DRAIN * (0.6 if GameState.has_skill("focus_long") else 1.0) * delta, 0.0)
	else:
		_focusing = false
		_focus = minf(_focus + FOCUS_REGEN * (2.0 if GameState.has_skill("focus_fast") else 1.0) * delta, 1.0)
	if want_fast and not _fast:
		Sfx.play("debate_fast")
	_fast = want_fast
	var target := FOCUS_SCALE if _focusing else (FAST_SCALE if _fast else 1.0)
	# przyspieszenie wchodzi od razu, zwolnienie i powrót płynnie
	_ts = target if _fast and target > _ts else lerpf(_ts, target, 1.0 - exp(-12.0 * delta))
	_tint.color.a = lerpf(_tint.color.a, 0.22 if _focusing else 0.0, 1.0 - exp(-10.0 * delta))
	_clock.visible = _state not in ["off", "intro"]
	_hint.visible = false                    # bez podpowiedzi sterowania


func _place(s: Dictionary) -> void:
	var node: Control = s.node
	var life: float = s.life
	var k := clampf(_t / life, 0.0, 1.0)
	var e := ease(clampf(_t / ENTER, 0.0, 1.0), 0.4)
	var x := clampf((life - _t) / EXIT, 0.0, 1.0)
	var pos: Vector2 = s.center
	var rot := 0.0
	var sc := 1.0
	match s.preset:
		0:
			pos += Vector2(lerpf(240, -140, k) + (1.0 - e) * 420.0, 0)
			rot = -4.0
		1:
			pos += Vector2(lerpf(-240, 140, k) - (1.0 - e) * 420.0, 0)
			rot = 5.0
		2:
			sc = lerpf(1.8, 1.0, e) + 0.06 * k
			pos += Vector2(0, -40.0 * k)
			rot = -2.0
		3:
			pos += Vector2(0, lerpf(110, -70, k) + (1.0 - e) * 260.0)
			rot = -7.0
	node.pivot_offset = node.size / 2.0
	node.position = pos - node.size / 2.0
	node.rotation_degrees = rot
	node.scale = Vector2(sc, sc)
	if _state == "play":
		node.modulate.a = minf(e, x)


func _point_at(p: Vector2) -> int:
	var node: Statement = _stmts[_idx].node
	if not node.visible or node.modulate.a < 0.5:
		return -1
	return node.point_at(node.get_global_transform().affine_inverse() * p)


# ---------------------------------------------------------------- sterowanie

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		_aim = get_global_mouse_position()
		_still = 0.0
		_pad = false
		if _state == "choice":
			for i in _choice.get_child_count():
				if _choice.get_child(i).get_global_rect().has_point(event.position) and i != _choice_sel:
					_choice_pick(i)
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_pad = false
	var pad_a: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A
	var used := true
	match _state:
		"play":
			if event is InputEventMouseButton and event.pressed:
				match event.button_index:
					MOUSE_BUTTON_LEFT:
						_shoot()
					MOUSE_BUTTON_WHEEL_UP:
						_switch(-1)
					MOUSE_BUTTON_WHEEL_DOWN:
						_switch(1)
			elif event is InputEventKey and event.pressed and not event.echo:
				match event.physical_keycode:
					KEY_Q, KEY_W, KEY_UP:
						_switch(-1)
					KEY_E, KEY_S, KEY_DOWN:
						_switch(1)
					KEY_ENTER, KEY_KP_ENTER:
						_shoot()
			elif event is InputEventJoypadButton and event.pressed:
				match event.button_index:
					JOY_BUTTON_A:
						_shoot()
					JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT:
						_switch(-1)
					JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT:
						_switch(1)
		"intro":
			if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
					or (event is InputEventKey and event.pressed and not event.echo
						and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]) or pad_a:
				_state = "busy"
		"choice":
			if event is InputEventMouseMotion:
				pass
			elif event is InputEventKey and event.pressed and not event.echo:
				match event.physical_keycode:
					KEY_UP, KEY_W, KEY_DOWN, KEY_S:
						_choice_pick(1 - _choice_sel)
					KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
						_chosen.emit(_choice_sel == 0)
			elif event is InputEventJoypadButton and event.pressed:
				match event.button_index:
					JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
						_choice_pick(1 - _choice_sel)
					JOY_BUTTON_A:
						_chosen.emit(_choice_sel == 0)
			elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				for i in _choice.get_child_count():
					if _choice.get_child(i).get_global_rect().has_point(event.position):
						_choice_pick(i)
						_chosen.emit(i == 0)
		"talk", "over":
			if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
					or (event is InputEventKey and event.pressed and not event.echo
						and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]) or pad_a:
				_advance.emit()
	if used:
		get_viewport().set_input_as_handled()


func _switch(dir: int) -> void:
	if _bullets.size() < 2:
		return
	_sel = posmod(_sel + dir, _bullets.size())
	_cyl_to -= dir * TAU / 6.0
	Sfx.play("debate_bullet_switch")


func _reload_time() -> float:
	return SHOT_COOLDOWN * (0.5 if GameState.has_skill("reload") else 1.0)


func _shoot() -> void:
	if _cooldown > 0.0 or not _shot.is_empty() or _bullets.is_empty():
		return
	_cooldown = _reload_time()
	_shot = {"from": Vector2(250, 990), "to": _reticle, "t": 0.0, "bullet": _bullets[_sel].id}
	Sfx.play("debate_shoot")


## Kula doleciała w miejsce, w które celowano przy strzale. Tekst przez ten czas płynął dalej,
## więc trzeba celować z wyprzedzeniem.
func _on_impact(at: Vector2, bid: String) -> void:
	if _state != "play":
		return
	var hit := _point_at(at)
	if hit < 0:
		_burst(at, Color(1, 1, 1, 0.8), 6)
		return
	var node: Statement = _stmts[_idx].node
	var p: Dictionary = node.points[hit]
	if bid in p.answers:
		_success(p.type, node, hit, at, bid)
	else:
		_wrong(node, hit)


# ---------------------------------------------------------------- trafienie

func _success(kind: String, node: Statement, hit: int, at := Vector2(960, 540), bid := "") -> void:
	_state = "busy"
	Hud.trial_music("stop", 0.25)                # trafienie: muzyka milknie aż do końca BREAK!
	GameState.trial_mend()
	if kind == "agree":
		await _agree(node, at, bid)
		return
	var col := C_AGREE if kind == "agree" else C_COUNTER
	for r in node.point_rects(hit):
		var c: Vector2 = node.get_global_transform() * r.get_center()
		_burst(c, col, 26)
	Sfx.play("debate_break")
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.85)
	flash.size = Vector2(1920, 1080)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	create_tween().tween_property(flash, "color:a", 0.0, 0.35).finished.connect(flash.queue_free)
	var tw := create_tween()
	tw.tween_property(node, "scale", node.scale * 1.25, 0.3)
	tw.parallel().tween_property(node, "modulate:a", 0.0, 0.3)
	await get_tree().create_timer(0.35).timeout
	await _cut_in("I AGREE!" if kind == "agree" else "NO, THAT'S WRONG!", col, kind)
	await _leave_black()
	_done.emit()


## Po BREAK! ekran jest czarny. Kamera sali staje wtedy na osobie, która odezwie się jako następna,
## żeby nie mignęło zbliżenie z debaty. Gdy ktoś zaraz mówi, z czerni wyprowadza przejście
## Hud._wide_shot; inaczej ekran po prostu się rozjaśnia.
func _leave_black() -> void:
	if _scene != null:
		_scene.set("close_shot", false)
		_scene.set("mid_shot", false)
		_scene.focus(_after if _after != "" else "Frankie", true)
	if _after != "":
		return
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, 0.3)
	await out.finished


## Zgoda (niebieski punkt): scena z Frankie i osobą, której przyznaje rację, potem rozbicie szyby i BREAK!
func _agree(node: Statement, at: Vector2, bid: String) -> void:
	visible = false                                      # czysty kadr sali, bez interfejsu debaty
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var shot := ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	visible = true
	var title := bid
	for b in _bullets:
		if b.id == bid:
			title = b.title
	var cut := AGREE.new()
	add_child(cut)
	await cut.play(shot, at, title, _stmts[_idx].who, node)
	await RenderingServer.frame_post_draw
	var last := ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	cut.queue_free()
	await _shatter(last)
	await _break_word(PINK)
	await _leave_black()
	_done.emit()


## Trafienie (jak "Counter" / "Break" w Danganronpie V3, ale z Frankie):
## 1) ukośny panel z hasłem i krzyczącą twarzą Frankie, 2) ekran pęka,
## 3) rozpada się na odłamki, 4) na czarnym tle świeci napis BREAK!
func _cut_in(text: String, col: Color, kind: String) -> void:
	Sfx.play("debate_agree" if kind == "agree" else "debate_counter")
	_voice("res://audio/voice/FRA/FRA_YOURE_RIGHT.wav" if kind == "agree" else "res://audio/voice/FRA/FRA_WRONG!.wav")
	var panel_col := C_AGREE if kind == "agree" else PINK
	await _counter_panel(text, panel_col)
	await RenderingServer.frame_post_draw                # zrzut sceny już bez panelu
	await RenderingServer.frame_post_draw
	var shot := ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	await _crack_screen(shot)
	await _shatter(shot)
	await _break_word(panel_col)


## 1) Ukośny panel w paski prędkości: hasło po lewej, twarz Frankie po prawej, plamy tuszu.
func _counter_panel(text: String, col: Color) -> void:
	var rig := Control.new()
	rig.size = Vector2(1920, 1080)
	rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rig)
	var panel := Control.new()
	panel.size = Vector2(1920, 1080)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rig.add_child(panel)
	var t0 := Time.get_ticks_msec() / 1000.0
	var shape := PackedVector2Array([Vector2(-80, 150), Vector2(2000, 20), Vector2(2000, 860), Vector2(-80, 1010)])
	panel.draw.connect(func():
		var t := Time.get_ticks_msec() / 1000.0 - t0
		panel.draw_colored_polygon(PackedVector2Array([shape[0] + Vector2(14, 22), shape[1] + Vector2(14, 22), shape[2] + Vector2(14, 22), shape[3] + Vector2(14, 22)]), Color(0, 0, 0, 0.55))
		panel.draw_colored_polygon(shape, col.darkened(0.15))
		# paski prędkości przesuwające się w lewo
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 70:
			var y := rng.randf_range(60, 1000)
			var ln := rng.randf_range(160, 620)
			var x := fposmod(rng.randf_range(0, 2400) - t * rng.randf_range(900, 1600), 2600) - 300
			var slope := -0.0625
			var a := Vector2(x, y + x * slope)
			panel.draw_line(a, a + Vector2(ln, ln * slope), Color(1, 1, 1, rng.randf_range(0.12, 0.35)), rng.randf_range(2, 6))
		panel.draw_polyline(PackedVector2Array([shape[0], shape[1]]), Color.WHITE, 8)
		panel.draw_polyline(PackedVector2Array([shape[3], shape[2]]), Color.WHITE, 8)
		# plamy tuszu na brzegach
		rng.seed = 11
		for i in 26:
			var p := Vector2(rng.randf_range(-40, 1960), rng.randf_range(0, 1080))
			if p.y > 200 and p.y < 840:
				continue
			panel.draw_circle(p, rng.randf_range(8, 46), Color(0.05, 0.0, 0.08)))
	# twarz Frankie (zbliżenie z pozy "objection"), przycięta do kształtu panelu
	var mask := Polygon2D.new()
	mask.polygon = shape
	mask.color = Color.WHITE                       # sam kształt nie jest rysowany (CLIP_CHILDREN_ONLY)
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	rig.add_child(mask)
	var face := Sprite2D.new()
	face.texture = load("res://art/sprites/FRA/FRA_02_objection.png")
	face.region_enabled = true
	face.region_rect = Rect2(30, 30, 738, 600)
	face.centered = false
	face.scale = Vector2.ONE * 1.7
	face.position = Vector2(860, 70)
	mask.add_child(face)
	# hasło
	var lbl := Label.new()
	lbl.text = text.replace(", ", ",\n")
	lbl.add_theme_font_override("font", Fonts.STAMP)
	lbl.add_theme_font_size_override("font_size", 170)
	lbl.add_theme_color_override("font_color", Color(0.06, 0.0, 0.09))
	lbl.add_theme_color_override("font_outline_color", Color.WHITE)
	lbl.add_theme_constant_override("outline_size", 22)
	lbl.add_theme_constant_override("line_spacing", -30)
	lbl.position = Vector2(70, 250)
	lbl.size = Vector2(1100, 600)
	lbl.rotation_degrees = -4.0
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rig.add_child(lbl)
	rig.position = Vector2(1900, 0)
	face.position.x += 500
	var tw := create_tween()
	tw.tween_property(rig, "position:x", 0.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(face, "position:x", face.position.x - 500, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(rig, "position:x", -40.0, 1.35)                      # powolny dryf
	tw.parallel().tween_property(face, "position:x", face.position.x - 540, 1.35)
	tw.parallel().tween_method(func(_v): panel.queue_redraw(), 0.0, 1.0, 1.35)
	await tw.finished
	rig.queue_free()


## 2) Ekran ciemnieje i pęka: białoniebieskie rysy rozchodzą się od środka.
func _crack_screen(shot: Texture2D) -> void:
	var bg := TextureRect.new()
	bg.texture = shot
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(1920, 1080)
	bg.modulate = Color(0.45, 0.42, 0.7)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	Sfx.play("debate_crack")
	var cracks := Control.new()
	cracks.size = Vector2(1920, 1080)
	cracks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cracks)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var lines := []                                     # [punkt, punkt, opóźnienie]
	for i in 14:
		var ang := TAU * i / 14.0 + rng.randf_range(-0.2, 0.2)
		var p := Vector2(960, 540) + Vector2(rng.randf_range(-60, 60), rng.randf_range(-40, 40))
		var d := 0.0
		for j in 6:
			var q := p + Vector2.from_angle(ang + rng.randf_range(-0.5, 0.5)) * rng.randf_range(90, 220)
			lines.append([p, q, d])
			if rng.randf() < 0.45:                  # odgałęzienie
				var b := q + Vector2.from_angle(ang + rng.randf_range(-1.4, 1.4)) * rng.randf_range(60, 160)
				lines.append([q, b, d + 0.06])
			p = q
			d += 0.07
	var t0 := Time.get_ticks_msec() / 1000.0
	cracks.draw.connect(func():
		var t := Time.get_ticks_msec() / 1000.0 - t0
		for l in lines:
			var k := clampf((t - l[2]) / 0.08, 0.0, 1.0)
			if k <= 0.0:
				continue
			var e: Vector2 = l[0].lerp(l[1], k)
			cracks.draw_line(l[0], e, Color(0.45, 0.55, 1.0, 0.55), 12)
			cracks.draw_line(l[0], e, Color(0.85, 0.92, 1.0), 4))
	var tw := create_tween()
	tw.tween_method(func(_v): cracks.queue_redraw(), 0.0, 1.0, 0.75)
	await tw.finished
	cracks.queue_free()
	bg.queue_free()


## 3) Ekran rozpada się na trójkątne odłamki, które odlatują od środka.
func _shatter(shot: Texture2D) -> void:
	Sfx.play("debate_shatter")
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(1920, 1080)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	var holder := Node2D.new()
	add_child(holder)
	var k := Vector2(shot.get_width(), shot.get_height()) / Vector2(1920, 1080)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var cols := 10
	var rows := 6
	var pts := []
	for y in rows + 1:
		var row := []
		for x in cols + 1:
			var p := Vector2(1920.0 * x / cols, 1080.0 * y / rows)
			if x > 0 and x < cols and y > 0 and y < rows:
				p += Vector2(rng.randf_range(-60, 60), rng.randf_range(-40, 40))
			row.append(p)
		pts.append(row)
	var tw := create_tween().set_parallel()
	for y in rows:
		for x in cols:
			var a: Vector2 = pts[y][x]
			var b: Vector2 = pts[y][x + 1]
			var c: Vector2 = pts[y + 1][x + 1]
			var d: Vector2 = pts[y + 1][x]
			for tri in [[a, b, c], [a, c, d]]:
				var cen: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
				var poly := Polygon2D.new()
				poly.texture = shot
				poly.polygon = PackedVector2Array([tri[0] - cen, tri[1] - cen, tri[2] - cen])
				poly.uv = PackedVector2Array([tri[0] * k, tri[1] * k, tri[2] * k])
				poly.position = cen
				holder.add_child(poly)
				var out: Vector2 = (cen - Vector2(960, 540)).normalized() * rng.randf_range(500, 1300)
				var dur := rng.randf_range(0.55, 0.95)
				tw.tween_property(poly, "position", cen + out, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(poly, "rotation", rng.randf_range(-4.0, 4.0), dur)
				tw.tween_property(poly, "scale", Vector2.ONE * rng.randf_range(0.2, 0.7), dur)
				tw.tween_property(poly, "modulate", Color(0.7, 0.75, 1.0, 0.0), dur).set_delay(dur * 0.4)
	await tw.finished
	holder.queue_free()
	_shatter_black = black


var _shatter_black: ColorRect


## 4) Na czarnym tle świeci napis BREAK! ze smugami światła, potem gaśnie.
func _break_word(col: Color, text := "BREAK!") -> void:
	Sfx.play("debate_break_word")
	var glow := TextureRect.new()                      # smuga światła za napisem
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(col, 0.0), Color(col, 0.55), Color(col, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	glow.texture = gt
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.size = Vector2(1900, 150)
	glow.position = Vector2(10, 465)
	glow.pivot_offset = glow.size / 2
	glow.scale = Vector2(0.2, 1.0)
	glow.modulate.a = 0.0
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", Fonts.NAME)
	lbl.add_theme_font_size_override("font_size", 230)
	lbl.add_theme_color_override("font_color", col.lightened(0.45))
	lbl.add_theme_color_override("font_outline_color", col)
	lbl.add_theme_constant_override("outline_size", 26)
	lbl.add_theme_color_override("font_shadow_color", Color(col, 0.6))
	lbl.add_theme_constant_override("shadow_outline_size", 60)
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.size = Vector2(1920, 400)
	lbl.position = Vector2(0, 340)
	lbl.pivot_offset = lbl.size / 2
	lbl.scale = Vector2.ONE * 1.6
	lbl.modulate.a = 0.0
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(lbl, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(glow, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(glow, "scale:x", 1.0, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.7)
	tw.tween_property(lbl, "scale", Vector2(1.08, 1.0), 0.35)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(glow, "modulate:a", 0.0, 0.3)
	await tw.finished
	lbl.queue_free()
	glow.queue_free()
	if is_instance_valid(_shatter_black):
		var b := _shatter_black
		_shatter_black = null
		get_tree().create_timer(0.35).timeout.connect(b.queue_free)


# ---------------------------------------------------------------- błąd

func _wrong(node: Statement, hit: int) -> void:
	_state = "busy"
	Sfx.play("debate_wrong_hit")
	for r in node.point_rects(hit):
		_burst(node.get_global_transform() * r.get_center(), Color(0.7, 0.7, 0.75), 10)
	var tw := create_tween()
	tw.tween_property(node, "modulate:a", 0.0, 0.3)
	await tw.finished
	_enter_pause()
	var s: Dictionary = _stmts[_idx]
	var who: String = s.wrong_who if s.wrong_who != "" else s.who
	var line: String = s.wrong if s.wrong != "" else DATA.WRONG_LINES[randi() % DATA.WRONG_LINES.size()]
	if _scene != null:
		_scene.focus(who)
	await _say(who, line)
	if _scene != null:
		_scene.focus("Frankie")
		_scene.trial_command(PackedStringArray(["shake"]))
		_scene.trial_command(PackedStringArray(["pose", "Frankie", "troubled"]))
	_hearts.lose_piece()
	GameState.trial_mistakes += 1
	var k := randi() % DATA.FRANKIE_LINES.size()
	_voice(DATA.FRANKIE_VOICES[k % DATA.FRANKIE_VOICES.size()])
	await _say("Frankie", DATA.FRANKIE_LINES[k])
	if GameState.trial_hp <= 0:
		if not await _defeat():
			_quit_to_title = true
			_done.emit()
			return
	_restart()


## Wszystkie serca stracone: Monstromi ogłasza, że wszyscy podejrzewają Frankie, jest głosowanie,
## głos jest zły - prawdziwy sprawca "graduates", reszta zostaje ukarana. Potem "Try again?".
## Zwraca true (Yes: Frankie się nie poddaje, debata od nowa) albo false (No: ekran tytułowy).
func _defeat() -> bool:
	for s in _stmts:
		s.node.visible = false
	Sfx.play("trial_defeat")
	Hud.trial_music("despair", 0.5)
	for line in DATA.DEFEAT_LINES:
		if _scene != null:
			_scene.trial_command(PackedStringArray(["pose", line[0], line[1]]))
			_scene.focus(line[0])
		if line.size() > 3 and line[3] == "vote":
			Sfx.play("trial_vote")
		_voice(line[2] if line.size() > 2 else "")
		await _say(line[0], line[4] if line.size() > 4 else line[3])
	# ekran końca z pytaniem
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_over)
	_over.size = Vector2(1920, 1080)
	move_child(_over, _box.get_index())          # przyciemnienie pod okienkiem z pytaniem
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.0, 0.05, 0.0)
	dim.size = Vector2(1920, 1080)
	_over.add_child(dim)
	var title := Label.new()
	title.text = "GAME OVER"
	title.add_theme_font_override("font", Fonts.STAMP)
	title.add_theme_font_size_override("font_size", 150)
	title.add_theme_color_override("font_color", Color("ff4fae"))
	title.add_theme_color_override("font_outline_color", Color.WHITE)
	title.add_theme_constant_override("outline_size", 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 250)
	title.size = Vector2(1920, 200)
	title.modulate.a = 0.0
	_over.add_child(title)
	Sfx.play("trial_game_over")
	var tw := create_tween().set_parallel()
	tw.tween_property(dim, "color:a", 0.8, 0.6)
	tw.tween_property(title, "modulate:a", 1.0, 0.6)
	await tw.finished
	var yes := await _ask("Would you like to try again?")
	_over.queue_free()
	_over = null
	if not yes:
		return false
	if _scene != null:
		_scene.trial_command(PackedStringArray(["pose", "Frankie", "determined"]))
		_scene.focus("Frankie")
	_voice(DATA.NEVER_GIVE_UP_VOICE)
	await _say("Frankie", DATA.NEVER_GIVE_UP)
	GameState.trial_hp = GameState.trial_hp_max()
	if _mood != "":
		Hud.trial_music(_mood)
	else:
		Hud.trial_music_back()
	_hearts.queue_redraw()
	_time_left = _time_total
	return true


## Pytanie w okienku debaty z wyborem Yes / No po prawej (jak wybory w dialogach).
func _ask(question: String) -> bool:
	_box_name.visible = false
	_box_text.text = question
	_box_text.add_theme_color_override("font_color", Color.WHITE)
	_box_text.visible_ratio = 1.0
	_box.visible = true
	if _choice == null:
		_choice = VBoxContainer.new()
		_choice.add_theme_constant_override("separation", 14)
		_choice.position = Vector2(1300, 560)
		_choice.size = Vector2(620, 180)
		add_child(_choice)
		for t in ["Yes", "No"]:
			var b := ChoiceBar.new()
			b.text = t
			_choice.add_child(b)
	_choice.visible = true
	_choice_pick(0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_state = "choice"
	var yes: bool = await _chosen
	Sfx.play("ui_click" if yes else "ui_back")
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_choice.visible = false
	_box.visible = false
	_state = "busy"
	return yes


func _choice_pick(i: int) -> void:
	if i != _choice_sel:
		Sfx.play("ui_move")
	_choice_sel = i
	for k in _choice.get_child_count():
		var b: ChoiceBar = _choice.get_child(k)
		b.on = k == i
		b.queue_redraw()


## Pasek wyboru jak w dialogach (game/ui/dialog/mh_choice_button.gd): romb i różowy pas do prawej krawędzi.
class ChoiceBar extends Control:
	const PINK := Color("#ff2e8b")
	const INK := Color("#1d1024")
	var text := ""
	var on := false

	func _init() -> void:
		custom_minimum_size = Vector2(620, 74)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(44, size.y / 2)
		var sk := 0.35 * size.y            # pełny pasek: różowy wybrany, ciemny pozostałe
		draw_colored_polygon(PackedVector2Array([Vector2(44 + sk, 4), Vector2(size.x + 40, 4),
				Vector2(size.x + 40, size.y - 4), Vector2(44, size.y - 4)]), PINK if on else Color("#2a1430"))
		draw_line(Vector2(44 + sk, 4), Vector2(size.x + 40, 4), INK, 3.0)
		draw_line(Vector2(44, size.y - 4), Vector2(size.x + 40, size.y - 4), INK, 3.0)
		var r := 22.0 * (1.15 if on else 1.0)
		var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		var outer := PackedVector2Array()
		for p in pts:
			outer.append(c + (p - c) * 1.3)
		draw_colored_polygon(outer, Color.WHITE if on else PINK)
		draw_colored_polygon(pts, INK)
		if on:
			var inner := PackedVector2Array()
			for p in pts:
				inner.append(c + (p - c) * 0.42)
			draw_colored_polygon(inner, PINK)
		var font: Font = Fonts.BOLD
		var base := Vector2(44 + 22 + 40, size.y / 2 + 36 * 0.36)
		draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, 9, INK)
		draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color.WHITE)


## Nagrana kwestia (szyna Voice).
func _voice(path: String) -> void:
	if path != "" and ResourceLoader.exists(path):
		var p := Sfx.play_stream(load(path), 2.0)
		if p:
			p.bus = "Voice"


## Kwestia w okienku na dole ekranu; czeka na klik / Enter.
func _say(who: String, text: String, thought := false) -> void:
	_box_name.text = who
	_box_name.visible = who != "" and not _use_profile      # z profilem imię jest w nim
	if _use_profile and who != "" and not thought:
		_profile.present(who)
	else:
		_profile.dismiss()
	_box_text.text = text
	_box_text.add_theme_color_override("font_color", THOUGHT if thought else Color.WHITE)
	_box_text.visible_ratio = 0.0
	_box.visible = true
	_state = "talk"
	var tw := create_tween()
	tw.tween_property(_box_text, "visible_ratio", 1.0, text.length() * 0.022)
	await _advance
	if _box_text.visible_ratio < 1.0:              # pierwszy klik dokańcza tekst
		tw.kill()
		_box_text.visible_ratio = 1.0
		await _advance
	_box.visible = false
	_profile.dismiss()
	_state = "busy"


func _game_over(head := "HEARTBROKEN", body := "Frankie's stitches came apart...\nClick to try the debate again.") -> void:
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_over)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.0, 0.05, 0.85)
	dim.size = Vector2(1920, 1080)
	_over.add_child(dim)
	var title := Label.new()
	title.text = head
	title.add_theme_font_override("font", Fonts.STAMP)
	title.add_theme_font_size_override("font_size", 140)
	title.add_theme_color_override("font_color", Color("ff4fae"))
	title.add_theme_color_override("font_outline_color", Color.WHITE)
	title.add_theme_constant_override("outline_size", 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 360)
	title.size = Vector2(1920, 180)
	_over.add_child(title)
	var sub := Label.new()
	sub.text = body
	sub.add_theme_font_override("font", Fonts.BOLD)
	sub.add_theme_font_size_override("font_size", 40)
	sub.add_theme_color_override("font_color", Color.WHITE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 560)
	sub.size = Vector2(1920, 120)
	_over.add_child(sub)
	_state = "over"
	await _advance
	GameState.trial_hp = GameState.trial_hp_max()
	_over.queue_free()
	_over = null


# ---------------------------------------------------------------- rysowanie

func _burst(at: Vector2, col: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		var v := randf_range(220, 760)
		_shards.append({"pos": at, "vel": Vector2(cos(a), sin(a)) * v - Vector2(0, 220),
				"rot": randf() * TAU, "vrot": randf_range(-12, 12), "col": col,
				"size": randf_range(10, 26), "life": randf_range(0.45, 0.9)})


func _draw() -> void:
	var col := C_AGREE if _type == "agree" else C_COUNTER
	if _state == "intro":
		_draw_showcase()
	elif _state != "off":
		_draw_hud()
	# lecąca Kula
	if not _shot.is_empty():
		var p: Vector2 = _shot.from.lerp(_shot.to, _shot.t)
		var dir: Vector2 = (_shot.to - _shot.from).normalized()
		draw_line(p - dir * 90, p, Color(PINK, 0.5), 10)
		draw_circle(p, 16, Color.WHITE)
		draw_circle(p, 11, PINK)
	for sh in _shards:
		var sz: float = sh.size
		var pts := PackedVector2Array()
		for j in 3:
			var a: float = sh.rot + j * TAU / 3.0 + (0.4 if j == 1 else 0.0)
			pts.append(sh.pos + Vector2(cos(a), sin(a)) * sz)
		var c: Color = sh.col
		c.a = clampf(sh.life * 2.0, 0.0, 1.0)
		draw_colored_polygon(pts, c)
	# celownik
	if _state == "play":
		var rc := Color.WHITE
		var rad := 40.0
		if _hover >= 0:
			var hp: Dictionary = _stmts[_idx].node.points[_hover]
			rc = C_AGREE if hp.type == "agree" else col
			rad = 48.0 + 4.0 * sin(Time.get_ticks_msec() / 90.0)
		var wait := _cooldown / _reload_time()
		if wait > 0.0:                       # przeładowanie: celownik przygasa, pierścień się wypełnia
			rc.a = 0.35
			draw_arc(_reticle, rad + 22.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - wait), 48, PINK, 6)
		draw_arc(_reticle, rad, 0, TAU, 48, Color(0, 0, 0, 0.6), 7)
		draw_arc(_reticle, rad, 0, TAU, 48, rc, 4)
		for j in 4:
			var a := j * PI / 2.0 + PI / 4.0
			var d := Vector2(cos(a), sin(a))
			draw_line(_reticle + d * (rad - 14), _reticle + d * (rad + 14), rc, 4)
		draw_circle(_reticle, 5, rc)


## Pokaz na starcie: duży bęben po lewej i lista Kul wjeżdżających jedna po drugiej.
func _draw_showcase() -> void:
	var fade := clampf(_intro_t / 0.3, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, Vector2(1920, 1080)), Color(0.05, 0.0, 0.08, 0.45 * fade))
	_draw_cylinder(Vector2(-30, 540), 330.0, _cyl_rot, fade)
	var n := _bullets.size()
	var top := 540.0 - (n - 1) * 46.0
	for k in n:
		var t0 := 0.35 + k * INTRO_STEP
		var e := clampf((_intro_t - t0) / 0.3, 0.0, 1.0)
		if e <= 0.0:
			continue
		var slide := 1.0 - pow(1.0 - e, 3.0)
		var x := lerpf(-700.0, 300.0 + absf(k - (n - 1) / 2.0) * -26.0 + 40.0, slide)
		_bullet_pill(Vector2(x, top + k * 92.0), _bullets[k].title, e, 1.25, true)
	var title_a := clampf((_intro_t - 0.1) / 0.3, 0.0, 1.0)
	var font: Font = Fonts.STAMP


## Interfejs w czasie debaty (jak w Danganronpie, ale różowy).
func _draw_hud() -> void:
	var font: Font = Fonts.BOLD
	if not _paused_ui:              # w pauzie (błąd, koniec okrążenia) bez Kul i przycisków
		# --- bęben i aktualna Kula (lewy dół)
		_draw_cylinder(Vector2(-20, 1000), 170.0, _cyl_rot, 1.0)
		if not _bullets.is_empty():
			_bullet_pill(Vector2(150, 992), _bullets[_sel].title, 1.0, 1.0, true)
			if _bullets.size() > 1:
				var nx: Dictionary = _bullets[(_sel + 1) % _bullets.size()]
				_bullet_pill(Vector2(120, 920), nx.title, 0.4, 0.8, false)
		# --- przyciski z boku: Skupienie i przyspieszenie
		_side_button(Vector2(0, 300), "LT" if _pad else "SHIFT", _focusing, "focus")
		_side_button(Vector2(0, 400), "RT" if _pad else "SPACE", _fast, "fast")
	# --- zegar (Label) + pasek skupienia pod nim (prawy górny róg)
	var bar := Rect2(Vector2(1500, 162), Vector2(300, 22))
	draw_rect(bar.grow(4), DARK)
	var fill := FOCUS_COL.lerp(FOCUS_HI, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)) if _focusing else FOCUS_COL
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _focus, bar.size.y)), fill)
	draw_rect(bar.grow(4), Color.WHITE, false, 3)
	_star(Vector2(1830, 173), 17.0, Color.WHITE)
	_star(Vector2(1830, 173), 11.0, FOCUS_COL)
	# --- pasek postępu START -> FINISH (prawa krawędź)
	var col := Rect2(Vector2(1846, 220), Vector2(40, 440))
	draw_rect(col, DARK)
	draw_rect(col, Color(PINK, 0.9), false, 3)
	_vtext(Vector2(1874, 650), "START", font, 22)
	_vtext(Vector2(1874, 340), "FINISH", font, 22)
	if _idx >= 0 and not _stmts.is_empty():
		var prog := (float(_idx) + clampf(_t / _stmts[_idx].life, 0.0, 1.0)) / _stmts.size()
		var y := lerpf(col.end.y - 10.0, col.position.y + 10.0, prog)
		draw_colored_polygon(PackedVector2Array([Vector2(1832, y - 12), Vector2(1832, y + 12), Vector2(1850, y)]), Color.WHITE)
	# --- portret (skulette) i pasek z imieniem mówiącego (prawy dół)
	if _idx >= 0 and _state in ["play", "busy"] and not _stmts.is_empty():
		var who: String = _stmts[_idx].who
		var band := PackedVector2Array([Vector2(820, 1032), Vector2(1920, 990), Vector2(1920, 1040), Vector2(800, 1078)])
		# cała karta jest pomniejszona do prawego dolnego rogu
		var corner := Vector2(1920, 1080)
		draw_set_transform(corner * (1.0 - CARD), 0.0, Vector2.ONE * CARD)
		draw_colored_polygon(band, PINK)
		draw_polyline(PackedVector2Array([Vector2(820, 1032), Vector2(1920, 990)]), Color.WHITE, 4)
		draw_set_transform(corner * (1.0 - CARD) + Vector2(1640, 1032) * CARD, -0.038, Vector2.ONE * CARD)
		draw_string_outline(Fonts.NAME, Vector2(-400, 0), who, HORIZONTAL_ALIGNMENT_RIGHT, 640, 40, 10, Color(0.3, 0.0, 0.2))
		draw_string(Fonts.NAME, Vector2(-400, 0), who, HORIZONTAL_ALIGNMENT_RIGHT, 640, 40, Color.WHITE)
		draw_set_transform(corner * (1.0 - CARD), 0.0, Vector2.ONE * CARD)
		var fr := Rect2(Vector2(1718, 820), Vector2(170, 170))
		var sb := StyleBoxFlat.new()
		sb.bg_color = DARK
		sb.border_color = PINK
		sb.set_border_width_all(5)
		sb.set_corner_radius_all(18)
		draw_style_box(sb, fr)
		var tex := _skulette(who)
		if tex:
			var sz := tex.get_size()
			var f := 130.0 / maxf(sz.x, sz.y)
			draw_texture_rect(tex, Rect2(fr.get_center() - sz * f / 2.0, sz * f), false)
		draw_set_transform(Vector2.ZERO)


func _skulette(who: String) -> Texture2D:
	if not _skul.has(who):
		var path := SKUL_DIR + who + ".png"
		_skul[who] = load(path) if ResourceLoader.exists(path) else null
	return _skul[who]


## Bęben rewolweru: różowa tarcza z 6 komorami i srebrną obręczą.
func _draw_cylinder(c: Vector2, r: float, rot: float, a: float) -> void:
	draw_circle(c, r * 1.08, Color(0.85, 0.8, 0.9, 0.85 * a))
	draw_circle(c, r, Color(0.78, 0.12, 0.45, a))
	draw_circle(c, r * 0.94, Color(PINK, a))
	for j in 6:
		var ang := rot + j * TAU / 6.0
		var hc := c + Vector2(cos(ang), sin(ang)) * r * 0.56
		draw_circle(hc, r * 0.24, Color(0.35, 0.0, 0.2, a))
		draw_circle(hc, r * 0.2, Color(0.08, 0.0, 0.1, a))
	draw_circle(c, r * 0.17, Color(0.35, 0.0, 0.2, a))
	draw_circle(c, r * 0.1, Color(PINK_HI, a))
	for j in 12:                                     # nacięcia na obręczy
		var ang := rot * 0.5 + j * TAU / 12.0
		draw_line(c + Vector2(cos(ang), sin(ang)) * r * 1.0, c + Vector2(cos(ang), sin(ang)) * r * 1.08,
				Color(0.45, 0.4, 0.5, a), 4)


## Kula Prawdy jak w Danganronpie: podłużna łuska z zaokrąglonym czubkiem, różowa.
func _bullet_pill(left: Vector2, title: String, a: float, sc: float, glow: bool) -> void:
	var font: Font = Fonts.BOLD
	var fs := int(30 * sc)
	var h := 56.0 * sc
	var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 70.0 * sc
	var body := Rect2(left - Vector2(0, h / 2.0), Vector2(w, h))
	if glow:
		var g := StyleBoxFlat.new()
		g.bg_color = Color(PINK, 0.0)
		g.shadow_color = Color(PINK, 0.55 * a)
		g.shadow_size = int(16 * sc)
		g.set_corner_radius_all(int(h / 2.0))
		draw_style_box(g, body)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.86, 0.22, 0.56, a)
	sb.border_color = Color(1, 0.86, 0.94, a)
	sb.set_border_width_all(int(maxf(3.0 * sc, 2.0)))
	sb.corner_radius_top_left = int(10 * sc)
	sb.corner_radius_bottom_left = int(10 * sc)
	sb.corner_radius_top_right = int(h / 2.0)
	sb.corner_radius_bottom_right = int(h / 2.0)
	draw_style_box(sb, body)
	# jaśniejszy pas u góry (połysk) i czubek łuski
	draw_rect(Rect2(body.position + Vector2(10 * sc, 6 * sc), Vector2(w - 50 * sc, h * 0.22)), Color(1, 1, 1, 0.22 * a))
	var tip := Rect2(Vector2(body.end.x - h * 0.9, body.position.y), Vector2(h * 0.9, h))
	var ts := StyleBoxFlat.new()
	ts.bg_color = Color(1, 0.62, 0.82, a)
	ts.border_color = Color(1, 0.86, 0.94, a)
	ts.set_border_width_all(int(maxf(3.0 * sc, 2.0)))
	ts.corner_radius_top_right = int(h / 2.0)
	ts.corner_radius_bottom_right = int(h / 2.0)
	draw_style_box(ts, tip)
	draw_rect(Rect2(Vector2(body.position.x + 8 * sc, body.position.y + 8 * sc), Vector2(6 * sc, h - 16 * sc)), Color(1, 0.86, 0.94, a))
	var base := body.position + Vector2(26 * sc, h / 2.0 + fs * 0.36)
	draw_string_outline(font, base, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(8 * sc), Color(0.3, 0.0, 0.18, a))
	draw_string(font, base, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))


## Przycisk przy lewej krawędzi (Skupienie / przyspieszenie); różowy, gdy trzymany.
func _side_button(pos: Vector2, key: String, on: bool, icon: String) -> void:
	var r := Rect2(pos + Vector2(-30, 0), Vector2(200, 76))
	var sb := StyleBoxFlat.new()
	sb.bg_color = PINK if on else Color(0.22, 0.14, 0.26, 0.85)
	sb.border_color = Color.WHITE if on else Color(1, 1, 1, 0.5)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(38)
	draw_style_box(sb, r)
	var c := pos + Vector2(126, 38)
	draw_circle(c, 30, Color(1, 1, 1, 0.95))
	var ic := PINK if not on else Color(0.5, 0.0, 0.3)
	if icon == "fast":
		for dx in [-12.0, 4.0]:
			draw_colored_polygon(PackedVector2Array([c + Vector2(dx, -14), c + Vector2(dx, 14), c + Vector2(dx + 16, 0)]), ic)
	else:
		# błyskawica skupienia
		draw_colored_polygon(PackedVector2Array([c + Vector2(4, -20), c + Vector2(-12, 4), c + Vector2(-1, 4),
				c + Vector2(-5, 20), c + Vector2(12, -5), c + Vector2(1, -5)]), ic)
	draw_string_outline(Fonts.BOLD, pos + Vector2(4, 48), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0.12, 0.0, 0.16))
	draw_string(Fonts.BOLD, pos + Vector2(4, 48), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for j in 10:
		var ang := -PI / 2.0 + j * PI / 5.0
		pts.append(c + Vector2(cos(ang), sin(ang)) * (r if j % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)


func _vtext(pos: Vector2, text: String, font: Font, fs: int) -> void:
	draw_set_transform(pos, -PI / 2.0, Vector2.ONE)
	draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _build_box() -> void:
	_box = Control.new()
	_box.visible = false
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.position = Vector2(160, 790)
	_box.size = Vector2(1600, 230)
	add_child(_box)
	var bg := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.01, 0.1, 0.9)
	sb.border_color = Color("ff4fae")
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	bg.add_theme_stylebox_override("panel", sb)
	bg.size = _box.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(bg)
	_box_name = Label.new()
	_box_name.add_theme_font_override("font", Fonts.NAME)
	_box_name.add_theme_font_size_override("font_size", 46)
	_box_name.add_theme_color_override("font_color", Color("ff4fae"))
	_box_name.add_theme_color_override("font_outline_color", Color.WHITE)
	_box_name.add_theme_constant_override("outline_size", 8)
	_box_name.position = Vector2(40, -34)
	_box.add_child(_box_name)
	_box_text = Label.new()
	_box_text.add_theme_font_override("font", Fonts.BODY)
	_box_text.add_theme_font_size_override("font_size", 40)
	_box_text.add_theme_color_override("font_color", Color.WHITE)
	_box_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box_text.position = Vector2(48, 50)
	_box_text.size = Vector2(1500, 160)
	_box.add_child(_box_text)
	_profile = TrialProfile.new()
	add_child(_profile)


## Jedna wypowiedź: słowa ułożone w linie, punkty zaznaczone kolorem. Punkty trafia się
## w lokalnych współrzędnych (point_at).
class Statement extends Control:
	const FS := 52
	const MAX_W := 980.0
	const LINE_H := 66.0
	var words: Array = []          # {text, pos, point}
	var points: Array = []         # {type, answers}
	var _rects: Array = []         # {rect, point}

	func setup(text: String, kind: String) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var segs := _parse(text, kind)
		var font: Font = Fonts.BOLD
		var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
		var x := 0.0
		var line := 0
		var widest := 0.0
		var open_end := true                       # poprzedni kawałek kończył się spacją
		for seg in segs:
			var txt := String(seg.text)
			var first := true
			for w in txt.split(" ", false):
				var ww := font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
				if first and not open_end and not txt.begins_with(" ") and not words.is_empty():
					x -= space                         # doklejone bez spacji, np. "?" po punkcie
				elif x > 0.0 and x + ww > MAX_W:
					x = 0.0
					line += 1
				first = false
				words.append({"text": w, "pos": Vector2(x, line * LINE_H), "w": ww, "point": seg.point})
				x += ww + space
				widest = maxf(widest, x - space)
			open_end = txt.ends_with(" ")
		for wd in words:
			if wd.point < 0:
				continue
			var r := Rect2(wd.pos + Vector2(-8, -6), Vector2(wd.w + 16, LINE_H))
			var merged := false
			for pr in _rects:
				if pr.point == wd.point and absf(pr.rect.position.y - r.position.y) < 1.0 \
						and r.position.x - pr.rect.end.x < space + 20.0:
					pr.rect = pr.rect.merge(r)
					merged = true
					break
			if not merged:
				_rects.append({"rect": r, "point": wd.point})
		size = Vector2(widest, (line + 1) * LINE_H)

	func _parse(text: String, kind: String) -> Array:
		var out: Array = []
		var i := 0
		while i < text.length():
			var a := text.find("<", i)
			if a < 0:
				out.append({"text": text.substr(i), "point": -1})
				break
			if a > i:
				out.append({"text": text.substr(i, a - i), "point": -1})
			var b := text.find(">", a)
			if b < 0:
				b = text.length()
			var inner := text.substr(a + 1, b - a - 1)
			var ptype := kind
			if inner.begins_with("a:"):
				ptype = "agree"
				inner = inner.substr(2)
			elif inner.begins_with("c:"):
				ptype = "counter"
				inner = inner.substr(2)
			var answers := PackedStringArray()
			var bar := inner.find("|")
			if bar >= 0:
				answers = inner.substr(bar + 1).split(",", false)
				inner = inner.substr(0, bar)
			points.append({"type": ptype, "answers": answers})
			out.append({"text": inner, "point": points.size() - 1})
			i = b + 1
		return out

	func point_at(local: Vector2) -> int:
		for pr in _rects:
			if pr.rect.has_point(local):
				return pr.point
		return -1

	func point_rects(p: int) -> Array:
		var out: Array = []
		for pr in _rects:
			if pr.point == p:
				out.append(pr.rect)
		return out

	func _process(_d: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var font: Font = Fonts.BOLD
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
		for wd in words:
			var base: Vector2 = wd.pos + Vector2(0, FS * 0.95)
			var fill := Color.WHITE
			var edge := Color(0.12, 0.02, 0.16)
			if wd.point >= 0:
				var c: Color = Color("3fc4ff") if points[wd.point].type == "agree" else Color("ff9a1f")
				fill = c.lerp(Color.WHITE, 0.25 * pulse)
				edge = c.darkened(0.65)
			draw_string_outline(font, base, wd.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FS, 12, edge)
			draw_string(font, base, wd.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FS, fill)
