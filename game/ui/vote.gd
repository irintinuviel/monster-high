extends "res://game/ui/trial_question.gd"
## VOTING TIME: głosowanie na końcu rozprawy (jak w Danganronpie), w stylu Monster High.
## Dane: game/data/votes.gd. Start: sygnał "vote <id>" (Hud.vote). Dialog czeka, aż głos będzie dobry.
##
## 0. Wejście: na rozmytej posadzce sali rozpraw z dołu wjeżdża iCoffin obrócony bokiem, na jego ekranie już jest głosowanie;
##    kamera najeżdża na ekran, aż wypełni cały obraz.
## 1. Siatka skulette wszystkich miejsc na sali; po prawej wielki sprite wskazanej osoby i jej imię.
##    Nieobecni (zmarli) są przygaszeni i przekreśleni szwem. Mysz: najedź i kliknij. Klawiatura / pad:
##    strzałki (krzyżak) = wybór, Enter (A) = głos. Zegar; koniec czasu = pomyłka.
## 2. Kafelki obracają się na różowe plecki z czaszką i "PLEASE WAIT...".
##    Zły głos: komentarz, kawałek serca mniej, kafelki wracają i głosuje się od nowa.
## 3. RESULTS: przy każdym uczniu tylko liczba głosów (nie widać, kto na kogo głosował),
##    i łysa, zacieniona sylwetka (art/ui/trial/vote_silhouette.png), która zmienia się w zwycięzcę.
## 4. VERDICT: neonowy napis, koło ze skulette obecnych uczniów kręci się i staje na sprawcy;
##    w środku koła jego skulette, nad kołem imię, konfetti z ikonek Monster High.

signal _vote_done(result: int)            # 1 dobry głos, 0 zły, -1 koniec czasu

const VDATA := preload("res://game/data/votes.gd")
const SEAT_ORDER := ["Frankie", "Clawdeen", "Draculaura", "Lagoona", "Cleo", "Ghoulia", "Abbey", "Spectra",
		"Toralei", "Operetta", "Rochelle", "Scarah", "Heath", "Jackson", "Deuce", "Clawd"]
const PATTERN := preload("res://art/ui/whos_left_pattern.png")   # różowe ikonki Monster High na czarnym
const BAND := preload("res://art/ui/free_time/band.png")         # pasy argyle z przeszyciem
const SKUL_PATH := "res://art/ui/skulettes/%s.png"
const SILHOUETTE := preload("res://art/ui/trial/vote_silhouette.png")   # łysa sylwetka bez cech (unisex)
const COFFIN := preload("res://art/ui/icoffin/v2/frame.png")    # ramka iCoffina (600x840, ekran przezroczysty)
## iCoffin leży bokiem (obrót o 90° w prawo, ramka 840x600). Prostokąt 16:9 wpisany w jego ekran
## zaczyna się w (148, 122) i ma 631 px szerokości; tyle razy powiększona ramka trafia ekranem
## dokładnie w obraz 1920x1080.
const COFFIN_K := 1920.0 / 631.0
const COFFIN_AT := Vector2(148, 122)
const COFFIN_HOLE := Rect2(140, 61, 640, 478)   # ekran ramki po obrocie (px ramki)
const COFFIN_START := 0.36                      # skala na początku najazdu
const FLOOR_BLUR := preload("res://art/ui/trial/vote_floor.png")   # rozmyta posadzka sali z oczu Frankie (znad jej mównicy)
const HOT := Color("ff2e8b")
const SOFT := Color("ff8fc8")
const BLUE := Color("5ac7f2")
const NIGHT := Color("1d1024")
const PLUM := Color("2b1435")
const PAPER := Color("fff4fa")
const TILE := 150.0
const GAP := 16.0
const COLS := 4
const GRID_AT := Vector2(120, 200)
const WHEEL_C := Vector2(960, 596)
const R_OUT := 390.0
const R_IN := 262.0

var _vd := {}
var _seats: Array = []            # wszystkie miejsca na siatce
var _alive: Array = []            # kto głosuje i jest na kole
var _vsk := {}                    # kto -> skulette
var _vspr := {}                   # kto -> pełny sprite (ładowany przy pierwszym pokazaniu)
var _vcur := 0                    # wskazane miejsce na siatce
var _vphase := "pick"             # pick / results / verdict / wheel
var _vflip := 0.0                 # 0 twarze, 1 plecki (kafelki obracają się po kolei)
var _vwait := 0.0                 # napis PLEASE WAIT
var _vres := 0.0                  # wjazd ekranu wyników
var _vcount := 0.0                # ile wierszy wyników już widać (0..1)
var _vreveal := 0.0               # sylwetka -> kolor
var _vtally: Array = []           # [kandydat, liczba głosów] w kolejności miejsc
var _vtop := ""                   # osoba z największą liczbą głosów
var _vtop_n := 0
var _vverdict := 0.0
var _vwheel := 0.0
var _vhi := 0                     # podświetlone pole koła (indeks w _alive)
var _vstopped := false
var _vspin := 0                   # ile pól koło już przekręciło (pole _vhi jest zawsze pod wskaźnikiem)
var _vrot := 0.0                  # obrót koła (płynnie goni -_vspin * krok)
var _vland := 0.0                 # błysk po zatrzymaniu koła
var _vconf: Array = []            # konfetti
var _vig: GradientTexture2D       # winieta: ciemne brzegi ekranu
var _vintro := 0.0                # 1 = iCoffin widać (wejście), 0 = już pełny ekran
var _vcoffin: Control              # ramka iCoffina nad całym ekranem głosowania
var _vfloor: TextureRect          # tło wejścia: rozmyta posadzka sali (stoi w miejscu, nie skaluje się)


func _default_time() -> float:
	return 30.0


