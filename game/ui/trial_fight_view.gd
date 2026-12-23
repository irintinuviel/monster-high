extends Control
## Rysuje walkę z culpritem (zasady: game/ui/trial_fight.gd): nadlatujące słowa, pasek culprita,
## Frankie z błyskawicą, serię trafień, planszę tytułową, instrukcję i FINAL STITCH.

const FACE := preload("res://art/ui/trial/faces/Frankie.png")
const EYES := preload("res://art/sprites/FRA/FRA_05_determined.png")
const R := 37.0                          # promień przycisku przy trafieniu
const INK := Color("#150a1e")
const PINK := Color("ff4fae")
const CYAN := Color("39d6ff")
const HOT := Color("e0267f")
const PALE := Color("d8c6e6")

var g: Control                           # trial_fight.gd


func _ready() -> void:
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if g._card_t >= 0.0:
		_draw_card()
		return
	if g._help:
		_draw_help()
		return
	if g._state == "down":
		return
	_draw_hud()
	for i in range(g._notes.size() - 1, -1, -1):          # najbliższe słowo na wierzchu
		_draw_note(g._notes[i])
	if g._final_t >= 0.0:
		_draw_final()
	for b in g._sparks:
		var a := clampf(b.life * 4.0, 0.0, 1.0)
		draw_set_transform(b.pos, b.rot)
		if b.ch != "":
			_text(Fonts.BOLD, Vector2(0, 20), b.ch, int(b.size), Color(1, 1, 1, a), Color(PINK, a), 12)
		else:
			draw_rect(Rect2(-b.size / 2, -2.5, b.size, 5), Color(b.col, a))
	for m in g._marks:
		var k := clampf(m.t / 0.1, 0.0, 1.0)
		var a := clampf((0.7 - m.t) * 4.0, 0.0, 1.0)
		draw_set_transform(m.pos + Vector2(0, -20.0 * m.t), -0.07, Vector2.ONE * lerpf(1.7, 1.0, k))
		_text(Fonts.STAMP, Vector2(0, 22), m.text, 66, Color(m.col, a), Color(INK, a), 18)
	draw_set_transform(Vector2.ZERO)
	if g._band != "":
		_draw_band()


# ---------------------------------------------------------------- drobiazgi

func _text(f: Font, at: Vector2, s: String, fs: int, col: Color, out := Color.TRANSPARENT, ow := 0, center := true) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at - Vector2(w / 2.0 if center else 0.0, 0)
	if ow > 0:
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ow, out)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _arrow(c: Vector2, d: int, r: float, col: Color) -> void:
	var v: Vector2 = g.DIR_VEC[d]
	var s := Vector2(-v.y, v.x)
	draw_colored_polygon(PackedVector2Array([c + v * r, c + s * r * 0.85 - v * r * 0.1, c + s * r * 0.36 - v * r * 0.1,
			c + s * r * 0.36 - v * r * 0.85, c - s * r * 0.36 - v * r * 0.85, c - s * r * 0.36 - v * r * 0.1, c - s * r * 0.85 - v * r * 0.1]), col)


## Okrągły przycisk ze strzałką kierunku.
func _button(c: Vector2, d: int, r: float, a := 1.0) -> void:
	var col: Color = g.DIR_COL[d]
	draw_circle(c, r * 1.18, Color(INK, a), true, -1, true)
	draw_circle(c, r, Color(col.darkened(0.7), a), true, -1, true)
	draw_arc(c, r, 0, TAU, 40, Color(col, a), r * 0.14, true)
	_arrow(c, d, r * 0.68, Color(col.lightened(0.2), a))


