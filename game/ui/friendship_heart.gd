extends RefCounted
## Serce przyjaźni z Report Card: 6 kawałków z poszarpanymi brzegami.
## Używają go: karta ucznia (game/ui/report_card.gd) i plansza zdobycia fragmentu
## (game/ui/friendship_fragment.gd).

const MAX_LEVEL := 6
const PINK := Color("#ff2e8b")


static func heart_points(scale: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 72:
		var t := TAU * k / 72.0
		var x := 16 * pow(sin(t), 3)
		var y := -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))
		pts.append(Vector2(x, y + 2) * scale)
	return pts


## Rysuje serce na ci (środek w (0,0)), s = skala (4.1 = serce z Report Card).
## lv kawałków jest wypełnionych; kawałek nr fresh (0..5) dostaje świeży błysk o sile glow (0..1).
static func paint(ci: CanvasItem, lv: int, s: float, fresh := -1, glow := 0.0) -> void:
	var n := MAX_LEVEL
	var heart := heart_points(s)
	# cień i biała obwódka
	ci.draw_colored_polygon(Geometry2D.offset_polygon(heart, 9)[0], Color("#2a0f3d"))
	ci.draw_colored_polygon(Geometry2D.offset_polygon(heart, 5)[0], Color.WHITE)
	ci.draw_colored_polygon(heart, Color("#3a1d4e"))
	# kawałki: kliny z poszarpanymi brzegami, od środka serca
	var c := Vector2(0, 1) * s
	for k in n:
		var a0 := -PI / 2 + TAU * k / n
		var a1 := -PI / 2 + TAU * (k + 1) / n
		var wedge := PackedVector2Array([c])
		wedge.append_array(crack(c, a0, s, k))
		var far := 40.0 * s
		for j in 9:
			var a := lerpf(a0, a1, j / 8.0)
			wedge.append(c + Vector2(cos(a), sin(a)) * far)
		var back := crack(c, a1, s, (k + 1) % n)
		back.reverse()
		wedge.append_array(back)
		for frag in Geometry2D.intersect_polygons(heart, wedge):
			var shrunk := Geometry2D.offset_polygon(frag, -2.2)
			if shrunk.is_empty():
				continue
			var p: PackedVector2Array = shrunk[0]
			if k < lv:
				ci.draw_colored_polygon(p, PINK.lerp(Color.WHITE, glow) if k == fresh else PINK)
				# odblask w górnej części kawałka
				var hi := Geometry2D.offset_polygon(p, -5.0)
				if not hi.is_empty():
					var top := Geometry2D.intersect_polygons(hi[0], PackedVector2Array([
						Vector2(-200, -200), Vector2(200, -200), Vector2(200, -12 * s), Vector2(-200, -2 * s)]))
					for tp in top:
						ci.draw_colored_polygon(tp, Color(1, 0.62, 0.82))
			else:
				ci.draw_colored_polygon(p, Color("#4b2a63"))
			var outline := p.duplicate()
			outline.append(p[0])
			ci.draw_polyline(outline, Color("#1c0c26") if k < lv else Color("#7a4f99"), 2.0, true)


## Poszarpana linia pęknięcia od środka serca w kierunku a.
static func crack(c: Vector2, a: float, s: float, seed_k: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var dir := Vector2(cos(a), sin(a))
	var nrm := Vector2(-dir.y, dir.x)
	var offs := [0.0, 1.6, -1.4, 1.2, -1.0, 0.0]
	for j in range(1, 6):
		var o: float = offs[j] * (1.0 if seed_k % 2 == 0 else -1.0)
		pts.append(c + dir * (j * 5.0 * s) + nrm * o * s)
	pts.append(c + dir * 40.0 * s)
	return pts


