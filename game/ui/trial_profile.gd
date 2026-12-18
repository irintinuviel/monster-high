class_name TrialProfile
extends Control
## Profil mówiącego na rozprawie (zamiast bocznego paska z suwakiem): skośne odłamki z twarzą,
## imieniem i skulette, suwak wzdłuż krawędzi i odrobina wzoru postaci (art/ui/bars).
## Twarze: art/ui/trial/faces (tools/trial_faces.py). Używają go hud.gd i nonstop_debate.gd.

const FACES := "res://art/ui/trial/faces/"
const BARS := "res://art/ui/bars/"
const SKULLS := "res://art/ui/skulettes/"
const SKULL := preload("res://art/ui/present_machine/skulette.png")
const PINK := Color("ff2e8b")
const CYAN := Color("39d6ff")
const INK := Color("150a1e")
const FACE_AT := Rect2(76, 226, 320, 440)
# odłamki; prawy brzeg wszystkich trzech leży na jednej linii (tam biegnie suwak)
const TOP := [Vector2(58, 92), Vector2(214, 60), Vector2(263, 228), Vector2(80, 330)]
const FACE := [Vector2(80, 330), Vector2(263, 228), Vector2(385, 640), Vector2(118, 650)]
const NAME := [Vector2(118, 650), Vector2(385, 640), Vector2(420, 760), Vector2(132, 788)]
const STRIP := [Vector2(30, 358), Vector2(80, 330), Vector2(132, 788), Vector2(92, 792)]      # wzór przy lewym brzegu
const SPIKE := [Vector2(385, 640), Vector2(470, 702), Vector2(420, 760)]                      # i mały trójkąt z prawej
const ZIP_A := Vector2(206, 34)
const ZIP_B := Vector2(424, 774)
## neonowe nitki wychodzące poza odłamki: skąd, dokąd, kolor
const LINES := [
	[Vector2(50, 0), Vector2(134, 806), CYAN], [Vector2(-10, 380), Vector2(470, 112), PINK], [Vector2(-10, 655), Vector2(500, 636), CYAN],
	[Vector2(-10, 802), Vector2(520, 750), PINK], [Vector2(-10, 106), Vector2(330, 36), CYAN], [Vector2(360, 618), Vector2(520, 738), PINK],
]

var _who := ""
var _tex: Texture2D
var _skull: Texture2D
var _bar: Texture2D
var _tint := PINK
var _on := false
var _t := 0.0                    # s od pokazania
var _swap := 0.0                 # s od zmiany osoby
var _a := 0.0
var _back: Control               # wzór postaci (kafelkowany)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(560, 820)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_back = Control.new()
	_back.size = size
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.show_behind_parent = true
	_back.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_back.draw.connect(_draw_pattern)
	add_child(_back)
	visible = false


func present(who: String) -> void:
	if not _on and _a <= 0.05:
		_t = 0.0
	_on = true
	visible = true
	if who == _who:
		return
	_who = who
	_swap = 0.0
	_tex = _load(FACES + who + ".png", null)
	_skull = _load(SKULLS + who + ".png", SKULL)
	_bar = _load(BARS + who + ".png", load(BARS + "default.png"))
	var ch = DialogicResourceUtil.get_character_resource(who)
	_tint = ch.color if ch != null else PINK


func dismiss(at_once := false) -> void:
	_on = false
	if at_once:
		_a = 0.0
		visible = false


func _load(path: String, other: Texture2D) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else other


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_swap += delta
	_a = move_toward(_a, 1.0 if _on else 0.0, delta / 0.14)
	if _a <= 0.0 and not _on:
		visible = false
	modulate.a = _a
	queue_redraw()
	_back.queue_redraw()


## Ile odłamka już widać (wskakują jeden po drugim).
func _pop(delay: float) -> float:
	return 1.0 - pow(1.0 - clampf((_t - delay) / 0.16, 0.0, 1.0), 3.0)


func _shard(pts: Array, delay: float) -> PackedVector2Array:
	var k := _pop(delay)
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + Vector2(-260.0 * (1.0 - k), 0))
	return out


func _draw_pattern() -> void:
	if _bar == null:
		return
	var i := 0
	for pts in [STRIP, SPIKE]:
		var s := _shard(pts, 0.1 + i * 0.12)
		var uv := PackedVector2Array()
		for p in pts:
			uv.append((p + Vector2(0, _t * 6.0)) / _bar.get_size())
		_back.draw_colored_polygon(s, Color(1, 1, 1, _pop(0.1 + i * 0.12)), uv, _bar)
		i += 1


func _draw() -> void:
	if _who == "":
		return
	_draw_face()
	_draw_top()
	_draw_name()
	for i in LINES.size():
		var l: Array = LINES[i]
		var end: Vector2 = l[0].lerp(l[1], _pop(i * 0.03))
		draw_line(l[0], end, Color(l[2], 0.16), 13, true)
		draw_line(l[0], end, Color(l[2], 0.95), 3, true)
	_draw_zip()