func _bolt(c: Vector2, k: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for v in [Vector2(0.15, -1), Vector2(-0.55, 0.12), Vector2(-0.08, 0.12), Vector2(-0.25, 1), Vector2(0.55, -0.22), Vector2(0.08, -0.22), Vector2(0.45, -1)]:
		p.append(c + v * k)
	return p


func _stitch(p: Vector2, on: bool) -> void:
	for pass_i in 2:
		var col: Color = INK if pass_i == 0 else Color.WHITE if on else Color(0.35, 0.2, 0.4)
		for s in [1, -1]:
			draw_line(p + Vector2(-12 * s, -12), p + Vector2(12 * s, 12), col, 13 if pass_i == 0 else 6)


func _key(c: Vector2, s: String) -> void:
	var w := Fonts.BOLD.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 30.0
	var r := Rect2(c - Vector2(w / 2.0, 20), Vector2(w, 40))
	draw_rect(r, INK)
	draw_rect(r, Color.WHITE, false, 3)
	_text(Fonts.BOLD, c + Vector2(0, 9), s, 24, Color.WHITE)


# ---------------------------------------------------------------- słowa

func _draw_note(n: Dictionary) -> void:
	var fever: bool = g._fever > 0.0
	if n.state == "miss":
		return
	if n.state == "hit":
		var k: float = n.t / 0.5
		draw_arc(n.pos, R + k * 170.0, 0, TAU, 40, Color(g.VOLT if fever else g.DIR_COL[n.dir], 1.0 - k), 12.0 * (1.0 - k) + 1.0, true)
		return
	var left: float = g._left(n.beat)
	var fly: float = float(g._f.stages[g._stage_i].flight) * g._per
	if left > fly:
		return
	var a := clampf((fly - left) / 0.25, 0.0, 1.0)
	if n.state == "gone":
		a *= 1.0 - n.t / 0.5
	var s := 1.0 / (1.0 + maxf(left, 0.0))
	if left < 0.0 and n.state == "":
		s = 1.0 - left * 1.2                               # spóźnione słowo przelatuje obok
	var at: Vector2 = n.pos
	if n.hold <= 0.0:                                      # nadlatuje z głębi korytarza
		at = Vector2(960, 480).lerp(n.pos, clampf(0.62 + 0.38 * s, 0.0, 1.0))
	var col: Color = g.VOLT if fever or n.hold > 0.0 else g.DIR_COL[n.dir]
	var f: Font = Fonts.BOLD
	draw_set_transform(at, 0.0, Vector2.ONE * s)
	# przycisk: ciemna tarcza i strzałka; słowo stoi nad nim, żeby dało się je przeczytać
	draw_circle(Vector2.ZERO, R + 7, Color(INK, a), true, -1, true)
	draw_circle(Vector2.ZERO, R, Color(col.darkened(0.72), a), true, -1, true)
	draw_arc(Vector2.ZERO, R, 0, TAU, 40, Color(col, a), 5, true)
	if fever and n.hold <= 0.0:
		draw_colored_polygon(_bolt(Vector2.ZERO, R * 0.72), Color(col, a))
	elif n.hold > 0.0:
		for d in 4:
			_arrow(g.DIR_VEC[d] * R * 0.5, d, R * 0.36, Color(g.DIR_COL[d], a))
	else:
		_arrow(Vector2.ZERO, n.dir, R * 0.68, Color(col.lightened(0.25), a))
	_text(f, Vector2(0, -R - 24), n.word, 70 if n.hold <= 0.0 else 58, Color(1, 1, 1, a), Color(HOT, a), 20)
	draw_set_transform(Vector2.ZERO)
	# pierścień domyka się dokładnie w uderzeniu
	if n.state == "hold":
		var k := clampf(1.0 - g._left(n.beat + n.hold) / (n.hold * g._per), 0.0, 1.0)
		draw_arc(at, R + 24, 0, TAU, 48, Color(INK, 0.85), 20, true)
		draw_arc(at, R + 24, -PI / 2, -PI / 2 + TAU * k, 48, g.VOLT, 13, true)
		_text(Fonts.STAMP, at + Vector2(0, R + 92), "RELEASE!" if k > 0.93 else "HOLD...", 46, g.VOLT, INK, 14)
	elif n.state == "":
		var rr := (R + maxf(left, 0.0) * 120.0) * s
		draw_arc(at, rr + 3, 0, TAU, 44, Color(col.lightened(0.45), a * clampf(1.3 - left, 0.25, 1.0)), 5.0 * maxf(s, 0.5), true)
		if n.hold > 0.0:
			_text(Fonts.STAMP, at + Vector2(0, (R + 70) * s + 10), "HOLD", int(46 * s) + 1, Color(g.VOLT, a), Color(INK, a), 12)


# ---------------------------------------------------------------- HUD

func _slant(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end - Vector2(16, 0), r.position + Vector2(-16, r.size.y)])


