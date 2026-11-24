extends CanvasLayer
## Animowane sceny (cutscenki) budowane z kodu.
##
## Z osi czasu Dialogic:
##   [signal arg="cutscene monstromi_drop"]   odtwórz scenę (dialog czeka na koniec animacji)
##   ... kwestie postaci (scena zostaje w tle pod oknem dialogu) ...
##   [signal arg="cutscene end"]               scena znika
##
## Nowa scena = nowa funkcja _scene_<nazwa>() zwracająca po zakończeniu animacji.
## Uczniowie widziani od tyłu: art/cutscenes/backs/<Imię>.png
## (generator _backup_placeholdery/cutscene_backs.py).

const BACKS := "res://art/cutscenes/backs/"
const TITLE_FONT := preload("res://game/ui/dialog/font_name.tres")

var _root: Control
var _shake := 0.0
var _idle: Array = []          # [węzeł, bazowa pozycja, faza, amplituda]
var _t := 0.0


func _ready() -> void:
	layer = 1          # pod oknem dialogu Dialogic (ta sama warstwa, wcześniej w drzewie)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)


func play(scene_name: String) -> void:
	var fn := "_scene_" + scene_name
	if has_method(fn):
		await call(fn)
	else:
		push_warning("Cutscene: nie ma sceny " + scene_name)


func finish() -> void:
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.45)
	await tw.finished
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	for it in _idle:
		var node: Node2D = it[0]
		if is_instance_valid(node):
			node.position = it[1] + Vector2(sin(_t * 1.3 + it[2]) * it[3] * 0.4, sin(_t * 2.1 + it[2]) * it[3])
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 2.5, 0.0)
		_root.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 26.0 * _shake
	else:
		_root.position = Vector2.ZERO


# ---------- pomocnicze ----------

func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _stage_background(room_png: String, region: Rect2, tint: Color) -> void:
	var tex := AtlasTexture.new()
	tex.atlas = load(room_png)
	tex.region = region
	var bg := TextureRect.new()
	bg.texture = tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = Vector2(1920, 1080)
	bg.modulate = tint
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)


## Rząd uczniów widzianych od tyłu. Każdy: [imię, x, dół sylwetki y, wysokość w px].
func _audience(rows: Array, tint := Color.WHITE) -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	for r in rows:
		var tex: Texture2D = load(BACKS + "%s.png" % r[0])
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
		s.scale = Vector2.ONE * (float(r[3]) / tex.get_height())
		s.position = Vector2(r[1], r[2])
		s.modulate = tint
		_root.add_child(s)
		_idle.append([s, s.position, randf() * TAU, 3.0])
		out.append(s)
	return out


func _dust(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = 24
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(45, 4)
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 160.0
	p.gravity = Vector2(0, 260)
	p.scale_amount_min = 5.0
	p.scale_amount_max = 11.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.85, 0.8, 0.95, 0.7))
	ramp.set_color(1, Color(0.6, 0.5, 0.8, 0.0))
	p.color_ramp = ramp
	_root.add_child(p)
	p.emitting = true


func _flash(strength := 0.7) -> void:
	var f := ColorRect.new()
	f.color = Color(1, 1, 1, strength)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "color:a", 0.0, 0.25)
	tw.tween_callback(f.queue_free)


func _exclaim(pos: Vector2, delay: float) -> void:
	var l := Label.new()
	l.text = "!"
	l.add_theme_font_override("font", TITLE_FONT)
	l.add_theme_font_size_override("font_size", 110)
	l.add_theme_color_override("font_color", Color("#ff2e8b"))
	l.add_theme_color_override("font_outline_color", Color.WHITE)
	l.add_theme_constant_override("outline_size", 16)
	l.position = pos - Vector2(20, 60)
	l.pivot_offset = Vector2(20, 60)
	l.scale = Vector2.ZERO
	_root.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


# ---------- sceny ----------

