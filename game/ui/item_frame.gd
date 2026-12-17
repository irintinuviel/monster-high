extends Control
## Okienko z przedmiotem (jak w Danganronpie V3) i animacja zdobycia Kuli Prawdy.
##
## show_item(tex)  – biała ramka z obrazkiem przedmiotu w prawym górnym rogu, nad oknem dialogu
##                   (oglądanie dowodu w czasie śledztwa). Znika po końcu osi czasu albo hide_item().
## obtain(tex, title) – ramka przesuwa się na środek, przez ekran przelatuje różowa kula
##                   „OBTAINED TRUTH BULLET!” ze smugą światła. Ramka zostaje do końca osi czasu.
##
## Sygnały w osi czasu (game/autoload/flow.gd):
##   [signal arg="item ch1_sok"]            – pokaż obrazek Kuli Prawdy (game/data/kule/<id>.tres)
##   [signal arg="item res://art/...png"]   – pokaż dowolny obrazek
##   [signal arg="item off"]                – schowaj
##   [signal arg="bullet ch1_sok"]          – zdobycie Kuli Prawdy (ustawia też kule.<id> = true)

const PINK := Color("#ff4fae")
const PINK_HI := Color("#ffc2e4")
const INK := Color("#1d1024")
const BORDER := 14.0
## ramka w czasie oglądania (prawy górny róg, nad oknem dialogu)
const SIDE_RECT := Rect2(1250, 330, 560, 315)
## ramka przy zdobyciu Kuli Prawdy (środek)
const MID_RECT := Rect2(570, 250, 780, 439)
const FALLBACK := preload("res://art/trial/mh_crest.png")

var _tex: Texture2D
var _rect := SIDE_RECT
var _show := 0.0            # 0..1 pojawienie się ramki
var _pop := 1.0             # skala przy pojawieniu
var _streak := 0.0          # jasność smugi światła
var _bullet_x := -800.0     # środek kuli (px)
var _bullet_a := 0.0
var _title := ""
var _t := 0.0
var _tw: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	Dialogic.timeline_ended.connect(hide_item)


func _process(delta: float) -> void:
	_t += delta
	if visible:
		queue_redraw()


func show_item(tex: Texture2D) -> void:
	_kill()
	_tex = tex if tex != null else FALLBACK
	_rect = SIDE_RECT
	_streak = 0.0
	_bullet_a = 0.0
	visible = true
	_tw = create_tween().set_parallel()
	_tw.tween_property(self, "_show", 1.0, 0.18).from(0.0)
	_tw.tween_property(self, "_pop", 1.0, 0.25).from(0.86).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_item() -> void:
	if not visible:
		return
	_kill()
	_tw = create_tween()
	_tw.tween_property(self, "_show", 0.0, 0.15)
	_tw.tween_callback(func(): visible = false)


