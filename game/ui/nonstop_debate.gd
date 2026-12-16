extends Control
## Nonstop Debate: wypowiedzi przelatują przez ekran, a gracz strzela Kulami Prawdy
## w świecące punkty. Pomarańczowe = sprzeciw (No, that's wrong!), niebieskie = zgoda (I agree!).
## Część punktów to wabiki. Dane debat: game/data/debates.gd. Start: sygnał "debate <id>".
##
## Mysz = celownik, lewy klik = strzał, kółko myszy / Q / E = wybór Kuli.
## Po błędzie mówiący zwraca Frankie uwagę, ekran się trzęsie, Frankie traci kawałek serca
## (game/ui/trial_hearts.gd) i debata zaczyna się od nowa. Gdy serca się skończą: Try again.

signal _advance
signal _done

const DATA := preload("res://game/data/debates.gd")
const HEARTS := preload("res://game/ui/trial_hearts.gd")
const C_COUNTER := Color("ff9a1f")
const C_AGREE := Color("3fc4ff")
const ENTER := 0.35
const EXIT := 0.3
const SHOT_TIME := 0.16
const CENTERS := [Vector2(960, 430), Vector2(900, 560), Vector2(1010, 390), Vector2(950, 600)]

var _type := "counter"
var _stmts: Array = []        # [{who, pose, text, wrong, wrong_who, node, life, preset, center}]
var _bullets: Array = []      # [{id, title}]
var _sel := 0
var _idx := -1
var _t := 0.0
var _state := "off"           # off | play | busy | talk | over
var _scene: Node
var _hearts: Control
var _reticle := Vector2(960, 540)
var _hover := -1
var _shot := {}               # lecąca Kula: {from, to, t}
var _shards: Array = []
var _box: Control
var _box_name: Label
var _box_text: Label
var _cut: Control
var _over: Control
var _hint: Label


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hearts = HEARTS.new()
	add_child(_hearts)
	_hearts.position = Vector2(960 - _hearts.size.x / 2.0, 26)
	_build_box()
	_hint = Label.new()
	_hint.text = "Mouse - aim     Click - shoot     Q / E / wheel - change Truth Bullet"
	_hint.add_theme_font_override("font", Fonts.BOLD)
	_hint.add_theme_font_size_override("font_size", 24)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	_hint.add_theme_color_override("font_outline_color", Color(0.1, 0.0, 0.12))
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(0, 1030)
	_hint.size = Vector2(1920, 40)
	add_child(_hint)


func is_running() -> bool:
	return _state != "off"


## Cała debata; wraca, gdy gracz trafi właściwy punkt właściwą Kulą.
func play(id: String) -> void:
	var data: Dictionary = DATA.DEBATES.get(id, {})
	if data.is_empty():
		push_warning("Nie ma debaty '%s' w game/data/debates.gd" % id)
		return
	_type = data.get("type", "counter")
	_load_bullets(data.get("bullets", []))
	_load_statements(data.get("statements", []))
	if _stmts.is_empty():
		return
	Dialogic.paused = true
	if Dialogic.has_subsystem("Text"):
		Dialogic.Text.hide_textbox(true)
	_scene = get_tree().current_scene
	if _scene != null and not _scene.has_method("focus"):
		_scene = null
	if GameState.trial_hp <= 0:
		GameState.trial_hp = GameState.TRIAL_HEART_PIECES
	if _scene != null:
		var music = _scene.get("debate_music")
		if music:
			Hud.play_music(music)
		await _scene.spin(2.9, 1.75, "NONSTOP DEBATE", 1.5, 12.0, _seat_angle(_stmts[0].who))
		Dialogic.paused = true
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_reticle = get_global_mouse_position()
	_restart()
	await _done
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for s in _stmts:
		if is_instance_valid(s.node):
			s.node.queue_free()
	_stmts.clear()
	visible = false
	_state = "off"


