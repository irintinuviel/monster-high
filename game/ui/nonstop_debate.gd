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

const BULLET := preload("res://game/ui/bullet_shape.gd")
const Statement := preload("res://game/ui/debate_statement.gd")
const SHOT_FX := preload("res://game/ui/debate_shot.gd")
const DATA := preload("res://game/data/debates.gd")
const HEARTS := preload("res://game/ui/trial_hearts.gd")
const AGREE := preload("res://game/ui/agree_cutin.gd")
const C_COUNTER := Color("ff9a1f")
const C_AGREE := Color("3fc4ff")
const ENTER := 0.35
const EXIT := 0.3
const STREAK_TIME := 0.16        # ile sekund leci błysk (szum albo pudło)
const ALERT_TIME := 0.75         # od strzału w słaby punkt do wystrzelenia liter Kuli
const NOISE_BONUS := 2.0         # sekundy za uciszenie szumu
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
const INTRO_STEP := 0.3          # odstęp między kulami w pokazie na starcie
const INTRO_HOLD := 1.1          # ile pokaz stoi po załadowaniu ostatniej kuli
const INTRO_IN := 0.65           # smuga światła i wlot bębna, zanim zaczną się ładować kule
const INTRO_OUT := 0.45          # bęben i kula zjeżdżają na swoje miejsce w rogu
const INTRO_ROT := -0.2          # kule w pokazie leżą po skosie
const SKUL_DIR := "res://art/ui/skulettes/"
const PAD_AIM := 1250.0          # prędkość celownika na gałce (px/s)
const PAD_DEAD := 0.18
const SWAY := Vector2(34, 26)    # jak daleko celownik sam odpływa, gdy nikt nim nie rusza (px)
const SWAY_SPEED := 1.0          # tempo tego pływania
const SWAY_DELAY := 0.12         # po ilu sekundach bez ruchu zaczyna pływać
const CENTERS := [Vector2(960, 700), Vector2(900, 720), Vector2(1010, 690), Vector2(950, 730)]      # pod twarzą mówiącego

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
var _shot := {}               # błysk w szum albo w puste miejsce: {to, t, noise}
var _fx: Control                 # efekty strzału (debate_shot.gd)
var _fired := -1.0               # s od wystrzelenia Kuli z bębna, -1 = Kula siedzi w bębnie
var _fire_to := Vector2(960, 540) # dokąd leci wystrzelona Kula
var _kick := -1.0                # s od odrzutu bębna (każdy strzał), -1 = spokój
const KICK_TIME := 0.5           # odrzut: bęben bieleje, obraca się w głąb i wraca
const MUZZLE := Vector2(130, 962)  # skąd z bębna wylatuje strzał
var _hud_on := true              # po dobrym trafieniu interfejs znika
var _aim_layer: Control          # celownik, nad słowami
var _aim_k := 0.0                # 0 = mały, 0.6 = nad słowem, 1 = nad słabym punktem
var _aim_rot := 0.0
var _cooldown := 0.0          # ile sekund do następnego strzału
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
var _clock: Control                  # zegar: każdy znak w swojej kratce, żeby cyfry nie skakały
var _clock_cells: Array[Label] = []
var _clock_red := false
var _scene_bob = null
var _frame_was := true
var _intro_t := 0.0
var _intro_out := 0.0            # od tej chwili pokaz zjeżdża do rogu (klik przyspiesza)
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
	_aim_layer = Control.new()
	_aim_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_layer.draw.connect(_draw_reticle)
	add_child(_aim_layer)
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
	_clock = Control.new()
	_clock.position = Vector2(1400, 22)
	_clock.size = Vector2(420, 80)
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clock)
	# cyfry tej czcionki mają różne szerokości: każda dostaje kratkę szerokości najszerszej
	var digit_w := 0.0
	for d in 10:
		digit_w = maxf(digit_w, Fonts.STAMP.get_string_size(str(d), HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x)
	var colon_w := Fonts.STAMP.get_string_size(":", HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x + 4.0
	var cx := _clock.size.x
	for i in range(7, -1, -1):                       # "00:00:00", od prawej
		var w := colon_w if i in [2, 5] else digit_w
		cx -= w
		var l := Label.new()
		l.add_theme_font_override("font", Fonts.STAMP)
		l.add_theme_font_size_override("font_size", 58)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color(0.12, 0.0, 0.16))
		l.add_theme_constant_override("outline_size", 14)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(cx, 0)
		l.size = Vector2(w, 80)
		l.text = ":" if i in [2, 5] else "0"
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_clock.add_child(l)
		_clock_cells.push_front(l)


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
		_scene.set("debate_shot", true)          # przechylone, szersze ujęcia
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
	_aim = get_viewport().get_mouse_position()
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
		_scene.set("debate_shot", false)
		_scene.set("mid_shot", false)
	_clear_fx()
	_tint.color.a = 0.0
	for s in _stmts:
		for n in [s.node, s.noise]:
			if is_instance_valid(n):
				n.queue_free()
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
		var noise: Statement = null
		if d.get("noise", "") != "":
			noise = Statement.new()
			noise.setup(d.noise, _type, true)
			noise.visible = false
			add_child(noise)
			move_child(noise, 1)                     # szept zasłania wypowiedź
		_stmts.append({
			"who": d.get("who", ""), "pose": d.get("pose", ""),
			"wrong": d.get("wrong", ""), "wrong_who": d.get("wrong_who", ""),
			"node": node, "life": clampf(2.8 + chars * 0.05, 3.8, 8.0), "noise": noise,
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
	_clear_fx()
	for s in _stmts:
		s.node.broken = false
		s.node.flash = 0.0
		if s.noise != null:
			s.noise.broken = false
	_state = "play"
	_next()


## Pokaz Kul Prawdy na starcie (jak w Danganronpie V3): przez ekran przelatuje smuga światła,
## z lewego dołu wlatuje duży szklisty bęben, a Kule wsuwają się po skosie jedna pod drugą,
## każda z białym błyskiem. Na koniec bęben maleje do rogu, a wybrana Kula siada obok niego.
## Klik przeskakuje od razu do zjazdu do rogu.
func _bullet_showcase() -> void:
	_state = "intro"
	_intro_t = 0.0
	_cyl_rot = 0.0
	_cyl_to = 0.0
	_intro_out = INTRO_IN + INTRO_STEP * _bullets.size() + INTRO_HOLD
	var loaded := -1
	while _intro_t < _intro_out + INTRO_OUT:
		await get_tree().process_frame
		_intro_t += get_process_delta_time()
		if _state != "intro":            # klik: od razu zjazd do rogu
			_state = "intro"
			if _intro_t < _intro_out:
				_intro_t = _intro_out
				loaded = _bullets.size()
		var k := int((_intro_t - INTRO_IN) / INTRO_STEP)
		if k > loaded and k < _bullets.size() and _intro_t >= INTRO_IN:
			loaded = k
			_cyl_to -= TAU / 6.0
			Sfx.play("debate_load")
	_cyl_rot = _cyl_to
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


## Skończył się czas: tak samo jak po utracie wszystkich serc winną zostaje Frankie (_defeat).
func _time_up() -> void:
	_state = "busy"
	for s in _stmts:
		s.node.visible = false
		if s.noise != null:
			s.noise.visible = false
	_enter_pause()                               # bez bębna z Kulami, kamera jak po utracie serc
	await _time_up_title()
	if not await _defeat():
		_quit_to_title = true
		_done.emit()
		return
	_restart()


func _next() -> void:
	_idx = (_idx + 1) % _stmts.size()
	for j in _stmts.size():
		_stmts[j].node.visible = j == _idx
		if _stmts[j].noise != null:
			_stmts[j].noise.visible = j == _idx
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
	var txt := "%02d:%02d:%02d" % [cs / 6000, (cs / 100) % 60, cs % 100]
	var red := _time_left < 30.0
	for i in _clock_cells.size():
		_clock_cells[i].text = txt[i]
		if red != _clock_red:
			_clock_cells[i].add_theme_color_override("font_color", Color("ff4f6e") if red else Color.WHITE)
	_clock_red = red
	if _idx >= 0 and _state in ["play", "busy"]:
		_place(_stmts[_idx])
	_hover = -1
	if _state == "play" and _idx >= 0:
		_hover = -1 if _noise_alive() else _point_at(_reticle)
	_cooldown = maxf(_cooldown - delta, 0.0)
	if not _shot.is_empty():
		_shot.t += delta / STREAK_TIME
		if _shot.t >= 1.0:
			var landed := _shot
			_shot = {}
			_streak_hit(landed.to, landed.noise, landed.blocked)
	if _kick >= 0.0:
		_kick += delta
		if _kick > KICK_TIME:
			_kick = -1.0
	if _fired >= 0.0:
		_fired += delta
	var over := 0.0                          # celownik rośnie nad słowami, najmocniej nad słabym punktem
	if _hover >= 0:
		over = 1.0
	elif _state == "play" and _idx >= 0 and _over_word(_reticle):
		over = 0.6
	_aim_k = lerpf(_aim_k, over, 1.0 - exp(-16.0 * delta))
	_aim_rot += delta * (0.7 + 2.2 * _aim_k)
	_aim_layer.queue_redraw()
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
	_clock.visible = _state not in ["off", "intro"] and _hud_on
	_hint.visible = false                    # bez podpowiedzi sterowania


func _place(s: Dictionary) -> void:
	var node: Statement = s.node
	var life: float = s.life
	var k := clampf(_t / life, 0.0, 1.0)
	var out := clampf((life - _t) / EXIT, 0.0, 1.0)
	var drift: Vector2 = [Vector2(-70, -14), Vector2(64, -22), Vector2(-50, 26), Vector2(58, 18)][s.preset]
	var rot: float = [-0.11, 0.13, -0.15, 0.09][s.preset]
	node.pivot_offset = node.size / 2.0
	node.rotation = rot + 0.02 * k
	node.scale = Vector2.ONE * minf(1500.0 / maxf(node.size.x, 1.0), 1.0) * lerpf(0.97, 1.05, k)
	node.position = s.center + drift * (k * 2.0 - 1.0) - node.size / 2.0
	if _state == "play":
		node.time = _t
		node.modulate.a = out
	var n: Statement = s.noise
	if n == null:
		return
	var point := Vector2.ZERO                         # szept snuje się po słabym punkcie
	for p in node.points.size():
		for r in node.point_rects(p):
			point = node.get_transform() * r.get_center()
	n.pivot_offset = n.size / 2.0
	n.rotation = -rot * 0.7
	n.position = point + Vector2(lerpf(230.0, -150.0, k), -8.0 + 26.0 * sin(_t * 1.7)) - n.size / 2.0
	if _state == "play":
		n.time = _t - 0.35
		n.modulate.a = out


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
		_aim = get_viewport().get_mouse_position()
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


const SHOT_SHAKE := 1.2          # siła wstrząsu ekranu przy strzale (0 = brak)


## Strzał w słaby punkt zatrzymuje czas i wypuszcza wybraną Kulę (_fire). Szum i puste miejsca
## dostają tylko szybki błysk: szum pęka, oddaje kilka sekund i odsłania słaby punkt; pudło nic nie kosztuje.
func _shoot() -> void:
	if _cooldown > 0.0 or not _shot.is_empty() or _bullets.is_empty() or _idx < 0:
		return
	var noise: bool = _over_noise(_reticle)
	var hit := -1 if noise else _point_at(_reticle)
	Hud.screen_shake(SHOT_SHAKE, 0.28, true, true)
	if hit >= 0 and not _noise_alive():
		_fire(hit, _reticle)
		return
	_cooldown = _reload_time() * 0.45
	_kick = 0.0
	_fire_to = _reticle
	_shot = {"to": _reticle, "t": 0.0, "noise": noise, "blocked": hit >= 0}
	Sfx.play("debate_noise_shot")


## Dopóki różowy szept wisi, słaby punkt tej wypowiedzi jest osłonięty.
func _noise_alive() -> bool:
	var n: Statement = _stmts[_idx].noise
	return n != null and not n.broken


func _over_noise(p: Vector2) -> bool:
	var n: Statement = _stmts[_idx].noise
	return _noise_alive() and n.visible and n.modulate.a > 0.4 and n.word_at(n.get_global_transform().affine_inverse() * p)


func _over_word(p: Vector2) -> bool:
	var n: Statement = _stmts[_idx].node
	return _over_noise(p) or (n.visible and n.word_at(n.get_global_transform().affine_inverse() * p))


func _streak_hit(at: Vector2, noise: bool, blocked := false) -> void:
	if _state != "play":
		return
	_make_fx()
	if not noise:
		_fx.shield(at, 0.5 if blocked else 0.22)          # osłonięty punkt: tarcza, bez kary
		if blocked:
			Sfx.play("debate_noise_block")
		return
	var n: Statement = _stmts[_idx].noise
	if n == null or n.broken:
		return
	_fx.burst(n.glyphs(), at, false)
	n.broken = true
	_time_left = minf(_time_left + NOISE_BONUS, _time_total)
	_fx.bonus(at, "+%d sec." % int(NOISE_BONUS))
	Sfx.play("debate_noise_break")


func _make_fx() -> void:
	if not is_instance_valid(_fx):
		_fx = SHOT_FX.new()
		add_child(_fx)


func _clear_fx(keep_hidden := false) -> void:
	if is_instance_valid(_fx):
		_fx.alert_off()
		_fx.queue_free()
	_fx = null
	_fired = -1.0
	if not keep_hidden:
		_hud_on = true
		_hearts.visible = true


## Trafiony słaby punkt: czas staje, alarm, Kula wyskakuje z bębna, jej litery wlatują z prawej.
func _fire(hit: int, at: Vector2) -> void:
	_state = "busy"
	_cooldown = _reload_time()
	var node: Statement = _stmts[_idx].node
	var p: Dictionary = node.points[hit]
	var bullet: Dictionary = _bullets[_sel]
	var good: bool = bullet.id in p.answers
	node.time = 99.0                                     # reszta zdania od razu widoczna
	if good and p.type == "agree":                       # zgoda ma własną scenę (agree_cutin.gd)
		await _success("agree", node, at, bullet.id)
		return
	_make_fx()
	Sfx.play("debate_alert")
	_fx.alert(self, at)
	await get_tree().create_timer(ALERT_TIME).timeout
	_fired = 0.0
	_kick = 0.0
	_fire_to = at
	Sfx.play("debate_shoot")
	Hud.screen_shake(SHOT_SHAKE, 0.28, true, true)
	await get_tree().create_timer(0.22).timeout
	var when: Vector2 = _fx.letters(bullet.title, at, not good)
	await get_tree().create_timer(when.x).timeout
	if good:
		await _success(p.type, node, at, bullet.id)
	else:
		await _wrong(node, at)


# ---------------------------------------------------------------- trafienie

func _success(kind: String, node: Statement, at := Vector2(960, 540), bid := "") -> void:
	_state = "busy"
	Hud.trial_music("stop", 0.25)                # trafienie: muzyka milknie aż do końca BREAK!
	GameState.trial_mend()
	if kind == "agree":
		await _agree(node, at, bid)
		return
	_make_fx()
	_fx.alert_off()
	_hud_on = false
	_hearts.visible = false
	_fx.blast(at)
	_fx.burst(node.glyphs(), at, true)                # całe zdanie pęka na kawałki liter
	node.broken = true
	if _stmts[_idx].noise != null:
		_stmts[_idx].noise.visible = false
	Sfx.play("debate_break")
	Hud.screen_shake(3.0, 0.45, true, true)
	if _scene != null and _scene.has_method("debate_cut"):
		_scene.debate_cut("hit", _stmts[_idx].who)
	await get_tree().create_timer(1.35).timeout
	var col := C_AGREE if kind == "agree" else C_COUNTER
	await _cut_in("I AGREE!" if kind == "agree" else "NO, THAT'S WRONG!", col, kind)
	await _leave_black()
	_done.emit()


## Po BREAK! ekran jest czarny. Kamera sali staje wtedy na osobie, która odezwie się jako następna,
## żeby nie mignęło zbliżenie z debaty. Gdy ktoś zaraz mówi, z czerni wyprowadza przejście
## Hud._wide_shot; inaczej ekran po prostu się rozjaśnia.
func _leave_black() -> void:
	if _scene != null:
		_scene.set("debate_shot", false)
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
	if _scene != null and _scene.has_method("debate_cut"):
		_scene.debate_cut("after", _stmts[_idx].who)      # pod panelem kamera staje krzywo i dalej
	await _counter_panel(text, panel_col)
	_clear_fx(true)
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
	face.region_rect = Rect2(60, 60, 1476, 1200)     # sprite po upscalu 2x
	face.centered = false
	face.scale = Vector2.ONE * 0.85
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

## Kula odbija się od tarczy, słowa błyskają na czerwono i gasną, potem ktoś zwraca Frankie uwagę.
func _wrong(node: Statement, at: Vector2) -> void:
	Sfx.play("debate_wrong_hit")
	_fx.alert_off()
	_fx.shield(at)
	Hud.screen_shake(2.0, 0.35, true, true)
	node.flash = 1.0
	create_tween().tween_property(node, "flash", 0.0, 0.5)
	await get_tree().create_timer(0.85).timeout
	var tw := create_tween()
	tw.tween_property(node, "modulate:a", 0.0, 0.3)
	if _stmts[_idx].noise != null:
		tw.parallel().tween_property(_stmts[_idx].noise, "modulate:a", 0.0, 0.3)
	await tw.finished
	_enter_pause()
	var s: Dictionary = _stmts[_idx]
	var who: String = s.wrong_who if s.wrong_who != "" else s.who
	var line: String = s.wrong if s.wrong != "" else DATA.WRONG_LINES[randi() % DATA.WRONG_LINES.size()]
	if _scene != null:
		_scene.focus(who, true)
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


## Wszystkie serca stracone albo koniec czasu: Monstromi ogłasza, że wszyscy podejrzewają Frankie, jest głosowanie,
## głos jest zły - prawdziwy sprawca "graduates", reszta zostaje ukarana. Potem "Try again?".
## Zwraca true (Yes: Frankie się nie poddaje, debata od nowa) albo false (No: ekran tytułowy).
func _defeat() -> bool:
	for s in _stmts:
		s.node.visible = false
		if s.noise != null:
			s.noise.visible = false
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
	GameState.trial_retries += 1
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


## Napis TIME'S UP na chwilę przed sceną przegranej (_defeat).
func _time_up_title() -> void:
	Sfx.play("debate_timeout")
	var root := Control.new()
	root.size = Vector2(1920, 1080)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.0, 0.05, 0.85)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var title := Label.new()
	title.text = "TIME'S UP"
	title.add_theme_font_override("font", Fonts.STAMP)
	title.add_theme_font_size_override("font_size", 170)
	title.add_theme_color_override("font_color", Color("ff4fae"))
	title.add_theme_color_override("font_outline_color", Color.WHITE)
	title.add_theme_constant_override("outline_size", 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size = Vector2(1920, 1080)
	title.pivot_offset = title.size / 2.0
	title.scale = Vector2.ONE * 1.5
	root.add_child(title)
	root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(title, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.3)
	tw.tween_property(root, "modulate:a", 0.0, 0.3)
	await tw.finished
	root.queue_free()


# ---------------------------------------------------------------- rysowanie

func _draw() -> void:
	# ta kontrolka ma rozmiar 0, więc przy wstrząsie (przesunięcie w lewo / w górę) silnik pomijał cały interfejs
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-300, -300, 2520, 1680))
	if _state == "intro":
		_draw_showcase()
	elif _state != "off" and _hud_on:
		_draw_hud()
	# błysk w szum albo w puste miejsce
	if not _shot.is_empty():
		var from := MUZZLE                       # strzał wylatuje z bębna w rogu
		var head: Vector2 = from.lerp(_shot.to, _shot.t)
		var tail: Vector2 = from.lerp(_shot.to, maxf(_shot.t - 0.45, 0.0))
		for l in [[46.0, Color(PINK, 0.25)], [26.0, Color(0.7, 0.9, 1.0, 0.6)], [12.0, Color.WHITE]]:
			var n: Vector2 = (head - tail).normalized().orthogonal() * l[0]
			draw_colored_polygon(PackedVector2Array([tail, head + n, head + (head - tail).normalized() * l[0] * 1.6, head - n]), l[1])


## Celownik: małe kółko z wirującym rombem; nad słowami rośnie, nad słabym punktem najbardziej.
func _draw_reticle() -> void:
	var c := _aim_layer
	RenderingServer.canvas_item_set_custom_rect(c.get_canvas_item(), true, Rect2(-300, -300, 2520, 1680))
	if _state != "play":
		return
	var rc := Color.WHITE.lerp(PINK_HI, 0.6)
	if _hover >= 0:
		rc = C_AGREE if _stmts[_idx].node.points[_hover].type == "agree" else C_COUNTER
	var rad := lerpf(24.0, 50.0, _aim_k) + 2.5 * _aim_k * sin(Time.get_ticks_msec() / 90.0)
	var wait := clampf(_cooldown / _reload_time(), 0.0, 1.0)
	if wait > 0.0:                           # przeładowanie: celownik przygasa, pierścień się wypełnia
		rc.a = 0.4
		c.draw_arc(_reticle, rad + 20.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - wait), 48, PINK, 6)
	for l in [[Color(0.05, 0.0, 0.1, 0.7 * rc.a), 4.0], [rc, 0.0]]:
		c.draw_arc(_reticle, rad * 0.62, 0, TAU, 40, l[0], 4.0 + l[1], true)
		var box := PackedVector2Array()
		for i in 5:
			box.append(_reticle + Vector2.from_angle(_aim_rot + i * PI / 2.0) * rad * 1.45)
		for i in 4:                          # romb z przerwami na bokach
			c.draw_line(box[i], box[i].lerp(box[i + 1], 0.34), l[0], 4.0 + l[1], true)
			c.draw_line(box[i + 1], box[i + 1].lerp(box[i], 0.34), l[0], 4.0 + l[1], true)
	c.draw_circle(_reticle, 5, rc)