func _draw_face() -> void:
	var s := _shard(FACE, 0.05)
	var deep := INK.lerp(_tint, 0.28)
	draw_polygon(s, PackedColorArray([INK, deep, _tint.darkened(0.25), deep]))
	# kropki, coraz mniejsze ku górze
	for y in 13:
		for x in 11:
			var p := Vector2(96 + x * 26 + (y % 2) * 13, 634 - y * 22)
			if Geometry2D.is_point_in_polygon(p, PackedVector2Array(FACE)):
				draw_circle(p + s[0] - FACE[0], 7.5 - y * 0.55, Color(INK, 0.5))
	if _tex != null:
		var slide := (1.0 - ease(clampf(_swap / 0.22, 0.0, 1.0), 0.25)) * 70.0      # nowa twarz wjeżdża z lewej
		var uv := PackedVector2Array()
		for p in FACE:
			uv.append((p - FACE_AT.position + Vector2(slide, 0)) / FACE_AT.size)
		draw_colored_polygon(s, Color(1, 1, 1, clampf(_swap / 0.12, 0.0, 1.0)), uv, _tex)
	# cień od góry i od imienia, żeby twarz siedziała w ramce
	draw_polygon(PackedVector2Array([s[0], s[1], s[1] + Vector2(18, 60), s[0] + Vector2(8, 60)]), PackedColorArray([Color(INK, 0.6), Color(INK, 0.6), Color(INK, 0), Color(INK, 0)]))
	var flash := maxf(1.0 - _swap / 0.2, 0.0)
	if flash > 0.0:
		draw_colored_polygon(s, Color(1, 1, 1, 0.75 * flash))


func _draw_top() -> void:
	var s := _shard(TOP, 0.0)
	draw_colored_polygon(s, Color(INK, 0.95))
	if _skull != null:
		var sz := _skull.get_size()
		sz *= 124.0 / maxf(sz.x, sz.y)
		var c := Vector2(146, 180) + s[0] - TOP[0]
		draw_circle(c, 74, Color(PINK, 0.14), true, -1.0, true)
		draw_set_transform(c, -0.12, Vector2.ONE * (1.0 + 0.12 * maxf(1.0 - _swap / 0.25, 0.0)))
		draw_texture_rect(_skull, Rect2(-sz / 2.0, sz), false)
		draw_set_transform(Vector2.ZERO)


## Imię neonem: duża błękitna pierwsza litera, reszta różowa; przy zmianie osoby neon mruga.
func _draw_name() -> void:
	var s := _shard(NAME, 0.1)
	draw_colored_polygon(s, Color(INK, 0.96))
	var first := _who.left(1)
	var rest := _who.substr(1)
	var big := 96
	var small := 66
	var w1 := Fonts.NAME.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var w := w1 + 4.0 + Fonts.NAME.get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	var k := minf(212.0 / w, 1.0)
	var lit := 0.3 if (_swap > 0.1 and _swap < 0.15) or (_swap > 0.2 and _swap < 0.24) else 1.0
	draw_set_transform(Vector2(258 - w * k / 2.0, 748 + 8.0 * (w * k / 212.0 - 1.0)) + s[0] - NAME[0], -0.07, Vector2(k, lerpf(k, 1.0, 0.5)))
	for part in [[first, 0.0, big, CYAN], [rest, w1 + 4.0, small, Color("ff8cc8")]]:
		var at := Vector2(part[1], 0)
		draw_string_outline(Fonts.NAME, at, part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[2], 20, Color(part[3], 0.2 * lit))
		draw_string_outline(Fonts.NAME, at, part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[2], 8, Color(part[3], 0.35 * lit))
		draw_string(Fonts.NAME, at, part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[2], Color(part[3].lightened(0.35), maxf(lit, 0.4)))
	draw_set_transform(Vector2.ZERO)


## Suwak wzdłuż prawego brzegu; przy każdej zmianie osoby zapina się z góry na dół.
func _draw_zip() -> void:
	var dir := (ZIP_B - ZIP_A).normalized()
	var side := dir.orthogonal()
	var long := ZIP_A.distance_to(ZIP_B) * _pop(0.02)
	var pull := lerpf(0.06, 0.8, ease(clampf((_swap - 0.05) / 0.5, 0.0, 1.0), 0.3)) * ZIP_A.distance_to(ZIP_B)
	var end := ZIP_A + dir * long
	draw_line(ZIP_A, end, INK, 30, true)
	for s in [-1.0, 1.0]:
		draw_line(ZIP_A + side * 15.0 * s, end + side * 15.0 * s, PINK, 3, true)
	var at := 6.0
	var n := 0
	while at < long - 4.0:
		var s := 1.0 if n % 2 == 0 else -1.0
		var open := clampf((at - pull) / 60.0, 0.0, 1.0) * 5.0        # pod suwakiem ząbki się rozchodzą
		var c := ZIP_A + dir * at + side * s * (3.5 + open)
		draw_line(c - side * 5.0, c + side * 5.0, Color("efe0ec"), 6)
		at += 8.5
		n += 1
	if pull < long:
		draw_set_transform(ZIP_A + dir * pull, dir.angle() - PI / 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-15, -14), Vector2(15, -14), Vector2(10, 16), Vector2(-10, 16)]), Color("efe0ec"))
		draw_rect(Rect2(-9, 8, 18, 50), INK)
		draw_rect(Rect2(-6, 11, 12, 44), PINK)
		draw_circle(Vector2(0, 47), 3.5, INK)
		draw_set_transform(Vector2.ZERO)