func _load_bullets(ids: Array) -> void:
	_bullets.clear()
	var all := {}
	for item in GameState.all_evidence():
		all[item.id] = item.title
	for bid in ids:
		_bullets.append({"id": bid, "title": all.get(bid, bid)})
	_sel = 0


func _load_statements(list: Array) -> void:
	_stmts.clear()
	for i in list.size():
		var d: Dictionary = list[i]
		var node := Statement.new()
		node.setup(d.get("text", ""), _type)
		node.visible = false
		add_child(node)
		move_child(node, 0)
		var chars := String(d.get("text", "")).length()
		_stmts.append({
			"who": d.get("who", ""), "pose": d.get("pose", ""),
			"wrong": d.get("wrong", ""), "wrong_who": d.get("wrong_who", ""),
			"node": node, "life": clampf(2.2 + chars * 0.045, 3.2, 7.0),
			"preset": i % 4, "center": CENTERS[(i * 3) % CENTERS.size()],
		})


func _restart() -> void:
	_idx = -1
	_state = "play"
	_next()


func _next() -> void:
	_idx = (_idx + 1) % _stmts.size()
	for j in _stmts.size():
		_stmts[j].node.visible = j == _idx
	_t = 0.0
	var s: Dictionary = _stmts[_idx]
	s.node.visible = true
	if _scene != null:
		if s.pose != "" and _scene.has_method("_set_pose"):
			_scene.call("_set_pose", s.who, s.pose)
		_scene.focus(s.who)


func _seat_angle(who: String) -> float:
	if _scene == null:
		return NAN
	var seats = _scene.get("_seats")
	var shared: Dictionary = _scene.get_script().get_script_constant_map().get("SHARED", {})
	var seat: String = shared.get(who, who)
	if seats is Dictionary and seats.has(seat):
		return seats[seat].angle
	return NAN


# ---------------------------------------------------------------- ruch wypowiedzi

func _process(delta: float) -> void:
	if not visible:
		return
	_reticle = get_global_mouse_position()
	if _state == "play":
		_t += delta
		if _t >= _stmts[_idx].life:
			_next()
	if _idx >= 0 and _state in ["play", "busy"]:
		_place(_stmts[_idx])
	_hover = -1
	if _state == "play" and _idx >= 0:
		_hover = _point_at(_reticle)
	if not _shot.is_empty():
		_shot.t += delta / SHOT_TIME
		if _shot.t >= 1.0:
			_shot = {}
			_on_impact()
	for sh in _shards:
		sh.pos += sh.vel * delta
		sh.vel.y += 900.0 * delta
		sh.rot += sh.vrot * delta
		sh.life -= delta
	_shards = _shards.filter(func(sh): return sh.life > 0.0)
	queue_redraw()


func _place(s: Dictionary) -> void:
	var node: Control = s.node
	var life: float = s.life
	var k := clampf(_t / life, 0.0, 1.0)
	var e := ease(clampf(_t / ENTER, 0.0, 1.0), 0.4)
	var x := clampf((life - _t) / EXIT, 0.0, 1.0)
	var pos: Vector2 = s.center
	var rot := 0.0
	var sc := 1.0
	match s.preset:
		0:
			pos += Vector2(lerpf(240, -140, k) + (1.0 - e) * 420.0, 0)
			rot = -4.0
		1:
			pos += Vector2(lerpf(-240, 140, k) - (1.0 - e) * 420.0, 0)
			rot = 5.0
		2:
			sc = lerpf(1.8, 1.0, e) + 0.06 * k
			pos += Vector2(0, -40.0 * k)
			rot = -2.0
		3:
			pos += Vector2(0, lerpf(110, -70, k) + (1.0 - e) * 260.0)
			rot = -7.0
	node.pivot_offset = node.size / 2.0
	node.position = pos - node.size / 2.0
	node.rotation_degrees = rot
	node.scale = Vector2(sc, sc)
	if _state == "play":
		node.modulate.a = minf(e, x)