func _draw_showcase() -> void:
	var t := _intro_t
	var out := _ease(clampf((t - _intro_out) / INTRO_OUT, 0.0, 1.0))
	# lekkie przyciemnienie z lewej, żeby napisy na Kulach były czytelne
	var dim := clampf(t / 0.4, 0.0, 1.0) * (1.0 - out)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1100, 0), Vector2(1100, 1080), Vector2(0, 1080)]),
			PackedColorArray([Color(0.05, 0.0, 0.08, 0.55 * dim), Color(0.05, 0.0, 0.08, 0.0),
			Color(0.05, 0.0, 0.08, 0.0), Color(0.05, 0.0, 0.08, 0.55 * dim)]))
	# smuga światła przez cały ekran
	for l in [[560.0, 0.0], [880.0, 0.08]]:
		var e := clampf((t - l[1]) / 0.32, 0.0, 1.0)
		if e > 0.0 and e < 1.0:
			var x1 := lerpf(-200.0, 2300.0, _ease(e))
			var x0 := lerpf(-200.0, 2300.0, _ease(maxf(e - 0.35, 0.0) / 0.65))
			var fa := sin(e * PI)
			for w in [[22.0, Color(PINK, 0.25 * fa)], [9.0, Color(PINK_HI, 0.6 * fa)], [3.0, Color(1, 1, 1, fa)]]:
				draw_line(Vector2(x0, l[0]), Vector2(x1, l[0]), w[1], w[0])
	# bęben: wlatuje obracając się, potem maleje do rogu i zamienia w zwykły bęben interfejsu
	var e_in := _ease(clampf((t - 0.15) / 0.5, 0.0, 1.0))
	var c := Vector2(-520, 1320).lerp(Vector2(170, 600), e_in).lerp(Vector2(-20, 1000), out)
	var r := lerpf(260.0, 440.0, e_in) * lerpf(1.0, 170.0 / 440.0, out)
	var spin := (1.0 - e_in) * -2.4 + _cyl_rot
	if e_in > 0.0:
		_draw_glass_cylinder(c, r, spin, lerpf(-0.32, 0.0, out), lerpf(0.8, 1.0, out), e_in * (1.0 - out))
		if out > 0.0:
			_draw_cylinder(c, r, spin, out)
	# Kule po skosie, jedna pod drugą
	var n := _bullets.size()
	var h := 64.0
	var font: Font = Fonts.BOLD
	for k in n:
		var t0 := INTRO_IN + k * INTRO_STEP
		var e := clampf((t - t0) / 0.28, 0.0, 1.0)
		if e <= 0.0:
			continue
		var at := Vector2(250, 600 - (n - 1) * 36.0) + Vector2(34, 72) * k
		var dir := Vector2.from_angle(INTRO_ROT)
		var pos := at - dir * 1100.0 * pow(1.0 - e, 3.0)
		var title: String = _bullets[k].title
		var fs := 34
		var w := BULLET.width(title, font, fs, h)
		var rot := INTRO_ROT
		var a := e
		var sc := 1.0
		if out > 0.0:
			if k == _sel:            # wybrana Kula siada obok bębna w rogu
				pos = pos.lerp(Vector2(150, 992), out)
				rot = lerpf(INTRO_ROT, BULLET.TILT, out)
				sc = lerpf(1.0, 58.0 / 64.0, out)
			else:
				pos -= dir * 500.0 * out
				a *= 1.0 - out
		BULLET.draw(self, pos, h * sc, w * sc, title, font, int(fs * sc), a, 1.0)
		# biały błysk przelatujący przez świeżo załadowaną Kulę
		var f := clampf((t - t0 - 0.12) / 0.35, 0.0, 1.0)
		if f > 0.0 and f < 1.0 and out <= 0.0:
			var head := pos - dir * 260.0 + dir * (w + 520.0) * f
			var tail := head - dir * 420.0
			var nrm := dir.orthogonal()
			var fa := 1.0 - f
			for l in [[30.0, Color(1, 1, 1, 0.25 * fa)], [12.0, Color(1, 1, 1, 0.85 * fa)]]:
				draw_colored_polygon(PackedVector2Array([tail, head + nrm * l[0], head + dir * l[0] * 2.5, head - nrm * l[0]]), l[1])