## Animacja zdobycia Kuli Prawdy. Nie czeka na gracza (dialog leci dalej, jak w grze).
func obtain(tex: Texture2D, title: String) -> void:
	_kill()
	if tex != null:
		_tex = tex
	elif _tex == null or not visible:
		_tex = FALLBACK
	_title = title
	var from := _rect if visible and _show > 0.5 else MID_RECT
	visible = true
	Sfx.play("bullet_obtained")
	_tw = create_tween()
	# ramka przesuwa się na środek (albo wskakuje, jeśli jej nie było)
	_tw.set_parallel()
	_tw.tween_property(self, "_show", 1.0, 0.2)
	_tw.tween_method(func(k: float): _rect = Rect2(from.position.lerp(MID_RECT.position, k),
			from.size.lerp(MID_RECT.size, k)), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "_pop", 1.0, 0.3).from(0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# smuga i kula wlatują z lewej i zatrzymują się nad ramką
	_tw.chain().tween_property(self, "_streak", 1.0, 0.12)
	_tw.tween_property(self, "_bullet_a", 1.0, 0.08)
	_tw.tween_property(self, "_bullet_x", 900.0, 0.32).from(-420.0).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_tw.chain().tween_interval(1.1)
	# i wylatują w prawo
	_tw.chain().tween_property(self, "_bullet_x", 2500.0, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_tw.tween_property(self, "_streak", 0.0, 0.45).set_delay(0.15)
	_tw.tween_property(self, "_bullet_a", 0.0, 0.1).set_delay(0.22)


func _kill() -> void:
	if _tw and _tw.is_valid():
		_tw.kill()


func _draw() -> void:
	if _show <= 0.0:
		return
	var r := _rect
	var c := r.get_center()
	r = Rect2(c - r.size * _pop / 2.0, r.size * _pop)
	var a := _show
	# cień
	draw_rect(Rect2(r.position + Vector2(8, 10), r.size), Color(0, 0, 0, 0.45 * a))
	# biała ramka z ciemnym obrysem i różowym akcentem
	draw_rect(r.grow(3), Color(INK, a))
	draw_rect(r, Color(1, 1, 1, a))
	var inner := r.grow(-BORDER)
	draw_rect(inner, Color(0.08, 0.04, 0.1, a))
	if _tex:
		var ts := _tex.get_size()
		var k := maxf(inner.size.x / ts.x, inner.size.y / ts.y)     # wypełnij, przytnij nadmiar
		var src_size := inner.size / k
		var src := Rect2((ts - src_size) / 2.0, src_size)
		draw_texture_rect_region(_tex, inner, src, Color(1, 1, 1, a))
	draw_rect(inner, Color(INK, a), false, 2.0)
	draw_rect(r.grow(-4), Color(PINK, 0.55 * a), false, 2.0)
	if _streak > 0.0:
		_draw_streak(c.y)
	if _bullet_a > 0.0:
		_draw_bullet(Vector2(_bullet_x, c.y))


## Pozioma smuga światła przez cały ekran, na wysokości środka ramki.
func _draw_streak(y: float) -> void:
	var s := _streak
	for i in 6:
		var h := 60.0 - i * 10.0
		draw_rect(Rect2(0, y - h / 2.0, 1920, h), Color(PINK.r, PINK.g, PINK.b, 0.06 * s))
	draw_rect(Rect2(0, y - 5, 1920, 10), Color(PINK_HI.r, PINK_HI.g, PINK_HI.b, 0.65 * s))
	draw_rect(Rect2(0, y - 1.5, 1920, 3), Color(1, 1, 1, 0.9 * s))
	# błysk wokół kuli
	if _bullet_a > 0.0:
		var bx := _bullet_x
		for i in 5:
			var rr := 140.0 - i * 24.0
			draw_circle(Vector2(bx + 120, y), rr, Color(PINK.r, PINK.g, PINK.b, 0.05 * s))


## Różowa kula (pocisk) z napisem, jak w menu Kul Prawdy.
func _draw_bullet(p: Vector2) -> void:
	var a := _bullet_a
	var w := 470.0
	var h := 64.0
	var body := Rect2(p - Vector2(w / 2.0, h / 2.0), Vector2(w, h))
	# zaokrąglony czubek z prawej (pół elipsy, jak czubek naboju)
	var tip := PackedVector2Array()
	var tc := body.position + Vector2(w - 10, h / 2.0)
	for i in 25:
		var ang := -PI / 2.0 + PI * i / 24.0
		tip.append(tc + Vector2(cos(ang) * 34.0, sin(ang) * h / 2.0))
	draw_colored_polygon(_grow_poly(tip, 4.0), Color(INK, a))
	draw_colored_polygon(tip, Color(PINK_HI, a))
	# łuska
	_round_rect(body.grow(4), 22.0, Color(INK, a))
	_round_rect(body, 20.0, Color(PINK, a))
	_round_rect(Rect2(body.position + Vector2(10, 6), Vector2(w - 20, h * 0.32)), 10.0, Color(1, 1, 1, 0.35 * a))
	draw_rect(Rect2(body.position + Vector2(18, 0), Vector2(10, h)), Color(INK, 0.55 * a))
	draw_rect(Rect2(body.position + Vector2(34, 0), Vector2(5, h)), Color(INK, 0.35 * a))
	var font: Font = Fonts.BOLD
	var txt := "OBTAINED TRUTH BULLET!"
	var fs := 30
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var tp := Vector2(body.position.x + 52 + (w - 70 - tw) / 2.0, p.y + fs * 0.36)
	draw_string_outline(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(INK, a))
	draw_string(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))


func _round_rect(r: Rect2, rad: float, col: Color) -> void:
	rad = minf(rad, minf(r.size.x, r.size.y) / 2.0)
	draw_rect(Rect2(r.position + Vector2(rad, 0), Vector2(r.size.x - rad * 2, r.size.y)), col)
	draw_rect(Rect2(r.position + Vector2(0, rad), Vector2(r.size.x, r.size.y - rad * 2)), col)
	for cp in [r.position + Vector2(rad, rad), r.position + Vector2(r.size.x - rad, rad),
			r.position + Vector2(rad, r.size.y - rad), r.end - Vector2(rad, rad)]:
		draw_circle(cp, rad, col)


func _grow_poly(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var g := Geometry2D.offset_polygon(pts, d)
	return g[0] if not g.is_empty() else pts