func _point_at(p: Vector2) -> int:
	var node: Statement = _stmts[_idx].node
	if not node.visible or node.modulate.a < 0.5:
		return -1
	return node.point_at(node.get_global_transform().affine_inverse() * p)


# ---------------------------------------------------------------- sterowanie

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		return
	var used := true
	match _state:
		"play":
			if event is InputEventMouseButton and event.pressed:
				match event.button_index:
					MOUSE_BUTTON_LEFT:
						_shoot()
					MOUSE_BUTTON_WHEEL_UP:
						_switch(-1)
					MOUSE_BUTTON_WHEEL_DOWN:
						_switch(1)
			elif event is InputEventKey and event.pressed and not event.echo:
				match event.physical_keycode:
					KEY_Q, KEY_W, KEY_UP:
						_switch(-1)
					KEY_E, KEY_S, KEY_DOWN:
						_switch(1)
					KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
						_shoot()
		"talk", "over":
			if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
					or (event is InputEventKey and event.pressed and not event.echo
						and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]):
				_advance.emit()
	if used:
		get_viewport().set_input_as_handled()


func _switch(dir: int) -> void:
	if _bullets.size() < 2:
		return
	_sel = posmod(_sel + dir, _bullets.size())
	Sfx.play("debate_bullet_switch")


func _shoot() -> void:
	if not _shot.is_empty() or _bullets.is_empty():
		return
	_shot = {"from": Vector2(260, 930), "to": _reticle, "t": 0.0}
	Sfx.play("debate_shoot")


func _on_impact() -> void:
	if _state != "play":
		return
	var hit := _point_at(_reticle)
	if hit < 0:
		_burst(_reticle, Color(1, 1, 1, 0.8), 6)
		return
	var node: Statement = _stmts[_idx].node
	var p: Dictionary = node.points[hit]
	var bid: String = _bullets[_sel].id
	if bid in p.answers:
		_success(p.type, node, hit)
	else:
		_wrong(node, hit)


# ---------------------------------------------------------------- trafienie

func _success(kind: String, node: Statement, hit: int) -> void:
	_state = "busy"
	var col := C_AGREE if kind == "agree" else C_COUNTER
	for r in node.point_rects(hit):
		var c: Vector2 = node.get_global_transform() * r.get_center()
		_burst(c, col, 26)
	Sfx.play("debate_break")
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.85)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	create_tween().tween_property(flash, "color:a", 0.0, 0.35).finished.connect(flash.queue_free)
	var tw := create_tween()
	tw.tween_property(node, "scale", node.scale * 1.25, 0.3)
	tw.parallel().tween_property(node, "modulate:a", 0.0, 0.3)
	await get_tree().create_timer(0.35).timeout
	await _cut_in("I AGREE!" if kind == "agree" else "NO, THAT'S WRONG!", col, kind)
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, 0.3)
	await out.finished
	_done.emit()


