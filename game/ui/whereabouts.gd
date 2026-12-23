extends "res://game/ui/trial_question.gd"
## WHO STOOD WHERE?: spokojna łamigłówka na rozprawie (jak Murdoku). Dane: game/data/whereabouts.gd.
## Start: sygnał "where <id>" (Hud.whereabouts). Dialog czeka, aż plansza będzie dobrze ułożona.
##
## Na rzucie miejsca z góry ustawia się skulette uczniów: w każdym rzędzie i w każdej kolumnie dokładnie
## jedna osoba, nikt nie stoi na meblach. Wskazówki z zeznań leżą obok na karteczkach; spełniona dostaje
## różowy szew. Mysz: przeciągnij skulette (albo kliknij ją, potem pole), prawy przycisk = X na polu.
## Klawiatura / pad: strzałki = pole, Q / E (LB / RB) = osoba, Enter (A) = postaw, X = znak X,
## Backspace (B) = zdejmij, C (Y) = Confirm. Zegar liczy czas na całą planszę; koniec czasu = pomyłka.

signal _board_done(result: int)          # 1 dobrze, 0 źle, -1 koniec czasu

const WDATA := preload("res://game/data/whereabouts.gd")
const PATTERN := preload("res://art/ui/whos_left_pattern.png")   # różowe ikonki Monster High na czarnym
const BAND := preload("res://art/ui/free_time/band.png")         # pasy argyle z przeszyciem
const SKUL_PATH := "res://art/ui/skulettes/%s.png"
const HOT := Color("ff2e8b")
const BLUE := Color("5ac7f2")
const NIGHT := Color("1d1024")
const PAPER := Color("fff4fa")
const RED := Color("ff3355")
const CELL := 116.0
const ORIGIN := Vector2(150, 196)                 # lewy górny róg planszy
const NOTE := Vector2(452, 150)                   # karteczka ze wskazówką
const CARDS_AT := Vector2(938, 176)
const TRAY_Y := 742.0
const CONFIRM_RECT := Rect2(1560, 890, 300, 62)
const FLOORS := {"tiles": [Color("1d4a6b"), Color("235a80")], "wood": [Color("4a2a3a"), Color("56313f")],
		"checker": [Color("2a0f22"), Color("c0397f")], "argyle": [Color("3a1240"), Color("1f6e8c")],
		"carpet": [Color("4b1d5e"), Color("57236b")]}

var _bd := {}
var _n := 6
var _grid: Array = []            # litera pomieszczenia dla każdego pola [rząd][kolumna]
var _objs := {}                  # Vector2i -> rodzaj obiektu
var _people: Array = []
var _skuls := {}                 # kto -> Texture2D
var _at := {}                    # kto -> Vector2i (postawiony na planszy)
var _xs := {}                    # Vector2i -> true (znak X)
var _cur := Vector2i(0, 0)       # pole pod kursorem z klawiatury / pada
var _tok := 0                    # wybrana osoba (klawiatura / pad)
var _held := ""                  # osoba w ręce (mysz)
var _held_from := Vector2i(-1, -1)
var _mouse := Vector2.ZERO
var _press_at := Vector2.ZERO
var _press_who := ""
var _keys := false               # ostatnio sterowano klawiaturą / padem (widać kursor pola)
var _bump := {}                  # kto -> 0..1 podskok po postawieniu
var _reveal := 0.0
var _solved_ok := false


func _default_time() -> float:
	return 300.0


