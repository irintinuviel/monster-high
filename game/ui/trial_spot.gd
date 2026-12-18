extends "res://game/ui/trial_question.gd"
## Spot selection na rozprawie: pytanie z polem "spot" w game/data/questions.gd.
## Gracz wskazuje celownikiem właściwe miejsce na obrazku pokoju.
##
## Przebieg: pytanie w okienku -> ramka z mgłą, z której wyłania się pokój -> celownik ->
## zatwierdzenie: najazd na wskazane miejsce i powrót do Frankie -> GOT IT! albo pomyłka.

const REVEAL := preload("res://game/ui/spot_reveal.gdshader")
const AREA := Rect2(290, 172, 1340, 752)     # tu mieści się obrazek
const LIME := Color("b6ff3c")
const REVEAL_TIME := 0.95
const READY_TIME := 1.15                     # dopiero potem rusza czas i można celować
const SPEED := 760.0                         # celownik z klawiatury i pada, px/s

var _card: Control               # ramka z obrazkiem (przybliża się po zatwierdzeniu)
var _photo: TextureRect
var _mat: ShaderMaterial
var _top: Control               # celownik i tabliczka z tytułem, nad obrazkiem
var _size := Vector2.ONE         # wymiary obrazka w jednostkach, w których podane są miejsca
var _places: Array = []          # {name, poly, right}
var _spot_at := Vector2.ZERO
var _spot_to := Vector2.ZERO
var _spot_a := 0.0                # widoczność celownika
var _spot_k := 1.0                # jego wielkość (kurczy się po zatwierdzeniu)
var _frozen := false


func _ready() -> void:
	super()
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.visible = false
	_card.draw.connect(_draw_card)
	add_child(_card)
	_mat = ShaderMaterial.new()
	_mat.shader = REVEAL
	_photo = TextureRect.new()
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo.material = _mat
	_card.add_child(_photo)
	_top = Control.new()
	_top.size = Vector2(1920, 1080)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	add_child(_top)
	move_child(_card, 0)                     # serca i okienko z kwestiami zostają na wierzchu
	move_child(_top, 1)


func _default_time() -> float:
	return 30.0


func _load_question(id: String) -> Dictionary:
	var q: Dictionary = super(id).duplicate(true)
	return q if q.is_empty() else _prepare(id, q)


## Obrazek i miejsca z wpisu w questions.gd; {} gdy czegoś brakuje.
func _prepare(id: String, q: Dictionary) -> Dictionary:
	_places.clear()
	var spots: Array = q.spot if q.spot is Array else [q.spot]
	var tex: Texture2D = null
	if q.has("room"):
		tex = _read_room(q.room, spots)
	elif q.has("image"):
		tex = load(q.image)
		_size = tex.get_size() if tex != null else Vector2.ONE
	for s in spots:
		if s is Rect2:
			_places.append({"name": "", "right": true, "poly": PackedVector2Array([s.position,
					Vector2(s.end.x, s.position.y), s.end, Vector2(s.position.x, s.end.y)])})
	if tex == null or not _places.any(func(p): return p.right):
		push_warning("Pytanie '%s': nie ma obrazka albo miejsca %s" % [id, spots])
		return {}
	_photo.texture = tex
	var k := minf(AREA.size.x / _size.x, AREA.size.y / _size.y)
	_card.size = _size * k
	_card.position = AREA.get_center() - _card.size / 2
	_photo.size = _card.size
	q.answers = []                           # wypełnia się wskazanym miejscem
	return q


## Tło i hotspoty prosto ze sceny pokoju, bez wchodzenia do niej.
func _read_room(room: String, spots: Array) -> Texture2D:
	var path := "res://game/rooms/%s.tscn" % room
	if not ResourceLoader.exists(path):
		return null
	var scene: Node = load(path).instantiate()
	var bg: Sprite2D = scene.get_node_or_null("Background")
	var tex: Texture2D = null
	if bg != null and bg.texture != null:
		tex = bg.texture
		_size = tex.get_size() * bg.scale
	var holder := scene.get_node_or_null("Hotspots")
	if holder != null:
		for area in holder.get_children():
			for shape in area.get_children():
				if shape is CollisionPolygon2D:
					var label: String = area.get("label") if area is Hotspot else ""
					_places.append({"name": label, "right": label in spots or String(area.name) in spots,
							"poly": area.transform * shape.transform * shape.polygon})
	scene.free()
	return tex