func _cut_in(text: String, col: Color, kind: String) -> void:
	Sfx.play("debate_agree" if kind == "agree" else "debate_counter")
	var voice := "res://audio/voice/FRA/FRA_YOURE_RIGHT.wav" if kind == "agree" else "res://audio/voice/FRA/FRA_WRONG!.wav"
	if ResourceLoader.exists(voice):
		var p := Sfx.play_stream(load(voice), 2.0)
		if p:
			p.bus = "Voice"
	var band := ColorRect.new()
	band.color = Color(0.06, 0.0, 0.09, 0.9)
	band.size = Vector2(2600, 230)
	band.position = Vector2(-340, 425)
	band.pivot_offset = band.size / 2.0
	band.rotation_degrees = -6.0
	band.scale.y = 0.0
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	for k in 2:                                    # kolorowe paski na brzegach pasa
		var edge := ColorRect.new()
		edge.color = col
		edge.size = Vector2(2600, 12)
		edge.position = Vector2(0, 0 if k == 0 else 218)
		band.add_child(edge)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", Fonts.STAMP)
	lbl.add_theme_font_size_override("font_size", 150)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color.WHITE)
	lbl.add_theme_constant_override("outline_size", 18)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.size = Vector2(1920, 230)
	lbl.position = Vector2(2200, 425)
	lbl.pivot_offset = lbl.size / 2.0
	lbl.rotation_degrees = -6.0
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(band, "scale:y", 1.0, 0.12)
	tw.parallel().tween_property(lbl, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2(1.06, 1.06), 0.08)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.1)
	tw.tween_interval(1.1)
	tw.tween_property(lbl, "position:x", -2200.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(band, "scale:y", 0.0, 0.2).set_delay(0.08)
	await tw.finished
	band.queue_free()
	lbl.queue_free()


# ---------------------------------------------------------------- błąd

func _wrong(node: Statement, hit: int) -> void:
	_state = "busy"
	Sfx.play("debate_wrong_hit")
	for r in node.point_rects(hit):
		_burst(node.get_global_transform() * r.get_center(), Color(0.7, 0.7, 0.75), 10)
	var tw := create_tween()
	tw.tween_property(node, "modulate:a", 0.0, 0.3)
	await tw.finished
	var s: Dictionary = _stmts[_idx]
	var who: String = s.wrong_who if s.wrong_who != "" else s.who
	var line: String = s.wrong if s.wrong != "" else DATA.WRONG_LINES[randi() % DATA.WRONG_LINES.size()]
	if _scene != null:
		_scene.focus(who)
	await _say(who, line)
	if _scene != null:
		_scene.focus("Frankie")
		_scene.trial_command(PackedStringArray(["shake"]))
	_hearts.lose_piece()
	GameState.trial_mistakes += 1
	await _say("Frankie", DATA.FRANKIE_LINES[randi() % DATA.FRANKIE_LINES.size()])
	if GameState.trial_hp <= 0:
		await _game_over()
	_restart()


## Kwestia w okienku na dole ekranu; czeka na klik / Enter.
func _say(who: String, text: String) -> void:
	_box_name.text = who
	_box_text.text = text
	_box_text.visible_ratio = 0.0
	_box.visible = true
	_state = "talk"
	var tw := create_tween()
	tw.tween_property(_box_text, "visible_ratio", 1.0, text.length() * 0.022)
	await _advance
	if _box_text.visible_ratio < 1.0:              # pierwszy klik dokańcza tekst
		tw.kill()
		_box_text.visible_ratio = 1.0
		await _advance
	_box.visible = false
	_state = "busy"


func _game_over() -> void:
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_over)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.0, 0.05, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.add_child(dim)
	var title := Label.new()
	title.text = "HEARTBROKEN"
	title.add_theme_font_override("font", Fonts.STAMP)
	title.add_theme_font_size_override("font_size", 140)
	title.add_theme_color_override("font_color", Color("ff4fae"))
	title.add_theme_color_override("font_outline_color", Color.WHITE)
	title.add_theme_constant_override("outline_size", 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 360)
	title.size = Vector2(1920, 180)
	_over.add_child(title)
	var sub := Label.new()
	sub.text = "Frankie's stitches came apart...\nClick to try the debate again."
	sub.add_theme_font_override("font", Fonts.BOLD)
	sub.add_theme_font_size_override("font_size", 40)
	sub.add_theme_color_override("font_color", Color.WHITE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 560)
	sub.size = Vector2(1920, 120)
	_over.add_child(sub)
	_state = "over"
	await _advance
	GameState.trial_hp = GameState.TRIAL_HEART_PIECES
	_over.queue_free()
	_over = null


# ---------------------------------------------------------------- rysowanie