## Monstromi spada z góry na scenę auli; uczniowie stoją tyłem przed sceną.
func _scene_monstromi_drop() -> void:
	# scena auli w zbliżeniu (fragment tła aula.png), przyciemniona
	_stage_background("res://art/rooms/aula.png", Rect2(1003, 430, 2122, 1194), Color(0.7, 0.64, 0.84))
	# reflektor z góry
	var spot := Polygon2D.new()
	spot.polygon = PackedVector2Array([Vector2(935, -40), Vector2(985, -40), Vector2(1050, 815), Vector2(870, 815)])
	spot.color = Color(1.0, 0.92, 0.75, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	spot.material = add
	_root.add_child(spot)
	var floor_y := 800.0
	# cień Monstromi na scenie
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		pts.append(Vector2(cos(a) * 45, sin(a) * 9))
	shadow.polygon = pts
	shadow.color = Color(0.05, 0.0, 0.1, 0.0)
	shadow.position = Vector2(960, floor_y)
	shadow.scale = Vector2(0.2, 0.2)
	_root.add_child(shadow)
	# Monstromi (stopy = punkt zaczepienia)
	var mon_tex: Texture2D = load("res://art/sprites/MON/MON_05_sit.png")
	var mon := Sprite2D.new()
	mon.texture = mon_tex
	mon.centered = false
	mon.offset = Vector2(-mon_tex.get_width() / 2.0, -mon_tex.get_height())
	var mon_scale := 140.0 / mon_tex.get_height()
	mon.scale = Vector2.ONE * mon_scale
	mon.position = Vector2(960, -40)
	_root.add_child(mon)
	# widownia: dalszy rząd (mniejszy, ciemniejszy) i bliższy
	# (środek zostaje wolny, żeby Monstromi był widoczny)
	var back := _audience([["Ghoulia", 120, 1075, 350], ["Operetta", 420, 1085, 360], ["Spectra", 720, 1080, 350],
			["Lagoona", 1200, 1080, 350], ["Scarah", 1500, 1075, 350], ["Toralei", 1800, 1085, 340]], Color(0.78, 0.75, 0.88))
	var front := _audience([["Clawdeen", 200, 1215, 460], ["Deuce", 530, 1195, 420], ["Frankie", 1390, 1215, 440],
			["Draculaura", 1700, 1210, 420]])
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(black)

	# --- animacja ---
	var tw := create_tween()
	tw.tween_property(black, "color:a", 0.0, 0.5)
	await tw.finished
	black.queue_free()
	# reflektor mruga i się zapala
	var flick := create_tween()
	for a in [0.18, 0.0, 0.12, 0.0, 0.22]:
		flick.tween_property(spot, "color:a", a, 0.07)
	await flick.finished
	await _wait(0.25)
	# upadek: przyspieszenie jak przy spadaniu, cień rośnie
	var fall := create_tween().set_parallel()
	fall.tween_property(mon, "position:y", floor_y, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(shadow, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(shadow, "color:a", 0.55, 0.55)
	await fall.finished
	# lądowanie: zgniecenie i odbicie, wstrząs, błysk, kurz
	_shake = 1.0
	_flash(0.55)
	_dust(Vector2(960, floor_y - 6))
	var land := create_tween()
	land.tween_property(mon, "scale", Vector2(mon_scale * 1.18, mon_scale * 0.78), 0.07)
	land.tween_property(mon, "scale", Vector2(mon_scale * 0.94, mon_scale * 1.08), 0.12)
	land.tween_property(mon, "scale", Vector2.ONE * mon_scale, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# widownia podskakuje ze strachu, nad kilkoma głowami "!"
	for s in back + front:
		var base: Vector2 = s.position
		var j := create_tween()
		j.tween_interval(randf_range(0.0, 0.12))
		j.tween_property(s, "position:y", base.y - 34.0, 0.1).set_ease(Tween.EASE_OUT)
		j.tween_property(s, "position:y", base.y, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for k in [1, 2, 3]:
		var s: Sprite2D = front[k]
		var head := s.position + Vector2(0, -s.texture.get_height() * s.scale.y - 20)
		_exclaim(head, 0.05 * k)
	await land.finished
	# Monstromi kołysze się dalej, reflektor lekko pulsuje
	_idle.append([mon, mon.position, 0.0, 1.5])
	var glow := create_tween().set_loops()
	glow.tween_property(spot, "color:a", 0.17, 1.2).set_trans(Tween.TRANS_SINE)
	glow.tween_property(spot, "color:a", 0.24, 1.2).set_trans(Tween.TRANS_SINE)
	await _wait(0.6)