func _round() -> int:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_p = 0.0
	_spot_a = 0.0
	_spot_k = 1.0
	_frozen = false
	_asking = false
	_card.visible = false
	if _scene != null:
		_scene.trial_command(PackedStringArray(["pose", "Frankie", "thinking"]))
	_camera("evidence")
	await _say("", _q.text, true)
	# ramka z mgłą i wyłaniający się pokój
	_open = 0.0
	_q_left = _q_total
	_tick = 0
	_spot_at = _card.position + _card.size * Vector2(0.5, 0.92)      # nie na środku: tam często jest odpowiedź
	_spot_to = _spot_at
	_card.scale = Vector2.ONE
	_card.modulate.a = 0.0
	_card.visible = true
	_mat.set_shader_parameter("p", 0.0)
	create_tween().tween_property(_card, "modulate:a", 1.0, 0.1)
	create_tween().tween_property(self, "_p", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(_mat, "shader_parameter/p", 1.0, REVEAL_TIME).set_delay(0.12)
	Sfx.play("question_spot")
	_state = "question"
	var i: int = await _answer
	_state = "busy"
	_frozen = true
	_box.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tw := create_tween()
	if i >= 0:
		# tabliczki odlatują, obraz rusza na wskazane miejsce i przechodzi w Frankie
		Sfx.play("question_confirm")
		_card.pivot_offset = _spot_at - _card.position
		tw.tween_interval(0.1)
		tw.tween_property(_card, "scale", Vector2.ONE * 1.6, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(self, "_p", 0.0, 0.18)
		tw.parallel().tween_property(_card, "modulate:a", 0.0, 0.12).set_delay(0.16)
		tw.tween_property(self, "_spot_k", 0.3, 0.16)
		tw.parallel().tween_property(self, "_spot_a", 0.0, 0.16)
		tw.tween_interval(0.25)
	else:
		tw.tween_property(self, "_p", 0.0, 0.2)
		tw.parallel().tween_property(_card, "modulate:a", 0.0, 0.2)
		tw.parallel().tween_property(self, "_spot_a", 0.0, 0.1)
	await tw.finished
	_card.visible = false
	return i


## Co wskazuje celownik. Właściwe miejsce ma mały zapas na brzegach.
func _confirm() -> void:
	if _state != "question" or _open < READY_TIME:
		return
	_spot_at = _spot_to
	var at := (_spot_at - _card.position) / _card.size * _size
	var slack := 14.0 / _card.size.x * _size.x
	var hit := {}
	for p in _places:
		var near: bool = Geometry2D.is_point_in_polygon(at, p.poly)
		if p.right and not near:
			for j in 8:
				near = near or Geometry2D.is_point_in_polygon(at + Vector2.from_angle(j * TAU / 8.0) * slack, p.poly)
		if near and (hit.is_empty() or p.right):
			hit = p
	var a := {"right": hit.get("right", false)}
	var reply: Array = _q.get("wrong", {}).get(hit.get("name", ""), [])
	if not reply.is_empty():
		a.wrong_who = reply[0]
		a.wrong = reply[1]
	_q.answers = [a]
	_answer.emit(0)


# ---------------------------------------------------------------- sterowanie

func _process(delta: float) -> void:
	super(delta)
	if not visible or not _card.visible:
		return
	if _state == "question" and _open > READY_TIME - 0.2:
		_spot_a = minf(_spot_a + delta * 5.0, 1.0)
	if _state == "question" and not _asking and not _frozen and _open > READY_TIME:
		var dir := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if dir.length() < 0.2:
			dir = Vector2.ZERO
		else:
			_pad = true
		dir.x += _held([KEY_D, KEY_RIGHT], JOY_BUTTON_DPAD_RIGHT) - _held([KEY_A, KEY_LEFT], JOY_BUTTON_DPAD_LEFT)
		dir.y += _held([KEY_S, KEY_DOWN], JOY_BUTTON_DPAD_DOWN) - _held([KEY_W, KEY_UP], JOY_BUTTON_DPAD_UP)
		_move_to(_spot_to + dir.limit_length() * SPEED * delta)
	if not _frozen:
		_spot_at = _spot_at.lerp(_spot_to, 1.0 - exp(-24.0 * delta))
	_top.queue_redraw()


func _held(keys: Array, button: JoyButton) -> float:
	return 1.0 if keys.any(func(k): return Input.is_physical_key_pressed(k)) or Input.is_joy_button_pressed(0, button) else 0.0


func _move_to(pos: Vector2) -> void:
	_spot_to = pos.clamp(_card.position, _card.position + _card.size)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _state != "question":
		super(event)
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadButton:
		_pad = true
	elif event is InputEventKey or event is InputEventMouse:
		_pad = false
	if _open < READY_TIME:
		return
	if event is InputEventMouseMotion:
		if not _asking:
			_move_to(event.position)
			# nad obrazkiem zamiast kursora jest celownik
			var over := Rect2(_card.position, _card.size).has_point(event.position)
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if over else Input.MOUSE_MODE_VISIBLE
		return
	if not event.is_pressed() or event.is_echo():
		return
	if _asking:                              # pytanie na wierzchu: dowolny przycisk je chowa
		if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
			_show_question(false)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if _question_rect().has_point(event.position):
			_show_question(true)
		elif _confirm_rect().has_point(event.position):
			_confirm()
		elif Rect2(_card.position, _card.size).has_point(event.position):
			_move_to(event.position)
			_confirm()
	elif event is InputEventKey:
		match event.physical_keycode:
			KEY_Q:
				_show_question(true)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm()
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_X:
				_show_question(true)
			JOY_BUTTON_A:
				_confirm()


# ---------------------------------------------------------------- rysowanie

func _draw() -> void:
	if not _card.visible:
		return
	var t := Time.get_ticks_msec() / 1000.0
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.04, 0.01, 0.08, 0.72 * _p))
	# przekrzywiona, przeszyta plansza za obrazkiem; wysuwa się chwilę po nim
	var k := clampf((_open - 0.1) / 0.2, 0.0, 1.0) * _p
	if k > 0.0:
		var half := _card.size / 2 + Vector2(22, 8)
		draw_set_transform(_card.position + _card.size / 2, -0.075 * k + sin(t * 0.8) * 0.004, Vector2.ONE)
		draw_rect(Rect2(-half, half * 2), Color(Color("7b2bd6"), k))
		for i in 24:
			draw_rect(Rect2(-half.x + i * half.x / 12.0, -half.y, 20, half.y * 2), Color(1, 0.3, 0.75, 0.16 * k))
		draw_rect(Rect2(-half, half * 2), Color(PINK, k), false, 6)
		for i in int(half.x * 2 / 32) - 1:
			for s in [-1.0, 1.0]:
				var x := -half.x + 20 + i * 32.0
				draw_line(Vector2(x, (half.y - 16) * s), Vector2(x + 17, (half.y - 16) * s), Color(1, 0.8, 0.95, 0.7 * k), 3)
	# dolne tabliczki: sterowanie z lewej, zegar z prawej
	draw_set_transform(Vector2((_p - 1.0) * 860.0, 0))
	_draw_bar()
	var off := (1.0 - _p) * 560.0
	draw_set_transform(Vector2(off, 0))
	var plate := PackedVector2Array([Vector2(1500, 978), Vector2(2500, 978), Vector2(2500, 1052), Vector2(1458, 1052)])
	draw_colored_polygon(plate, Color(INK, 0.95))
	draw_polyline(PackedVector2Array([plate[1], plate[0], plate[3], plate[2]]), PINK, 5)
	_draw_time(_p, t, Vector2(1576, 1034))
	draw_set_transform(Vector2.ZERO)


