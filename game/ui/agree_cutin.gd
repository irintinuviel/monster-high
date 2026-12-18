extends Control
## Trafienie w niebieski punkt zgody w Nonstop Debate:
##  1) alarm: obraz staje, trafiony punkt pulsuje,
##  2) litery nazwy Kuli wlatują z prawej i znikają w punkcie, ten rozpryskuje się na odłamki,
##  3) w punkcie rozbłyska niebieskie AGREE, widać mówiącego zza sylwetki Frankie,
##  4) biały pas -> różowy panel: Frankie i osoba, z którą się zgadza, mijają się i zamieniają
##     stronami, między nimi pionowy napis i złota błyskawica, na koniec iskry,
##  5) biały pas -> przechylony, ciemny kadr, szyba pęka na różowo.
## Rozpad szyby i BREAK! robi potem nonstop_debate.gd.

const BLUE := Color("3fc4ff")
const PINK := Color("ff4fae")
const GOLD := Color("ffd23c")
const INK := Color(0.04, 0.0, 0.07)
const WORD := "AGREE!"
const GLOW := preload("res://game/ui/outline_glow.gdshader")
const BAND := Rect2(0, 330, 1920, 555)          # różowy pas panelu
const CODES := {"Abbey": "ABB", "Clawd": "CWD", "Clawdeen": "CLD", "Cleo": "CLE", "Deuce": "DEU",
		"Draculaura": "DRA", "Frankie": "FRA", "Ghoulia": "GHO", "Heath": "HEA", "Jackson": "JAC",
		"Lagoona": "LAG", "Operetta": "OPE", "Rochelle": "ROC", "Scarah": "SCA", "Spectra": "SPE",
		"Toralei": "TOR"}
## Miny na panelu zgody (art/sprites/<KOD>/<KOD>_NN_<poza>.png).
const POSES := {"Abbey": "slight_smile", "Clawd": "thumbs_up", "Clawdeen": "grin", "Cleo": "elegant_smile",
		"Deuce": "cool", "Draculaura": "happy", "Frankie": "idea", "Ghoulia": "explaining",
		"Heath": "excited", "Jackson": "music", "Lagoona": "kind", "Operetta": "smile",
		"Rochelle": "point", "Scarah": "happy", "Spectra": "excited", "Toralei": "smirk"}

static var _cache := {}                         # kto -> {tex, box}

var _t := 0.0
var _layers: Array = []                         # warstwy rysowane co klatkę


## Wczytuje sprite i jego obrys zawczasu (na starcie debaty), żeby scena się nie zacięła.
static func preload_pose(who: String) -> Dictionary:
	if _cache.has(who):
		return _cache[who]
	var code: String = CODES.get(who, "")
	var out := {}
	if code != "":
		var dir := "res://art/sprites/%s/" % code
		var path := dir + "%s_00_neutral.png" % code
		for f in DirAccess.get_files_at(dir):
			var fname := f.trim_suffix(".import")
			if fname.ends_with("_%s.png" % POSES.get(who, "neutral")):
				path = dir + fname
				break
		var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
		if tex != null:
			out = {"tex": tex, "box": tex.get_image().get_used_rect()}
	_cache[who] = out
	return out


func _ready() -> void:
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	for l in _layers:
		if is_instance_valid(l):
			l.queue_redraw()