## Całe głosowanie. Wraca po werdykcie (albo gdy gracz przegrał i wraca do menu).
func play(id: String) -> void:
	_vd = VDATA.VOTES.get(id, {})
	if _vd.is_empty():
		push_warning("Nie ma głosowania '%s' w game/data/votes.gd" % id)
		return
	_build_vote()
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
	_q_total = float(_vd.get("time", _default_time())) * GameState.trial_time_scale()
	_q_left = _q_total
	_state = "busy"
	_vphase = "pick"
	_vflip = 1.0
	_vwait = 0.0
	_vres = 0.0
	_vcount = 0.0
	_vreveal = 0.0
	_vverdict = 0.0
	_vwheel = 0.0
	_vstopped = false
	_vland = 0.0
	_vconf.clear()
	_p = 0.0
	_open = OPEN_TIME
	visible = true
	modulate.a = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mood = _vd.get("music", "")
	if _mood != "":
		Hud.trial_music(_mood)
	await _coffin_intro()
	Sfx.play("question_open")
	var lost := false
	while true:
		await _flip_to(0.0)
		_state = "vote"
		var res: int = await _vote_done
		_state = "busy"
		await _flip_to(1.0)
		var w := create_tween()
		w.tween_property(self, "_vwait", 1.0, 0.25)
		await get_tree().create_timer(1.6).timeout
		if res == 1:
			break
		_q = {"wrong_who": _vd.get("wrong_who", "Ghoulia"), "answers": [{"wrong": _vd.get("wrong", "")}]}
		if _q.answers[0].wrong == "":
			_q.answers[0].erase("wrong")
		if not await _mistake(0 if res == 0 else -1):
			lost = true
			break
		create_tween().tween_property(self, "_vwait", 0.0, 0.2)
		if res == -1:
			_q_left = _q_total                   # koniec czasu: zegar od nowa
	if not lost:
		_hearts.visible = false
		await _show_results()
		await _show_verdict()
		var out := create_tween()
		out.tween_property(self, "_p", 0.0, 0.4)
		await out.finished
	visible = false
	_coffin_reset()
	_state = "off"
	_vconf.clear()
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