func _draw_card() -> void:
	var r := Rect2(Vector2.ZERO, _card.size)
	_card.draw_rect(r.grow(12), INK)
	_card.draw_rect(r.grow(8), Color("ffd3ec"))


func _draw_top() -> void:
	if not _card.visible:
		return
	_draw_title()
	if _spot_a > 0.0:
		_draw_reticle()


## Neonowa tabliczka SPOT SELECTION w lewym górnym rogu, obok logo.
func _draw_title() -> void:
	var lit := clampf((_open - 0.08) / 0.05, 0.0, 1.0) * _p
	if _open > 0.16 and _open < 0.22:            # neon zapala się z mrugnięciem
		lit *= 0.25
	if lit <= 0.0:
		return
	var o := _top
	o.draw_set_transform(Vector2(236 - (1.0 - _p) * 800.0, 30), -0.045)
	var pts := PackedVector2Array([Vector2(0, 24), Vector2(560, 8), Vector2(634, 74), Vector2(548, 138), Vector2(22, 130), Vector2(0, 24)])
	o.draw_colored_polygon(pts, Color(INK, 0.95 * lit))
	o.draw_polyline(pts, Color(PINK, 0.3 * lit), 18)
	o.draw_polyline(pts, Color(PINK, lit), 7)
	o.draw_polyline(pts, Color(1, 0.85, 0.95, lit), 2)
	var at := Vector2(48, 98)
	o.draw_string_outline(Fonts.CREEPY, at, "SPOT SELECTION", HORIZONTAL_ALIGNMENT_LEFT, 520, 72, 22, Color(CYAN, 0.2 * lit))
	o.draw_string_outline(Fonts.CREEPY, at, "SPOT SELECTION", HORIZONTAL_ALIGNMENT_LEFT, 520, 72, 8, Color(CYAN, 0.75 * lit))
	o.draw_string(Fonts.CREEPY, at, "SPOT SELECTION", HORIZONTAL_ALIGNMENT_LEFT, 520, 72, Color(0.95, 1, 1, lit))
	o.draw_set_transform(Vector2.ZERO)


