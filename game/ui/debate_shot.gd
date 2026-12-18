extends Control
## Efekty strzału w Nonstop Debate: alarm (zielony ekran), wielkie litery Kuli wlatujące z prawej w głąb sali, tarcza przy błędzie
## i wybuch przy dobrym trafieniu. Kolejność prowadzi nonstop_debate.gd.

const BURST := preload("res://game/ui/letter_burst.gd")
const ALERT := preload("res://game/ui/alert.gdshader")
const ORANGE := Color("ff9a1f")
const INK := Color(0.03, 0.0, 0.06)
## tarcza w kształcie trumny
const COFFIN := [Vector2(-0.36, -1.0), Vector2(0.36, -1.0), Vector2(0.64, -0.42), Vector2(0.36, 1.0), Vector2(-0.36, 1.0), Vector2(-0.64, -0.42)]
const GAP := 0.25                # odstęp liter w głębi (logarytm skali)
const LETTER_FS := 430

var _layers: Array = []
var _t := 0.0
var _green: Control


func _ready() -> void:
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	for l in _layers:
		if is_instance_valid(l):
			l.queue_redraw()


func _layer(draw_fn: Callable, life := 0.0, parent: Node = self) -> Control:
	var c := Control.new()
	c.size = Vector2(1920, 1080)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	var t0 := _t
	c.draw.connect(func():
		RenderingServer.canvas_item_set_custom_rect(c.get_canvas_item(), true, Rect2(-300, -300, 2520, 1680))
		draw_fn.call(c, _t - t0))
	_layers.append(c)
	if life > 0.0:
		get_tree().create_timer(life).timeout.connect(func():
			if is_instance_valid(c):
				c.queue_free())
	return c


# ---------------------------------------------------------------- alarm

## Zielony ekran leży pod słowami i interfejsem debaty (debate), kółko w miejscu strzału nad nimi.
func alert(debate: Control, at: Vector2) -> void:
	_green = Control.new()
	_green.size = Vector2(1920, 1080)
	_green.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_green.show_behind_parent = true
	debate.add_child(_green)
	debate.move_child(_green, 0)
	var r := ColorRect.new()
	r.position = Vector2(-60, -60)
	r.size = Vector2(2040, 1200)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = ALERT
	r.material = m
	_green.add_child(r)
	create_tween().tween_method(func(v: float): m.set_shader_parameter("k", v), 0.0, 1.0, 0.2)
	_layer(func(c: Control, t: float):
		var a := clampf(t / 0.12, 0.0, 1.0)                        # małe pulsujące kółko w miejscu strzału
		var rad := 26.0 + 7.0 * sin(t * 24.0)
		c.draw_circle(at, rad + 12.0, Color(1.0, 1.0, 1.0, 0.14 * a))
		c.draw_arc(at, rad, 0, TAU, 32, Color(1, 1, 1, a), 5, true)).set_meta("mark", true)


func alert_off() -> void:
	if is_instance_valid(_green):
		_green.queue_free()
	for l in _layers:
		if is_instance_valid(l) and l.has_meta("mark"):
			l.queue_free()


# ---------------------------------------------------------------- litery Kuli

## Litery lecą jedna za drugą z prawej, ogromne, i maleją do punktu at. Zwraca, po ilu sekundach
## uderza pierwsza litera i kiedy ostatnia: Vector2(pierwsza, ostatnia). bounce = odbijają się i pękają.
func letters(text: String, at: Vector2, bounce: bool) -> Vector2:
	text = text.replace(" ", "")
	var total := 1.05 + maxi(text.length() - 14, 0) * 0.02
	var speed := (text.length() * GAP + 3.3) / total
	var from := Vector2(at.x + 1450.0, at.y - 170.0)
	var hit := func(i: int) -> float: return (0.35 + i * GAP + 2.55) / speed
	_layer(func(c: Control, t: float):
		var f: Font = Fonts.BOLD
		for i in range(text.length() - 1, -1, -1):
			var lg := 0.35 + i * GAP - t * speed
			if lg > 0.75 or lg < -2.55:
				continue
			var s := exp(lg)
			var p := at + (from - at) * s + Vector2(0, sin(minf(s, 1.0) * PI) * 46.0)
			var w := f.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER_FS).x
			c.draw_set_transform(p, -0.1 + 0.07 * sin(i * 2.3), Vector2(s, s * 0.92))
			for e in 7:                                              # grubość litery
				c.draw_string(f, Vector2(-w / 2 + 9.0 * (7 - e), 150 + 4.0 * (7 - e)), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER_FS, INK)
			c.draw_string(f, Vector2(-w / 2, 150), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER_FS, Color.WHITE)
		c.draw_set_transform(Vector2.ZERO), total + 0.3)
	if bounce:
		var glyphs: Array = []
		for i in text.length():
			glyphs.append({"ch": text[i], "pos": at + Vector2(randf_range(10, 60), randf_range(-24, 24)), "rot": randf_range(-0.6, 0.6),
					"fs": 56.0, "col": Color.WHITE, "delay": hit.call(i)})
		var b := BURST.new()
		add_child(b)
		b.setup(glyphs, at + Vector2(-30, 10))
	return Vector2(hit.call(0), hit.call(text.length() - 1))


