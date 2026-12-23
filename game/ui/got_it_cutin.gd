extends Control
## Panel GOT IT! po dobrej odpowiedzi na pytanie (game/ui/trial_question.gd): błękitny pas,
## plamy atramentu, jasna trumna pod napisem i zbliżenie na twarz Frankie.

const INK := Color("#150a1e")
const WORD := "GOT IT!"
const FS := 270
const BAND := Rect2(0, 310, 1920, 440)
const WORD_X := 570.0            # środek napisu

var _t := 0.0
var _back := Control.new()
var _front := Control.new()


func play() -> void:
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.draw.connect(_draw_back)
	add_child(_back)
	var clip := Control.new()                    # twarz Frankie tylko wewnątrz pasa
	clip.position = BAND.position
	clip.size = BAND.size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	var face := Sprite2D.new()
	face.texture = load("res://art/sprites/FRA/FRA_05_determined.png")
	face.region_enabled = true
	face.region_rect = Rect2(80, 20, 1400, 1040)     # sprite po upscalu 2x
	face.centered = false
	face.scale = Vector2.ONE * 0.7
	face.position = Vector2(1300, -110)
	face.modulate.a = 0.0
	clip.add_child(face)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	var tw := create_tween()
	tw.tween_interval(0.22)
	tw.tween_property(face, "modulate:a", 1.0, 0.1)
	tw.parallel().tween_property(face, "position:x", 1000.0, 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(face, "position:x", 975.0, 1.65)
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.parallel().tween_property(self, "position:x", -120.0, 0.12)
	await tw.finished
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	_back.queue_redraw()
	_front.queue_redraw()


func _draw_back() -> void:
	var k := clampf(_t / 0.12, 0.0, 1.0)
	_back.draw_rect(BAND, Color(Color("1b6fe0"), k))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 90:                                 # drżące poziome kreski
		var y := rng.randf_range(BAND.position.y, BAND.end.y)
		var x := fposmod(rng.randf_range(0, 2600) - _t * rng.randf_range(500, 1300), 2600) - 500
		_back.draw_line(Vector2(x, y), Vector2(x + rng.randf_range(200, 700), y), Color(0.6, 0.9, 1.0, 0.35 * k), rng.randf_range(1.5, 4))
	# jasna trumna pod napisem; jej obrys rysuje się jak pociągnięcie pędzla
	var g := clampf((_t - 0.1) / 0.14, 0.0, 1.0)
	if g <= 0.0:
		return
	var c := Vector2(WORD_X, BAND.get_center().y)
	var body := PackedVector2Array([c + Vector2(-400, -220), c + Vector2(410, -220), c + Vector2(520, 0),
			c + Vector2(410, 220), c + Vector2(-400, 220), c + Vector2(-510, 0)])
	_back.draw_colored_polygon(body, Color(0.5, 0.85, 1.0, g * 0.75))
	_back.draw_polyline(PackedVector2Array([body[4], body[4].lerp(body[5], g), body[5].lerp(body[0], g)]), INK, 34)
	_back.draw_polyline(PackedVector2Array([body[3], body[3].lerp(body[2], g), body[2].lerp(body[1], g)]), INK, 34)


func _draw_front() -> void:
	var k := clampf(_t / 0.12, 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for y in [BAND.position.y, BAND.end.y]:      # postrzępiona farba i szew na brzegach
		for i in 30:
			_front.draw_rect(Rect2(rng.randf_range(-300, 1800), y + rng.randf_range(-20, 8), rng.randf_range(300, 900) * k, rng.randf_range(5, 18)), INK)
		for i in 57:
			_front.draw_line(Vector2(i * 34.0, y), Vector2(i * 34.0 + 18.0, y), Color(0.75, 0.95, 1.0, 0.9 * k), 4)
	for s in [[Vector2(1890, 345), Vector2(170, 110)], [Vector2(15, 700), Vector2(140, 110)]]:
		for i in 70:                             # plamy atramentu w rogach
			var an := rng.randf() * TAU
			var r := sqrt(rng.randf())
			_front.draw_circle(s[0] + Vector2(cos(an), sin(an)) * s[1] * r * k, lerpf(44, 9, r), INK)
		for i in 18:
			var an := rng.randf() * TAU
			_front.draw_circle(s[0] + Vector2(cos(an), sin(an)) * s[1] * rng.randf_range(1.1, 1.6) * k, rng.randf_range(3, 10), INK)
	_draw_word(clampf((_t - 0.22) / 0.12, 0.0, 1.0))


## Litery wskakują razem, każda trochę inaczej przekrzywiona.
func _draw_word(w: float) -> void:
	if w <= 0.0:
		return
	var f: Font = Fonts.CREEPY
	var sc := lerpf(1.5, 1.0, 1.0 - pow(1.0 - w, 3.0))
	var widths := []
	var total := 0.0
	for ch in WORD:
		var cw := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x * (0.6 if ch == " " else 1.0)
		widths.append(cw)
		total += cw
	var tilt := [-0.09, 0.07, -0.05, 0.0, 0.08, -0.07, 0.1]
	for outline in [true, false]:
		var x := WORD_X - total / 2.0 * sc
		for i in WORD.length():
			var cw: float = widths[i]
			_front.draw_set_transform(Vector2(x + cw * sc / 2.0, BAND.get_center().y + (14 if i % 2 else -10)), tilt[i], Vector2.ONE * sc)
			var o := Vector2(-cw / 2.0, 96)
			if outline:
				_front.draw_string_outline(f, o, WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FS, 34, Color(1, 1, 1, w))
			else:
				_front.draw_string(f, o, WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FS, Color(INK, w))
			x += cw * sc
	_front.draw_set_transform(Vector2.ZERO)