## Cała łamigłówka. Wraca, gdy plansza jest dobrze ułożona (albo gracz przegrał i wraca do menu).
func play(id: String) -> void:
	_bd = WDATA.BOARDS.get(id, {})
	if _bd.is_empty():
		push_warning("Nie ma planszy '%s' w game/data/whereabouts.gd" % id)
		return
	_build()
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
	_q_total = float(_bd.get("time", _default_time())) * GameState.trial_time_scale()
	_q_left = _q_total
	_state = "busy"
	_solved_ok = false
	_reveal = 0.0
	_p = 0.0
	_open = OPEN_TIME
	visible = true
	modulate.a = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mood = _bd.get("music", "")
	if _mood != "":
		Hud.trial_music(_mood)
	Sfx.play("question_open")
	create_tween().tween_property(self, "_p", 1.0, 0.3)
	var lost := false
	while true:
		_state = "board"
		var res: int = await _board_done
		if res == 1:
			break
		_state = "busy"
		_held = ""
		_q = {"wrong_who": _bd.get("wrong_who", "Ghoulia"), "answers": [{"wrong": _bd.get("wrong", "")}]}
		if _q.answers[0].wrong == "":
			_q.answers[0].erase("wrong")
		if not await _mistake(0 if res == 0 else -1):
			lost = true
			break
		if res == 0:
			_send_back_one()
		else:
			_q_left = _q_total                   # koniec czasu: zegar od nowa
	if not lost:
		_state = "busy"
		_solved_ok = true
		GameState.trial_mend()
		await _right()
		var tw := create_tween()
		tw.tween_property(self, "_reveal", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("anagram_complete")
		await get_tree().create_timer(2.2).timeout
		var out := create_tween()
		out.tween_property(self, "_p", 0.0, 0.3)
		await out.finished
	visible = false
	_state = "off"
	_held = ""
	_hearts.visible = true
	if lost:
		_quit_to_title = true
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


func _build() -> void:
	_grid.clear()
	for row: String in _bd.regions:
		var r := []
		for ch in row:
			r.append(ch)
		_grid.append(r)
	_n = _grid.size()
	_objs.clear()
	for o in _bd.get("objects", []):
		_objs[Vector2i(o[1], o[0])] = o[2]
	_people = _bd.people.duplicate()
	_skuls.clear()
	for who in _people:
		var path := SKUL_PATH % who
		_skuls[who] = load(path) if ResourceLoader.exists(path) else null
	_at.clear()
	_xs.clear()
	_bump.clear()
	_cur = Vector2i(0, 0)
	_tok = 0
	_held = ""


# ---------------------------------------------------------------- zasady

func _stand(c: Vector2i) -> bool:
	var kind: String = _objs.get(c, "")
	return kind == "" or WDATA.OBJECTS.get(kind, {}).get("stand", true)


func _who_at(c: Vector2i) -> String:
	for who in _at:
		if _at[who] == c:
			return who
	return ""


## Czy osoba stoi w tym samym rzędzie albo kolumnie co ktoś inny.
func _clash(who: String) -> bool:
	if not _at.has(who):
		return false
	var c: Vector2i = _at[who]
	for o in _at:
		if o != who and (_at[o].x == c.x or _at[o].y == c.y):
			return true
	return false


## Czy wskazówka jest spełniona przez obecne ustawienie (dla różowego szwu na karteczce).
func _clue_ok(rule: Array) -> bool:
	if rule.is_empty() or not _at.has(rule[1]):
		return false
	var c: Vector2i = _at[rule[1]]
	match rule[0]:
		"on":
			return _objs.get(c, "") == rule[2]
		"in":
			return _grid[c.y][c.x] == rule[2]
		"beside":
			return _beside(c, rule[2])
		"in_beside":
			return _grid[c.y][c.x] == rule[2] and _beside(c, rule[3])
	return false


func _beside(c: Vector2i, kind: String) -> bool:
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if (dx != 0 or dy != 0) and _objs.get(c + Vector2i(dx, dy), "") == kind:
				return true
	return false


func _solved() -> bool:
	var sol: Dictionary = _bd.solution
	for who in sol:
		if not _at.has(who) or _at[who] != Vector2i(sol[who][1], sol[who][0]):
			return false
	return true


## Po złej planszy jedna źle postawiona osoba wraca na tackę.
func _send_back_one() -> void:
	var sol: Dictionary = _bd.solution
	for who in _people:
		if _at.has(who) and _at[who] != Vector2i(sol[who][1], sol[who][0]):
			_at.erase(who)
			Sfx.play("anagram_wrong")
			return


# ---------------------------------------------------------------- ruchy

## Stawia osobę na polu; ktoś, kto tam stał, idzie tam, skąd przyszła ta osoba (albo na tackę).
func _put(who: String, c: Vector2i) -> bool:
	if not _stand(c):
		Sfx.play("question_wrong", -6.0)
		return false
	var other := _who_at(c)
	var from: Vector2i = _at.get(who, Vector2i(-1, -1))
	if other != "" and other != who:
		if from.x >= 0:
			_at[other] = from
		else:
			_at.erase(other)
	_at[who] = c
	_xs.erase(c)
	_bump[who] = 1.0
	Sfx.play("anagram_pick", -2.0)
	return true


func _take_off(c: Vector2i) -> void:
	var who := _who_at(c)
	if who != "":
		_at.erase(who)
		Sfx.play("ui_back")


func _toggle_x(c: Vector2i) -> void:
	if _who_at(c) != "" or not _stand(c):
		return
	if _xs.has(c):
		_xs.erase(c)
	else:
		_xs[c] = true
	Sfx.play("ui_move", -6.0)


func _confirm_board() -> void:
	if _at.size() < _people.size():
		Sfx.play("ui_back")
		return
	Sfx.play("question_confirm")
	_board_done.emit(1 if _solved() else 0)


func _cell_at(pos: Vector2) -> Vector2i:
	var p := (pos - ORIGIN) / CELL
	if p.x < 0 or p.y < 0 or p.x >= _n or p.y >= _n:
		return Vector2i(-1, -1)
	return Vector2i(int(p.x), int(p.y))


func _tray_rect(i: int) -> Rect2:
	return Rect2(Vector2(950 + i * 152, TRAY_Y), Vector2(132, 132))


func _tray_at(pos: Vector2) -> String:
	for i in _people.size():
		if _tray_rect(i).has_point(pos) and not _at.has(_people[i]):
			return _people[i]
	return ""


func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	for who in _bump.keys():
		_bump[who] = maxf(_bump[who] - delta * 4.0, 0.0)
	if _state == "board":
		_q_left = maxf(_q_left - delta, 0.0)
		if _q_left <= 5.0 and _q_left > 0.0 and int(ceil(_q_left)) != _tick:
			_tick = int(ceil(_q_left))
			Sfx.play("question_tick")
		if _q_left <= 0.0:
			_state = "busy"
			_board_done.emit(-1)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _state != "board":
		super(event)
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_pad = true
	elif event is InputEventKey or event is InputEventMouse:
		_pad = false
	if event is InputEventMouseMotion:
		_mouse = event.position
		_keys = false
		if _press_who != "" and _held == "" and _mouse.distance_to(_press_at) > 12.0:
			_held = _press_who                  # przeciąganie
			_held_from = _at.get(_held, Vector2i(-1, -1))
	elif event is InputEventMouseButton and event.pressed:
		_mouse = event.position
		_keys = false
		var c := _cell_at(event.position)
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if c.x >= 0:
				_toggle_x(c)
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if CONFIRM_RECT.has_point(event.position):
			_confirm_board()
			return
		if _held != "":                       # kliknięcie z osobą w ręce: postaw albo odłóż
			if c.x >= 0:
				if _put(_held, c):
					_held = ""
			else:
				_held = ""
			return
		var who := _who_at(c) if c.x >= 0 else _tray_at(event.position)
		_press_who = who
		_press_at = event.position
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var c := _cell_at(event.position)
		if _held != "" and _press_who != "":  # koniec przeciągania
			if c.x >= 0:
				_put(_held, c)
			elif _at.has(_held):
				_at.erase(_held)                  # przeciągnięta poza planszę: wraca na tackę
			_held = ""
		elif _press_who != "":                # zwykłe kliknięcie: osoba idzie do ręki
			_held = _press_who
			_held_from = _at.get(_held, Vector2i(-1, -1))
			Sfx.play("ui_click", -4.0)
		_press_who = ""
	elif event is InputEventKey and event.pressed:
		_keys = true
		match event.physical_keycode:
			KEY_LEFT, KEY_A:
				_move_cur(Vector2i(-1, 0))
			KEY_RIGHT, KEY_D:
				_move_cur(Vector2i(1, 0))
			KEY_UP, KEY_W:
				_move_cur(Vector2i(0, -1))
			KEY_DOWN, KEY_S:
				_move_cur(Vector2i(0, 1))
			KEY_Q:
				_cycle_tok(-1)
			KEY_E:
				_cycle_tok(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_put(_people[_tok], _cur)
			KEY_X:
				_toggle_x(_cur)
			KEY_BACKSPACE, KEY_DELETE:
				_take_off(_cur)
			KEY_C:
				_confirm_board()
	elif event is InputEventJoypadButton and event.pressed:
		_keys = true
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT:
				_move_cur(Vector2i(-1, 0))
			JOY_BUTTON_DPAD_RIGHT:
				_move_cur(Vector2i(1, 0))
			JOY_BUTTON_DPAD_UP:
				_move_cur(Vector2i(0, -1))
			JOY_BUTTON_DPAD_DOWN:
				_move_cur(Vector2i(0, 1))
			JOY_BUTTON_LEFT_SHOULDER:
				_cycle_tok(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_cycle_tok(1)
			JOY_BUTTON_A:
				_put(_people[_tok], _cur)
			JOY_BUTTON_X:
				_toggle_x(_cur)
			JOY_BUTTON_B:
				_take_off(_cur)
			JOY_BUTTON_Y:
				_confirm_board()


func _move_cur(d: Vector2i) -> void:
	_cur = Vector2i(posmod(_cur.x + d.x, _n), posmod(_cur.y + d.y, _n))
	Sfx.play("ui_move", -8.0)


func _cycle_tok(d: int) -> void:
	_tok = posmod(_tok + d, _people.size())
	Sfx.play("debate_bullet_switch", -4.0)


# ---------------------------------------------------------------- rysowanie

func _ready() -> void:
	super()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED     # kafelki z ikonkami


func _draw() -> void:
	if _bd.is_empty() or _p <= 0.01:
		return
	var a := _p
	var t := Time.get_ticks_msec() / 1000.0
	draw_rect(Rect2(0, 0, 1920, 1080), Color(NIGHT, 0.97 * a))
	draw_texture_rect(PATTERN, Rect2(0, 0, 1920, 1080), true, Color(1, 1, 1, 0.55 * a))
	draw_texture_rect_region(BAND, Rect2(0, 0, 1920, 58), Rect2(0, 0, 1920, 58), Color(1, 1, 1, a))
	draw_texture_rect_region(BAND, Rect2(0, 1022, 1920, 58), Rect2(300, 272, 1920, 58), Color(1, 1, 1, a))
	_draw_heading(a)
	_draw_board(a, t)
	_draw_cards(a)
	_draw_tray(a, t)
	_draw_confirm_button(a, t)
	_draw_help(a)
	_draw_time(a, t, Vector2(1556, 1006))
	if _held != "":
		_draw_token(_held, _mouse, 1.1, a, false)
	if _reveal > 0.0:
		_draw_reveal(a, t)


func _draw_heading(a: float) -> void:
	_plate(Rect2(120, 76, 640, 86), HOT, a)
	draw_texture_rect(SKULL, Rect2(52, 62, 112, 112), false, Color(1, 1, 1, a))
	_ink_text(Fonts.NAME, Vector2(176, 140), "WHO STOOD WHERE?", 58, Color(1, 1, 1, a), 12)
	_ink_text(Fonts.HAND, Vector2(790, 134), _bd.get("title", ""), 40, Color(Color("ffd1ea"), a), 10)


## Rzut z góry: podłogi pomieszczeń, ściany ze szwem między pomieszczeniami, meble, znaki X i skulette.
func _draw_board(a: float, t: float) -> void:
	var size := Vector2(_n, _n) * CELL
	draw_rect(Rect2(ORIGIN - Vector2(14, 14), size + Vector2(28, 28)), Color(NIGHT, a))
	draw_rect(Rect2(ORIGIN - Vector2(14, 14), size + Vector2(28, 28)), Color(HOT, a), false, 6.0)
	for y in _n:
		for x in _n:
			var c := Vector2i(x, y)
			var r := _cell_rect(c)
			var room: Dictionary = _bd.rooms.get(_grid[y][x], {})
			var fl: Array = FLOORS.get(room.get("floor", "wood"), FLOORS.wood)
			_draw_floor(r, room.get("floor", "wood"), fl, (x + y) % 2 == 0, a)
			draw_rect(r, Color(0, 0, 0, 0.25 * a), false, 1.0)
	# ściany między pomieszczeniami: gruby kontur z białym przeszyciem
	for y in _n:
		for x in _n:
			var r := _cell_rect(Vector2i(x, y))
			if x + 1 < _n and _grid[y][x] != _grid[y][x + 1]:
				_wall(Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), a)
			if y + 1 < _n and _grid[y][x] != _grid[y + 1][x]:
				_wall(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), a)
	for c: Vector2i in _objs:
		_draw_object(_objs[c], _cell_rect(c), a)
	# podpisy pomieszczeń (w pierwszym polu każdego), na ciemnej plakietce
	var named := {}
	for y in _n:
		for x in _n:
			var ch: String = _grid[y][x]
			if named.has(ch):
				continue
			named[ch] = true
			var r := _cell_rect(Vector2i(x, y))
			var label: String = String(_bd.rooms.get(ch, {}).get("name", ch)).to_upper()
			var lw := Fonts.HEADER.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(lw + 14, 28)), Color(NIGHT, 0.85 * a))
			_ink_text(Fonts.HEADER, r.position + Vector2(9, 25), label, 24, Color(1, 1, 1, a), 6)
	for c: Vector2i in _xs:
		var r := _cell_rect(c).grow(-30)
		draw_line(r.position, r.end, Color(HOT, a), 8.0)
		draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Color(HOT, a), 8.0)
		draw_dashed_line(r.position, r.end, Color(1, 1, 1, a), 2.0, 6.0)
	# rzędy / kolumny, w których stoją dwie osoby: czerwony pas
	for who in _at:
		if _clash(who):
			var c: Vector2i = _at[who]
			draw_rect(_cell_rect(c).grow(-4), Color(RED, 0.9 * a), false, 6.0)
	for who in _at:
		if who == _held:
			continue
		var c: Vector2i = _at[who]
		var lift: float = _bump.get(who, 0.0)
		_draw_token(who, _cell_rect(c).get_center() - Vector2(0, 10.0 * sin(lift * PI)), 0.86, a, _clash(who))
	if _keys and _state == "board":
		var r := _cell_rect(_cur).grow(-3)
		draw_rect(r, Color(1, 1, 1, (0.6 + 0.4 * sin(t * 6.0)) * a), false, 6.0)
	# podpis pola pod kursorem
	var hc := _cur if _keys else _cell_at(_mouse)
	if hc.x >= 0:
		var room: String = _bd.rooms.get(_grid[hc.y][hc.x], {}).get("name", "")
		var kind: String = _objs.get(hc, "")
		var text: String = room + ("  ·  " + String(WDATA.OBJECTS.get(kind, {}).get("name", kind)) if kind != "" else "")
		if not _stand(hc):
			text += "  (can't stand here)"
		_ink_text(Fonts.BOLD, ORIGIN + Vector2(0, size.y + 58), text, 30, Color(1, 1, 1, a), 10)


