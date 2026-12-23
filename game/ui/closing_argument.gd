extends "res://game/ui/trial_question.gd"
## Closing Argument: komiks ze zbrodnią pod koniec rozprawy (dane: game/data/closing.gd).
## Serca, pomyłki, przegrana i okienko z kwestiami są wspólne z pytaniami (klasa bazowa).
##
## Przebieg: strona komiksu z pustymi kadrami -> nad pustym kadrem pytanie, na dole pula
## obrazków (STOCK) -> gracz wybiera obrazek i wstawia go -> dobry: znaczek i następny kadr,
## zły: komiks znika, ktoś komentuje, Frankie traci kawałek serca -> po ostatnim kadrze GOT IT! ->
## odtworzenie: na czarnym tle kadry wjeżdżają po kolei, a Frankie opowiada zbrodnię.

const CDATA := preload("res://game/data/closing.gd")
const ART_DIR := "res://art/trial/closing/%s/%s.png"
const PATTERN := preload("res://art/ui/whos_left_pattern.png")   # różowe ikonki Monster High na czarnym
const BAND := preload("res://art/ui/free_time/band.png")         # pasy argyle z przeszyciem (u góry i u dołu)
const PAGE := Rect2(470, 176, 1080, 584)        # strona komiksu przy układaniu
const PAGE_ROT := -0.035
const REPLAY := Rect2(250, 70, 1420, 690)       # strona przy odtwarzaniu (nad okienkiem narracji)
const REPLAY_ROT := -0.025
const GUTTER := 8.0
const THUMB := Rect2(56, 842, 236, 158)         # miniatura wybranego obrazka (naklejka)
const BANNER := Rect2(318, 890, 800, 80)        # podpis wybranego obrazka (biała wstążka)
const ARROW_L := Rect2(372, 818, 54, 54)
const ARROW_R := Rect2(676, 818, 54, 54)
const PAGE_PREV := Rect2(368, 410, 60, 116)      # strzałki stron komiksu po bokach strony
const PAGE_NEXT := Rect2(1592, 410, 60, 116)
const HOT := Color("ff2e8b")                    # róż Monster High
const HOT_DARK := Color("b0125c")
const BLUE := Color("5ac7f2")
const NIGHT := Color("1d1024")
const PAPER := Color("fff4fa")
const RIBBON_TAIL := Color("c9c0d8")

var _cl := {}                    # dane komiksu z closing.gd
var _cid := ""
var _blanks: Array = []          # [{page, panel}] w kolejności układania
var _cur := 0                    # który pusty kadr teraz
var _stock: Array = []           # id obrazków, które jeszcze leżą w puli
var _stk := 0                    # wybrany obrazek w puli
var _stk_k := 0.0                # mignięcie przy zmianie obrazka
var _placed := {}                # "strona/kadr" -> true
var _texs := {}                  # id obrazka -> Texture2D albo null
var _stamp := {}                 # "strona/kadr" -> 0..1 animacja znaczka
var _bubble := 0.0               # widoczność dymka z pytaniem
var _page_k := 1.0               # wjazd strony
var _shown_page := -1
var _page_dir := 1.0              # z której strony wjeżdża strona (1: z prawej)
var _mode := "puzzle"            # puzzle | replay
var _rp_a := 0.0                 # czarne tło odtwarzania
var _rp_page := 0
var _rp_k: Array = []            # wjazd każdego kadru 0..1
var _rp_cur := -1                # kadr, o którym teraz mowa
var _rp_page_a := 1.0
var _rp_t := 0.0                 # czas od wjazdu bieżącego kadru (powolny najazd kamery)
var _rp_flash := 0.0             # biały błysk przy wjeździe kadru
var _shake := 0.0                # drganie ekranu
var _page_out := 0.0             # wylot strony przy zmianie (0..1)
# scena "winowajca" na koniec odtworzenia (jak w Danganronpie)
var _cs := {}                    # dane sceny z closing.gd ("reveal")
var _cs_tex := {}                # "frankie" / "culprit" -> Texture2D
var _cs_in := 0.0                # wjazd obu kadrów
var _cs_fra := 0.0               # Frankie: sylwetka -> kolor
var _cs_eyes := 0.0              # czerwone oczy w sylwetce winowajcy
var _cs_flash := 0.0             # biały wybuch przy odsłonięciu winowajcy
var _cs_cul := 0.0               # winowajca: sylwetka -> kolor
var _cs_crack := 0.0             # pęknięcia jak w szkle
var _cs_cracks: Array = []       # łamane linie pęknięć
var _cs_shot: Texture2D = null   # zrzut ekranu, który rozpada się na odłamki
var _cs_shards: Array = []       # [wielokąt, środek, prędkość, obrót]
var _cs_break := -1.0            # czas od rozpadu (sekundy); -1 = jeszcze nie
var _cs_done := 0.0              # napis COMPLETE!
var _cs_black := 0.0             # wygaszenie na koniec


func _default_time() -> float:
	return 420.0


## Cały komiks: układanie, a potem odtworzenie. Wraca, gdy wszystko jest na miejscu.
func play(id: String) -> void:
	_cl = CDATA.CLOSING.get(id, {})
	if _cl.is_empty() or _cl.get("pages", []).is_empty():
		push_warning("Nie ma komiksu '%s' w game/data/closing.gd" % id)
		return
	_cid = id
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
	_q_total = float(_cl.get("time", _default_time())) * GameState.trial_time_scale()
	_q_left = _q_total
	_state = "busy"
	_mode = "puzzle"
	_p = 0.0
	_mood = _cl.get("music", "")
	if _mood != "":
		Hud.trial_music(_mood)
	visible = true
	modulate.a = 1.0
	var lost := false
	while true:                              # strony można przełączać; koniec, gdy wszystko wypełnione
		var open := _open_blanks(-1)
		if open.is_empty():
			break
		if not _cur in open:
			var here := _open_blanks(_shown_page)
			_cur = here[0] if not here.is_empty() else open[0]
		var i: int = await _round()
		if i >= 0 and _q.answers[i].get("right", false):
			await _put_piece(i)
			continue
		await _hide_comic()
		if not await _mistake(i):
			lost = true
			break
		if i < 0:                            # koniec czasu: zegar od nowa
			_q_left = _q_total
	if not lost:
		await _hide_comic()
		GameState.trial_mend()
		await _right()
		await _replay()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = false
	_state = "off"
	_mode = "puzzle"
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


