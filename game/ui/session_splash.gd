extends Control
## Plansza CLASS TRIAL IN SESSION przed rozprawą (game/ui/trial_prep.gd albo sygnał: trial_session).
## CLASS TRIAL zapala się po kawałku, przez ekran strzelają neonowe szwy, a potem IN SESSION
## spada z góry i uderza w tytuł jak sędziowski młotek. Klik / Enter po uderzeniu = dalej.

const SKULL := preload("res://art/ui/present_machine/skulette.png")
const PINK := Color("ff3fae")
const CYAN := Color("22b8ff")
const INK := Color("#0b0410")
const HIT := 1.3                 # chwila uderzenia IN SESSION
const DROP := 0.2                # tyle spada
const HOLD := 4.0                # wtedy zaczyna gasnąć
const FADE := 0.45
const CENTER := Vector2(960, 540)
## litera, środek, obrót, wielkość, kiedy się zapala
const TITLE := [
	["C", Vector2(330, 450), -0.14, 430, 0.0], ["L", Vector2(508, 420), 0.05, 340, 0.0], ["A", Vector2(668, 462), -0.08, 340, 0.0],
	["S", Vector2(752, 690), 0.1, 270, 0.23], ["S", Vector2(884, 716), -0.1, 270, 0.23],
	["T", Vector2(976, 430), 0.07, 350, 0.37], ["R", Vector2(1152, 486), -0.06, 340, 0.37], ["I", Vector2(1290, 412), 0.12, 320, 0.37],
	["A", Vector2(1410, 640), -0.1, 330, 0.5], ["L", Vector2(1574, 676), 0.12, 390, 0.5],
]
const SESSION := [
	["I", Vector2(866, 118), -0.12, 250], ["N", Vector2(1004, 196), 0.1, 220],
	["S", Vector2(884, 336), -0.1, 220], ["E", Vector2(1010, 424), 0.1, 200], ["S", Vector2(896, 540), 0.06, 205],
	["S", Vector2(1006, 640), -0.1, 205], ["I", Vector2(900, 752), 0.12, 195], ["O", Vector2(1004, 846), -0.06, 200], ["N", Vector2(928, 968), 0.08, 230],
]
## neonowe szwy: skąd, dokąd, grubość, kiedy, krycie
const SEAMS := [
	[Vector2(1480, -40), Vector2(330, 1120), 9.0, 0.5, 1.0], [Vector2(-40, 1110), Vector2(1960, 740), 4.0, 0.52, 1.0],
	[Vector2(1620, -40), Vector2(1660, 1120), 5.0, 0.62, 0.9], [Vector2(350, -40), Vector2(830, 1120), 4.0, 0.64, 0.9],
	[Vector2(-40, 560), Vector2(740, 1120), 12.0, 0.68, 1.0], [Vector2(1250, -40), Vector2(1960, 430), 4.0, 0.76, 0.9],
	[Vector2(1760, -40), Vector2(-40, 960), 11.0, 0.8, 0.35], [Vector2(610, -40), Vector2(410, 1120), 5.0, 0.84, 0.4],
	[Vector2(-40, 420), Vector2(210, 1120), 10.0, 0.86, 0.4], [Vector2(1960, 420), Vector2(1600, 1120), 4.0, 0.9, 0.45],
]

signal _finished

var _t := -1.0
var _hit := false
var _warm := true             # pierwsza klatka: litery rysują się pod czernią, żeby uderzenie się nie zacięło
var _end := HOLD
var _black := 1.0
var _bolts: Array = []
var _sparks: Array = []


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


## Wraca, gdy plansza zgasła; zostaje po niej czarny ekran (patrz leave).
func play() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_t = 0.0
	Sfx.play("session_title")
	await _finished


## Odsłania to, co jest pod planszą.
func leave() -> void:
	var tw := create_tween()
	tw.tween_property(self, "_black", 0.0, 0.35)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	queue_redraw()
	if _t < 0.0:
		return
	_t += minf(delta, 0.05)
	if not _hit and _t >= HIT:
		_hit = true
		_strike()
	for s in _sparks:
		s.vel.y += 1500.0 * delta
		s.pos += s.vel * delta
		s.life -= delta
	_sparks = _sparks.filter(func(s): return s.life > 0.0)
	if _t >= _end + FADE:
		_t = -1.0
		_finished.emit()


func _input(event: InputEvent) -> void:
	if _t < 0.0:
		return
	if event is InputEventKey and event.physical_keycode >= KEY_F1 and event.physical_keycode <= KEY_F12:
		return
	get_viewport().set_input_as_handled()
	var press: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventKey and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]) \
			or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A)
	if press and event.is_pressed() and not event.is_echo() and _t > HIT + 0.5:
		_end = minf(_end, _t)