func _cell_rect(c: Vector2i) -> Rect2:
	return Rect2(ORIGIN + Vector2(c) * CELL, Vector2(CELL, CELL))


func _draw_floor(r: Rect2, kind: String, fl: Array, even: bool, a: float) -> void:
	match kind:
		"checker":
			var h := r.size / 2.0
			for k in 4:
				var q := Rect2(r.position + Vector2(k % 2, k / 2) * h, h)
				draw_rect(q, Color(fl[0] if (k % 2 + k / 2) % 2 == 0 else fl[1].darkened(0.35), a))
		"tiles":
			draw_rect(r, Color(fl[0], a))
			for k in 3:
				draw_line(r.position + Vector2(0, r.size.y * k / 3.0), r.position + Vector2(r.size.x, r.size.y * k / 3.0), Color(fl[1], a), 2.0)
				draw_line(r.position + Vector2(r.size.x * k / 3.0, 0), r.position + Vector2(r.size.x * k / 3.0, r.size.y), Color(fl[1], a), 2.0)
		"wood":
			draw_rect(r, Color(fl[0] if even else fl[1], a))
			for k in 4:
				var yy := r.position.y + r.size.y * (k + 0.5) / 4.0
				draw_line(Vector2(r.position.x, yy), Vector2(r.end.x, yy), Color(0, 0, 0, 0.25 * a), 2.0)
		"argyle":
			draw_rect(r, Color(fl[0], a))
			var cc := r.get_center()
			draw_colored_polygon(PackedVector2Array([cc + Vector2(0, -r.size.y / 2), cc + Vector2(r.size.x / 2, 0),
					cc + Vector2(0, r.size.y / 2), cc + Vector2(-r.size.x / 2, 0)]), Color(fl[1], a))
			draw_dashed_line(r.position, r.end, Color(1, 1, 1, 0.35 * a), 2.0, 8.0)
			draw_dashed_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Color(1, 1, 1, 0.35 * a), 2.0, 8.0)
		_:
			draw_rect(r, Color(fl[0] if even else fl[1], a))