static func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


## Duży bęben z pokazu: półprzezroczysty, różowe szkło w ukośne paski, jasny obrys,
## spłaszczony i przechylony, jakby stał w przestrzeni.
func _draw_glass_cylinder(c: Vector2, r: float, rot: float, tilt: float, squash: float, a: float) -> void:
	if a <= 0.0:
		return
	draw_set_transform(c, tilt, Vector2(squash, 1.0))
	draw_circle(Vector2.ZERO, r * 1.06, Color(PINK_HI, 0.18 * a))
	draw_circle(Vector2.ZERO, r, Color(PINK, 0.3 * a))
	var step := r * 0.09                              # ukośne paski wewnątrz tarczy
	var d := -r + fposmod(_intro_t * 60.0, step)
	while d < r:
		var half := sqrt(maxf(r * r - d * d, 0.0))
		var u := Vector2(0.7071, -0.7071)
		var v := Vector2(0.7071, 0.7071)
		draw_line(v * d - u * half, v * d + u * half, Color(1, 0.85, 0.95, 0.13 * a), 3.0)
		d += step
	for j in 6:                                       # komory: ciemne szkło z jasnym brzegiem
		var hc := Vector2.from_angle(rot + j * TAU / 6.0) * r * 0.56
		draw_circle(hc, r * 0.22, Color(0.16, 0.0, 0.14, 0.45 * a))
		draw_arc(hc, r * 0.22, 0, TAU, 40, Color(1, 0.9, 0.97, 0.75 * a), 4.0, true)
	draw_circle(Vector2.ZERO, r * 0.13, Color(0.16, 0.0, 0.14, 0.45 * a))
	draw_arc(Vector2.ZERO, r * 0.13, 0, TAU, 32, Color(1, 0.9, 0.97, 0.7 * a), 3.0, true)
	draw_arc(Vector2.ZERO, r, 0, TAU, 96, Color(1, 1, 1, 0.85 * a), 5.0, true)
	draw_arc(Vector2.ZERO, r * 1.06, 0, TAU, 96, Color(PINK_HI, 0.5 * a), 3.0, true)
	draw_set_transform(Vector2.ZERO)