## Wejście: iCoffin wjeżdża z dołu z ekranem głosowania, potem najazd na ekran aż do pełnego obrazu.
## Cały ekran głosowania (z sercami i zegarem) jest skalowany wokół środka iCoffina.
func _coffin_intro() -> void:
	if _vcoffin == null:
		_vcoffin = Control.new()
		_vcoffin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_vcoffin.draw.connect(_draw_coffin)
		add_child(_vcoffin)
	move_child(_vcoffin, -1)
	_vcoffin.visible = true
	if _vfloor == null:
		_vfloor = TextureRect.new()
		_vfloor.texture = FLOOR_BLUR
		_vfloor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_vfloor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_vfloor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_vfloor.size = Vector2(1920, 1080)
		get_parent().add_child(_vfloor)
	get_parent().move_child(_vfloor, get_index())
	_vfloor.visible = true
	_vfloor.modulate.a = 0.0
	create_tween().tween_property(_vfloor, "modulate:a", 1.0, 0.25)
	_p = 1.0
	_vintro = 1.0
	var mid := (Vector2(420, 300) - COFFIN_AT) * COFFIN_K    # środek iCoffina w układzie ekranu głosowania
	pivot_offset = mid
	var start := Vector2(960, 540) - mid
	position = start + Vector2(0, 1100)
	scale = Vector2.ONE * COFFIN_START
	rotation = deg_to_rad(-9.0)
	Sfx.play("icoffin_open")
	var t := create_tween().set_parallel()
	t.tween_property(self, "position", start, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "rotation", deg_to_rad(2.0), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await t.finished
	await get_tree().create_timer(0.45).timeout
	var z := create_tween().set_parallel()
	z.tween_property(self, "position", Vector2.ZERO, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	z.tween_property(self, "scale", Vector2.ONE, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	z.tween_property(self, "rotation", 0.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	z.tween_property(self, "_vintro", 0.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	z.tween_property(_vfloor, "modulate:a", 0.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await z.finished
	_coffin_reset()


func _coffin_reset() -> void:
	position = Vector2.ZERO
	scale = Vector2.ONE
	rotation = 0.0
	pivot_offset = Vector2.ZERO
	_vintro = 0.0
	if _vcoffin != null:
		_vcoffin.visible = false
	if _vfloor != null:
		_vfloor.visible = false


## Ramka iCoffina leżącego bokiem, w układzie ekranu głosowania.
func _draw_coffin() -> void:
	var o := (Vector2(840, 0) - COFFIN_AT) * COFFIN_K
	_vcoffin.draw_set_transform(o + Vector2(-14, 22), PI / 2.0, Vector2.ONE * COFFIN_K)   # cień
	_vcoffin.draw_texture(COFFIN, Vector2.ZERO, Color(0, 0, 0, 0.5))
	_vcoffin.draw_set_transform(o, PI / 2.0, Vector2.ONE * COFFIN_K)
	_vcoffin.draw_texture(COFFIN, Vector2.ZERO)
	_vcoffin.draw_set_transform_matrix(Transform2D.IDENTITY)


func _build_vote() -> void:
	var gone := {}
	for who in _vd.get("absent", []):
		gone[who] = true
	for who in GameState.trial_absent:
		if GameState.trial_absent[who]:
			gone[who] = true
	_seats = SEAT_ORDER.duplicate()
	_alive = _seats.filter(func(w): return not gone.has(w))
	_vsk.clear()
	for who in _seats:
		var path := SKUL_PATH % who
		_vsk[who] = load(path) if ResourceLoader.exists(path) else null
	_vcur = _seats.find(_alive[0]) if not _alive.is_empty() else 0
	# kto na kogo
	var culprit: String = _vd.get("culprit", "")
	var stray: Dictionary = _vd.get("stray", {})
	var count := {}
	for who in _alive:
		var to: String = stray.get(who, culprit)
		count[to] = count.get(to, 0) + 1
	_vtally.clear()
	for who in _alive:
		_vtally.append([who, count.get(who, 0)])
	_vtop = culprit
	_vtop_n = 0
	for who in count:
		if count[who] > _vtop_n:
			_vtop = who
			_vtop_n = count[who]


func _flip_to(v: float) -> void:
	if is_equal_approx(_vflip, v):
		return
	Sfx.play("ui_move")
	var tw := create_tween()
	tw.tween_property(self, "_vflip", v, 0.7)
	await tw.finished


## RESULTS: liczba głosów przy każdym uczniu, potem sylwetka z największą liczbą głosów nabiera kolorów.
func _show_results() -> void:
	_vphase = "results"
	var tw := create_tween()
	tw.tween_property(self, "_vres", 1.0, 0.35)
	tw.tween_property(self, "_vcount", 1.0, 1.8)
	Sfx.play("question_open")
	await tw.finished
	await get_tree().create_timer(0.5).timeout
	Sfx.play("trial_vote")
	var rv := create_tween()
	rv.tween_property(self, "_vreveal", 1.0, 0.6)
	await get_tree().create_timer(2.4).timeout
	var out := create_tween()
	out.tween_property(self, "_vres", 0.0, 0.3)
	await out.finished


## VERDICT: neonowy napis, koło kręci się, zwalnia i staje na sprawcy, konfetti.
func _show_verdict() -> void:
	_vphase = "verdict"
	var tw := create_tween()
	tw.tween_property(self, "_vverdict", 1.0, 0.9)
	Sfx.play("question_open")
	await get_tree().create_timer(1.6).timeout
	_vphase = "wheel"
	var wt := create_tween()
	wt.tween_property(self, "_vwheel", 1.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await wt.finished
	var n := _alive.size()
	var target := maxi(_alive.find(_vd.get("culprit", "")), 0)
	_vhi = randi() % n
	_vspin = _vhi
	_vrot = -float(_vspin) * TAU / n
	var steps := 3 * n + posmod(target - _vhi, n)
	for s in steps:
		_vhi = (_vhi + 1) % n
		_vspin += 1
		Sfx.play("question_tick")
		var k := float(s) / float(steps)
		await get_tree().create_timer(lerpf(0.035, 0.45, pow(k, 4.0))).timeout
	_vstopped = true
	Sfx.play("trial_vote")
	create_tween().tween_property(self, "_vland", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.4).timeout
	Sfx.play("anagram_complete")
	_burst_confetti()
	await get_tree().create_timer(3.2).timeout


func _burst_confetti() -> void:
	var cols := [HOT, BLUE, Color.WHITE, SOFT, Color("b06bff")]
	for i in 160:
		var left := i % 2 == 0
		_vconf.append({
			"pos": Vector2(-40.0 if left else 1960.0, randf_range(300, 900)),
			"vel": Vector2(randf_range(500, 1300) * (1.0 if left else -1.0), randf_range(-1100, -300)),
			"rot": randf() * TAU, "vr": randf_range(-8, 8), "kind": randi() % 4,
			"col": cols[randi() % cols.size()], "size": randf_range(14, 30)})


# ---------------------------------------------------------------- siatka

func _selectable(i: int) -> bool:
	return i >= 0 and i < _seats.size() and _alive.has(_seats[i])


func _tile_rect(i: int) -> Rect2:
	return Rect2(GRID_AT + Vector2(i % COLS, i / COLS) * (TILE + GAP), Vector2(TILE, TILE))


func _tile_at(pos: Vector2) -> int:
	for i in _seats.size():
		if _tile_rect(i).has_point(pos):
			return i
	return -1


func _move_vote(d: Vector2i) -> void:
	var rows := int(ceil(_seats.size() / float(COLS)))
	var c := Vector2i(_vcur % COLS, _vcur / COLS)
	for tries in _seats.size():
		c = Vector2i(posmod(c.x + d.x, COLS), posmod(c.y + d.y, rows))
		var i := c.y * COLS + c.x
		if _selectable(i):
			if i != _vcur:
				_vcur = i
				Sfx.play("ui_move")
			return


func _cast() -> void:
	if _state != "vote" or not _selectable(_vcur):
		return
	_state = "busy"
	Sfx.play("question_confirm")
	_vote_done.emit(1 if _seats[_vcur] == _vd.get("culprit", "") else 0)


# ---------------------------------------------------------------- pętla i sterowanie

func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	for c in _vconf:
		c.vel.y += 900.0 * delta
		c.vel.x *= 1.0 - 0.9 * delta
		c.pos += c.vel * delta
		c.rot += c.vr * delta
	_vconf = _vconf.filter(func(c): return c.pos.y < 1200.0)
	if not _alive.is_empty():
		_vrot = lerpf(_vrot, -float(_vspin) * TAU / _alive.size(), minf(delta * 14.0, 1.0))
	if _state == "vote":
		_q_left = maxf(_q_left - delta, 0.0)
		if _q_left <= 5.0 and _q_left > 0.0 and int(ceil(_q_left)) != _tick:
			_tick = int(ceil(_q_left))
			Sfx.play("question_tick")
		if _q_left <= 0.0:
			_state = "busy"
			_vote_done.emit(-1)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _state != "vote":
		super(event)
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_pad = true
	elif event is InputEventKey or event is InputEventMouse:
		_pad = false
	if event is InputEventMouseMotion:
		var i := _tile_at(event.position)
		if _selectable(i) and i != _vcur:
			_vcur = i
			Sfx.play("ui_move")
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _tile_at(event.position)
		if _selectable(i):
			_vcur = i
			_cast()
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT, KEY_A:
				_move_vote(Vector2i(-1, 0))
			KEY_RIGHT, KEY_D:
				_move_vote(Vector2i(1, 0))
			KEY_UP, KEY_W:
				_move_vote(Vector2i(0, -1))
			KEY_DOWN, KEY_S:
				_move_vote(Vector2i(0, 1))
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if not event.echo:
					_cast()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT:
				_move_vote(Vector2i(-1, 0))
			JOY_BUTTON_DPAD_RIGHT:
				_move_vote(Vector2i(1, 0))
			JOY_BUTTON_DPAD_UP:
				_move_vote(Vector2i(0, -1))
			JOY_BUTTON_DPAD_DOWN:
				_move_vote(Vector2i(0, 1))
			JOY_BUTTON_A:
				_cast()


# ---------------------------------------------------------------- rysowanie

func _ready() -> void:
	super()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED     # kafelki z ikonkami
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.25), Color(0, 0, 0, 0.85)])
	_vig = GradientTexture2D.new()
	_vig.gradient = g
	_vig.fill = GradientTexture2D.FILL_RADIAL
	_vig.fill_from = Vector2(0.5, 0.5)
	_vig.fill_to = Vector2(1.05, 1.05)
	_vig.width = 256
	_vig.height = 256


func _draw() -> void:
	if _vd.is_empty() or _p <= 0.01:
		return
	var a := _p
	var t := Time.get_ticks_msec() / 1000.0
	if _vintro > 0.0:
		# przy wejściu: tło na całym ekranie iCoffina (wokół niego rozmyta posadzka, _vfloor)
		var hole := Rect2((COFFIN_HOLE.position - COFFIN_AT) * COFFIN_K, COFFIN_HOLE.size * COFFIN_K)
		draw_rect(hole, NIGHT)
		draw_texture_rect(PATTERN, hole, true, Color(1, 1, 1, 0.55))
	draw_rect(Rect2(0, 0, 1920, 1080), Color(NIGHT, 0.97 * a))
	draw_texture_rect(PATTERN, Rect2(0, 0, 1920, 1080), true, Color(1, 1, 1, 0.55 * a))
	if _vphase == "pick" or _vphase == "results":
		_draw_beams(Vector2(1420, 560), a, t)
	draw_texture_rect(_vig, Rect2(0, 0, 1920, 1080), false, Color(1, 1, 1, a))
	_draw_sparkles(a, t, Rect2(0, 60, 1920, 960))
	if _vphase == "pick":
		_draw_pick(a, t)
	elif _vphase == "results":
		_draw_results(a * _vres, t)
	draw_texture_rect_region(BAND, Rect2(0, 0, 1920, 58), Rect2(0, 0, 1920, 58), Color(1, 1, 1, a))
	draw_texture_rect_region(BAND, Rect2(0, 1022, 1920, 58), Rect2(300, 272, 1920, 58), Color(1, 1, 1, a))
	if _vphase == "verdict" or _vphase == "wheel":
		_draw_verdict(a, t)
	for c in _vconf:
		_draw_confetto(c, a)


func _draw_heading(a: float, text: String, sub: String) -> void:
	_vplate(Rect2(132, 90, 600, 86), Color(0, 0, 0), a * 0.45)          # cień
	_vplate(Rect2(120, 76, 600, 86), HOT, a)
	draw_rect(Rect2(150, 84, 540, 14), Color(1, 1, 1, 0.16 * a))       # połysk
	draw_texture_rect(SKULL, Rect2(60, 72, 112, 112), false, Color(0, 0, 0, 0.45 * a))
	draw_texture_rect(SKULL, Rect2(52, 62, 112, 112), false, Color(1, 1, 1, a))
	_extrude(Fonts.NAME, Vector2(176, 140), text, 58, a, 6)
	if sub != "":
		_vink(Fonts.HAND, Vector2(750, 134), sub, 40, Color(Color("ffd1ea"), a), 10)


func _draw_pick(a: float, t: float) -> void:
	var who: String = _seats[_vcur] if _vcur < _seats.size() else ""
	_draw_stage(who, a, t, 1.0, who.to_upper())
	_draw_heading(a, "VOTING TIME", _vd.get("title", ""))
	var gw := COLS * (TILE + GAP) - GAP
	var rows := int(ceil(_seats.size() / float(COLS)))
	var board := Rect2(GRID_AT - Vector2(26, 26), Vector2(gw, rows * (TILE + GAP) - GAP) + Vector2(52, 52))
	_bevel(board, PLUM, a, 10.0)
	_dash_rect(board.grow(-12), Color(HOT, 0.8 * a))
	for i in _seats.size():
		_draw_tile(i, a, t)
	if _vwait > 0.0:
		var g := GRID_AT + Vector2(COLS * (TILE + GAP) - GAP, COLS * (TILE + GAP) - GAP) * 0.5
		draw_set_transform(g, -0.12, Vector2.ONE)
		var text := "PLEASE WAIT..."
		var w := Fonts.STAMP.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
		var k := _vwait * (0.8 + 0.2 * sin(t * 6.0))
		_vink(Fonts.STAMP, Vector2(-w / 2.0, 34), text, 96, Color(1, 1, 1, k * a), 18)
		draw_set_transform(Vector2.ZERO)
	if _state == "vote" or _vwait <= 0.0:
		_draw_vote_help(a)
		_draw_time(a, t, Vector2(470, 1008))


## Prawa strona: różowy pas ze szwem, wielki sprite i tabliczka z imieniem.
## shown = 0: zamiast postaci łysa, zacieniona sylwetka z "?" (nic nie zdradza), 1: postać w kolorze.
func _draw_stage(who: String, a: float, t: float, shown: float, label: String) -> void:
	var band := PackedVector2Array([Vector2(780, 640), Vector2(1920, 420), Vector2(1920, 700), Vector2(780, 920)])
	var side := PackedVector2Array([band[3], band[2], band[2] + Vector2(0, 34), band[3] + Vector2(0, 34)])
	draw_colored_polygon(_shift(band, Vector2(14, 44)), Color(0, 0, 0, 0.45 * a))   # cień pasa
	draw_colored_polygon(side, Color(Color("8a1050"), a))                         # grubość pasa
	draw_colored_polygon(_vgrow(band, 8), Color(NIGHT, a))
	draw_polygon(band, PackedColorArray([Color(HOT.lightened(0.25), a), Color(HOT, a), Color(HOT.darkened(0.25), a), Color(HOT.darkened(0.1), a)]))
	draw_colored_polygon(PackedVector2Array([band[0], band[1], band[1] + Vector2(0, 22), band[0] + Vector2(0, 22)]), Color(1, 1, 1, 0.18 * a))
	var inner := _vgrow(band, -12)
	inner.append(inner[0])
	for k in inner.size() - 1:
		draw_dashed_line(inner[k], inner[k + 1], Color(1, 1, 1, 0.9 * a), 3, 12)
	draw_set_transform(Vector2(1420, 1012), 0.0, Vector2(1.0, 0.18))           # blask na podłodze
	for g in 4:
		draw_circle(Vector2.ZERO, 300 - g * 60, Color(HOT, 0.10 * a))
	draw_set_transform(Vector2.ZERO)
	var tex := _sprite(who)
	if tex != null and shown > 0.0:
		var hh := 900.0
		var ww := hh * tex.get_width() / float(tex.get_height())
		var rr := Rect2(1420 - ww / 2.0, 1022 - hh + sin(t * 1.6) * 4.0, ww, hh)
		for g in 3:                                    # różowa poświata za postacią
			draw_texture_rect(tex, rr.grow(5 + g * 7), false, Color(HOT, 0.14 * a * shown))
	if tex != null and shown > 0.0:
		var h := 900.0
		var w := h * tex.get_width() / float(tex.get_height())
		var bob := sin(t * 1.6) * 4.0
		draw_texture_rect(tex, Rect2(1420 - w / 2.0 + 10, 1022 - h + 14 + bob, w, h), false, Color(0, 0, 0, 0.35 * a * shown))
		draw_texture_rect(tex, Rect2(1420 - w / 2.0, 1022 - h + bob, w, h), false, Color(1, 1, 1, a * shown))
	if shown < 1.0:                                    # łysa, zacieniona sylwetka (nic nie zdradza)
		var ka := a * (1.0 - shown)
		var h := 880.0
		var w := h * SILHOUETTE.get_width() / float(SILHOUETTE.get_height())
		var r := Rect2(1420 - w / 2.0, 1022 - h + sin(t * 1.6) * 4.0, w, h)
		for g in 3:                                    # różowa poświata dookoła
			draw_texture_rect(SILHOUETTE, r.grow(6 + g * 7), false, Color(HOT, 0.16 * ka))
		draw_texture_rect(SILHOUETTE, r.grow(3), false, Color(SOFT, ka))
		draw_texture_rect(SILHOUETTE, r, false, Color(Color("0d0610"), ka))
		var qw := Fonts.STAMP.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, 200).x
		_vink(Fonts.STAMP, Vector2(1420 - qw / 2.0, r.position.y + 330), "?", 200, Color(HOT, ka), 14)
	if label != "":
		var fs := 76
		var lw := Fonts.NAME.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_set_transform(Vector2(860, 880), -0.19, Vector2.ONE)
		_vplate(Rect2(-18, -70, lw + 60, 110), Color(0, 0, 0), a * 0.45)
		_vplate(Rect2(-30, -86, lw + 60, 110), NIGHT, a)
		draw_rect(Rect2(-6, -78, lw + 12, 12), Color(1, 1, 1, 0.1 * a))
		_extrude(Fonts.NAME, Vector2(0, -2), label, fs, a, 5)
		draw_set_transform(Vector2.ZERO)


func _draw_tile(i: int, a: float, t: float) -> void:
	var r := _tile_rect(i)
	var f := clampf(_vflip * 1.9 - (i % COLS + i / COLS) * 0.12, 0.0, 1.0)
	var sx := absf(cos(f * PI))
	var back := f > 0.5
	var c := r.get_center()
	draw_set_transform(c, 0.0, Vector2(maxf(sx, 0.02), 1.0))
	var rr := Rect2(-r.size / 2.0, r.size)
	var who: String = _seats[i]
	var gone := not _alive.has(who)
	var sel := i == _vcur and not back and _state == "vote"
	draw_rect(Rect2(rr.position + Vector2(8, 12), rr.size).grow(6), Color(0, 0, 0, 0.45 * a))
	draw_rect(rr.grow(6), Color(NIGHT, a))
	if back:
		_bevel(rr, HOT, a, 7.0, false)
		_dash_rect(rr.grow(-10), Color(1, 1, 1, 0.9 * a))
		draw_texture_rect(SKULL, Rect2(-46, -46, 92, 92), false, Color(1, 1, 1, a))
	else:
		var fills := [HOT, BLUE, PLUM]
		var fill: Color = fills[(i % COLS + i / COLS) % 3]
		if gone:
			fill = fill.lerp(NIGHT, 0.7)
		_bevel(rr, fill, a, 7.0, false)
		_dash_rect(rr.grow(-12), Color(1, 1, 1, (0.35 if gone else 0.85) * a))
		var tex: Texture2D = _vsk.get(who)
		if tex != null:
			var s := 118.0 * (1.08 if sel else 1.0)
			var lift := -10.0 if sel else -4.0
			var tint := Color(0.45, 0.4, 0.5, a) if gone else Color(1, 1, 1, a)
			draw_texture_rect(tex, Rect2(-s / 2.0 + 5, -s / 2.0 + lift + 9, s, s), false, Color(0, 0, 0, 0.4 * a))
			draw_texture_rect(tex, Rect2(-s / 2.0, -s / 2.0 + lift, s, s), false, tint)
		draw_colored_polygon(PackedVector2Array([rr.position, Vector2(rr.end.x, rr.position.y),
				Vector2(rr.end.x, rr.position.y + 34), Vector2(rr.position.x, rr.position.y + 58)]), Color(1, 1, 1, 0.13 * a))
		if gone:                                           # przekreślone szwem
			for d in [[Vector2(-52, -52), Vector2(52, 52)], [Vector2(52, -52), Vector2(-52, 52)]]:
				draw_line(d[0], d[1], Color(NIGHT, a), 12.0)
				draw_dashed_line(d[0], d[1], Color(SOFT, a), 4.0, 10.0)
	draw_set_transform(Vector2.ZERO)
	if sel:
		var p := 0.6 + 0.4 * sin(t * 7.0)
		draw_rect(r.grow(10), Color(HOT, p * a), false, 6.0)
		draw_rect(r.grow(3), Color(1, 1, 1, a), false, 5.0)


func _draw_vote_help(a: float) -> void:
	if _pad:
		_hint_key(Vector2(120, 880), "D-PAD", "Choose")
		_hint_key(Vector2(120, 930), "A", "Vote")
	else:
		_hint_key(Vector2(120, 880), "MOUSE", "Choose")
		_hint_key(Vector2(120, 930), "CLICK", "Vote")


## RESULTS: liczba głosów przy każdym uczniu (dwie kolumny), po prawej sylwetka, która się odsłania.
func _draw_results(a: float, t: float) -> void:
	if a <= 0.01:
		return
	var label := _vtop.to_upper() if _vreveal > 0.5 else "?????"
	_draw_stage(_vtop, a, t, _vreveal, label)
	_draw_heading(a, "RESULTS", "")
	var votes := "%d VOTE%s" % [_vtop_n, "" if _vtop_n == 1 else "S"]
	var vw := Fonts.STAMP.get_string_size(votes, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
	_vplate(Rect2(1500 - vw / 2.0 - 30, 112, vw + 60, 84), PLUM, a * _vreveal)
	_vink(Fonts.STAMP, Vector2(1500 - vw / 2.0, 176), votes, 64, Color(1, 1, 1, a * _vreveal), 10)
	var rows := int(ceil(_vtally.size() / 2.0))
	var shown := _vcount * _vtally.size()
	for i in _vtally.size():
		var k := clampf(shown - i, 0.0, 1.0)
		if k <= 0.0:
			continue
		var col := i / rows
		var row := i % rows
		var at := Vector2(120 + col * 340 + (1.0 - k) * -40.0, 204 + row * 96)
		var r := Rect2(at, Vector2(320, 82))
		draw_rect(Rect2(r.position + Vector2(6, 8), r.size).grow(4), Color(0, 0, 0, 0.4 * a * k))
		draw_rect(r.grow(4), Color(NIGHT, a * k))
		_bevel(r, Color("5a1a48") if _vtally[i][1] > 0 else PLUM, a * k, 5.0, false)
		draw_dashed_line(r.position + Vector2(8, 8), Vector2(r.end.x - 8, r.position.y + 8), Color(HOT, 0.8 * a * k), 2.0, 8.0)
		var who: String = _vtally[i][0]
		var n: int = _vtally[i][1]
		var shown_n := int(round(n * clampf(_vcount * 1.3 - 0.3, 0.0, 1.0)))
		_vskul(who, at + Vector2(44, 41), 66, a * k)
		_vink(Fonts.BOLD, at + Vector2(84, 40), who, 24, Color(1, 1, 1, a * k), 6)
		for h in mini(shown_n, 10):                    # serduszka-licznik
			draw_colored_polygon(_shift(_heart(16), at + Vector2(94 + h * 18, 62)), Color(HOT, a * k))
		var num := str(shown_n)
		var nw := Fonts.STAMP.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
		_vink(Fonts.STAMP, at + Vector2(306 - nw, 60), num, 46, Color(Color.WHITE if n > 0 else Color(1, 1, 1, 0.4), a * k), 8)


## VERDICT i koło.
func _draw_verdict(a: float, t: float) -> void:
	var k := _vverdict
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.04, 0.0, 0.06, 0.92 * k * a))
	_draw_floor(a * k, t)
	_draw_sparkles(a * k, t, Rect2(0, 0, 1920, 760))
	if _vwheel > 0.0:
		for side in [-1.0, 1.0]:                           # reflektory z dołu, kołyszą się
			var ang: float = -PI / 2.0 + side * (0.42 + 0.12 * sin(t * 0.9 + side))
			_cone(Vector2(960 + side * 820, 1080), ang, 1500.0, 0.2, Color(SOFT, 0.16 * a * _vwheel))
	var flick := 1.0 if k >= 1.0 else (1.0 if fmod(t * 17.0, 1.0) > 0.35 else 0.35)
	var top := Vector2(960, 132)
	var mid := Vector2(960, 560)
	var center := mid.lerp(top, _vwheel)
	var size := lerpf(190.0, 104.0, _vwheel)
	if _vwheel > 0.0:
		_draw_wheel(a * minf(_vwheel * 1.5, 1.0), t, 0.55 + 0.35 * _vwheel)
	if _vstopped:
		var name: String = String(_vd.get("culprit", "")).to_upper()
		_neon(name, top, 104.0 * (1.0 + 0.25 * (1.0 - _vland)), a * _vland, t)
	else:
		_neon("VERDICT", center, size, a * k * flick, t)


func _draw_wheel(a: float, t: float, s: float) -> void:
	var n := _alive.size()
	if n == 0:
		return
	draw_set_transform(WHEEL_C, 0.0, Vector2(s, s))
	_draw_pedestal(a, t)
	draw_circle(Vector2(18, 40), R_OUT + 34, Color(0, 0, 0, 0.5 * a))           # cień koła
	draw_circle(Vector2(0, 30), R_OUT + 30, Color(Color("5a0a33"), a))            # grubość obręczy
	draw_circle(Vector2(0, 18), R_OUT + 30, Color(Color("8a1050"), a))
	draw_arc(Vector2.ZERO, R_OUT + 40, 0, TAU, 128, Color(HOT, 0.22 * a), 34.0)
	draw_circle(Vector2.ZERO, R_OUT + 30, Color(NIGHT, a))
	draw_circle(Vector2.ZERO, R_OUT + 22, Color(HOT, a))
	for b in 36:                                           # żarówki dookoła
		var ang := TAU * b / 36.0
		var lit := (b + int(t * 6.0)) % 2 == 0 or _vstopped and int(t * 8.0) % 2 == 0
		draw_circle(Vector2.from_angle(ang) * (R_OUT + 13), 6.5, Color(Color.WHITE if lit else SOFT, a))
	var step := TAU / n
	var fills := [HOT, BLUE, PLUM]
	for i in n:
		var a0 := -PI / 2.0 + (i - 0.5) * step + _vrot
		var pts := PackedVector2Array()
		for q in 9:
			pts.append(Vector2.from_angle(a0 + step * q / 8.0) * R_OUT)
		for q in 9:
			pts.append(Vector2.from_angle(a0 + step * (8 - q) / 8.0) * R_IN)
		var fill: Color = fills[i % 3]
		if _vstopped and i != _vhi:
			fill = fill.lerp(NIGHT, 0.75)
		draw_colored_polygon(pts, Color(fill, a))
		if i == _vhi:
			var glow := 0.55 + 0.35 * sin(t * (10.0 if _vstopped else 30.0))
			draw_colored_polygon(pts, Color(1, 1, 1, glow * a))
	for i in n:                                            # szwy między polami
		var ang := -PI / 2.0 + (i - 0.5) * step + _vrot
		draw_line(Vector2.from_angle(ang) * R_IN, Vector2.from_angle(ang) * R_OUT, Color(NIGHT, a), 6.0)
		draw_dashed_line(Vector2.from_angle(ang) * (R_IN + 6), Vector2.from_angle(ang) * (R_OUT - 6), Color(1, 1, 1, 0.8 * a), 2.0, 8.0)
	for i in n:
		var ang := -PI / 2.0 + i * step + _vrot
		var dim := 0.4 if (_vstopped and i != _vhi) else 1.0
		var big := 1.0 + (0.25 * _vland if (_vstopped and i == _vhi) else 0.0)
		_vskul(_alive[i], Vector2.from_angle(ang) * (R_OUT + R_IN) * 0.5, 96.0 * big, a * dim, true)
	draw_arc(Vector2.ZERO, R_IN, 0, TAU, 96, Color(NIGHT, a), 10.0)
	draw_circle(Vector2.ZERO, R_IN - 4, Color(NIGHT, a))
	draw_circle(Vector2.ZERO, R_IN - 14, Color(PLUM, a))
	draw_circle(Vector2(0, -20), R_IN - 40, Color(Color("3a1a48"), a))           # wypukły środek
	draw_circle(Vector2(0, 12), R_IN - 60, Color(PLUM.darkened(0.2), a))
	for q in 60:                                           # przeszycie środka
		if q % 2 == 0:
			draw_arc(Vector2.ZERO, R_IN - 26, TAU * q / 60.0, TAU * (q + 1) / 60.0, 4, Color(SOFT, 0.8 * a), 3.0)
	if _vstopped:
		var pulse := 1.0 + 0.04 * sin(t * 6.0)
		for g in 3:
			draw_circle(Vector2.ZERO, (150 + g * 18) * pulse, Color(HOT, 0.12 * a * _vland))
		var tex: Texture2D = _vsk.get(_vd.get("culprit", ""))
		if tex != null:
			var sz := 300.0 * _vland * pulse
			draw_texture_rect(tex, Rect2(-sz / 2.0, -sz / 2.0, sz, sz), false, Color(1, 1, 1, a))
	else:
		var pulse := 0.75 + 0.25 * sin(t * 4.0)
		for g in 3:
			var sz := 300.0 + g * 26.0
			draw_texture_rect(SKULL, Rect2(-sz / 2.0, -sz / 2.0, sz, sz), false, Color(HOT, 0.12 * pulse * a))
		draw_texture_rect(SKULL, Rect2(-140, -140, 280, 280), false, Color(SOFT, pulse * a))
	draw_arc(Vector2.ZERO, R_OUT - 20, PI * 1.12, PI * 1.72, 48, Color(1, 1, 1, 0.22 * a), 26.0)   # połysk szkła
	draw_arc(Vector2.ZERO, R_OUT - 58, PI * 1.18, PI * 1.5, 32, Color(1, 1, 1, 0.12 * a), 12.0)
	var tip := Vector2(0, -R_OUT + 18)                     # wskaźnik u góry
	var arrow := PackedVector2Array([tip, tip + Vector2(-38, -70), tip + Vector2(38, -70)])
	draw_colored_polygon(_shift(arrow, Vector2(6, 10)), Color(0, 0, 0, 0.5 * a))
	draw_colored_polygon(_vgrow(arrow, 7), Color(NIGHT, a))
	draw_polygon(arrow, PackedColorArray([Color(HOT.darkened(0.3), a), Color(SOFT, a), Color(HOT, a)]))
	draw_circle(tip + Vector2(0, -52), 10, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)


## Neonowy napis: różowa poświata w kilku warstwach i jasny środek.
func _neon(text: String, center: Vector2, size: float, a: float, t: float) -> void:
	if a <= 0.01 or text == "":
		return
	var fs := int(size)
	var w := Fonts.STAMP.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := center + Vector2(-w / 2.0, size * 0.36)
	var box := Rect2(at + Vector2(-50, -size * 0.95), Vector2(w + 100, size * 1.25))
	draw_rect(box.grow(4), Color(0.05, 0.0, 0.08, 0.85 * a))                      # tabliczka pod neonem
	for g in [[26.0, 0.12], [14.0, 0.25], [6.0, 1.0]]:                              # rurka dookoła
		draw_rect(box, Color(HOT if g[1] < 1.0 else SOFT, g[1] * a), false, g[0])
	for d in range(10, 0, -1):                                                     # trójwymiarowe litery
		draw_string(Fonts.STAMP, at + Vector2(d * 0.8, d * 1.4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Color("4a0628").lerp(Color("8a1050"), 1.0 - d / 10.0), a))
	for g in [52, 34, 20]:
		draw_string_outline(Fonts.STAMP, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, g, Color(HOT, 0.14 * a))
	draw_string_outline(Fonts.STAMP, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color(HOT, a))
	draw_string_outline(Fonts.STAMP, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(SOFT, a))
	draw_string(Fonts.STAMP, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Color("fff0f8"), a))


func _draw_confetto(c: Dictionary, a: float) -> void:
	draw_set_transform(c.pos, c.rot, Vector2.ONE)
	var s: float = c.size
	var col := Color(c.col, a)
	match c.kind:
		0:
			draw_rect(Rect2(-s / 2.0, -s / 4.0, s, s / 2.0), col)
		1:
			draw_colored_polygon(_heart(s), col)
		2:
			draw_colored_polygon(_star5(s), col)
		_:
			draw_circle(Vector2.ZERO, s * 0.35, col)
	draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- pomocnicze

func _sprite(who: String) -> Texture2D:
	if who == "":
		return null
	if _vspr.has(who):
		return _vspr[who]
	var tex: Texture2D = null
	var ch: DialogicCharacter = DialogicResourceUtil.get_character_resource(who)
	if ch != null:
		var path := str(ch.portraits.get(ch.default_portrait, {}).get("export_overrides", {}).get("image", ""))
		path = path.trim_prefix("\"").trim_suffix("\"").replace("/sprites_half/", "/sprites/")
		if ResourceLoader.exists(path):
			tex = load(path)
	_vspr[who] = tex
	return tex


func _vskul(who: String, at: Vector2, s: float, a: float, bare := false) -> void:
	if not bare:
		draw_circle(at, s * 0.5, Color(NIGHT, a))
		draw_circle(at, s * 0.5 - 4, Color(PAPER, a))
	var tex: Texture2D = _vsk.get(who)
	if tex != null:
		var k := s * (0.9 if not bare else 1.0)
		draw_texture_rect(tex, Rect2(at - Vector2(k, k) * 0.5, Vector2(k, k)), false, Color(1, 1, 1, a))


func _dash_rect(r: Rect2, col: Color) -> void:
	var p := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for k in 4:
		draw_dashed_line(p[k], p[k + 1], col, 3.0, 10.0)


func _heart(s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for q in 24:
		var u := TAU * q / 24.0
		pts.append(Vector2(16.0 * pow(sin(u), 3), -(13.0 * cos(u) - 5.0 * cos(2 * u) - 2.0 * cos(3 * u) - cos(4 * u))) * s / 32.0)
	return pts


## Wypukły prostokąt: jaśniejsza górna i lewa krawędź, ciemniejsza dolna i prawa, połysk u góry.
func _bevel(r: Rect2, fill: Color, a: float, e: float, shadow := true) -> void:
	if shadow:
		draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.45 * a))
		draw_rect(r.grow(5), Color(NIGHT, a))
	draw_rect(r, Color(fill, a))
	var tl := Color(fill.lightened(0.35), a)
	var br := Color(fill.darkened(0.45), a)
	draw_colored_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x - e, r.position.y + e),
			r.position + Vector2(e, e), Vector2(r.position.x + e, r.end.y - e), Vector2(r.position.x, r.end.y)]), tl)
	draw_colored_polygon(PackedVector2Array([r.end, Vector2(r.position.x, r.end.y), Vector2(r.position.x + e, r.end.y - e),
			r.end - Vector2(e, e), Vector2(r.end.x - e, r.position.y + e), Vector2(r.end.x, r.position.y)]), br)


