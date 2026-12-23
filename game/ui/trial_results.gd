extends Control
## TRIAL RESULTS: koniec rozprawy (jak w Danganronpie V3), w stylu Monster High.
## Start: sygnał "results <nr>" (Hud.trial_results). Dialog czeka, aż gracz przejdzie dalej.
##
## 1. Na czarnym tle z różowymi ikonkami wjeżdża neonowy napis RESULTS.
## 2. Po lewej lista części rozprawy (debaty, pytania, anagram, WHO STOOD WHERE?, walka, komiks, głosowanie):
##    numer, kolorowa plakietka, wynik nabijany od zera i ocena w laurowym wianku z czaszką (S/A/B/C).
##    Pod listą: MISS (-200 za każdy stracony kawałek serca) i RETRY (ile razy grano od nowa po GAME OVER; PERFECT, gdy ani razu).
## 3. Po prawej wjeżdża Report Card na różowym papierze ze szwem: numer rozprawy, podpis Frankie,
##    Final Score i Skull Coins; na końcu na kartkę spada wielka pieczątka z oceną.
## 4. Enter / klik / A: dalej. Monety dostaje się tu (GameState.trial_reward).
## Wyniki części liczy GameState (trial_seg_begin / trial_seg_score) z serc i czasu.

signal _closed

const PATTERN := preload("res://art/ui/whos_left_pattern.png")
const BAND := preload("res://art/ui/free_time/band.png")
const SKULETTE := preload("res://art/ui/present_machine/skulette.png")   # czaszka Monster High z kokardą
const HOT := Color("ff2e8b")
const SOFT := Color("ff8fc8")
const BLUE := Color("5ac7f2")
const NIGHT := Color("1d1024")
const PLUM := Color("2b1435")
const PAPER := Color("fff1f7")
const GOLD := Color("ffd166")
const ORD := ["1st", "2nd", "3rd", "4th", "5th", "6th"]
## rodzaj części -> [napis na plakietce, kolor]
const KINDS := {
	"debate": ["DEBATE", Color("ff2e8b")],
	"question": ["QUESTION", Color("39d6ff")],
	"evidence": ["EVIDENCE", Color("ffd23f")],
	"spot": ["SPOT IT", Color("7ce0a3")],
	"anagram": ["ANAGRAM", Color("b77cff")],
	"where": ["WHO STOOD", Color("ff9a3c")],
	"fight": ["SHOWDOWN", Color("ff4a4a")],
	"closing": ["CLOSING", Color("ff6fd8")],
	"vote": ["VOTE", Color("9fe7ff")],
}
const LIST := Rect2(110, 190, 880, 660)
const ROW := 76.0
const MAX_ROWS := 8

var _running := false
var _t := 0.0
var _case := 1
var _rows: Array = []          # [rodzaj, wynik, ocena]
var _total := 0
var _rank := "A"
var _hits := 0
var _retries := 0
var _coins := 0
var _scroll := 0.0
var _done := false


func is_running() -> bool:
	return _running


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func play(case_no: int) -> void:
	_case = case_no
	_rows.clear()
	var sum := 0
	for seg in GameState.trial_log:
		if int(seg.hits1) < 0:
			continue
		var sc: int = GameState.trial_seg_score(seg)
		_rows.append([str(seg.kind), sc, GameState.trial_rank(sc)])
		sum += sc
	_hits = GameState.trial_hits
	_retries = GameState.trial_retries
	_total = maxi(sum - _hits * 200, 0)
	_rank = GameState.trial_rank(int(float(sum) / maxf(_rows.size(), 1))) if not _rows.is_empty() else "A"
	if _hits == 0 and not _rows.is_empty():
		_rank = "S"
	_coins = GameState.trial_coins_preview()
	_t = 0.0
	_scroll = 0.0
	_done = false
	_running = true
	visible = true
	Sfx.play("question_open")
	await _closed
	GameState.trial_reward()        # monety (pokazuje komunikat) i świeży stan rozprawy
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	await tw.finished
	visible = false
	modulate.a = 1.0
	_running = false


## Chwile animacji (s od startu)
func _t_list() -> float: return 1.5
func _t_row(i: int) -> float: return _t_list() + 0.35 + i * 0.28
func _t_card() -> float: return _t_row(_rows.size()) + 0.3
func _t_stamp() -> float: return _t_card() + 1.3