func _draw_hud() -> void:
	var volt: Color = g.VOLT
	var fever: bool = g._fever > 0.0
	var stages: Array = g._f.stages
	# culprit: imię i pasek z odcinkiem na każdy etap
	var bar := Rect2(64, 92, 820, 30)
	draw_colored_polygon(_slant(bar.grow(9)), Color(INK, 0.92))
	draw_colored_polygon(_slant(bar), Color(0.22, 0.08, 0.28, 0.95))
	if g._hp_show > 0.004:
		var full := Rect2(bar.position, Vector2(maxf(bar.size.x * g._hp_show, 18.0), bar.size.y))
		draw_colored_polygon(_slant(full), PINK.lerp(Color.WHITE, g._hurt * 0.7))
		draw_line(full.position + Vector2(0, 6), full.position + Vector2(full.size.x - 6, 6), Color(1, 1, 1, 0.5), 4)
	var sum := 0.0
	for st in stages:
		sum += st.hp
	var acc := 0.0
	for i in range(stages.size() - 1, 0, -1):
		acc += stages[i].hp
		var x: float = bar.position.x + bar.size.x * acc / sum
		draw_line(Vector2(x, bar.position.y - 6), Vector2(x - 18, bar.end.y + 6), INK, 8)
	_text(Fonts.NAME, Vector2(48, 78), g._f.who, 52, Color("ffc2e4"), INK, 18, false)
	# zegar
	var cs := int(g._time_left * 100.0)
	_text(Fonts.STAMP, Vector2(44, 1046), "%02d:%02d:%02d" % [cs / 6000, (cs / 100) % 60, cs % 100], 58,
			Color("ff4f6e") if g._time_left < 30.0 else Color.WHITE, INK, 14, false)
	# Frankie w trumiennej ramce
	var c: Vector2 = Vector2(1780, 890) + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 12.0 * g._ouch
	var cof := PackedVector2Array([c + Vector2(-70, -120), c + Vector2(70, -120), c + Vector2(118, -48), c + Vector2(80, 120), c + Vector2(-80, 120), c + Vector2(-118, -48)])
	draw_colored_polygon(cof, Color(0.06, 0.16, 0.3, 0.9).lerp(Color(0.6, 0.05, 0.15, 0.95), g._ouch))
	var fs := Vector2(FACE.get_width(), FACE.get_height())
	var k := minf(224.0 / fs.y, 210.0 / fs.x)
	draw_texture_rect(FACE, Rect2(c + Vector2(-fs.x * k / 2.0, 116 - fs.y * k), fs * k), false, Color.WHITE.lerp(Color(1, 0.4, 0.4), g._ouch * 0.7))
	cof.append(cof[0])
	draw_polyline(cof, INK, 16, true)
	draw_polyline(cof, volt if fever else CYAN, 7, true)
	_text(Fonts.NAME, Vector2(1780, 1052), "Frankie", 44, Color("bff3ff"), INK, 16)
	# błyskawica ładowana trafieniami
	var bc := Vector2(1610, 880)
	var ready: bool = g._volt >= 1.0 and not fever
	var shape := _bolt(bc, 92.0 + (5.0 * g._pulse() if ready else 0.0))
	var edge := shape.duplicate()
	edge.append(edge[0])
	draw_polyline(edge, INK, 20, true)
	draw_colored_polygon(shape, Color(0.1, 0.05, 0.2))
	if g._volt_show > 0.01:
		var top: float = bc.y + 95.0 - 190.0 * g._volt_show
		for part in Geometry2D.intersect_polygons(shape, PackedVector2Array([Vector2(bc.x - 100, top), Vector2(bc.x + 100, top), Vector2(bc.x + 100, bc.y + 110), Vector2(bc.x - 100, bc.y + 110)])):
			if not Geometry2D.triangulate_polygon(part).is_empty():
				draw_colored_polygon(part, volt if ready or fever else CYAN)
	draw_polyline(edge, Color.WHITE if ready else CYAN, 5, true)
	if ready and g._state == "fight":
		_text(Fonts.STAMP, Vector2(1690, 735 - 5.0 * g._pulse()), "OVERCHARGE!", 50, volt, INK, 16)
		_key(Vector2(1690, 672), "RB" if g._pad else "SPACE")
	elif fever:
		_text(Fonts.STAMP, Vector2(1430, 84), "ANY BUTTON!  DOUBLE DAMAGE!", 46, volt, INK, 16)
	for i in g.SEAMS:                                       # szwy: trzy prute = kawałek serca
		_stitch(Vector2(1438 + i * 44, 1026), i < g._seams)
	if g._combo >= 2 and g._combo_t < 4.0:
		var pop := 1.0 + 0.5 * pow(clampf(1.0 - g._combo_t / 0.18, 0.0, 1.0), 2.0)
		draw_set_transform(Vector2(1790, 400), -0.1, Vector2.ONE * pop)
		_text(Fonts.STAMP, Vector2.ZERO, str(g._combo), 104, volt, INK, 22)
		_text(Fonts.STAMP, Vector2(0, 48), "COMBO", 42, Color.WHITE, INK, 14)
		draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- plansze