func _burst(at: Vector2, col: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		var v := randf_range(220, 760)
		_shards.append({"pos": at, "vel": Vector2(cos(a), sin(a)) * v - Vector2(0, 220),
				"rot": randf() * TAU, "vrot": randf_range(-12, 12), "col": col,
				"size": randf_range(10, 26), "life": randf_range(0.45, 0.9)})


func _draw() -> void:
	var col := C_AGREE if _type == "agree" else C_COUNTER
	# Kula Prawdy w komorze (lewy dół) i pozostałe nad nią
	if not _bullets.is_empty() and _state in ["play", "busy"]:
		var base := Vector2(70, 900)
		for k in range(1, mini(_bullets.size(), 4)):
			var b: Dictionary = _bullets[(_sel + k) % _bullets.size()]
			_bullet_shape(base - Vector2(0, 70 * k), b.title, col, 0.45 - k * 0.1)
		_bullet_shape(base, _bullets[_sel].title, col, 1.0)
	# lecąca Kula
	if not _shot.is_empty():
		var p: Vector2 = _shot.from.lerp(_shot.to, _shot.t)
		var dir: Vector2 = (_shot.to - _shot.from).normalized()
		draw_line(p - dir * 90, p, Color(col, 0.5), 10)
		draw_circle(p, 16, Color.WHITE)
		draw_circle(p, 11, col)
	for sh in _shards:
		var s: float = sh.size
		var pts := PackedVector2Array()
		for j in 3:
			var a: float = sh.rot + j * TAU / 3.0 + (0.4 if j == 1 else 0.0)
			pts.append(sh.pos + Vector2(cos(a), sin(a)) * s)
		var c: Color = sh.col
		c.a = clampf(sh.life * 2.0, 0.0, 1.0)
		draw_colored_polygon(pts, c)
	# celownik
	if _state == "play":
		var rc := Color.WHITE
		var rad := 40.0
		if _hover >= 0:
			var p: Dictionary = _stmts[_idx].node.points[_hover]
			rc = C_AGREE if p.type == "agree" else C_COUNTER
			rad = 48.0 + 4.0 * sin(Time.get_ticks_msec() / 90.0)
		draw_arc(_reticle, rad, 0, TAU, 48, Color(0, 0, 0, 0.6), 7)
		draw_arc(_reticle, rad, 0, TAU, 48, rc, 4)
		for j in 4:
			var a := j * PI / 2.0 + PI / 4.0
			var d := Vector2(cos(a), sin(a))
			draw_line(_reticle + d * (rad - 14), _reticle + d * (rad + 14), rc, 4)
		draw_circle(_reticle, 5, rc)


func _bullet_shape(pos: Vector2, title: String, col: Color, alpha: float) -> void:
	var font: Font = Fonts.BOLD
	var fs := 30 if alpha >= 1.0 else 24
	var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 90.0
	var h := 58.0 if alpha >= 1.0 else 46.0
	var r := Rect2(pos - Vector2(0, h / 2.0), Vector2(w, h))
	var body := StyleBoxFlat.new()
	body.bg_color = Color(0.08, 0.02, 0.12, 0.88 * alpha)
	body.border_color = Color(col, alpha)
	body.set_border_width_all(4)
	body.corner_radius_top_left = 8
	body.corner_radius_bottom_left = 8
	body.corner_radius_top_right = int(h / 2.0)
	body.corner_radius_bottom_right = int(h / 2.0)
	draw_style_box(body, r)
	draw_rect(Rect2(r.position + Vector2(14, 12), Vector2(26, h - 24)), Color(col, alpha))
	draw_string(font, r.position + Vector2(56, h / 2.0 + fs * 0.36), title, HORIZONTAL_ALIGNMENT_LEFT,
			-1, fs, Color(1, 1, 1, alpha))


func _build_box() -> void:
	_box = Control.new()
	_box.visible = false
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.position = Vector2(160, 790)
	_box.size = Vector2(1600, 230)
	add_child(_box)
	var bg := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.01, 0.1, 0.9)
	sb.border_color = Color("ff4fae")
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	bg.add_theme_stylebox_override("panel", sb)
	bg.size = _box.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(bg)
	_box_name = Label.new()
	_box_name.add_theme_font_override("font", Fonts.NAME)
	_box_name.add_theme_font_size_override("font_size", 46)
	_box_name.add_theme_color_override("font_color", Color("ff4fae"))
	_box_name.add_theme_color_override("font_outline_color", Color.WHITE)
	_box_name.add_theme_constant_override("outline_size", 8)
	_box_name.position = Vector2(40, -34)
	_box.add_child(_box_name)
	_box_text = Label.new()
	_box_text.add_theme_font_override("font", Fonts.BODY)
	_box_text.add_theme_font_size_override("font_size", 40)
	_box_text.add_theme_color_override("font_color", Color.WHITE)
	_box_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box_text.position = Vector2(48, 50)
	_box_text.size = Vector2(1500, 160)
	_box.add_child(_box_text)