func _process(delta: float) -> void:
	if not _running:
		return
	var before := _t
	_t += delta
	for i in _rows.size():
		if before < _t_row(i) and _t >= _t_row(i):
			Sfx.play("question_tick")
	if before < _t_card() and _t >= _t_card():
		Sfx.play("page_flip")
	if before < _t_stamp() and _t >= _t_stamp():
		Sfx.play("trial_vote")
		_done = true
	# lista przewija się, gdy części jest więcej niż mieści się na ekranie
	var shown := 0
	for i in _rows.size():
		if _t >= _t_row(i):
			shown = i + 1
	_scroll = lerpf(_scroll, maxf(shown - MAX_ROWS, 0), minf(delta * 8.0, 1.0))
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not _running:
		return
	var go: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event.is_action_pressed("ui_accept"))
	if not go:
		if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if _done:
		_done = false
		_running = false
		Sfx.play("question_confirm")
		_closed.emit()
	else:
		_t = _t_stamp()            # pomiń animację
		_done = true
		Sfx.play("trial_vote")


func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


func _draw() -> void:
	if not _running and not visible:
		return
	var vr := Rect2(Vector2.ZERO, Vector2(1920, 1080))
	draw_rect(vr, Color("0d0612"))
	draw_texture_rect(PATTERN, vr, true, Color(1, 1, 1, 0.35))
	draw_rect(vr, Color(NIGHT, 0.45))
	if _t < _t_list() + 0.2:
		_draw_title(_t)
	var k := _ease((_t - _t_list()) / 0.45)
	if k <= 0.0:
		return
	_draw_header(k)
	_draw_list(k)
	_draw_card()
	if _done:
		var a := 0.55 + 0.45 * sin(_t * 4.0)
		_ink(Fonts.BOLD, Vector2(1580, 1040), "Next  ▸", 34, Color(1, 1, 1, a), 8)


## 1. neonowy napis RESULTS
func _draw_title(t: float) -> void:
	var a := clampf(t / 0.25, 0.0, 1.0) * clampf((_t_list() + 0.2 - t) / 0.3, 0.0, 1.0)
	var slide := (1.0 - _ease(t / 0.45)) * 900.0
	var fs := 220
	var text := "RESULTS"
	var w := Fonts.STAMP.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := Vector2(960 - w / 2.0 + slide, 620)
	draw_rect(Rect2(0, 400, 1920, 290), Color(HOT, 0.18 * a))
	draw_texture_rect(BAND, Rect2(0, 380, 1920, 26), true, Color(1, 1, 1, a))
	draw_texture_rect(BAND, Rect2(0, 684, 1920, 26), true, Color(1, 1, 1, a))
	for g in [28, 18, 10]:
		draw_string_outline(Fonts.STAMP, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, g, Color(HOT, 0.16 * a))
	draw_string_outline(Fonts.STAMP, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(HOT, a))
	draw_string(Fonts.STAMP, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.93, 0.97, a))


func _draw_header(k: float) -> void:
	var y := -120.0 * (1.0 - k)
	draw_rect(Rect2(0, 40 + y, 1920, 104), Color(PLUM, 0.92))
	draw_texture_rect(BAND, Rect2(0, 140 + y, 1920, 16), true)
	draw_line(Vector2(0, 40 + y), Vector2(1920, 40 + y), HOT, 4)
	_extrude(Fonts.NAME, Vector2(110, 122 + y), "CASE %d" % _case, 70, 6)
	_ink(Fonts.HAND, Vector2(1480, 116 + y), "Class Trial Results", 46, Color("ffd1ea"), 10)