func _wall(p0: Vector2, p1: Vector2, a: float) -> void:
	draw_line(p0, p1, Color(NIGHT, a), 12.0)
	draw_dashed_line(p0, p1, Color(1, 1, 1, 0.9 * a), 3.0, 10.0)


## Meble rysowane prosto, w kolorach gry.
func _draw_object(kind: String, r: Rect2, a: float) -> void:
	var c := r.get_center()
	var ink := Color(NIGHT, a)
	match kind:
		"vent":
			var g := r.grow(-18)
			draw_rect(g, Color(Color("8d97a6"), a))
			for k in 5:
				var yy := g.position.y + 8 + k * (g.size.y - 16) / 4.0
				draw_line(Vector2(g.position.x + 6, yy), Vector2(g.end.x - 6, yy), ink, 5.0)
			draw_rect(g, ink, false, 4.0)
		"basin":
			draw_rect(r.grow(-2), Color(Color("0e2236"), a))
			for k in 3:
				var yy := r.position.y + 30 + k * 28
				var pts := PackedVector2Array()
				for s in 7:
					pts.append(Vector2(r.position.x + 14 + s * 15, yy + (5.0 if s % 2 == 0 else -5.0)))
				draw_polyline(pts, Color(Color("5ac7f2"), 0.45 * a), 3.0)
		"post":
			draw_circle(c, 34, ink)
			draw_circle(c, 28, Color(Color("d8d2e6"), a))
			_ink_text(Fonts.STAMP, c + Vector2(-11, 14), "4", 40, Color(HOT, a), 6)
		"lockers":
			var pts := PackedVector2Array([c + Vector2(-26, -48), c + Vector2(26, -48), c + Vector2(38, -20),
					c + Vector2(22, 50), c + Vector2(-22, 50), c + Vector2(-38, -20)])
			draw_colored_polygon(_grow(pts, 5), ink)
			draw_colored_polygon(pts, Color(Color("8a3fb0"), a))
			draw_line(c + Vector2(0, -40), c + Vector2(0, 42), Color(1, 1, 1, 0.5 * a), 3.0)
		"bench":
			var b := Rect2(r.position + Vector2(10, r.size.y * 0.38), Vector2(r.size.x - 20, r.size.y * 0.26))
			draw_rect(b.grow(4), ink)
			draw_rect(b, Color(Color("b5793f"), a))
		"pooldoor":
			var d := Rect2(r.position + Vector2(16, -8), Vector2(r.size.x - 32, 18))
			draw_rect(d.grow(4), ink)
			draw_rect(d, Color(BLUE, a))
			draw_rect(r.grow(-6), Color(BLUE, 0.18 * a))
		"deck_door":                         # drzwi w lewej ścianie pola
			var d := Rect2(r.position + Vector2(-8, 16), Vector2(18, r.size.y - 32))
			draw_rect(d.grow(4), ink)
			draw_rect(d, Color(BLUE, a))
			draw_rect(r.grow(-6), Color(BLUE, 0.18 * a))
		"hall_door":                         # drzwi w górnej ścianie pola
			var d := Rect2(r.position + Vector2(16, -8), Vector2(r.size.x - 32, 18))
			draw_rect(d.grow(4), ink)
			draw_rect(d, Color(HOT, a))
			draw_rect(r.grow(-6), Color(HOT, 0.12 * a))
		"stove":
			var g := r.grow(-12)
			draw_rect(g.grow(4), ink)
			draw_rect(g, Color(Color("cfd3dc"), a))
			for k in 4:
				draw_circle(g.position + Vector2(25 + (k % 2) * 42, 25 + (k / 2) * 42), 14, ink)
		"fridge":
			var g := r.grow(-12)
			draw_rect(g.grow(4), ink)
			draw_rect(g, Color(Color("f3e9f4"), a))
			draw_line(Vector2(g.position.x, c.y - 12), Vector2(g.end.x, c.y - 12), ink, 3.0)
			draw_line(Vector2(g.end.x - 16, c.y - 34), Vector2(g.end.x - 16, c.y - 20), ink, 4.0)
		"counter":
			var g := r.grow(-8)
			draw_rect(g.grow(4), ink)
			draw_rect(g, Color(Color("a7a0b8"), a))
		"table":
			draw_circle(c, 44, ink)
			draw_circle(c, 38, Color(Color("b5793f"), a))
			draw_circle(c, 22, Color(HOT, 0.5 * a))
		"doors":
			var d := Rect2(r.position + Vector2(12, r.size.y - 12), Vector2(r.size.x - 24, 18))
			draw_rect(d.grow(4), ink)
			draw_rect(d, Color(HOT, a))
			draw_line(Vector2(c.x, d.position.y), Vector2(c.x, d.end.y), ink, 3.0)