## shot = czysty kadr sali, at = trafiony punkt, stmt = lecąca wypowiedź (zostaje na wierzchu).
func play(shot: Texture2D, at: Vector2, bullet: String, who: String, stmt: CanvasItem) -> void:
	preload_pose("Frankie")
	preload_pose(who)
	Sfx.play("debate_agree_alert")
	var alarm := _alarm(at)
	await _wait(0.45)

	# --- 2. litery Kuli ---
	var letters := _letters(bullet, at)
	var total: float = letters.get_meta("time")
	await _wait(letters.get_meta("first"))
	Sfx.play("debate_break")
	var bg := _scene(shot)
	move_child(letters, -1)
	alarm.queue_free()
	_shards(at)
	if is_instance_valid(stmt):
		var burst := preload("res://game/ui/letter_burst.gd").new()      # zdanie pęka na kawałki liter
		add_child(burst)
		burst.setup(stmt.glyphs(), at)
		stmt.broken = true
		create_tween().tween_property(stmt, "modulate:a", 0.0, 0.2)
	await _wait(maxf(total - float(letters.get_meta("first")) - 0.12, 0.1))

	# --- 3. niebieskie AGREE w punkcie ---
	_glow_word(at)
	await _wait(0.2)
	letters.queue_free()
	await _wait(1.05)

	# --- 4. panel z dwiema postaciami ---
	var band := _white_band()
	await _fade(band, 0.95, 0.17)
	Sfx.play("debate_agree")
	get_parent().call("_voice", "res://audio/voice/FRA/FRA_YOURE_RIGHT.wav")
	var panel := _panel(who)
	move_child(band, -1)
	# pod panelem kamera ucieka w bok i się przechyla (mówiący nie może prześwitywać za napisem)
	for n in bg.get_children():
		if n is Sprite2D:
			n.visible = false
	var back: TextureRect = bg.get_child(0)
	back.modulate = Color(0.42, 0.38, 0.75)
	back.scale = Vector2.ONE * 2.6
	back.position = Vector2(-1150, 250)
	var mv := create_tween().set_parallel()
	mv.tween_property(back, "rotation_degrees", 14.0, 1.9)
	mv.tween_property(back, "position:x", -1300.0, 1.9)
	create_tween().tween_property(band, "modulate:a", 0.0, 0.2)
	await _wait(0.27 + 1.15)
	_sparkles(panel)
	await _wait(0.36)
	await _fade(band, 1.0, 0.14)
	panel.queue_free()

	# --- 5. przechylony ciemny kadr i pęknięcie ---
	bg.call_deferred("queue_free")
	var tilt := TextureRect.new()
	tilt.texture = shot
	tilt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tilt.size = Vector2(1920, 1080)
	tilt.pivot_offset = Vector2(960, 540)
	tilt.scale = Vector2.ONE * 1.75
	tilt.rotation_degrees = 15.0
	tilt.modulate = Color(0.34, 0.3, 0.62)
	tilt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tilt)
	move_child(band, -1)
	create_tween().tween_property(tilt, "rotation_degrees", 18.0, 1.2)
	create_tween().tween_property(band, "modulate:a", 0.0, 0.14)
	await _wait(0.5)
	Sfx.play("debate_crack")
	_glass()
	await _wait(0.36)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _fade(n: CanvasItem, a: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(n, "modulate:a", a, time)
	await tw.finished


## Warstwa rysowana co klatkę funkcją draw(warstwa, czas od powstania).
func _layer(draw_fn: Callable, parent: Node = self, additive := false) -> Control:
	var c := Control.new()
	c.size = Vector2(1920, 1080)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		c.material = m
	parent.add_child(c)
	var t0 := _t
	c.draw.connect(func(): draw_fn.call(c, _t - t0))
	_layers.append(c)
	return c


# ---------------------------------------------------------------- 1. alarm

func _alarm(at: Vector2) -> Control:
	return _layer(func(c: Control, t: float):
		var k := clampf(t / 0.12, 0.0, 1.0)
		c.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.16, 0.0, 0.42, 0.62 * k))
		for y in range(0, 1080, 8):                                  # linie jak na monitorze
			c.draw_line(Vector2(0, y), Vector2(1920, y), Color(0.3, 0.75, 1.0, 0.07 * k), 2)
		var f: Font = Fonts.CREEPY
		for row in 9:                                                # przesuwające się rzędy napisów
			var off := fposmod(t * 160.0 * (1.0 if row % 2 == 0 else -1.0) + row * 130.0, 420.0) - 420.0
			for i in 7:
				c.draw_string(f, Vector2(off + i * 420.0, 92 + row * 124), "AGREE?", HORIZONTAL_ALIGNMENT_LEFT, -1, 76, Color(0.45, 0.8, 1.0, 0.17 * k))
		var s := clampf(t / 0.28, 0.0, 1.0)
		if s >= 1.0:
			var r := 26.0 + 9.0 * sin(t * 22.0)
			c.draw_arc(at, r, 0, TAU, 32, Color.WHITE, 5, true))