## Celownik: linie przez cały ekran i dwie trumienki, które na zmianę wypełniają się i gasną.
func _draw_reticle() -> void:
	var o := _top
	var t := Time.get_ticks_msec() / 1000.0
	var a := _spot_a
	var grow := a if not _frozen else 1.0        # linie zbiegają się od brzegów ekranu
	var line := Color(LIME, 0.9 * a)
	var gap := 12.0 * _spot_k
	for s in [[Vector2(0, _spot_at.y), _spot_at + Vector2(-gap, 0)], [Vector2(1920, _spot_at.y), _spot_at + Vector2(gap, 0)],
			[Vector2(_spot_at.x, 0), _spot_at + Vector2(0, -gap)], [Vector2(_spot_at.x, 1080), _spot_at + Vector2(0, gap)]]:
		var end: Vector2 = s[0].lerp(s[1], grow)
		o.draw_line(s[0], end, Color(INK, 0.45 * a), 7)
		o.draw_line(s[0], end, line, 3)
	var beat := fmod(t, 0.9)
	var fill := 1.0 if _frozen else clampf(1.0 - beat / 0.55, 0.0, 1.0)
	var k := _spot_k * lerpf(0.4, 1.0, grow) * (1.0 + 0.06 * fill)
	var big := _coffin(_spot_at, 118 * k, 150 * k)
	var small := _coffin(_spot_at, 46 * k, 58 * k)
	o.draw_colored_polygon(big, Color(LIME, 0.32 * fill * a))
	for shape in [big, small]:
		shape.append(shape[0])
		o.draw_polyline(shape, Color(INK, 0.6 * a), 10)
		o.draw_polyline(shape, Color(LIME, a), 5)
	o.draw_circle(_spot_at, 5 * k, Color(1, 1, 1, a))