# ---------------------------------------------------------------- uderzenie

## Błąd: Kula odbija się od tarczy, pomarańczowe pierścienie rozchodzą się od punktu.
func shield(at: Vector2, power := 1.0) -> void:
	_layer(func(c: Control, t: float):
		for i in 5:
			var k := clampf((t - i * 0.07) / 0.75, 0.0, 1.0)
			if k <= 0.0 or k >= 1.0:
				continue
			var r := lerpf(50.0, 470.0, 1.0 - pow(1.0 - k, 2.6)) * power
			var pts := PackedVector2Array()
			for p in COFFIN:
				pts.append(at + p.rotated(-0.12 + 0.05 * i) * r)
			c.draw_colored_polygon(pts, Color(ORANGE, 0.1 * (1.0 - k)))
			pts.append(pts[0])
			c.draw_polyline(pts, Color(1.0, 0.8, 0.5, 0.9 * (1.0 - k)), 4.0 + 9.0 * (1.0 - k), true)
		var a := clampf(1.0 - t / 0.4, 0.0, 1.0)
		for i in 26:                                                 # złote promienie
			var d := Vector2.from_angle(i * TAU / 26.0 + 0.21 * (i % 3))
			c.draw_line(at + d * (90.0 + 700.0 * t) * power, at + d * (220.0 + 90.0 * (i % 4) + 900.0 * t) * power, Color(1.0, 0.75, 0.25, 0.8 * a), 4)
		c.draw_circle(at, 120.0 * power * (1.0 + t), Color(1.0, 0.85, 0.6, 0.4 * a)), 1.2)


## Dobre trafienie: pomarańczowe odłamki i wirujące białe promienie.
func blast(at: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var list := []
	for i in 170:
		var pts := PackedVector2Array()
		var n := rng.randi_range(3, 5)
		var r := rng.randf_range(16, 64)
		for j in n:
			pts.append(Vector2.from_angle(TAU * j / n + rng.randf_range(-0.35, 0.35)) * r * rng.randf_range(0.6, 1.0))
		list.append([Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(160, 1500), pts, rng.randf_range(-7, 7),
				[ORANGE, Color("ffc23d"), Color("d9761a"), Color("ff7a1f")][rng.randi() % 4]])
	var rays := []
	for i in 7:
		rays.append([rng.randf() * TAU, rng.randf_range(-1.1, 1.1), rng.randf_range(900, 1900)])
	_layer(func(c: Control, t: float):
		if t < 0.16:
			c.draw_rect(Rect2(-60, -60, 2040, 1200), Color(1, 1, 1, 0.7 * (1.0 - t / 0.16)))
		var far := 1.0 - pow(1.0 - clampf(t / 0.9, 0.0, 1.0), 2.4)
		var a := clampf(1.15 - t / 0.62, 0.0, 1.0)
		for r in rays:
			var d := Vector2.from_angle(r[0] + r[1] * t * 2.4)
			var n: Vector2 = d.orthogonal()
			c.draw_colored_polygon(PackedVector2Array([at, at + d * r[2] + n * 16, at + d * r[2] - n * 16]), Color(1, 1, 1, 0.6 * a))
		for s in list:
			c.draw_set_transform(at + s[0] * far, s[2] * t, Vector2.ONE * (0.35 + far * 1.2))
			c.draw_colored_polygon(s[1], Color(s[3], a * 0.8))
		c.draw_set_transform(Vector2.ZERO), 1.0)


func burst(glyphs: Array, at: Vector2, soft: bool) -> void:
	var b := BURST.new()
	add_child(b)
	b.setup(glyphs, at, soft)


## Nagroda za uciszenie szumu.
func bonus(at: Vector2, text: String) -> void:
	_layer(func(c: Control, t: float):
		var a := clampf(t / 0.1, 0.0, 1.0) * clampf((0.95 - t) / 0.3, 0.0, 1.0)
		var p := at + Vector2(-70, -40.0 - 46.0 * t)
		c.draw_string_outline(Fonts.STAMP, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 56, 14, Color(0.0, 0.1, 0.3, a))
		c.draw_string(Fonts.STAMP, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 56, Color(0.6, 0.92, 1.0, a)), 1.0)