## Młotek: dźwięk, błyskawice na boki i iskry ze śrub.
func _strike() -> void:
	Sfx.play("session_gavel")
	for i in 9:
		var dir := Vector2.from_angle(i * TAU / 9.0 + randf_range(-0.2, 0.2))
		var pts := PackedVector2Array([CENTER])
		var n := 9
		for j in range(1, n + 1):
			pts.append(CENTER + dir * (j * 1150.0 / n) + dir.orthogonal() * randf_range(-62, 62))
		_bolts.append(pts)
	for i in 46:
		_sparks.append({"pos": CENTER + Vector2(randf_range(-120, 120), randf_range(-440, 440)),
				"vel": Vector2.from_angle(randf() * TAU) * randf_range(300, 1250), "life": randf_range(0.3, 0.9)})


# ---------------------------------------------------------------- rysowanie

func _draw() -> void:
	if _warm:
		_warm = false
		for l in TITLE:
			_letter(l[0], l[1], l[2], l[3], 1.0, _title_rings(1.0), INK)
		_draw_session(Vector2.ZERO, 0.0, 1.0)
		draw_texture_rect(SKULL, Rect2(400, 0, 900, 900), false)
	draw_rect(Rect2(-200, -200, 2320, 1480), Color(0, 0, 0, _black))
	if _t < 0.0:
		return
	var out := clampf((_t - _end) / FADE, 0.0, 1.0)       # gaśnięcie
	var since := _t - HIT                                 # s od uderzenia
	var shake := Vector2.ZERO
	if since >= 0.0 and since < 0.5:
		var k := pow(1.0 - since / 0.5, 2.0) * 34.0
		shake = Vector2(sin(since * 95.0), cos(since * 78.0)) * k
	_draw_back(shake, out, since)
	for s in SEAMS:
		_draw_seam(s, shake, out)
	# od uderzenia tytuł na moment się ugina
	var squash := 1.0 - 0.07 * exp(-since * 9.0) * cos(since * 30.0) if since >= 0.0 else 1.0
	for l in TITLE:
		_draw_title_letter(l, shake, squash, out)
	if since >= 0.0 and since < 0.4:
		var a := 1.0 - since / 0.4
		for b in _bolts:
			draw_polyline(b, Color(CYAN, 0.35 * a), 22)
			draw_polyline(b, Color(0.85, 0.97, 1.0, a), 6)
	if since > -DROP:
		_draw_session(shake, out, since)
	for s in _sparks:
		draw_line(s.pos, s.pos - s.vel * 0.03, Color(1, 0.85, 0.45, clampf(s.life * 3.0, 0, 1)), 4)
	if since >= 0.0 and since < 0.22:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(1, 1, 1, 0.85 * pow(1.0 - since / 0.22, 1.5)))


## Tło: ciemny fiolet, tartan w rogach i skulette, która rozbłyska przy uderzeniu.
func _draw_back(shake: Vector2, out: float, since: float) -> void:
	var a := clampf((_t - 0.6) / 0.5, 0.0, 1.0) * (1.0 - out)
	if a <= 0.0:
		return
	for patch in [[Vector2(1640, -20), Vector2(1960, -20), Vector2(1960, 430)], [Vector2(-40, 560), Vector2(740, 1120), Vector2(-40, 1120)],
			[Vector2(740, 966), Vector2(1660, 796), Vector2(1660, 1120), Vector2(740, 1120)]]:
		var pts := PackedVector2Array(patch)
		draw_colored_polygon(pts, Color(0.2, 0.05, 0.32, 0.55 * a))
		var area := Rect2(pts[0], Vector2.ZERO)
		for p in pts:
			area = area.expand(p)
		for i in 26:                                       # krata przycięta do plamy
			for band in [Rect2(area.position.x + i * 56.0, area.position.y, 18, area.size.y), Rect2(area.position.x, area.position.y + i * 56.0, area.size.x, 18)]:
				if band.position.x > area.end.x or band.position.y > area.end.y:
					continue
				for piece in Geometry2D.intersect_polygons(pts, PackedVector2Array([band.position, Vector2(band.end.x, band.position.y), band.end, Vector2(band.position.x, band.end.y)])):
					if piece.size() >= 3:
						draw_colored_polygon(piece, Color(CYAN, 0.1 * a) if band.size.x < 19.0 else Color(PINK, 0.1 * a))
	if since >= 0.0:
		var side := 900.0 * (1.0 + 0.5 * (1.0 - exp(-since * 5.0)))
		var glow := (0.1 + 0.5 * exp(-since * 4.0)) * (1.0 - out)
		draw_texture_rect(SKULL, Rect2(CENTER + shake - Vector2(side, side) / 2.0, Vector2(side, side)), false, Color(PINK, glow))