func _draw_card() -> void:
	var t: float = g._card_t
	draw_rect(Rect2(0, 0, 1920, 1080), Color.BLACK)
	var k := clampf(t / 0.22, 0.0, 1.0)
	var a := clampf((g.CARD_TIME - t) / 0.3, 0.0, 1.0)
	var off := 1400.0 * pow(1.0 - k, 3.0)                   # dwie połówki wjeżdżają i zderzają się
	var hit := clampf((t - 0.22) / 0.4, 0.0, 1.0)
	var sh := 0.0
	if t > 0.22:
		sh = (1.0 - hit) * 14.0
		for i in 24:
			var d := Vector2.from_angle(TAU * i / 24.0 + 0.1)
			draw_line(Vector2(960, 540) + d * (240 + 700 * hit), Vector2(960, 540) + d * (420 + 1000 * hit), Color(PINK if i % 2 else CYAN, (1.0 - hit) * a), 10)
	var o := Vector2(randf_range(-sh, sh), randf_range(-sh, sh))
	_text(Fonts.STAMP, Vector2(960 - off, 510) + o, "COFFIN", 220, Color(PINK, a), Color(1, 1, 1, a), 20)
	_text(Fonts.STAMP, Vector2(960 + off, 710) + o, "CLASH", 220, Color(CYAN, a), Color(1, 1, 1, a), 20)
	if t > 0.7:
		_text(Fonts.MARKER, Vector2(960, 850), "Break the culprit's denial!", 48, Color(1, 1, 1, a * clampf((t - 0.7) / 0.3, 0.0, 1.0)))