## Snop światła z punktu w danym kierunku (miękki trójkąt z gradientem).
func _cone(from: Vector2, ang: float, length: float, spread: float, col: Color) -> void:
	var tip := from
	var l := from + Vector2.from_angle(ang - spread) * length
	var r := from + Vector2.from_angle(ang + spread) * length
	draw_polygon(PackedVector2Array([tip, l, r]), PackedColorArray([col, Color(col, 0.0), Color(col, 0.0)]))


## Dwa reflektory z góry na postać po prawej.
func _draw_beams(at: Vector2, a: float, t: float) -> void:
	for side in [-1.0, 1.0]:
		var from: Vector2 = Vector2(at.x + side * 380, -40)
		var ang: float = (at - from).angle() + 0.05 * sin(t * 0.8 + side)
		_cone(from, ang, 1300.0, 0.17, Color(SOFT, 0.13 * a))


## Migające iskierki (gwiazdki z czterema ramionami).
func _draw_sparkles(a: float, t: float, area: Rect2) -> void:
	for i in 34:
		var hx := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var hy := fposmod(sin(i * 78.233) * 12345.678, 1.0)
		var p := area.position + Vector2(hx, hy) * area.size + Vector2(0, -fposmod(t * (12.0 + i % 5 * 4.0), 60.0))
		var k := maxf(sin(t * (1.5 + (i % 7) * 0.4) + i), 0.0)
		if k <= 0.05:
			continue
		var s := (6.0 + (i % 4) * 3.0) * k
		var col := Color(Color.WHITE if i % 3 == 0 else SOFT, 0.8 * k * a)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 2), p + Vector2(s * 0.35, 0), p + Vector2(0, s * 2), p + Vector2(-s * 0.35, 0)]), col)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-s * 2, 0), p + Vector2(0, s * 0.35), p + Vector2(s * 2, 0), p + Vector2(0, -s * 0.35)]), col)


