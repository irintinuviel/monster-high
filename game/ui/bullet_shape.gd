extends RefCounted
## Kształt Kuli Prawdy: kryza z tyłu, łuska z napisem, ostrołukowy czubek za łukowatym szwem.
## Używają go debata (nonstop_debate.gd) i okienko zdobycia Kuli (item_frame.gd).

const TILT := -0.05                  # kule z napisem są lekko uniesione czubkiem do góry
const TIP := 1.25                    # długość czubka (w wysokościach kuli)
const RIM := 0.32                    # szerokość kryzy
const INK := Color(0.13, 0.01, 0.1)


## Długość kuli, w której zmieści się napis.
static func width(title: String, font: Font, fs: int, h: float) -> float:
	return font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + h * (RIM + TIP + 0.5)


## left = środek tylnej krawędzi; title "" = sama kula. glow 0..1 to poświata.
static func draw(ci: CanvasItem, left: Vector2, h: float, w: float, title: String, font: Font, fs: int,
		a := 1.0, glow := 0.0, rot := TILT, col := Color("ff4fae")) -> void:
	ci.draw_set_transform(left, rot)
	if glow > 0.0:
		for i in 6:
			_fill(ci, _outline(h + 6.0 + i * 5.0, w + 4.0 + i * 3.0, -2.0 - i * 2.5), Color(col, 0.11 * glow * a))
	var shape := _outline(h, w, 0.0)
	_fill(ci, shape, Color(col, a))
	# cień pod górną krawędzią: zaczyna się za kryzą i biegnie aż na czubek
	var n := 28
	var x0 := h * (RIM + 0.15)
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	var cols := PackedColorArray()
	for i in n + 1:
		var x := lerpf(x0, w - h * 0.06, float(i) / n)
		var y := _half(x, h, w)
		top.append(Vector2(x, -y * 0.93))
		low.append(Vector2(x, -y * 0.66))
		cols.append(Color(INK, a * 0.92 * smoothstep(0.0, 0.35, float(i) / n)))
	low.reverse()
	top.append_array(low)
	var back := cols.duplicate()
	back.reverse()
	cols.append_array(back)
	ci.draw_polygon(top, cols)
	# szwy: za kryzą i przed czubkiem
	var lw := maxf(h * 0.045, 1.5)
	for x in [h * RIM, w - h * TIP]:
		ci.draw_polyline(_arc(x, h, 0.5), Color(INK, a), lw, true)
	if title != "":
		var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var mid := (h * RIM + w - h * TIP) / 2.0
		ci.draw_string(font, Vector2(mid - tw / 2.0, h * 0.09 + fs * 0.36), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, a))
	ci.draw_set_transform(Vector2.ZERO)


## Połowa wysokości kuli w punkcie x: łuska prosta, czubek zwęża się ostrołukiem.
static func _half(x: float, h: float, w: float) -> float:
	var s := clampf((x - (w - h * TIP)) / (h * TIP), 0.0, 1.0)
	return h / 2.0 * pow(1.0 - s * s, 0.78)


## Pionowy łuk wybrzuszony w stronę kryzy.
static func _arc(x: float, h: float, half: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var k := lerpf(-1.0, 1.0, i / 12.0)
		pts.append(Vector2(x + h * 0.17 * (k * k - 0.6), k * h * half))
	return pts


static func _outline(h: float, w: float, x: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in _arc(x, h, 0.54):                                   # kryza jest odrobinę szersza od łuski
		pts.append(p)
	pts.append(Vector2(x + h * (RIM - 0.06), h * 0.54))
	pts.append(Vector2(x + h * (RIM + 0.06), h * 0.5))
	var tip := PackedVector2Array()
	for i in 25:
		var px := w - h * TIP + h * TIP * sin(PI / 2.0 * i / 24.0)
		tip.append(Vector2(px, _half(px, h, w)))
	pts.append_array(tip)
	for i in range(23, -1, -1):
		pts.append(Vector2(tip[i].x, -tip[i].y))
	pts.append(Vector2(x + h * (RIM + 0.06), -h * 0.5))
	pts.append(Vector2(x + h * (RIM - 0.06), -h * 0.54))
	return pts


static func _fill(ci: CanvasItem, pts: PackedVector2Array, c: Color) -> void:
	ci.draw_colored_polygon(pts, c)
	if c.a > 0.9:                                                # gładkie krawędzie
		var edge := pts.duplicate()
		edge.append(pts[0])
		ci.draw_polyline(edge, c, 1.5, true)