## Interfejs w czasie debaty (jak w Danganronpie, ale różowy).
func _draw_hud() -> void:
	var font: Font = Fonts.BOLD
	if not _paused_ui:              # w pauzie (błąd, koniec okrążenia) bez Kul i przycisków
		# --- bęben i aktualna Kula (lewy dół)
		_draw_hud_cylinder()
		if not _bullets.is_empty():
			if _fired < 0.0:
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


## Bęben w rogu. Przy strzale (jak w Danganronpie V3) bieleje, odskakuje obracając się w głąb
## ekranu i przekręca o komorę, a z niego wylatuje biała smuga (i Kula, gdy trafiamy w słaby punkt).
func _draw_hud_cylinder() -> void:
	var c := Vector2(-20, 1000)
	var r := 170.0
	if _kick < 0.0:
		_draw_cylinder(c, r, _cyl_rot, 1.0)
		return
	var p := clampf(_kick / KICK_TIME, 0.0, 1.0)
	var punch := sin(clampf(p * 1.7, 0.0, 1.0) * PI)       # szybko w górę i z powrotem
	var turn := _ease(p)
	# bęben wyskakuje z rogu do przodu (większy, bardziej na ekranie) i obraca się w głąb
	var sc := Vector2(1.0 - 0.4 * punch, 1.0 + 0.3 * punch)
	var at := c + Vector2(95, -55) * punch
	var spin := _cyl_rot - TAU / 6.0 * turn                 # 6 komór: po obrocie wygląda tak samo
	draw_set_transform(at, -0.3 * punch, sc)
	_draw_cylinder(Vector2.ZERO, r, spin, 1.0)
	var white := pow(1.0 - p, 1.6)
	draw_circle(Vector2.ZERO, r * 1.08, Color(1, 1, 1, 0.85 * white))
	for j in 6:                                             # komory przebijają przez biel
		var hc := Vector2.from_angle(spin + j * TAU / 6.0) * r * 0.56
		draw_arc(hc, r * 0.22, 0, TAU, 32, Color(0.35, 0.0, 0.2, 0.7 * white), 5.0, true)
	draw_set_transform(Vector2.ZERO)
	# biała smuga z wylotu w stronę celu
	var dir := (_fire_to - MUZZLE).normalized()
	var nrm := dir.orthogonal()
	var f := clampf(_kick / 0.28, 0.0, 1.0)
	if f < 1.0:
		var ln := lerpf(250.0, 1100.0, _ease(f))
		var fa := 1.0 - f
		for l in [[34.0, Color(PINK_HI, 0.35 * fa)], [16.0, Color(1, 1, 1, 0.9 * fa)]]:
			draw_colored_polygon(PackedVector2Array([MUZZLE + nrm * l[0], MUZZLE + dir * ln,
					MUZZLE - nrm * l[0], MUZZLE - dir * l[0]]), l[1])
		draw_circle(MUZZLE, 46.0 * (1.0 - f * 0.6), Color(1, 1, 1, 0.8 * fa))
	# Kula leci z bębna do celu (dalej przejmują litery z _fx.letters)
	if _fired >= 0.0 and _fired < 0.3:
		var k := _fired / 0.3
		var head := MUZZLE.lerp(_fire_to, k * k)
		BULLET.draw(self, head - dir * 330.0, 76.0, 330.0, "", Fonts.BOLD, 10, 1.0 - k * 0.3, 1.0, dir.angle(), PINK_HI)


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


## Kula Prawdy z napisem (kształt: bullet_shape.gd).
func _bullet_pill(left: Vector2, title: String, a: float, sc: float, glow: bool) -> void:
	var font: Font = Fonts.BOLD
	var fs := int(31 * sc)
	var h := 58.0 * sc
	BULLET.draw(self, left, h, BULLET.width(title, font, fs, h), title, font, fs, a, 1.0 if glow else 0.0)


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