## Neonowa nitka: wystrzeliwuje z jednego końca, na końcu tak samo się zwija.
func _draw_seam(s: Array, shake: Vector2, out: float) -> void:
	var k := clampf((_t - s[3]) / 0.12, 0.0, 1.0)
	var gone := clampf(out * 1.5 - (s[3] - 0.5) * 0.8, 0.0, 1.0)
	if k <= 0.0 or gone >= 1.0:
		return
	var from: Vector2 = s[0] + shake
	var to: Vector2 = s[1] + shake
	var a := from.lerp(to, gone)
	var b := from.lerp(to, k)
	var w: float = s[2]
	var col: float = s[4]
	draw_line(a, b, Color(PINK, 0.14 * col), w * 4.5)
	draw_line(a, b, Color(PINK, 0.3 * col), w * 2.2)
	draw_line(a, b, Color(PINK, col), w)
	if w >= 9.0:                                           # grube nitki są przeszyte
		var dir := (b - a).normalized()
		var at := 0.0
		while at + 22.0 < a.distance_to(b):
			draw_line(a + dir * at, a + dir * (at + 22.0), Color(1, 0.87, 0.96, 0.9 * col), 3)
			at += 40.0


## Litera wycentrowana w punkcie, obrócona; rings = [[grubość obrysu, kolor], ...] od spodu.
func _letter(ch: String, at: Vector2, rot: float, fs: int, zoom: float, rings: Array, fill: Color) -> void:
	var font := Fonts.CREEPY
	var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_set_transform(at, rot, Vector2.ONE * zoom)
	var base := Vector2(-w / 2.0, fs * 0.34)
	for r in rings:
		draw_string_outline(font, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, r[0], r[1])
	draw_string(font, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fill)
	draw_set_transform(Vector2.ZERO)


func _title_rings(a: float) -> Array:
	return [[96, Color(CYAN, 0.1 * a)], [72, Color(CYAN, 0.16 * a)], [48, Color(CYAN, 0.3 * a)], [30, Color(CYAN, 0.55 * a)], [16, Color(CYAN, a)]]


## CLASS TRIAL: czarne litery w błękitnej poświacie; zapalając się, błyskają i zostawiają powidok.
func _draw_title_letter(l: Array, shake: Vector2, squash: float, out: float) -> void:
	var since: float = _t - l[4]
	if since <= 0.0:
		return
	var a := clampf(since / 0.06, 0.0, 1.0) * (1.0 - clampf(out * 1.6, 0.0, 1.0))
	if a <= 0.0:
		return
	var at: Vector2 = CENTER + (l[1] - CENTER) * squash + shake
	var flare := exp(-maxf(since - 0.06, 0.0) * 9.0)
	if flare > 0.03 and since > 0.06:                      # powidok odpływa na bok
		_letter(l[0], at + Vector2(-26, 22) * (1.0 - flare) * 1.6, l[2], l[3], squash * 1.04, [[18, Color(CYAN, 0.3 * flare * a)]], Color(CYAN, 0.6 * flare * a))
	var hum := 0.92 + 0.08 * sin(_t * 9.0 + l[1].x)
	_letter(l[0], at, l[2], l[3], squash, _title_rings(a * hum),
			Color(INK.lerp(Color(0.6, 0.92, 1.0), flare * 0.8), a))


## IN SESSION: spada (z wielkiego na właściwy rozmiar, coraz szybciej) i po uderzeniu lekko odbija.
func _draw_session(shake: Vector2, out: float, since: float) -> void:
	var zoom := 1.0
	var a := 1.0
	var lift := 0.0
	if since < 0.0:
		var k := 1.0 + since / DROP                        # 0..1
		zoom = lerpf(3.0, 1.0, k * k)
		lift = -520.0 * (1.0 - k * k)
		a = clampf(k * 5.0, 0.0, 1.0)
	else:
		zoom = 1.0 + 0.05 * exp(-since * 10.0) * sin(since * 34.0)
		a = 1.0 - out
	for l in SESSION:
		_letter(l[0], CENTER + (l[1] - CENTER) * zoom + Vector2(0, lift) + shake, l[2], l[3], zoom,
				[[40, Color(PINK, 0.2 * a)], [26, Color(PINK, 0.9 * a)], [14, Color(INK, a)]], Color(1, 1, 1, a))