## Skulette osoby (albo ciemna skulette ze znakiem zapytania).
func _draw_token(who: String, at: Vector2, k: float, a: float, bad: bool) -> void:
	var s := 108.0 * k
	draw_circle(at + Vector2(0, 6), s * 0.5, Color(0, 0, 0, 0.35 * a))
	draw_circle(at, s * 0.5, Color(RED if bad else NIGHT, a))
	draw_circle(at, s * 0.5 - 5, Color(PAPER, a))
	var tex: Texture2D = _skuls.get(who)
	if tex != null:
		draw_texture_rect(tex, Rect2(at - Vector2(s, s) * 0.46, Vector2(s, s) * 0.92), false, Color(1, 1, 1, a))
	else:
		draw_circle(at, s * 0.5 - 5, Color(Color("2b1435"), a))
		var w := Fonts.STAMP.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(70 * k)).x
		_ink_text(Fonts.STAMP, at + Vector2(-w / 2.0, 24 * k), "?", int(70 * k), Color(HOT, a), 8)


## Karteczki ze wskazówkami, przypięte różową pinezką; spełniona dostaje szew i znaczek.
func _draw_cards(a: float) -> void:
	var clues: Array = _bd.get("clues", [])
	for i in clues.size():
		var cl: Dictionary = clues[i]
		var r := Rect2(CARDS_AT + Vector2((i % 2) * (NOTE.x + 16), (i / 2) * (NOTE.y + 16)), NOTE)
		var ok := _clue_ok(cl.get("rule", []))
		var rot := (0.012 if i % 2 == 0 else -0.01)
		draw_set_transform(r.get_center(), rot)
		var lr := Rect2(-r.size / 2.0, r.size)
		draw_rect(lr.grow(5), Color(NIGHT, a))
		draw_rect(lr, Color(PAPER if not ok else Color("ffe0ef"), a))
		if ok:
			draw_rect(lr.grow(-8), Color(HOT, a), false, 3.0)
			draw_dashed_line(lr.position + Vector2(12, lr.size.y - 14), lr.end - Vector2(12, 14), Color(HOT, a), 3.0, 10.0)
		var tex: Texture2D = _skuls.get(cl.who)
		var icon := Rect2(lr.position + Vector2(10, 14), Vector2(78, 78))
		if tex != null:
			draw_texture_rect(tex, icon, false, Color(1, 1, 1, a))
		else:
			_draw_token(cl.who, icon.get_center(), 0.7, a, false)
		draw_multiline_string(Fonts.HAND, lr.position + Vector2(98, 40), cl.text, HORIZONTAL_ALIGNMENT_LEFT, lr.size.x - 112,
				28, 4, Color(NIGHT, a))
		draw_circle(Vector2(0, lr.position.y + 4), 10, Color(HOT, a))
		draw_circle(Vector2(-3, lr.position.y + 1), 3, Color(1, 1, 1, 0.8 * a))
		if ok:
			_ink_text(Fonts.STAMP, Vector2(lr.end.x - 64, lr.end.y - 16), "OK", 34, Color(HOT, a), 6)
		draw_set_transform(Vector2.ZERO)
	# zasady pod karteczkami
	var y: float = CARDS_AT.y + ceil(clues.size() / 2.0) * (NOTE.y + 16) + 22
	draw_string(Fonts.BOLD, Vector2(CARDS_AT.x, y), "One person in every row and every column. Nobody stands on furniture.",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(Color("ffd1ea"), a))