## 2. lista części rozprawy
func _draw_list(k: float) -> void:
	var x := LIST.position.x - 900.0 * (1.0 - k)
	var box := Rect2(x, LIST.position.y, LIST.size.x, MAX_ROWS * ROW + 24)
	_panel(box)
	if _rows.is_empty():
		_ink(Fonts.BOLD, box.position + Vector2(40, 90), "No trial parts recorded.", 36, Color(1, 1, 1, 0.8), 8)
	for i in _rows.size():
		var e := _ease((_t - _t_row(i)) / 0.3)
		if e <= 0.0:
			continue
		var y := box.position.y + 12 + (i - _scroll) * ROW
		if y < box.position.y + 2 or y > box.end.y - ROW + 4:
			continue
		var r := Rect2(box.position.x + 14 + (1.0 - e) * 120.0, y, box.size.x - 28, ROW - 8)
		var row: Array = _rows[i]
		var kind: Array = KINDS.get(row[0], [str(row[0]).to_upper(), SOFT])
		draw_rect(r, Color(Color("1a0c22") if i % 2 == 0 else Color("24112f"), e))
		draw_rect(Rect2(r.position, Vector2(64, r.size.y)), Color(kind[1], 0.85 * e))
		_ink(Fonts.HEADER, r.position + Vector2(10, 52), "%02d" % (i + 1), 44, Color(NIGHT, e), 0)
		_pill(Rect2(r.position + Vector2(84, 12), Vector2(210, r.size.y - 24)), kind[0], kind[1], e)
		var shown := int(row[1] * _ease((_t - _t_row(i)) / 0.7))
		var txt := str(shown)
		var tw := Fonts.HEADER.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x
		_ink(Fonts.HEADER, Vector2(r.end.x - 170 - tw, r.position.y + 54), txt, 58, Color(GOLD, e), 8)
		_wreath(Vector2(r.end.x - 70, r.position.y + r.size.y / 2.0), 30.0, row[2], e)
	# MISS / Retry (jak w Danganronpie)
	var mb := Rect2(x, box.end.y + 22, LIST.size.x, 130)
	_panel(mb)
	var ma := _ease((_t - _t_row(_rows.size())) / 0.4)
	_ink(Fonts.STAMP, mb.position + Vector2(40, 58), "MISS", 46, Color(SOFT, ma), 8)
	var pen := "-%d" % (_hits * 200) if _hits > 0 else "0"
	var pw := Fonts.HEADER.get_string_size(pen, HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x
	_ink(Fonts.HEADER, Vector2(mb.end.x - 50 - pw, mb.position.y + 58), pen, 56, Color(1, 1, 1, ma), 8)
	_ink(Fonts.STAMP, mb.position + Vector2(40, 112), "RETRY", 40, Color(SOFT, ma), 8)
	var tail := "PERFECT" if _retries == 0 else str(_retries)
	var tw2 := Fonts.STAMP.get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
	_ink(Fonts.STAMP, Vector2(mb.end.x - 50 - tw2, mb.position.y + 114), tail, 50, Color(GOLD if _retries == 0 else Color.WHITE, ma), 10)


## 3. Report Card
func _draw_card() -> void:
	var e := _ease((_t - _t_card()) / 0.6)
	if e <= 0.0:
		return
	var c := Vector2(1440 + (1.0 - e) * 700.0, 560)
	var ang := deg_to_rad(4.0 - 10.0 * (1.0 - e))
	draw_set_transform(c, ang, Vector2.ONE)
	var r := Rect2(-370, -400, 740, 820)
	draw_rect(Rect2(r.position + Vector2(16, 22), r.size), Color(0, 0, 0, 0.45))
	draw_rect(r, PAPER)
	draw_rect(r.grow(-26), Color("ffd9ea"), false, 4)
	_stitch(r.grow(-40))
	# czaszka Monster High na górze
	_skull(Vector2(0, -318), 34.0, HOT)
	_center(Fonts.FANCY, Vector2(0, -210), "Report Card", 84, NIGHT)
	_center(Fonts.FASHION, Vector2(0, -150), "%s Class Trial" % (ORD[_case - 1] if _case >= 1 and _case <= ORD.size() else "%dth" % _case), 44, Color("8a1050"))
	_center(Fonts.HAND, Vector2(30, -70), "Frankie Stein", 62, Color("2a2a6a"))
	draw_line(Vector2(-200, -56), Vector2(230, -56), Color(NIGHT, 0.4), 2)
	var shown := int(_total * _ease((_t - _t_card() - 0.4) / 0.8))
	var coins := int(round(_coins * _ease((_t - _t_card() - 0.6) / 0.8)))
	_line_item(30, "Final Score", str(shown))
	_line_item(110, "Skull Coins", "+%d" % coins)
	_plain(Fonts.BODY, Vector2(-290, 200), "Congratulations!", 34, Color(NIGHT, 0.85))
	_plain(Fonts.BODY, Vector2(-290, 242), "You survived the", 34, Color(NIGHT, 0.85))
	_plain(Fonts.BODY, Vector2(-290, 284), "class trial.", 34, Color(NIGHT, 0.85))
	# 4. pieczątka z oceną
	var s := (_t - _t_stamp())
	if s >= 0.0:
		var land := _ease(s / 0.18)
		var sc := 2.2 - 1.45 * land
		var sa := clampf(s / 0.12, 0.0, 1.0)
		draw_set_transform(c + Vector2(190, 290).rotated(ang), ang - 0.32, Vector2(sc, sc))
		var col := Color(Color("e0185c"), 0.9 * sa)
		var p := Vector2.ZERO
		draw_arc(p, 112, 0, TAU, 64, col, 10)
		draw_arc(p, 96, 0, TAU, 64, col, 3)
		var fs := 150
		var w := Fonts.STAMP.get_string_size(_rank, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(Fonts.STAMP, p + Vector2(-w / 2.0, 54), _rank, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		for i in 5:
			var aa := -PI / 2.0 + (i - 2) * 0.32
			_heart(p + Vector2(cos(aa), sin(aa)) * 104.0, 7.0, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _line_item(y: float, label: String, value: String) -> void:
	_plain(Fonts.FASHION, Vector2(-290, y), label, 46, NIGHT)
	var w := Fonts.HEADER.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
	_plain(Fonts.HEADER, Vector2(290 - w, y + 2), value, 60, Color("8a1050"))
	var dots := Vector2(-290, y + 16)
	while dots.x < 290:
		draw_circle(dots, 2.0, Color(NIGHT, 0.25))
		dots.x += 14


func _stitch(r: Rect2) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := int(a.distance_to(b) / 26.0)
		for j in n:
			var p := a.lerp(b, (j + 0.2) / n)
			var q := a.lerp(b, (j + 0.65) / n)
			draw_line(p, q, HOT, 4)


func _panel(r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(10, 12), r.size), Color(0, 0, 0, 0.45))
	draw_rect(r, Color(NIGHT, 0.94))
	draw_rect(r, HOT, false, 4)
	draw_rect(r.grow(-8), Color(SOFT, 0.35), false, 2)


func _pill(r: Rect2, text: String, col: Color, a: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, 0.22 * a)
	sb.border_color = Color(col, a)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(int(r.size.y / 2.0))
	draw_style_box(sb, r)
	var fs := 30
	var w := Fonts.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_ink(Fonts.BOLD, Vector2(r.get_center().x - w / 2.0, r.get_center().y + 11), text, fs, Color(col.lightened(0.35), a), 6)


## ocena w laurowym wianku z czaszką
func _wreath(c: Vector2, r: float, rank: String, a: float) -> void:
	var col := Color(GOLD, a)
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var ang := PI / 2.0 + side * (0.55 + i * 0.33)
			var p := c + Vector2(cos(ang), sin(ang)) * r
			var leaf := Vector2(cos(ang + side * 1.2), sin(ang + side * 1.2)) * 9.0
			draw_line(p - leaf * 0.5, p + leaf, col, 6)
	_skull(c + Vector2(0, -r - 6), 10.0, col)
	var fs := 40
	var w := Fonts.STAMP.get_string_size(rank, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_ink(Fonts.STAMP, c + Vector2(-w / 2.0, 15), rank, fs, Color(1, 0.95, 0.8, a), 6)


func _skull(c: Vector2, s: float, col: Color) -> void:
	var sz := Vector2(SKULETTE.get_size()) * (s * 2.4 / SKULETTE.get_size().y)
	draw_texture_rect(SKULETTE, Rect2(c - sz / 2.0, sz), false, Color(1, 1, 1, col.a))


func _heart(c: Vector2, s: float, col: Color) -> void:
	draw_circle(c + Vector2(-s * 0.5, -s * 0.2), s * 0.55, col)
	draw_circle(c + Vector2(s * 0.5, -s * 0.2), s * 0.55, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s, 0), c + Vector2(s, 0), c + Vector2(0, s * 1.1)]), col)


func _center(font: Font, at: Vector2, text: String, fs: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _plain(font: Font, at: Vector2, text: String, fs: int, col: Color) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _ink(font: Font, at: Vector2, text: String, fs: int, col: Color, outline := 10) -> void:
	if outline > 0:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, Color(NIGHT, col.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _extrude(font: Font, at: Vector2, text: String, fs: int, depth: int) -> void:
	for d in range(depth, 0, -1):
		draw_string_outline(font, at + Vector2(d * 0.6, d), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, NIGHT)
		draw_string(font, at + Vector2(d * 0.6, d), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("8a1050"))
	_ink(font, at, text, fs, Color.WHITE, 12)