# ---------------------------------------------------------------- 2. litery i odłamki

## Litery lecą w głąb: każda następna jest bliżej widza, więc większa; maleją do punktu trafienia.
func _letters(text: String, at: Vector2) -> Control:
	var gap := 0.27                                                  # odstęp liter w głębi (logarytm skali)
	var speed := (text.length() * gap + 3.4) / 1.0
	var from := Vector2(2180, 1010)
	var c := _layer(func(c: Control, t: float):
		var f: Font = Fonts.BOLD
		for i in range(text.length() - 1, -1, -1):
			var lg := 0.35 + i * gap - t * speed
			if lg > 0.45 or lg < -3.1:
				continue
			var s := exp(lg)
			var p := at + (from - at) * s + Vector2(0, sin(s * PI) * -90.0)
			var ch := text[i]
			var fs := 470
			var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			c.draw_set_transform(p, 0.16, Vector2.ONE * s)
			for e in 6:                                              # grubość litery
				c.draw_string(f, Vector2(-w / 2 + 10.0 * (6 - e), 150 + 5.0 * (6 - e)), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
			c.draw_string(f, Vector2(-w / 2, 150), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		c.draw_set_transform(Vector2.ZERO))
	c.set_meta("first", 3.3 / speed)
	c.set_meta("time", 1.0)
	return c


func _shards(at: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var list := []
	for i in 190:
		var pts := PackedVector2Array()
		var n := rng.randi_range(3, 5)
		var r := rng.randf_range(14, 52)
		for j in n:
			pts.append(Vector2.from_angle(TAU * j / n + rng.randf_range(-0.35, 0.35)) * r * rng.randf_range(0.6, 1.0))
		list.append([Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(250, 1700), pts, rng.randf_range(-9, 9),
				[BLUE, Color("8fe3ff"), PINK, Color("b45cff")][rng.randi() % 4]])
	var rays := []
	for i in 7:
		rays.append([rng.randf() * TAU, rng.randf_range(-1.2, 1.2), rng.randf_range(500, 1500)])
	var c := _layer(func(c: Control, t: float):
		if t > 0.95:
			return
		var far := 1.0 - pow(1.0 - clampf(t / 0.95, 0.0, 1.0), 2.4)
		var a := clampf(1.25 - t / 0.75, 0.0, 1.0)
		for r in rays:                                               # wirujące promienie
			var d := Vector2.from_angle(r[0] + r[1] * t * 3.0)
			var n: Vector2 = d.orthogonal()
			c.draw_colored_polygon(PackedVector2Array([at, at + d * r[2] + n * 22, at + d * r[2] - n * 22]), Color(1, 1, 1, 0.6 * a))
		for s in list:
			c.draw_set_transform(at + s[0] * far, s[2] * t, Vector2.ONE * (0.35 + far * 1.3))
			c.draw_colored_polygon(s[1], Color(s[3], a * 0.95))
		c.draw_set_transform(Vector2.ZERO)
		for i in 5:
			c.draw_circle(at, (40 + i * 34) * (0.6 + far), Color(1, 1, 1, 0.22 * a)))
	get_tree().create_timer(1.0).timeout.connect(c.queue_free)


# ---------------------------------------------------------------- 3. mówiący zza sylwetki Frankie

func _scene(shot: Texture2D) -> Control:
	var root := Control.new()
	root.size = Vector2(1920, 1080)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.draw.connect(func(): root.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.07, 0.02, 0.16)))   # zasłania interfejs debaty
	var bg := TextureRect.new()
	bg.texture = shot
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = Vector2(1920, 1080)
	bg.pivot_offset = Vector2(960, 420)
	bg.scale = Vector2.ONE * 1.5
	bg.position.x = -330
	bg.modulate = Color(0.66, 0.6, 0.95)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var tw := create_tween().set_parallel()
	tw.tween_property(bg, "scale", Vector2.ONE * 1.14, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(bg, "position:x", -60.0, 1.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var d: Dictionary = preload_pose("Frankie")
	if not d.is_empty():
		var sil := Sprite2D.new()
		sil.texture = d.tex
		sil.centered = false
		var k := 2300.0 / float(d.box.size.y)
		sil.scale = Vector2(-k, k)                                   # tyłem do nas, patrzy na mówiącego
		sil.modulate = Color(0.0, 0.0, 0.015)
		sil.position = Vector2(1650 + float(d.box.position.x) * k, 180)
		root.add_child(sil)
		tw.tween_property(sil, "position", sil.position + Vector2(230, 190), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return root


func _glow_word(at: Vector2) -> void:
	var p := Vector2(clampf(at.x, 420, 1500), clampf(at.y, 260, 800))
	var burst := _layer(func(c: Control, t: float):
		var a := clampf(1.0 - t / 0.5, 0.0, 1.0)
		for i in 22:
			var d := Vector2.from_angle(TAU * i / 22.0 + 0.13 * (i % 3))
			var l := (150.0 + 140.0 * (i % 4)) * (0.4 + t * 2.0)
			c.draw_line(p + d * 30, p + d * l, Color(0.5, 0.9, 1.0, a), 7.0 * a + 1.0)
		for i in 6:
			c.draw_circle(p, (30 + i * 32) * (1.0 - t * 0.4), Color(0.75, 0.95, 1.0, 0.32 * a)), self, true)
	var lbl := Label.new()
	lbl.text = "Agree"
	lbl.add_theme_font_override("font", Fonts.NAME)
	lbl.add_theme_font_size_override("font_size", 190)
	lbl.add_theme_color_override("font_color", Color(0.9, 1.0, 1.0))
	lbl.add_theme_color_override("font_outline_color", BLUE)
	lbl.add_theme_constant_override("outline_size", 24)
	lbl.add_theme_color_override("font_shadow_color", Color(BLUE, 0.45))
	lbl.add_theme_constant_override("shadow_outline_size", 70)
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.size = Vector2(900, 300)
	lbl.pivot_offset = lbl.size / 2
	lbl.position = p - lbl.size / 2
	lbl.rotation_degrees = -6.0
	lbl.scale = Vector2.ONE * 0.3
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(lbl, "scale", Vector2.ONE * 1.12, 0.3)
	tw.tween_callback(lbl.queue_free)
	tw.tween_callback(burst.queue_free)


# ---------------------------------------------------------------- 4. panel

func _white_band() -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.04, 0.13, 0.87, 0.96, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.08), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.08), Color(1, 1, 1, 0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 4
	gt.height = 256
	gt.fill_to = Vector2(0, 1)
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = Vector2(1920, 1080)
	r.modulate.a = 0.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _figure(who: String, parent: Node) -> Sprite2D:
	var sp := Sprite2D.new()
	var d: Dictionary = preload_pose(who)
	if not d.is_empty():
		var box: Rect2i = d.box
		sp.texture = d.tex
		sp.centered = false
		var k := 1780.0 / box.size.y                                # głowa i tułów wypełniają panel
		sp.scale = Vector2.ONE * k
		sp.offset = Vector2(-(box.position.x + box.size.x / 2.0), -box.position.y)
		var m := ShaderMaterial.new()
		m.shader = GLOW
		m.set_shader_parameter("glow", Color(1.0, 0.28, 0.8))
		m.set_shader_parameter("radius", 20.0 / k)
		sp.material = m
	sp.position.y = 62
	parent.add_child(sp)
	return sp


func _panel(who: String) -> Control:
	var root := Control.new()
	root.size = Vector2(1920, 1080)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_layer(_draw_band, root)
	_layer(_draw_splats, root)                                      # plamy za postaciami, żeby nie brudziły twarzy
	# postacie: ucięte dołem pasa, głowy wystają ponad niego
	var clip := Control.new()
	clip.size = Vector2(1920, BAND.end.y)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(clip)
	var fra := _figure("Frankie", clip)
	var other := _figure(who, clip)
	clip.move_child(fra, -1)
	_layer(_draw_ink, root)
	var bolt := _layer(_draw_bolt, root)
	bolt.modulate.a = 0.25
	# Frankie z lewej, druga osoba z prawej -> spotykają się -> mijają -> zamienione strony
	fra.position.x = 300
	other.position.x = 1700
	var tw := create_tween().set_parallel()
	tw.tween_property(fra, "position:x", 780.0, 0.12)
	tw.tween_property(other, "position:x", 1200.0, 0.12)
	tw.chain().tween_property(fra, "position:x", 1440.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(other, "position:x", 440.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(bolt, "modulate:a", 1.0, 0.15)
	tw.chain().tween_property(fra, "position:x", 1462.0, 1.9)         # powolny dryf
	tw.tween_property(other, "position:x", 418.0, 1.9)
	# pionowy napis spada, gdy postacie się mijają
	var word := _layer(_draw_word, root)
	word.pivot_offset = Vector2(960, 540)
	word.scale = Vector2.ONE * 1.9
	word.modulate.a = 0.0
	var tw2 := create_tween()
	tw2.tween_interval(0.12)
	tw2.tween_property(word, "modulate:a", 1.0, 0.04)
	tw2.parallel().tween_property(word, "scale", Vector2.ONE, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return root


func _draw_band(c: Control, t: float) -> void:
	c.draw_rect(BAND, Color("f0307f"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 130:                                                    # drżące poziome kreski
		var y := rng.randf_range(BAND.position.y, BAND.end.y)
		var x := fposmod(rng.randf_range(0, 2600) + t * rng.randf_range(500, 1500), 2600) - 500
		var col := Color(1, 0.75, 0.9, 0.4) if i % 3 else Color(0.6, 0.0, 0.3, 0.4)
		c.draw_line(Vector2(x, y), Vector2(x + rng.randf_range(200, 800), y), col, rng.randf_range(1.5, 4))


## Postrzępiona czarna farba pod pasem.
func _draw_ink(c: Control, _time: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var y0 := BAND.end.y
	for i in 46:
		var x := rng.randf_range(-200, 1900)
		var w := rng.randf_range(240, 900)
		c.draw_rect(Rect2(x, y0 - 6 + rng.randf_range(0, 34), w, rng.randf_range(4, 22)), INK)
	for i in 5:
		c.draw_line(Vector2(rng.randf_range(0, 300), y0 + 40 + i * 5), Vector2(rng.randf_range(500, 800), y0 + 40 + i * 5), Color(1, 1, 1, 0.75), 2)


func _draw_splats(c: Control, t: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var grow := 1.0 + t * 0.06
	for s in [[Vector2(1900, 190), Vector2(330, 120)], [Vector2(10, 800), Vector2(230, 170)]]:
		for i in 90:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf())
			c.draw_circle(s[0] + Vector2(cos(a), sin(a)) * s[1] * r * grow, lerpf(62, 10, r), INK)
		for i in 26:                                                 # krople dookoła
			var a := rng.randf() * TAU
			c.draw_circle(s[0] + Vector2(cos(a), sin(a)) * s[1] * rng.randf_range(1.05, 1.5) * grow, rng.randf_range(3, 12), INK)


func _bolt_points() -> Array:
	return [PackedVector2Array([Vector2(1560, 40), Vector2(1010, 170), Vector2(1120, 300), Vector2(860, 560), Vector2(990, 590), Vector2(690, 1010)]),
			PackedVector2Array([Vector2(700, 200), Vector2(790, 250), Vector2(700, 620), Vector2(780, 640), Vector2(650, 1000)])]


func _draw_bolt(c: Control, t: float) -> void:
	var k := 0.8 + 0.2 * sin(t * 30.0)
	for b in _bolt_points():
		c.draw_polyline(b, Color(1.0, 0.5, 0.05, 0.16 * k), 64)
		c.draw_polyline(b, Color(1.0, 0.65, 0.1, 0.4 * k), 28)
		c.draw_polyline(b, Color(1.0, 0.9, 0.45, 0.95), 10)


func _draw_word(c: Control, _time: float) -> void:
	var f: Font = Fonts.STAMP
	var y := 235.0
	var xs := [-70.0, 35.0, -30.0, 45.0, -25.0, 40.0]
	var rot := [-0.12, 0.1, -0.08, 0.12, -0.1, 0.06]
	var sizes := [300, 190, 190, 175, 175, 200]
	for pass_i in 3:                                                 # różowa poświata, biały brzeg, czarna farba
		var yy := y
		for i in WORD.length():
			var fs: int = sizes[i]
			var w := f.get_string_size(WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			c.draw_set_transform(Vector2(960 + xs[i], yy), rot[i], Vector2.ONE)
			var o := Vector2(-w / 2, fs * 0.3)
			match pass_i:
				0: c.draw_string_outline(f, o, WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 62, Color(1.0, 0.45, 0.95, 0.5))
				1: c.draw_string_outline(f, o, WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 30, Color.WHITE)
				2: c.draw_string(f, o, WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
			yy += 165.0 if i == 0 else 132.0
	c.draw_set_transform(Vector2.ZERO)


## Złote iskry wzdłuż błyskawicy tuż przed końcem panelu.
func _sparkles(panel: Control) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var list := []
	for b in _bolt_points():
		for i in b.size() - 1:
			for j in 2:
				list.append([b[i].lerp(b[i + 1], rng.randf()), rng.randf_range(110, 330), rng.randf() * PI, rng.randf_range(0.0, 0.14)])
	_layer(func(c: Control, t: float):
		for s in list:
			var k := clampf((t - s[3]) / 0.3, 0.0, 1.0)
			var r: float = s[1] * sin(k * PI)
			if r < 2.0:
				continue
			for i in 4:
				var d := Vector2.from_angle(s[2] + PI / 2 * i)
				var n: Vector2 = d.orthogonal() * 9.0
				c.draw_colored_polygon(PackedVector2Array([s[0] + n, s[0] + d * r * (1.0 if i % 2 == 0 else 0.55), s[0] - n]), Color(1.0, 0.82, 0.25, 0.9))
			c.draw_circle(s[0], 15, Color(1, 0.97, 0.75)), panel, true)


# ---------------------------------------------------------------- 5. pęknięta szyba

## Biały rozbłysk w kształcie wybitej dziury, potem same różowe pęknięcia na brzegach.
func _glass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var hole := PackedVector2Array()
	for i in 26:
		var a := TAU * i / 26.0
		var r := rng.randf_range(0.72, 0.9) if i % 2 == 0 else rng.randf_range(0.95, 1.2)
		hole.append(Vector2(960, 540) + Vector2(cos(a) * 960, sin(a) * 560) * r)
	var lines := []
	for i in hole.size():
		var p: Vector2 = hole[i]
		var out := (p - Vector2(960, 540)).normalized()
		for j in 3:
			lines.append([p, p + out.rotated(rng.randf_range(-0.9, 0.9)) * rng.randf_range(120, 420)])
		if i % 3 == 0:                                               # kilka rys wchodzi w głąb kadru
			lines.append([p, p - out.rotated(rng.randf_range(-0.6, 0.6)) * rng.randf_range(120, 360)])
	var corner := PackedVector2Array([Vector2(0, 0), Vector2(620, 0), Vector2(540, 110), Vector2(330, 100), Vector2(0, 520)])
	_layer(func(c: Control, t: float):
		if t < 0.1:
			c.draw_colored_polygon(hole, Color.WHITE)
		else:
			c.draw_colored_polygon(corner, Color.WHITE)
			c.draw_polyline(corner, PINK, 9)
		for l in lines:
			c.draw_line(l[0], l[1], Color(PINK, 0.45), 14)
			c.draw_line(l[0], l[1], Color(1, 0.8, 0.93), 3)
		var edge := hole.duplicate()
		edge.append(hole[0])
		c.draw_polyline(edge, Color(PINK, 0.5), 18)
		c.draw_polyline(edge, Color("ff8fd0"), 5))