func _draw_tray(a: float, t: float) -> void:
	_ink_text(Fonts.HEADER, Vector2(950, TRAY_Y - 14), "STUDENTS", 30, Color(1, 1, 1, a), 8)
	for i in _people.size():
		var who: String = _people[i]
		var r := _tray_rect(i)
		var sel := _keys and i == _tok
		draw_rect(r.grow(4), Color(NIGHT, a))
		draw_rect(r, Color(Color("2b1435") if not sel else Color("5a1a48"), a))
		draw_dashed_line(r.position + Vector2(6, 6), Vector2(r.end.x - 6, r.position.y + 6), Color(HOT, 0.8 * a), 2.0, 8.0)
		if sel:
			draw_rect(r.grow(2), Color(HOT, (0.6 + 0.4 * sin(t * 6.0)) * a), false, 5.0)
		if not _at.has(who) and who != _held:
			_draw_token(who, r.get_center() - Vector2(0, 10), 0.9, a, false)
		else:
			draw_circle(r.get_center() - Vector2(0, 10), 40, Color(1, 1, 1, 0.08 * a))
		var name := "???" if who == "?" else who
		var w := Fonts.BOLD.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		_ink_text(Fonts.BOLD, Vector2(r.get_center().x - w / 2.0, r.end.y - 6), name, 22, Color(1, 1, 1, a), 6)