## Jedna wypowiedź: słowa ułożone w linie, punkty zaznaczone kolorem. Punkty trafia się
## w lokalnych współrzędnych (point_at).
class Statement extends Control:
	const FS := 52
	const MAX_W := 980.0
	const LINE_H := 66.0
	var words: Array = []          # {text, pos, point}
	var points: Array = []         # {type, answers}
	var _rects: Array = []         # {rect, point}

	func setup(text: String, kind: String) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var segs := _parse(text, kind)
		var font: Font = Fonts.BOLD
		var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
		var x := 0.0
		var line := 0
		var widest := 0.0
		var open_end := true                       # poprzedni kawałek kończył się spacją
		for seg in segs:
			var txt := String(seg.text)
			var first := true
			for w in txt.split(" ", false):
				var ww := font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
				if first and not open_end and not txt.begins_with(" ") and not words.is_empty():
					x -= space                         # doklejone bez spacji, np. "?" po punkcie
				elif x > 0.0 and x + ww > MAX_W:
					x = 0.0
					line += 1
				first = false
				words.append({"text": w, "pos": Vector2(x, line * LINE_H), "w": ww, "point": seg.point})
				x += ww + space
				widest = maxf(widest, x - space)
			open_end = txt.ends_with(" ")
		for wd in words:
			if wd.point < 0:
				continue
			var r := Rect2(wd.pos + Vector2(-8, -6), Vector2(wd.w + 16, LINE_H))
			var merged := false
			for pr in _rects:
				if pr.point == wd.point and absf(pr.rect.position.y - r.position.y) < 1.0 \
						and r.position.x - pr.rect.end.x < space + 20.0:
					pr.rect = pr.rect.merge(r)
					merged = true
					break
			if not merged:
				_rects.append({"rect": r, "point": wd.point})
		size = Vector2(widest, (line + 1) * LINE_H)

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

	func point_at(local: Vector2) -> int:
		for pr in _rects:
			if pr.rect.has_point(local):
				return pr.point
		return -1

	func point_rects(p: int) -> Array:
		var out: Array = []
		for pr in _rects:
			if pr.point == p:
				out.append(pr.rect)
		return out

	func _process(_d: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var font: Font = Fonts.BOLD
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
		for pr in _rects:
			var c: Color = Color("3fc4ff") if points[pr.point].type == "agree" else Color("ff9a1f")
			draw_rect(pr.rect.grow(4), Color(c, 0.16 + 0.14 * pulse))
			draw_rect(pr.rect.grow(4), Color(c, 0.7), false, 3)
		for wd in words:
			var base: Vector2 = wd.pos + Vector2(0, FS * 0.95)
			var fill := Color.WHITE
			var edge := Color(0.12, 0.02, 0.16)
			if wd.point >= 0:
				var c: Color = Color("3fc4ff") if points[wd.point].type == "agree" else Color("ff9a1f")
				fill = c.lerp(Color.WHITE, 0.25 * pulse)
				edge = c.darkened(0.65)
			draw_string_outline(font, base, wd.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FS, 12, edge)
			draw_string(font, base, wd.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FS, fill)