## Różowo-czarna szachownica w perspektywie pod kołem (jak podłoga sali gier).
func _draw_floor(a: float, t: float) -> void:
	var horizon := 700.0
	var cols := 14
	for j in 9:
		var d0 := 1.0 + j * 0.9
		var d1 := d0 + 0.9
		var y0 := horizon + 380.0 / d1
		var y1 := horizon + 380.0 / d0
		if y0 > 1080.0:
			continue
		for i in range(-cols, cols):
			var x00 := 960.0 + i * 260.0 / d1
			var x01 := 960.0 + (i + 1) * 260.0 / d1
			var x10 := 960.0 + i * 260.0 / d0
			var x11 := 960.0 + (i + 1) * 260.0 / d0
			var dark := (i + j) % 2 == 0
			var col := Color(HOT.darkened(0.35) if dark else Color("150a1c"))
			var fade := clampf(1.0 - j / 9.0, 0.0, 1.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x00, y0), Vector2(x01, y0), Vector2(x11, y1), Vector2(x10, y1)]), Color(col, a * fade))
	draw_rect(Rect2(0, horizon - 4, 1920, 120), Color(0.04, 0.0, 0.06, 0.6 * a))


## Podstawa pod kołem (w układzie koła): różowa skrzynka ze szwem i żarówkami.
func _draw_pedestal(a: float, t: float) -> void:
	var top := R_OUT - 30.0
	var front := PackedVector2Array([Vector2(-250, top), Vector2(250, top), Vector2(330, top + 150), Vector2(-330, top + 150)])
	draw_colored_polygon(_shift(front, Vector2(16, 20)), Color(0, 0, 0, 0.45 * a))
	draw_colored_polygon(_vgrow(front, 7), Color(NIGHT, a))
	draw_polygon(front, PackedColorArray([Color(HOT, a), Color(HOT, a), Color(HOT.darkened(0.45), a), Color(HOT.darkened(0.45), a)]))
	var inner := _vgrow(front, -14)
	inner.append(inner[0])
	for k in inner.size() - 1:
		draw_dashed_line(inner[k], inner[k + 1], Color(1, 1, 1, 0.85 * a), 3, 12)
	for b in 9:
		var x := -240.0 + b * 60.0
		var lit := (b + int(t * 5.0)) % 2 == 0
		draw_circle(Vector2(x * 1.18, top + 118), 8, Color(Color.WHITE if lit else SOFT, a))