## Puste kadry, pula obrazków (pomieszana, ale zawsze tak samo) i obrazki z dysku.
func _build() -> void:
	_blanks.clear()
	_placed.clear()
	_stamp.clear()
	_texs.clear()
	_shown_page = -1
	var need: Array = []
	var pages: Array = _cl.pages
	for pg in pages.size():
		var panels: Array = pages[pg].panels
		for j in panels.size():
			if panels[j].has("ask"):
				_blanks.append({"page": pg, "panel": j})
				need.append(panels[j].piece)
	_stock = need + _cl.get("decoys", [])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_cid)
	for i in range(_stock.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var tmp = _stock[i]
		_stock[i] = _stock[k]
		_stock[k] = tmp
	_stk = 0
	var pieces: Dictionary = _cl.get("pieces", {})
	for pid in pieces:
		var path: String = pieces[pid].get("image", ART_DIR % [_cid, pid])
		_texs[pid] = load(path) if ResourceLoader.exists(path) else null


func _piece_text(pid: String) -> String:
	return _cl.get("pieces", {}).get(pid, {}).get("text", pid)


func _panel(pg: int, j: int) -> Dictionary:
	return _cl.pages[pg].panels[j]


## Jedno podejście do bieżącego pustego kadru; zwraca numer obrazka w puli albo -1 (koniec czasu).
func _round() -> int:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var blank: Dictionary = _blanks[_cur]
	_build_q()
	_stk = clampi(_stk, 0, maxi(_stock.size() - 1, 0))
	if _shown_page < 0 or _open_blanks(_shown_page).is_empty():     # ta strona gotowa: następna
		_show_page(blank.page)
	if _p < 0.99:
		_open = 0.0
		_tick = 0
		create_tween().tween_property(self, "_p", 1.0, 0.2)
		Sfx.play("question_open")
	else:
		_open = OPEN_TIME
	_bubble = 0.0
	create_tween().tween_property(self, "_bubble", 1.0, 0.22).set_delay(0.25 if _open < OPEN_TIME else 0.05)
	_state = "question"
	var i: int = await _answer
	_state = "busy"
	return i


## Pytanie i odpowiedzi (obrazki z puli) dla wybranego pustego kadru.
func _build_q() -> void:
	var blank: Dictionary = _blanks[_cur]
	var panel := _panel(blank.page, blank.panel)
	_q = {"text": panel.ask, "wrong_who": _cl.get("wrong_who", "Ghoulia"), "answers": []}
	var wrong: Dictionary = _cl.get("wrong", {})
	for pid in _stock:
		var a := {"text": _piece_text(pid), "right": pid == panel.piece}
		if wrong.has(pid):
			a.wrong_who = wrong[pid][0]
			a.wrong = wrong[pid][1]
		_q.answers.append(a)


## Puste kadry strony pg (-1: wszystkich stron), jeszcze niewypełnione (numery w _blanks).
func _open_blanks(pg: int) -> Array:
	var out := []
	for b in _blanks.size():
		var bp: int = _blanks[b].page
		if (pg < 0 or bp == pg) and not _placed.has("%d/%d" % [bp, _blanks[b].panel]):
			out.append(b)
	return out


## Wybór pustego kadru, do którego trafi obrazek; dymek z pytaniem przeskakuje na niego.
func _select_blank(b: int) -> void:
	if b == _cur or b < 0:
		return
	_cur = b
	_build_q()
	_bubble = 0.0
	create_tween().tween_property(self, "_bubble", 1.0, 0.18)
	Sfx.play("ui_move")


## Strona wjeżdża z prawej (dalej) albo z lewej (wstecz).
func _show_page(pg: int) -> void:
	if pg == _shown_page:
		return
	_page_dir = 1.0 if pg > _shown_page else -1.0
	_shown_page = pg
	_page_k = 0.0
	create_tween().tween_property(self, "_page_k", 1.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Przełączenie strony komiksu; na nowej stronie wybiera się jej pierwszy pusty kadr.
func _flip_page(dir: int) -> void:
	var pg := clampi(_shown_page + dir, 0, _cl.pages.size() - 1)
	if pg == _shown_page:
		return
	_show_page(pg)
	Sfx.play("ui_move")
	var open := _open_blanks(pg)
	if not open.is_empty():
		_cur = open[0]
		_build_q()
		_bubble = 0.0
		create_tween().tween_property(self, "_bubble", 1.0, 0.18).set_delay(0.25)


## Następny / poprzedni pusty kadr na stronie, w kolejności czytania.
func _step_blank(dir: int) -> void:
	var open := _open_blanks(_shown_page)
	if open.is_empty() or (open.size() < 2 and open[0] == _cur):
		return
	if not _cur in open:
		_select_blank(open[0])
		return
	_select_blank(open[posmod(open.find(_cur) + dir, open.size())])


## Dobry obrazek wskakuje w kadr ze znaczkiem.
func _put_piece(i: int) -> void:
	var blank: Dictionary = _blanks[_cur]
	var key := "%d/%d" % [blank.page, blank.panel]
	_placed[key] = true
	_stock.remove_at(i)
	_stk = clampi(_stk, 0, maxi(_stock.size() - 1, 0))
	Sfx.play("question_right")
	_stamp[key] = 0.0
	var tw := create_tween()
	tw.tween_property(self, "_bubble", 0.0, 0.12)
	tw.parallel().tween_method(func(v): _stamp[key] = v, 0.0, 1.0, 1.0)
	await tw.finished
	_stamp.erase(key)


func _hide_comic() -> void:
	_bubble = 0.0
	var tw := create_tween()
	tw.tween_property(self, "_p", 0.0, 0.2)
	await tw.finished


func _cycle(dir: int) -> void:
	if _stock.size() < 2:
		return
	_stk = posmod(_stk + dir, _stock.size())
	_stk_k = 1.0
	Sfx.play("ui_move")


func _confirm() -> void:
	if _blanks.is_empty() or _blanks[_cur].page != _shown_page:        # na tej stronie nie ma czego wypełniać
		return
	if _state == "question" and _open >= OPEN_TIME and not _stock.is_empty():
		_answer.emit(_stk)


# ---------------------------------------------------------------- odtworzenie

## Kadry wjeżdżają po kolei na czarnym tle, a Frankie opowiada, co się stało.
func _replay() -> void:
	_mode = "replay"
	_hearts.visible = false
	_box.visible = false
	_rp_a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "_rp_a", 1.0, 0.5)
	await tw.finished
	var pages: Array = _cl.pages
	for pg in pages.size():
		_rp_page = pg
		_rp_page_a = 1.0
		_page_out = 0.0
		_rp_cur = -1
		_rp_k.clear()
		for j in pages[pg].panels.size():
			_rp_k.append(0.0)
		for j in pages[pg].panels.size():
			_rp_cur = j
			_rp_t = 0.0
			Sfx.play("question_open")
			var jj: int = j
			var pt := create_tween()
			pt.tween_method(func(v): _rp_k[jj] = v, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			await get_tree().create_timer(0.32).timeout
			_rp_flash = 1.0                  # kadr uderza o stronę: błysk i lekkie drgnięcie
			_shake = 0.6
			await get_tree().create_timer(0.08).timeout
			for line in pages[pg].panels[j].get("narration", []):
				await _say("", line)
		_rp_cur = -1
		await get_tree().create_timer(0.5).timeout
		Sfx.play("page_flip")                  # strona odwraca się i odlatuje
		var out := create_tween()
		out.tween_property(self, "_page_out", 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		await out.finished
		_rp_page_a = 0.0
	if _cl.has("reveal"):
		await _culprit_scene()
		return
	var end := create_tween()
	end.tween_property(self, "_rp_a", 0.0, 0.4)
	await end.finished


# ---------------------------------------------------------------- sterowanie

func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	_stk_k = maxf(_stk_k - delta * 5.0, 0.0)
	_rp_t += delta
	_rp_flash = maxf(_rp_flash - delta * 3.0, 0.0)
	_shake = maxf(_shake - delta * 4.0, 0.0)
	_cs_flash = maxf(_cs_flash - delta * 1.4, 0.0)
	if _cs_break >= 0.0:
		_cs_break += delta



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
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_cycle(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_cycle(1)
			MOUSE_BUTTON_LEFT:
				if PAGE_PREV.grow(10).has_point(event.position):
					_flip_page(-1)
				elif PAGE_NEXT.grow(10).has_point(event.position):
					_flip_page(1)
				elif ARROW_L.grow(10).has_point(event.position):
					_cycle(-1)
				elif ARROW_R.grow(10).has_point(event.position):
					_cycle(1)
				elif BANNER.has_point(event.position) or THUMB.has_point(event.position):
					_confirm()
				else:
					var b := _blank_at(event.position)
					if b == _cur:                    # drugi klik w wybrany kadr wstawia obrazek
						_confirm()
					elif b >= 0:
						_select_blank(b)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_LEFT, KEY_A:
				_cycle(-1)
			KEY_RIGHT, KEY_D:
				_cycle(1)
			KEY_Q, KEY_PAGEUP:
				_flip_page(-1)
			KEY_E, KEY_PAGEDOWN:
				_flip_page(1)
			KEY_UP, KEY_W:
				_step_blank(-1)
			KEY_DOWN, KEY_S, KEY_TAB:
				_step_blank(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT:
				_cycle(-1)
			JOY_BUTTON_DPAD_RIGHT:
				_cycle(1)
			JOY_BUTTON_LEFT_SHOULDER:
				_flip_page(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_flip_page(1)
			JOY_BUTTON_DPAD_UP:
				_step_blank(-1)
			JOY_BUTTON_DPAD_DOWN:
				_step_blank(1)
			JOY_BUTTON_A:
				_confirm()


## Który niewypełniony pusty kadr leży pod punktem ekranu (-1: żaden).
func _blank_at(pos: Vector2) -> int:
	if _blanks.is_empty() or _shown_page < 0:
		return -1
	var local := (pos - PAGE.get_center()).rotated(-PAGE_ROT)
	for b in _open_blanks(_shown_page):
		if _local_rect(PAGE, _panel(_blanks[b].page, _blanks[b].panel).rect).has_point(local):
			return b
	return -1


# ---------------------------------------------------------------- rysowanie

func _ready() -> void:
	super()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED     # kafelki z ikonkami


## Kadr w układzie strony: środek strony to (0, 0).
func _local_rect(area: Rect2, r: Rect2) -> Rect2:
	var pos := -area.size / 2 + r.position * area.size + Vector2(GUTTER, GUTTER)
	return Rect2(pos, r.size * area.size - Vector2(GUTTER, GUTTER) * 2)


## Tło w stylu Monster High: różowe ikonki na czarnym i pasy argyle u góry i u dołu.
func _draw_backdrop(a: float, strips: bool) -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(NIGHT, a))
	draw_texture_rect(PATTERN, Rect2(0, 0, 1920, 1080), true, Color(1, 1, 1, 0.8 * a))
	if strips:
		draw_texture_rect_region(BAND, Rect2(0, 0, 1920, 58), Rect2(0, 0, 1920, 58), Color(1, 1, 1, a))
		draw_texture_rect_region(BAND, Rect2(0, 1022, 1920, 58), Rect2(300, 272, 1920, 58), Color(1, 1, 1, a))


## Różowa tabliczka jak plakietka z imieniem: ścięte boki, czarny obrys, białe przeszycie.
func _plate(r: Rect2, fill: Color, a: float, cut := -1.0) -> void:
	var c := r.size.y * 0.32 if cut < 0.0 else cut
	var outer := _hex(r.grow(6), c + 3)
	draw_colored_polygon(outer, Color(NIGHT, a))
	draw_colored_polygon(_hex(r, c), Color(fill, a))
	var inner := _hex(r.grow(-9), maxf(c - 4, 2))
	inner.append(inner[0])
	for k in inner.size() - 1:
		draw_dashed_line(inner[k], inner[k + 1], Color(1, 1, 1, 0.9 * a), 3, 12)


func _hex(r: Rect2, c: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.get_center().y),
			Vector2(r.end.x - c, r.end.y), Vector2(r.position.x + c, r.end.y), Vector2(r.position.x, r.get_center().y)])


## Napis z grubym czarnym obrysem (jak naklejka).
func _ink_text(font: Font, at: Vector2, text: String, fs: int, col: Color, outline := 12, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(font, at, text, align, width, fs, outline, Color(NIGHT, col.a))
	draw_string(font, at, text, align, width, fs, col)


func _draw() -> void:
	if _cl.is_empty():
		return
	if _mode == "replay":
		_draw_replay()
		return
	if _mode == "culprit":
		_draw_culprit()
		return
	if _p <= 0.01:
		return
	var a := _p
	var t := Time.get_ticks_msec() / 1000.0
	_draw_backdrop(0.97 * a, true)
	_draw_page(a, t)
	_draw_page_arrows(a, t)
	_draw_bubble(a)
	_draw_stock(a, t)
	_draw_heading(a, t)
	_draw_time(a, t, Vector2(1556, 1006))


## Strona komiksu: różowa ramka z przeszyciem i szwami Frankie, w środku białe łamy i czarne kadry.
func _draw_page(a: float, t: float) -> void:
	if _shown_page < 0:
		return
	var c := PAGE.get_center() + Vector2((1.0 - _page_k) * 1300.0 * _page_dir, 0)
	draw_set_transform(c, PAGE_ROT + (1.0 - _page_k) * 0.12 * _page_dir)
	var half := PAGE.size / 2
	var frame := Rect2(-half - Vector2(30, 30), PAGE.size + Vector2(60, 60))
	draw_rect(frame.grow(10).grow_individual(0, 0, 8, 8), Color(NIGHT, 0.55 * a))       # cień
	draw_rect(frame.grow(6), Color(NIGHT, a))
	draw_rect(frame, Color(HOT, a))
	var st := frame.grow(-12)
	for e in [[st.position, Vector2(st.end.x, st.position.y)], [Vector2(st.end.x, st.position.y), st.end],
			[st.end, Vector2(st.position.x, st.end.y)], [Vector2(st.position.x, st.end.y), st.position]]:
		draw_dashed_line(e[0], e[1], Color(1, 1, 1, 0.95 * a), 3, 14)
	draw_rect(Rect2(-half - Vector2(6, 6), PAGE.size + Vector2(12, 12)), Color(NIGHT, a))
	draw_rect(Rect2(-half, PAGE.size), Color(PAPER, a))
	# szwy w poprzek ramki, jak u Frankie
	for s: Vector2 in [Vector2(-half.x * 0.55, -half.y - 30), Vector2(half.x * 0.3, half.y + 30), Vector2(-half.x - 30, half.y * 0.2), Vector2(half.x + 30, -half.y * 0.45)]:
		var along := Vector2(1, 0) if absf(s.y) > half.y else Vector2(0, 1)
		var across := Vector2(along.y, along.x)
		draw_line(s - along * 46, s + along * 46, Color(NIGHT, a), 5)
		for k in 5:
			var p := s + along * (-40 + k * 20)
			draw_line(p - across * 13, p + across * 13, Color(NIGHT, a), 5)
	var blank: Dictionary = _blanks[_cur] if not _blanks.is_empty() else {}
	var panels: Array = _cl.pages[_shown_page].panels
	for j in panels.size():
		var p: Dictionary = panels[j]
		var r := _local_rect(PAGE, p.rect)
		var key := "%d/%d" % [_shown_page, j]
		draw_rect(r.grow(5), Color(NIGHT, a))
		if p.has("ask") and not _placed.has(key):
			var now: bool = blank.get("page", -1) == _shown_page and blank.get("panel", -1) == j and _state == "question"
			_draw_blank(r, a, t, now)
		else:
			_draw_piece(r, p.piece, a)
		if _stamp.has(key):
			_draw_check(r, _stamp[key], a)
	# skulette naklejona na róg strony
	draw_set_transform(c + Vector2(-half.x - 14, half.y + 4).rotated(PAGE_ROT), PAGE_ROT - 0.3)
	var sk := SKULL.get_size() * 0.5
	draw_texture_rect(SKULL, Rect2(-sk / 2, sk), false, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)


## Strzałki stron po bokach komiksu i numer strony pod nim; strona z pustymi kadrami ma różową kropkę.
func _draw_page_arrows(a: float, t: float) -> void:
	var n: int = _cl.pages.size()
	if n < 2 or _shown_page < 0:
		return
	for s in [[PAGE_PREV, -1.0, _shown_page > 0], [PAGE_NEXT, 1.0, _shown_page < n - 1]]:
		var r: Rect2 = s[0]
		var d: float = s[1]
		var on: bool = s[2]
		var c := r.get_center() + Vector2(d * 6.0 * sin(t * 4.0), 0) * (1.0 if on else 0.0)
		var tri := PackedVector2Array([c + Vector2(30 * d, 0), c + Vector2(-26 * d, -56), c + Vector2(-26 * d, 56)])
		draw_colored_polygon(_grow_poly(tri, 6), Color(NIGHT, a))
		draw_colored_polygon(tri, Color(HOT if on else Color(0.4, 0.3, 0.45), a))
	# kropki stron pod komiksem
	var y := PAGE.end.y + 74
	var x0 := PAGE.get_center().x - (n - 1) * 26.0
	for pg in n:
		var c := Vector2(x0 + pg * 52.0, y)
		var todo := not _open_blanks(pg).is_empty()
		draw_circle(c, 16, Color(NIGHT, a))
		draw_circle(c, 11, Color(Color.WHITE if pg == _shown_page else (HOT if todo else Color(0.45, 0.35, 0.5)), a))


## Pusty kadr (do wypełnienia obrazkiem): gładko czarny; ten, o który teraz chodzi, jasny i z pulsującym znakiem zapytania.
func _draw_blank(r: Rect2, a: float, t: float, now: bool) -> void:
	var dim := 1.0 if now else 0.42
	draw_rect(r, Color(Color("0a040c") * dim, a))
	if now:
		var glow := 0.5 + 0.5 * sin(t * 4.0)
		draw_rect(r.grow(-3), Color(HOT, (0.35 + 0.4 * glow) * a), false, 6)
	var fs := int(clampf(r.size.y * 0.62, 60, 230) * (1.0 + (0.05 * sin(t * 4.0) if now else 0.0)))
	var w := Fonts.STAMP.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := r.get_center() + Vector2(-w / 2, fs * 0.36)
	_ink_text(Fonts.STAMP, at, "?", fs, Color(1, 1, 1, a) if now else Color(1, 0.75, 0.9, 0.6 * a), 22)


## Obrazek przycięty tak, by wypełnił kadr; bez pliku: zastępczy kadr z podpisem i nazwą pliku.
func _draw_piece(r: Rect2, pid: String, a: float, bright := 1.0, zoom := 1.0, pan := Vector2.ZERO) -> void:
	var tex: Texture2D = _texs.get(pid)
	if tex != null:
		var ts := tex.get_size()
		var k := maxf(r.size.x / ts.x, r.size.y / ts.y) * zoom
		var src := Rect2((ts - r.size / k) / 2 + pan * (ts - r.size / k) / 2, r.size / k)
		draw_texture_rect_region(tex, r, src, Color(bright, bright, bright, a))
		return
	draw_rect(r, Color(NIGHT * bright, a))
	draw_texture_rect(PATTERN, r, true, Color(bright, bright, bright, 0.7 * a))
	var text := _piece_text(pid)
	var fs := int(clampf(r.size.x / 11.0, 22, 40))
	var box := Fonts.BOLD.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 30, fs)
	var at := Vector2(r.position.x + 15, r.get_center().y - box.y / 2 + fs * 0.8)
	draw_multiline_string_outline(Fonts.BOLD, at, text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 30, fs, -1, 10, Color(NIGHT, a))
	draw_multiline_string(Fonts.BOLD, at, text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 30, fs, -1, Color(1, 1, 1, a * bright))
	draw_string(Fonts.HAND, Vector2(r.position.x + 12, r.end.y - 12), "%s.png" % pid, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24, 22, Color(1, 0.6, 0.85, 0.75 * a * bright))


## Znaczek nad wstawionym kadrem: różowy błysk i biały ptaszek z czarnym obrysem.
func _draw_check(r: Rect2, k: float, a: float) -> void:
	var show := clampf(k / 0.25, 0.0, 1.0) * (1.0 - clampf((k - 0.7) / 0.3, 0.0, 1.0))
	var s := minf(r.size.x, r.size.y) * lerpf(1.3, 0.8, ease(clampf(k / 0.25, 0.0, 1.0), 0.4))
	var c := r.get_center()
	draw_rect(r, Color(HOT, 0.5 * show * a))
	var pts := PackedVector2Array([c + Vector2(-0.32, 0.0) * s, c + Vector2(-0.08, 0.24) * s, c + Vector2(0.36, -0.28) * s])
	draw_polyline(pts, Color(NIGHT, show * a), s * 0.17)
	draw_polyline(pts, Color(1, 1, 1, show * a), s * 0.1)


## Pytanie na różowej tabliczce z przeszyciem, z ogonkiem wskazującym pusty kadr.
func _draw_bubble(a: float) -> void:
	if _bubble <= 0.01 or _blanks.is_empty() or _q.is_empty() or _state != "question":
		return
	var blank: Dictionary = _blanks[_cur]
	if blank.page != _shown_page:
		return
	var r := _local_rect(PAGE, _panel(blank.page, blank.panel).rect)
	var mid := PAGE.get_center() + r.get_center().rotated(PAGE_ROT)
	var top := PAGE.get_center() + Vector2(r.get_center().x, r.position.y).rotated(PAGE_ROT)
	var w := 640.0
	var fs := 30
	var tsize := Fonts.BOLD.get_multiline_string_size(_q.text, HORIZONTAL_ALIGNMENT_LEFT, w - 90, fs)
	var h := tsize.y + 44
	var pos := Vector2(clampf(top.x - w / 2, 40, 1880 - w), clampf(top.y - h * 0.8, 124, 1080 - h))
	var k := _bubble * a
	var sc := lerpf(0.7, 1.0, ease(_bubble, 0.4))
	var center := pos + Vector2(w, h) / 2
	# ogonek do kadru
	var dir := (mid - center).normalized()
	var base := center + dir * h * 0.3
	var tip := center + (mid - center) * 0.55
	var side := Vector2(-dir.y, dir.x) * 26
	draw_colored_polygon(PackedVector2Array([base - side * 1.3, tip + dir * 6, base + side * 1.3]), Color(NIGHT, k))
	draw_colored_polygon(PackedVector2Array([base - side, tip, base + side]), Color(HOT, k))
	draw_set_transform(center, -0.03, Vector2.ONE * sc)
	var box := Rect2(-Vector2(w, h) / 2, Vector2(w, h))
	_plate(box, HOT, k, 30)
	draw_multiline_string_outline(Fonts.BOLD, box.position + Vector2(45, 22 + fs * 0.85), _q.text, HORIZONTAL_ALIGNMENT_LEFT, w - 90, fs, -1, 8, Color(NIGHT, k))
	draw_multiline_string(Fonts.BOLD, box.position + Vector2(45, 22 + fs * 0.85), _q.text, HORIZONTAL_ALIGNMENT_LEFT, w - 90, fs, -1, Color(1, 1, 1, k))
	draw_set_transform(Vector2.ZERO)


## Pula obrazków w lewym dolnym rogu: naklejka z obrazkiem, biała wstążka z podpisem i strzałki.
func _draw_stock(a: float, t: float) -> void:
	var off := Vector2((a - 1.0) * 900.0, 0)
	draw_set_transform(off)
	var has := not _stock.is_empty()
	var pid: String = _stock[_stk] if has else ""
	# biała wstążka: ogon z wcięciem z prawej, korpus z różowym przeszyciem
	var b := BANNER
	var ty := b.position.y + 8
	var tail := PackedVector2Array([Vector2(b.end.x - 40, ty), Vector2(b.end.x + 96, ty), Vector2(b.end.x + 60, ty + b.size.y / 2 + 4),
			Vector2(b.end.x + 96, b.end.y + 8), Vector2(b.end.x - 40, b.end.y + 8)])
	draw_colored_polygon(_grow_poly(tail, 6), Color(NIGHT, a))
	draw_colored_polygon(tail, Color(RIBBON_TAIL, a))
	draw_colored_polygon(PackedVector2Array([Vector2(b.end.x - 2, b.end.y), Vector2(b.end.x + 6, b.end.y), Vector2(b.end.x - 2, b.end.y + 8)]), Color(0.45, 0.4, 0.55, a))
	draw_rect(b.grow(6), Color(NIGHT, a))
	draw_rect(b, Color(Color.WHITE.lerp(Color("ffd3ec"), _stk_k), a))
	for y in [b.position.y + 9, b.end.y - 9]:
		draw_dashed_line(Vector2(b.position.x + 12, y), Vector2(b.end.x - 12, y), Color(HOT, 0.85 * a), 3, 12)
	if has:
		draw_string(Fonts.BOLD, b.position + Vector2(36, 54), _piece_text(pid), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 60, 38, Color(NIGHT, a))
	# naklejka z obrazkiem: biały brzeg, czarny obrys, cień
	draw_set_transform(off + THUMB.get_center(), -0.07)
	var half := THUMB.size / 2
	draw_rect(Rect2(-half - Vector2(14, 14) + Vector2(8, 10), THUMB.size + Vector2(28, 28)), Color(NIGHT, 0.5 * a))
	draw_rect(Rect2(-half - Vector2(16, 16), THUMB.size + Vector2(32, 32)), Color(NIGHT, a))
	draw_rect(Rect2(-half - Vector2(11, 11), THUMB.size + Vector2(22, 22)), Color(Color.WHITE, a))
	draw_rect(Rect2(-half - Vector2(3, 3), THUMB.size + Vector2(6, 6)), Color(NIGHT, a))
	if has:
		_draw_piece(Rect2(-half, THUMB.size), pid, a)
	var tag := Rect2(half.x - 150, half.y - 8, 172, 52)
	_plate(tag, HOT, a, 16)
	_ink_text(Fonts.NAME, tag.position + Vector2(28, 40), "PANEL", 38, Color(1, 1, 1, a), 8)
	draw_set_transform(off)
	# strzałki i licznik puli
	for s in [[ARROW_L, -1.0], [ARROW_R, 1.0]]:
		var r: Rect2 = s[0]
		var c := r.get_center()
		var d: float = s[1]
		var tri := PackedVector2Array([c + Vector2(24 * d, 0), c + Vector2(-17 * d, -24), c + Vector2(-17 * d, 24)])
		draw_colored_polygon(tri, Color(NIGHT, a))
		var tri2 := PackedVector2Array([c + Vector2(16 * d, 0), c + Vector2(-11 * d, -16), c + Vector2(-11 * d, 16)])
		draw_colored_polygon(tri2, Color(HOT if _stock.size() > 1 else Color(0.5, 0.45, 0.55), a))
	var count := "STOCK %d/%d" % [_stk + 1 if has else 0, _stock.size()]
	var cw := Fonts.NAME.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	var cat := Vector2((ARROW_L.end.x + ARROW_R.position.x) / 2 - cw / 2, ARROW_L.get_center().y + 15)
	_ink_text(Fonts.NAME, cat, count, 40, Color(1, 1, 1, a), 10)
	# podpowiedzi klawiszy
	_hint_key(Vector2(1240, 800), "LB/RB" if _pad else "Q/E", "Page")
	_hint_key(Vector2(1240, 850), "D-PAD" if _pad else "W/S", "Panel")
	_hint_key(Vector2(1240, 900), "D-PAD" if _pad else "A/D", "Picture")
	_hint_key(Vector2(1240, 950), "A" if _pad else "ENTER", "Place")
	draw_set_transform(Vector2.ZERO)


func _grow_poly(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var g := Geometry2D.offset_polygon(pts, d)
	return g[0] if not g.is_empty() else pts


## Tytuł na różowej tabliczce ze skulette i licznik kadrów pod sercami.
func _draw_heading(a: float, t: float) -> void:
	var slide := (1.0 - ease(clampf(_open / 0.3, 0.0, 1.0), 0.3)) * 900.0 if _open < OPEN_TIME else 0.0
	draw_set_transform(Vector2(40 - slide - (1.0 - a) * 900.0, 74), -0.04)
	var r := Rect2(70, -44, 650, 92)
	_plate(r, HOT, a)
	_ink_text(Fonts.NAME, Vector2(r.position.x + 70, 24), "CLOSING ARGUMENT", 60, Color(1, 1, 1, a), 12)
	var sk := SKULL.get_size() * 0.62
	draw_texture_rect(SKULL, Rect2(Vector2(10, -sk.y / 2 - 6), sk), false, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)
	if _blanks.is_empty():
		return
	var x := 1612 + (1.0 - a) * 900.0
	var plate := Rect2(x, 176, 270, 74)
	_plate(plate, NIGHT.lightened(0.08), a, 22)
	_ink_text(Fonts.NAME, plate.position + Vector2(34, 54), "PANEL", 40, Color(HOT, a), 10)
	_ink_text(Fonts.NAME, plate.position + Vector2(150, 56), "%d/%d" % [_placed.size(), _blanks.size()], 50, Color(1, 1, 1, a), 10)


## Odtworzenie: kadry jak naklejki na czarnym tle z ikonkami; bieżący jasny, wcześniejsze przygaszone.
func _draw_replay() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, _rp_a))
	draw_texture_rect(PATTERN, Rect2(Vector2(fmod(t * 14.0, 256.0) - 256.0, fmod(t * 9.0, 256.0) - 256.0), Vector2(2432, 1592)), true, Color(1, 1, 1, 0.45 * _rp_a))
	draw_texture_rect_region(BAND, Rect2(0, 0, 1920, 58), Rect2(0, 0, 1920, 58), Color(1, 1, 1, _rp_a))
	if _rp_k.is_empty() or _rp_page >= _cl.pages.size():
		return
	var shake := Vector2(sin(t * 93.0) * 16.0, cos(t * 71.0) * 11.0) * _shake * _shake
	var po := ease(_page_out, 2.0)
	var page_xf := Transform2D(REPLAY_ROT - po * 0.55, Vector2.ONE * lerpf(1.0, 0.7, po), 0.0,
			REPLAY.get_center() + shake + Vector2(-1500, -260) * po)
	var panels: Array = _cl.pages[_rp_page].panels
	for j in mini(panels.size(), _rp_k.size()):
		var k: float = _rp_k[j]
		if k <= 0.0:
			continue
		var r := _local_rect(REPLAY, panels[j].rect)
		var from := Vector2(180 if j % 2 == 0 else -180, 70)
		var xf := Transform2D((1.0 - k) * (0.16 if j % 2 == 0 else -0.16), Vector2.ONE * lerpf(0.8, 1.0, k), 0.0, r.get_center() + from * (1.0 - k))
		draw_set_transform_matrix(page_xf * xf)
		var half := r.size / 2
		var a := clampf(k * 1.6, 0.0, 1.0) * _rp_page_a * _rp_a * (1.0 - po)
		var focus := j == _rp_cur
		var now := focus or _rp_cur < 0
		var bright := 1.0 if now else 0.5
		var pulse := 0.5 + 0.5 * sin(t * 5.0)
		var rim: Color = HOT.lerp(Color.WHITE, pulse * 0.45) if focus else Color.WHITE
		draw_rect(Rect2(-half - Vector2(10, 10) + Vector2(10, 12), r.size + Vector2(20, 20)), Color(0, 0, 0, 0.55 * a))
		if focus:
			draw_rect(Rect2(-half - Vector2(26, 26), r.size + Vector2(52, 52)), Color(HOT, (0.18 + 0.14 * pulse) * a))
		draw_rect(Rect2(-half - Vector2(15, 15), r.size + Vector2(30, 30)), Color(NIGHT, a))
		draw_rect(Rect2(-half - Vector2(11, 11), r.size + Vector2(22, 22)), Color(rim * bright, a))
		draw_rect(Rect2(-half - Vector2(3, 3), r.size + Vector2(6, 6)), Color(NIGHT, a))
		var zoom := 1.0 + minf(_rp_t, 8.0) * 0.012 if focus else 1.0      # powolny najazd
		var pan := Vector2(0.35 if j % 2 == 0 else -0.35, -0.25) * minf(_rp_t / 8.0, 1.0) if focus else Vector2.ZERO
		_draw_piece(Rect2(-half, r.size), panels[j].piece, a, bright, zoom, pan)
		if focus and _rp_flash > 0.0:
			draw_rect(Rect2(-half, r.size), Color(1, 1, 1, 0.85 * _rp_flash * _rp_flash * a))
	draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- efekty odtworzenia

# ---------------------------------------------------------------- scena winowajcy

const CS_LEFT := Rect2(110, 96, 830, 700)        # Frankie
const CS_RIGHT := Rect2(980, 96, 830, 700)       # winowajca

## Na koniec odtworzenia: dwa kadry obok siebie. Najpierw same czarne sylwetki, potem Frankie,
## potem winowajca z czerwonymi oczami, błysk i odsłonięcie, a po kwestii Frankie wszystko pęka
## jak szkło i rozpada się na odłamki z napisem COMPLETE!
func _culprit_scene() -> void:
	_cs = _cl.reveal
	_hearts.visible = false
	_cs_tex = {"frankie": load(_cs.get("frankie", "res://art/sprites_half/FRA/FRA_02_objection.png")),
			"culprit": load(_cs.pose),
			"shadow": load("res://art/trial/closing/culprit_%s.png" % _cs.get("shadow", "female"))}
	_cs_in = 0.0
	_cs_fra = 0.0
	_cs_eyes = 0.0
	_cs_flash = 0.0
	_cs_cul = 0.0
	_cs_crack = 0.0
	_cs_break = -1.0
	_cs_done = 0.0
	_cs_black = 0.0
	_cs_shot = null
	_mode = "culprit"
	var tw := create_tween()
	tw.tween_property(self, "_cs_in", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("question_open")
	await get_tree().create_timer(1.3).timeout
	Sfx.play("screen_flash")                 # Frankie wychodzi z cienia
	tw = create_tween()
	tw.tween_property(self, "_cs_fra", 1.0, 0.5)
	await get_tree().create_timer(1.0).timeout
	Sfx.play("question_spot")                # w sylwetce winowajcy zapalają się oczy
	tw = create_tween()
	tw.tween_property(self, "_cs_eyes", 1.0, 0.6)
	await get_tree().create_timer(1.6).timeout
	Sfx.play("anagram_light")                # błysk i odsłonięcie
	_cs_flash = 1.0
	_shake = 0.8
	tw = create_tween()
	tw.tween_property(self, "_cs_cul", 1.0, 0.25).set_delay(0.3)
	await get_tree().create_timer(1.0).timeout
	await _say("", "%s\n%s" % [_cs.get("line", "That's the truth behind your lies..."), _cs.get("name", "")])
	await get_tree().create_timer(0.3).timeout
	# pęknięcia, zrzut ekranu i rozpad na odłamki
	_make_cracks()
	Sfx.play("debate_break")
	tw = create_tween()
	tw.tween_property(self, "_cs_crack", 1.0, 0.35)
	await tw.finished
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	_cs_shot = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	_make_shards()
	Sfx.play("debate_shatter")
	_cs_break = 0.0
	await get_tree().create_timer(0.25).timeout
	Sfx.play("anagram_complete")
	tw = create_tween()
	tw.tween_property(self, "_cs_done", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.9).timeout
	tw = create_tween()
	tw.tween_property(self, "_cs_black", 1.0, 0.6)
	await tw.finished
	_rp_a = 0.0
	_mode = "replay"


func _make_cracks() -> void:
	_cs_cracks.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var c := Vector2(960, 446)
	for k in 11:
		var dir := Vector2.from_angle(k * TAU / 11.0 + rng.randf_range(-0.2, 0.2))
		var pts := PackedVector2Array([c])
		var p := c
		for s in 9:
			p += dir.rotated(rng.randf_range(-0.6, 0.6)) * rng.randf_range(70, 140)
			pts.append(p)
		_cs_cracks.append(pts)


func _make_shards() -> void:
	_cs_shards.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	var nx := 10
	var ny := 6
	var grid := []
	for y in ny + 1:
		var row := []
		for x in nx + 1:
			var p := Vector2(1920.0 * x / nx, 1080.0 * y / ny)
			if x > 0 and x < nx and y > 0 and y < ny:
				p += Vector2(rng.randf_range(-60, 60), rng.randf_range(-45, 45))
			row.append(p)
		grid.append(row)
	var mid := Vector2(960, 446)
	for y in ny:
		for x in nx:
			var a: Vector2 = grid[y][x]
			var b: Vector2 = grid[y][x + 1]
			var c: Vector2 = grid[y + 1][x + 1]
			var d: Vector2 = grid[y + 1][x]
			for tri in ([[a, b, c], [a, c, d]] if (x + y) % 2 == 0 else [[a, b, d], [b, c, d]]):
				var cen: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
				var out := (cen - mid).normalized()
				_cs_shards.append([PackedVector2Array(tri), cen, out * rng.randf_range(500, 1300) + Vector2(0, -rng.randf_range(0, 300)),
						rng.randf_range(-5, 5)])


## Tło kadru: Frankie w różowo-złotym wybuchu, winowajca w fioletowych smugach.
func _cs_panel_bg(r: Rect2, frankie: bool, a: float, t: float) -> void:
	draw_rect(r, Color(NIGHT, a))
	if frankie:
		draw_rect(r, Color(Color("ffd84a"), 0.85 * a))
		for k in 8:                          # jaśniej w środku kadru
			draw_rect(r.grow(-k * 34.0), Color(1, 1, 1, 0.05 * a))
	else:
		draw_rect(r, Color(Color("2a1450"), a))
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for k in 46:                         # pionowe smugi jak na filmiku, w kolorach szkoły
			var x := r.position.x + rng.randf() * r.size.x
			var w := rng.randf_range(4, 26)
			var col: Color = [HOT, BLUE, Color("7a2bd6"), Color.WHITE][k % 4]
			col.a = rng.randf_range(0.12, 0.45) * a
			var off := fmod(t * rng.randf_range(160, 420) + rng.randf() * r.size.y, r.size.y * 2.0) - r.size.y
			draw_rect(Rect2(x, r.position.y + off, w, r.size.y * 0.9).intersection(r), col)


## Postać w kadrze od głowy do pasa; k: 0 czarna sylwetka, 1 kolor.
func _cs_figure(r: Rect2, tex: Texture2D, k: float, a: float, mirror: bool, tint := Color.BLACK) -> Rect2:
	var ts := tex.get_size()
	var w := ts.x * 0.92
	var src := Rect2((ts.x - w) / 2.0, 0, w, w * r.size.y / r.size.x)
	var dst := r
	if mirror:
		dst = Rect2(r.end.x, r.position.y, -r.size.x, r.size.y)
	draw_texture_rect_region(tex, dst, src, Color(tint.r, tint.g, tint.b, a * (1.0 - k)))
	if k > 0.0:
		draw_texture_rect_region(tex, dst, src, Color(1, 1, 1, a * k))
	return src


func _cs_frame(r: Rect2, a: float, rim: Color) -> void:
	draw_rect(r.grow(16), Color(NIGHT, a))
	draw_rect(r.grow(11), Color(rim, a))
	draw_rect(r.grow(4), Color(NIGHT, a))


func _draw_culprit() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	draw_rect(Rect2(0, 0, 1920, 1080), Color.BLACK)
	if _cs_break >= 0.0 and _cs_shot != null:
		_draw_shards(t)
		return
	draw_texture_rect(PATTERN, Rect2(0, 0, 1920, 1080), true, Color(1, 1, 1, 0.3))
	var shake := Vector2(sin(t * 93.0) * 16.0, cos(t * 71.0) * 11.0) * _shake * _shake
	var k := _cs_in
	for side in 2:
		var r := CS_LEFT if side == 0 else CS_RIGHT
		var from := Vector2(-1100 if side == 0 else 1100, 0) * (1.0 - k)
		var rot := (-0.02 if side == 0 else 0.02)
		draw_set_transform(r.get_center() + from + shake, rot)
		var lr := Rect2(-r.size / 2, r.size)
		var a := clampf(k * 1.5, 0.0, 1.0)
		if side == 0:
			_cs_frame(lr, a, HOT)
			_cs_panel_bg(lr, true, a * maxf(_cs_fra, 0.0), t)
			_cs_figure(lr, _cs_tex.frankie, _cs_fra, a, false)
		else:
			_cs_frame(lr, a, Color.WHITE.lerp(HOT, _cs_cul))
			draw_rect(lr, Color(Color("0b0614"), a))
			_cs_panel_bg(lr, false, a * maxf(_cs_eyes * 0.6, _cs_cul), t)
			# najpierw czarna sylwetka anonimowego winowajcy, potem jego czerwone oczy i uśmiech,
			# a po błysku prawdziwa postać
			_cs_figure(lr, _cs_tex.shadow, _cs_eyes, a * (1.0 - _cs_cul), false)
			if _cs_cul > 0.0:
				_cs_figure(lr, _cs_tex.culprit, 1.0, a * _cs_cul, false)
			if _cs_flash > 0.0:                       # biały wybuch nad winowajcą
				draw_rect(lr, Color(1, 1, 1, _cs_flash * _cs_flash))
	draw_set_transform(Vector2.ZERO)
	# pęknięcia
	if _cs_crack > 0.0:
		for pts: PackedVector2Array in _cs_cracks:
			var n := maxi(2, int(pts.size() * _cs_crack))
			var part := pts.slice(0, n)
			draw_polyline(part, Color(HOT, 0.55), 14.0)
			draw_polyline(part, Color(1, 1, 1, 0.95), 4.0)
		draw_rect(Rect2(0, 0, 1920, 1080), Color(1, 1, 1, 0.25 * _cs_crack * (1.0 - _cs_crack)))


func _draw_shards(t: float) -> void:
	var tt := _cs_break
	var uv_k := Vector2(1.0 / 1920.0, 1.0 / 1080.0)
	for s in _cs_shards:
		var cen: Vector2 = s[1]
		var move: Vector2 = s[2] * tt + Vector2(0, 900) * tt * tt
		var rot: float = s[3] * tt
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for p: Vector2 in s[0]:
			pts.append(cen + move + (p - cen).rotated(rot))
			uvs.append(p * uv_k)
		var fade := clampf(1.0 - tt / 1.6, 0.0, 1.0)
		draw_polygon(pts, PackedColorArray([Color(1, 1, 1, fade)]), uvs, _cs_shot)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(1, 1, 1, 0.7 * fade), 2.0)
	if _cs_done > 0.0:                               # COMPLETE! w stylu naklejki
		var sc := lerpf(2.2, 1.0, _cs_done)
		draw_set_transform(Vector2(960, 520), -0.06, Vector2(sc, sc))
		var text := "COMPLETE!"
		var fs := 150
		var w := Fonts.STAMP.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var a := clampf(_cs_done * 2.0, 0.0, 1.0) * (1.0 - _cs_black)
		draw_string_outline(Fonts.STAMP, Vector2(-w / 2, 50), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 34, Color(NIGHT, a))
		draw_string_outline(Fonts.STAMP, Vector2(-w / 2, 50), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 18, Color(1, 1, 1, a))
		draw_string(Fonts.STAMP, Vector2(-w / 2, 50), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(HOT, a))
		draw_set_transform(Vector2.ZERO)
	if _cs_black > 0.0:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, _cs_black))
