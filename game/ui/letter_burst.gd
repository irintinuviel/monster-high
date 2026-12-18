extends Control
## Litery pękają na kawałki (debata: trafione słowa, odbita Kula, szum; scena AGREE).
## Litery są raz rysowane do tekstury, a potem wycinane z niej odłamki. Znika samo.

const PAD := 14.0
const ATLAS_W := 2000.0

var _bits: Array = []            # {pts, uv, pos, vel, rot, vrot, sc, grow, delay, life}
var _t := 0.0
var _end := 0.0
var _gravity := 0.0
var _vp: SubViewport


## glyphs = [{ch, pos (środek), rot, fs, col, delay?}], at = miejsce uderzenia.
## soft = kawałki powoli płyną i rosną ku widzowi (dobre trafienie), inaczej odskakują i spadają.
func setup(glyphs: Array, at: Vector2, soft := false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gravity = 160.0 if soft else 900.0
	var x := 0.0
	var y := 0.0
	var tall := 0.0
	var cells: Array = []
	for g in glyphs:
		var fs := maxi(int(g.fs), 8)
		var w := Fonts.BOLD.get_string_size(g.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var cell := Vector2(w + PAD * 2.0, fs * 1.25 + PAD)
		if x + cell.x > ATLAS_W:
			x = 0.0
			y += tall
			tall = 0.0
		cells.append({"g": g, "fs": fs, "rect": Rect2(Vector2(x, y), cell)})
		x += cell.x
		tall = maxf(tall, cell.y)
	if cells.is_empty():
		queue_free()
		return
	_vp = SubViewport.new()
	_vp.size = Vector2i(int(ATLAS_W), int(y + tall) + 2)
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := Control.new()
	sheet.size = _vp.size
	sheet.draw.connect(func():
		for c in cells:
			var base: Vector2 = c.rect.position + Vector2(PAD, c.fs * 0.97 + PAD / 2.0)
			sheet.draw_string_outline(Fonts.BOLD, base, c.g.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, c.fs, 8, Color(c.g.col.darkened(0.75)))
			sheet.draw_string(Fonts.BOLD, base, c.g.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, c.fs, c.g.col))
	_vp.add_child(sheet)
	add_child(_vp)
	for c in cells:
		_cut(c, at, soft)
	for b in _bits:
		_end = maxf(_end, b.delay + b.life)


## Część liter zostaje cała, reszta pęka na 3-5 kawałków.
func _cut(c: Dictionary, at: Vector2, soft: bool) -> void:
	var r: Rect2 = c.rect
	var polys: Array = []
	if randf() < 0.3:
		polys.append(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]))
	else:
		var mid := r.position + r.size * Vector2(randf_range(0.3, 0.7), randf_range(0.35, 0.65))
		var rim := [r.position, r.position + Vector2(r.size.x * randf_range(0.25, 0.75), 0), r.position + Vector2(r.size.x, 0),
				r.position + Vector2(r.size.x, r.size.y * randf_range(0.3, 0.7)), r.end, r.position + Vector2(0, r.size.y)]
		var i := 0
		while i < rim.size():
			var poly := PackedVector2Array([mid, rim[i], rim[(i + 1) % rim.size()]])
			i += 1
			if i < rim.size() and randf() < 0.5:
				poly.append(rim[(i + 1) % rim.size()])
				i += 1
			polys.append(poly)
	var tex := Vector2(_vp.size)
	for poly in polys:
		var cen := Vector2.ZERO
		for p in poly:
			cen += p / poly.size()
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		for p in poly:
			pts.append(p - cen)
			uv.append(p / tex)
		var pos: Vector2 = c.g.pos + (cen - r.get_center()).rotated(c.g.rot)
		var away := (pos - at).normalized().rotated(randf_range(-0.8, 0.8))
		if away == Vector2.ZERO:
			away = Vector2.from_angle(randf() * TAU)
		var near := exp(-pos.distance_to(at) / 260.0)
		var force := (randf_range(60, 230) + 260.0 * near) if soft else (randf_range(180, 620) + 260.0 * near)
		_bits.append({"pts": pts, "uv": uv, "pos": pos, "vel": away * force - Vector2(0, 40.0 if soft else 220.0),
				"rot": c.g.rot, "vrot": randf_range(-3.2, 3.2) * (1.0 if soft else 2.6), "sc": 1.0,
				"grow": randf_range(0.0, 0.5) + (1.5 if soft and randf() < 0.16 else 0.0),
				"delay": c.g.get("delay", 0.0), "life": randf_range(1.15, 1.5) if soft else randf_range(0.6, 1.0)})


func _process(delta: float) -> void:
	_t += delta
	if _t >= _end:
		queue_free()
		return
	for b in _bits:
		if _t < b.delay:
			continue
		b.vel.y += _gravity * delta
		b.vel *= 1.0 - minf(1.1 * delta, 0.5)
		b.pos += b.vel * delta
		b.rot += b.vrot * delta
		b.sc += b.grow * delta
	queue_redraw()


func _draw() -> void:
	if _vp == null:
		return
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-300, -300, 2520, 1680))
	var tex := _vp.get_texture()
	for b in _bits:
		var left: float = b.delay + b.life - _t
		if _t < b.delay or left <= 0.0:
			continue
		draw_set_transform(b.pos, b.rot, Vector2.ONE * b.sc)
		draw_colored_polygon(b.pts, Color(1, 1, 1, clampf(left / 0.3, 0.0, 1.0)), b.uv, tex)
	draw_set_transform(Vector2.ZERO)