func _draw_help() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.04, 0.01, 0.07))
	var r := Rect2(260, 130, 1400, 800)
	draw_rect(r, Color(0.12, 0.04, 0.18))
	draw_rect(r, INK, false, 16)
	draw_rect(r, PINK, false, 6)
	for i in 34:
		for y in [r.position.y + 22, r.end.y - 22]:
			draw_line(Vector2(r.position.x + 26 + i * 40, y), Vector2(r.position.x + 48 + i * 40, y), Color("ffc2e4"), 4)
	_text(Fonts.STAMP, Vector2(960, 250), "HOW TO CLASH", 84, PINK, Color.WHITE, 12)
	var pad: bool = g._pad
	var x := 400.0
	for d in 4:
		_button(Vector2(x, 382) + g.DIR_VEC[d] * 46.0, d, 22)
	_help_row(382, "Hit each word when its ring closes!", ("D-pad or X Y B A" if pad else "Arrow keys or WASD") + ", in the rhythm of the music.")
	draw_arc(Vector2(x, 522), 44, -PI / 2, PI * 0.9, 40, g.VOLT, 11, true)
	_text(Fonts.STAMP, Vector2(x, 532), "HOLD", 26, g.VOLT)
	_help_row(522, "Hold any direction on a long sentence.", "Let go when the ring is full.")
	draw_colored_polygon(_bolt(Vector2(x, 662), 54), g.VOLT)
	_help_row(662, "Full bolt? Press %s to overcharge!" % ("RB" if pad else "SPACE"), "For a moment any button works and hits are twice as strong.")
	for i in 3:
		_stitch(Vector2(x - 40 + i * 40, 802), i > 0)
	_help_row(802, "Three misses tear off a piece of a heart.", "Eight hits in a row sew one stitch back.")
	if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.65:
		_text(Fonts.BOLD, Vector2(960, 1000), "Press A to start" if pad else "Click or press Enter to start", 34, Color.WHITE)


func _help_row(y: float, head: String, body: String) -> void:
	_text(Fonts.BOLD, Vector2(540, y - 4), head, 38, Color.WHITE, INK, 0, false)
	_text(Fonts.BODY, Vector2(540, y + 40), body, 30, PALE, INK, 0, false)


## Ukośny pas z hasłem i oczami Frankie.
func _draw_band() -> void:
	var t: float = g._band_t
	var off := -2100.0 * pow(1.0 - clampf(t / 0.16, 0.0, 1.0), 3.0) + maxf(t - 1.5, 0.0) * 12000.0
	draw_set_transform(Vector2(off - t * 18.0, 0), 0.07)
	var r := Rect2(-300, 330, 2600, 330)
	draw_rect(r, Color("1b6fe0"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 60:
		var y := rng.randf_range(r.position.y, r.end.y)
		var x := fposmod(rng.randf_range(0, 2600) - t * rng.randf_range(900, 2000), 2600) - 300
		draw_line(Vector2(x, y), Vector2(x + rng.randf_range(200, 600), y), Color(0.7, 0.93, 1, 0.35), rng.randf_range(2, 5))
	draw_texture_rect_region(EYES, Rect2(1200, 330, 660, 330), Rect2(300, 380, 880, 440))      # sprite po upscalu 2x
	for y in [330.0, 660.0]:
		draw_line(Vector2(-300, y), Vector2(2300, y), INK, 18)
		for i in 62:
			draw_line(Vector2(-300 + i * 42, y), Vector2(-278 + i * 42, y), Color.WHITE, 4)
	_text(Fonts.STAMP, Vector2(620, 555), g._band, 165, INK, Color.WHITE, 24)
	draw_set_transform(Vector2.ZERO)


func _draw_final() -> void:
	var a := clampf(g._final_t / 0.35, 0.0, 1.0)
	var fin: Dictionary = g._f.final
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.03, 0.0, 0.06, 0.42))
	var q: PackedStringArray = String(fin.question).split("\n")
	for i in q.size():
		_text(Fonts.BOLD, Vector2(960, 500 + i * 72), q[i], 54, Color(Color("ff9ccf"), a), Color(INK, a), 20)
	for d in 4:
		if g._slots[d] < g._picked:
			continue
		var c: Vector2 = g._slot_pos(d)
		_button(c, d, 42.0 + 3.0 * g._pulse(), a)
		_text(Fonts.STAMP, c + Vector2(0, -68 if d == 3 else 106), fin.answer[g._slots[d]], 58, Color(1, 1, 1, a), Color(INK, a), 18)
	var s := " ".join(PackedStringArray(fin.answer.slice(0, g._picked)))
	if s != "":
		_text(Fonts.STAMP, Vector2(960, 730), s, 92, CYAN, INK, 24)