func _draw_confirm_button(a: float, t: float) -> void:
	var ready := _at.size() == _people.size()
	var fill := HOT if ready else Color(0.35, 0.28, 0.4)
	var r := CONFIRM_RECT.grow(4.0 * sin(t * 5.0) if ready else 0.0)
	_plate(r, fill, a)
	var w := Fonts.NAME.get_string_size("CONFIRM", HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
	_ink_text(Fonts.NAME, Vector2(r.get_center().x - w / 2.0, r.get_center().y + 18), "CONFIRM", 50, Color(1, 1, 1, a), 10)


func _draw_help(a: float) -> void:
	if _pad:
		_hint_key(Vector2(938, 880), "LB/RB", "Student")
		_hint_key(Vector2(938, 930), "A", "Place    X  Mark    Y  Confirm")
	elif _keys:
		_hint_key(Vector2(938, 880), "Q/E", "Student    Arrows  Square")
		_hint_key(Vector2(938, 930), "ENTER", "Place    X  Mark    C  Confirm")
	else:
		_hint_key(Vector2(938, 880), "DRAG", "Place a student")
		_hint_key(Vector2(938, 930), "R-CLICK", "Mark a square with X")


## Koniec: pole z odpowiedzią (np. kratka wentylacji) pulsuje, obok wielki podpis.
func _draw_reveal(a: float, t: float) -> void:
	var rv: Array = _bd.get("reveal", [])
	if rv.is_empty():
		return
	var r := _cell_rect(Vector2i(rv[1], rv[0]))
	var k := _reveal
	for g in 4:
		draw_rect(r.grow(6 + g * 10 + 6 * sin(t * 8.0)), Color(HOT, (0.5 - g * 0.1) * k * a), false, 6.0)
	var text: String = rv[2]
	var at := Vector2(ORIGIN.x + 260, ORIGIN.y + 120)
	var s := 1.6 - 0.6 * k
	draw_set_transform(at, -0.06, Vector2(s, s))
	var w := Fonts.STAMP.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 110).x
	_plate(Rect2(-40, -100, w + 80, 140), HOT, k * a)
	_ink_text(Fonts.STAMP, Vector2(0, 16), text, 110, Color(1, 1, 1, k * a), 16)
	draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- pomocnicze

func _plate(r: Rect2, fill: Color, a: float) -> void:
	var cut := r.size.y * 0.32
	draw_colored_polygon(_hex(r.grow(6), cut + 3), Color(NIGHT, a))
	draw_colored_polygon(_hex(r, cut), Color(fill, a))
	var inner := _hex(r.grow(-9), maxf(cut - 4, 2))
	inner.append(inner[0])
	for k in inner.size() - 1:
		draw_dashed_line(inner[k], inner[k + 1], Color(1, 1, 1, 0.9 * a), 3, 12)


func _hex(r: Rect2, cut: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(cut, 0), Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.get_center().y),
			Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x + cut, r.end.y), Vector2(r.position.x, r.get_center().y)])


func _ink_text(font: Font, at: Vector2, text: String, fs: int, col: Color, outline := 12) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, Color(NIGHT, col.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _grow(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var g := Geometry2D.offset_polygon(pts, d)
	return g[0] if not g.is_empty() else pts
