extends Control
## Wypowiedź w Nonstop Debate: słowa różnej wielkości ułożone schodkami, pojawiają się litera po
## literze; słabe punkty są największe. Szum (as_noise) to różowy szept, który zasłania punkty.

const STEP := 0.026              # s między kolejnymi literami
const SIZES := [52, 80, 60, 70]
const POINT_FS := 98
const NOISE_FS := 60
const MAX_W := 960.0
const STAGGER := [0.0, 90.0, 24.0, 130.0]
const ORANGE := Color("ffa51c")
const BLUE := Color("3fc4ff")
const NOISE := Color("ff6f9f")

var chars: Array = []            # {ch, pos (lewy koniec linii pisma), w, fs, point, order}
var points: Array = []           # {type, answers}
var time := 0.0                  # s od początku wypowiedzi
var flash := 0.0                 # 0..1: czerwony błysk po błędnym strzale
var broken := false              # rozbita (letter_burst.gd): nic już nie rysuje
var noise := false
var _rects: Array = []           # {rect, point}


func setup(text: String, kind: String, as_noise := false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	noise = as_noise
	var rows := _rows(_pieces(_parse(text, kind)))
	var y := 0.0
	var widest := 0.0
	var order := 0
	for r in rows.size():
		var tall := 0.0
		for p in rows[r]:
			tall = maxf(tall, p.fs)
		var x: float = STAGGER[r % 4] if rows.size() > 1 else 0.0
		for p in rows[r]:
			var f: Font = Fonts.BOLD
			var base := y + tall * 0.95
			for i in p.text.length():
				var a := f.get_string_size(p.text.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, p.fs).x
				var b := f.get_string_size(p.text.left(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, p.fs).x
				if p.text[i] != " ":
					chars.append({"ch": p.text[i], "pos": Vector2(x + a, base), "w": b - a, "fs": p.fs, "point": p.point, "order": order})
				order += 1
			_rects.append({"rect": Rect2(x - 12, base - p.fs * 0.9, p.w + 24, p.fs * 1.2), "point": p.point})
			x += p.w + p.gap
		widest = maxf(widest, x)
		y += tall * 1.06
	size = Vector2(widest, y)


## Tekst pocięty na kawałki po 1-3 słowa, każdy z własną wielkością.
func _pieces(segs: Array) -> Array:
	var out: Array = []
	var n := 0
	for s in segs.size():
		var txt: String = segs[s].text
		var point: int = segs[s].point
		if point < 0 and s > 0 and not txt.begins_with(" "):         # znak tuż za punktem, np. "?"
			var cut := txt.find(" ")
			var glued := txt if cut < 0 else txt.left(cut)
			out[-1].gap = 0.0
			out.append({"text": glued, "point": -1, "fs": out[-1].fs, "gap": 22.0, "glued": true})
			txt = "" if cut < 0 else txt.substr(cut)
		var part := ""
		for w in txt.split(" ", false):
			if part != "" and (part.length() + w.length() > 15 or part.count(" ") >= 2):
				out.append(_piece(part, point, n))
				n += 1
				part = ""
			part += (" " if part != "" else "") + w
		if part != "":
			out.append(_piece(part, point, n))
			n += 1
	for p in out:
		p["w"] = Fonts.BOLD.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, p.fs).x
	return out


func _piece(text: String, point: int, n: int) -> Dictionary:
	var fs: int = NOISE_FS if noise else (POINT_FS if point >= 0 else SIZES[n % SIZES.size()])
	return {"text": text, "point": point, "fs": fs, "gap": 22.0, "glued": false}


func _rows(pieces: Array) -> Array:
	var rows: Array = [[]]
	var x := 0.0
	for p in pieces:
		var last: Dictionary = rows[-1][-1] if not rows[-1].is_empty() else {}
		var fresh: bool = not last.is_empty() and not p.glued and not noise \
				and (x + p.w > MAX_W or p.point != last.point or last.glued)
		if fresh:
			rows.append([])
			x = 0.0
		rows[-1].append(p)
		x += p.w + p.gap
	return rows


func _parse(text: String, kind: String) -> Array:
	var out: Array = []
	var i := 0
	while i < text.length():
		var a := text.find("<", i)
		if a < 0:
			out.append({"text": text.substr(i), "point": -1})
			break
		if a > i:
			out.append({"text": text.substr(i, a - i), "point": -1})
		var b := text.find(">", a)
		if b < 0:
			b = text.length()
		var inner := text.substr(a + 1, b - a - 1)
		var ptype := kind
		if inner.begins_with("a:"):
			ptype = "agree"
			inner = inner.substr(2)
		elif inner.begins_with("c:"):
			ptype = "counter"
			inner = inner.substr(2)
		var answers := PackedStringArray()
		var bar := inner.find("|")
		if bar >= 0:
			answers = inner.substr(bar + 1).split(",", false)
			inner = inner.substr(0, bar)
		points.append({"type": ptype, "answers": answers})
		out.append({"text": inner, "point": points.size() - 1})
		i = b + 1
	return out


## Ile sekund zajmuje wypisanie całości.
func reveal_time() -> float:
	return (chars[-1].order + 1) * STEP if not chars.is_empty() else 0.0


func point_at(local: Vector2) -> int:
	for r in _rects:
		if r.point >= 0 and r.rect.has_point(local) and _shown(r.point):
			return r.point
	return -1


## Czy pod punktem jest jakiekolwiek słowo (celownik się wtedy powiększa).
func word_at(local: Vector2) -> bool:
	return not broken and _rects.any(func(r): return r.rect.has_point(local))


func _shown(point: int) -> bool:
	for c in chars:
		if c.point == point:
			return time >= c.order * STEP
	return false


func point_rects(p: int) -> Array:
	return _rects.filter(func(r): return r.point == p).map(func(r): return r.rect)


func color_of(point: int) -> Color:
	if noise:
		return NOISE
	if point < 0:
		return Color(0.93, 0.95, 1.0)
	return BLUE if points[point].type == "agree" else ORANGE


## Litery w układzie ekranu, do rozbicia (letter_burst.gd). only = tylko ten punkt, -2 = wszystko.
func glyphs(only := -2) -> Array:
	var xf := get_global_transform()
	var out: Array = []
	for c in chars:
		if (only > -2 and c.point != only) or time < c.order * STEP:
			continue
		out.append({"ch": c.ch, "pos": xf * (c.pos + Vector2(c.w / 2.0, -c.fs * 0.35)), "rot": xf.get_rotation(),
				"fs": c.fs * xf.get_scale().x, "col": color_of(c.point)})
	return out


func _process(_d: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if broken:
		return
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-400, -400, 2800, 1900))
	var font: Font = Fonts.BOLD
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
	for pass_n in 2:
		for c in chars:
			var a := clampf((time - c.order * STEP) / 0.16, 0.0, 1.0)
			if a <= 0.0:
				continue
			var p: Vector2 = c.pos + Vector2(26.0 * (1.0 - a), 0)
			var col := color_of(c.point)
			if pass_n == 0:                              # czarna obwódka i grubość liter
				var deep := Color(0.1, 0.05, 0.16) if c.point < 0 and not noise else col.darkened(0.72)
				draw_string_outline(font, p + Vector2(4, 5), c.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, c.fs, 14, Color(0.04, 0.0, 0.08, 0.75 * a))
				for e in [6, 4, 2]:
					draw_string(font, p + Vector2(e, e), c.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, c.fs, Color(deep, a))
			else:
				if c.point >= 0:
					col = col.lerp(Color.WHITE, 0.22 * pulse)
				draw_string(font, p, c.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, c.fs, Color(col.lerp(Color("ff4a2e"), flash), a))