## Napis z grubością: kilka ciemniejszych warstw przesuniętych w dół, na wierzchu biały.
func _extrude(font: Font, at: Vector2, text: String, fs: int, a: float, depth: int) -> void:
	for d in range(depth, 0, -1):
		draw_string_outline(font, at + Vector2(d * 0.6, d), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(NIGHT, a))
		draw_string(font, at + Vector2(d * 0.6, d), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Color("8a1050"), a))
	_vink(font, at, text, fs, Color(1, 1, 1, a), 12)


func _shift(pts: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + d)
	return out


func _star5(s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for q in 10:
		pts.append(Vector2.from_angle(-PI / 2.0 + PI * q / 5.0) * (s * 0.5 if q % 2 == 0 else s * 0.22))
	return pts


func _vplate(r: Rect2, fill: Color, a: float) -> void:
	var cut := r.size.y * 0.32
	draw_colored_polygon(_vhex(r.grow(6), cut + 3), Color(NIGHT, a))
	draw_colored_polygon(_vhex(r, cut), Color(fill, a))
	var inner := _vhex(r.grow(-9), maxf(cut - 4, 2))
	inner.append(inner[0])
	for k in inner.size() - 1:
		draw_dashed_line(inner[k], inner[k + 1], Color(1, 1, 1, 0.9 * a), 3, 12)


func _vhex(r: Rect2, cut: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(cut, 0), Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.get_center().y),
			Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x + cut, r.end.y), Vector2(r.position.x, r.get_center().y)])


func _vink(font: Font, at: Vector2, text: String, fs: int, col: Color, outline := 12) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, Color(NIGHT, col.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _vgrow(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var g := Geometry2D.offset_polygon(pts, d)
	return g[0] if not g.is_empty() else pts
