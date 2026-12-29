extends CanvasLayer
## Animowane sceny (cutscenki) budowane z kodu.
##
## Z osi czasu Dialogic:
##   [signal arg="cutscene monstromi_drop"]   odtwórz scenę (dialog czeka na koniec animacji)
##   ... kwestie postaci (scena zostaje w tle pod oknem dialogu) ...
##   [signal arg="cutscene end"]               scena znika
##
## Nowa scena = nowa funkcja _scene_<nazwa>() zwracająca po zakończeniu animacji.
## Sceny: coffins (żywi uczniowie zjeżdżają w szafkach-trumnach do katakumb; art/cutscenes/coffins/),
##        monstromi_drop (Monstromi spada na scenę auli),
##        monstromi_appears (kamera idzie między uczniami do sceny, Monstromi spada obok mównicy),
##        monitor (zbliżenie na monitor w holu, Monstromi mówi z ekranu;
##        miny: [signal arg="cutscene pose scary"] - neutral/amused/cheer/happy/scary)
## Uczniowie widziani od tyłu: art/cutscenes/backs/<Imię>.png
## (generator _backup_placeholdery/cutscene_backs.py).

const BACKS := "res://art/cutscenes/backs/"
const STORY_CAST := preload("res://game/data/story_cast.gd")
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
	if _tv:                                   # Monstromi na monitorze: kołysanie, przy mówieniu podskoki
		var talk := absf(sin(_t * 14.0)) if _talking else 0.0
		_tv.position = _tv_base + Vector2(sin(_t * 1.1) * 4.0, sin(_t * 1.7) * 3.0 - talk * 10.0)
		_tv.scale = Vector2(1.0 + talk * 0.015, 1.0 - talk * 0.02)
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


# ---------- Monstromi spada na scenę obok mównicy (ujęcie jak w filmiku appears.mp4) ----------

## Gdzie Monstromi ląduje: deski sceny tuż na prawo od mównicy (piksele aula.png).
const APPEAR_LANDING := Vector2(1800, 1376)
## Uczniowie widziani od tyłu: [imię, x (m, w bok), z (m, w głąb)]. Kamera = oczy Frankie, więc bez niej;
## Spectry nikt jeszcze nie zna.
## Stoją blisko, żeby ucięty dół wycinków był zawsze pod ekranem; środek zostaje wolny na przejście kamery.
const APPEAR_CROWD := [["Draculaura", 0.6, 1.0], ["Clawdeen", -0.75, 1.2], ["Toralei", -1.8, 1.35], ["Lagoona", 1.2, 1.45],
		["Clawd", -1.5, 1.6], ["Deuce", 1.9, 1.75], ["Cleo", -0.6, 1.85], ["Rochelle", 0.65, 2.0], ["Jackson", 2.3, 2.05],
		["Ghoulia", -1.25, 2.1], ["Scarah", -2.1, 2.2], ["Heath", 1.45, 2.2], ["Abbey", -0.7, 2.25], ["Operetta", 1.0, 2.3]]
const APPEAR_BODY := 0.62         # wycinki od tyłu sięgają od czubka głowy do ok. 62% wzrostu
const APPEAR_PODIUM_Z := 14.0     # m od kamery do mównicy
const APPEAR_F := 1000.0          # ogniskowa (px)
const APPEAR_HORIZON := 700.0     # linia oczu na ekranie (kamera patrzy lekko w górę, na scenę)

var _ap_world: Node2D             # aula + Monstromi + mównica (piksele obrazka)
var _ap_crowd: Array = []         # [Sprite2D, x, z, wzrost]
var _ap_cam := 0.0                # ile metrów kamera przeszła do przodu
var _ap_focus := Vector2.ZERO     # punkt obrazka na środku ekranu
var _ap_s0 := 0.0


func _ap_apply() -> void:
	var s := _ap_s0 * APPEAR_PODIUM_Z / (APPEAR_PODIUM_Z - _ap_cam)
	_ap_world.scale = Vector2.ONE * s
	_ap_world.position = Vector2(960, 540) - _ap_focus * s
	for c in _ap_crowd:
		var spr: Sprite2D = c[0]
		var dz: float = c[2] - _ap_cam
		if dz < 0.12:                 # już za kamerą (wcześniej wyjeżdża bokiem poza kadr)
			spr.visible = false
			continue
		spr.visible = true
		var k := APPEAR_F / dz
		var head: float = APPEAR_HORIZON + (1.6 - c[3]) * k
		var h: float = APPEAR_BODY * c[3] * k
		spr.position = Vector2(960 + c[1] * k, head + h)
		spr.scale = Vector2.ONE * (h / spr.texture.get_height())


func _ap_set_cam(v: float) -> void:
	_ap_cam = v
	_ap_apply()


func _ap_set_focus(v: Vector2) -> void:
	_ap_focus = v
	_ap_apply()


func _scene_monstromi_appears() -> void:
	var aula: Texture2D = load("res://art/rooms/aula.png")
	_ap_world = Node2D.new()
	_ap_world.modulate = Color(0.72, 0.66, 0.86)
	_root.add_child(_ap_world)
	var bg := Sprite2D.new()
	bg.texture = aula
	bg.centered = false
	_ap_world.add_child(bg)
	# reflektor na miejsce lądowania obok mównicy
	var spot := Polygon2D.new()
	spot.polygon = PackedVector2Array([Vector2(1770, 600), Vector2(1830, 600), Vector2(1945, 1400), Vector2(1655, 1400)])
	spot.color = Color(1.0, 0.92, 0.75, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	spot.material = add
	_ap_world.add_child(spot)
	# cień rośnie, kiedy Monstromi spada
	var shadow := Polygon2D.new()
	var sh_pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		sh_pts.append(Vector2(cos(a) * 62, sin(a) * 13))
	shadow.polygon = sh_pts
	shadow.color = Color(0.05, 0.0, 0.1, 0.0)
	shadow.position = APPEAR_LANDING
	shadow.scale = Vector2(0.2, 0.2)
	_ap_world.add_child(shadow)
	var mon_tex: Texture2D = load("res://art/sprites/MON/MON_00_neutral.png")
	var mon := Sprite2D.new()
	mon.texture = mon_tex
	mon.centered = false
	mon.offset = Vector2(-mon_tex.get_width() / 2.0, -float(mon_tex.get_image().get_used_rect().end.y))
	var mon_scale := 250.0 / (mon_tex.get_height() * 1372.0 / 1376.0)
	mon.scale = Vector2.ONE * mon_scale
	mon.position = APPEAR_LANDING + Vector2(0, -1500)
	_ap_world.add_child(mon)
	# uczniowie od tyłu, ciemni jak sylwetki pod światło sceny
	_ap_crowd.clear()
	var order := APPEAR_CROWD.duplicate()
	order.sort_custom(func(a, b): return a[2] > b[2])          # dalsi rysowani najpierw
	for r in order:
		var tex: Texture2D = load(BACKS + "%s.png" % r[0])
		if tex == null:
			continue
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.centered = false
		spr.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
		spr.self_modulate = Color(0.30, 0.25, 0.38)
		_root.add_child(spr)
		_ap_crowd.append([spr, r[1], r[2], float(STORY_CAST.HEIGHTS.get(r[0], 1.75))])
	_ap_s0 = 1920.0 / 2700.0
	_ap_focus = Vector2(2064, 1010)
	_ap_set_cam(0.0)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(black)

	# --- animacja: kamera idzie między uczniami w stronę sceny ---
	var tw := create_tween()
	tw.tween_property(black, "color:a", 0.0, 0.6)
	tw.tween_interval(0.5)
	await tw.finished
	black.queue_free()
	var target := Vector2(1735, 1215)          # mównica i miejsce obok niej
	var mid := _ap_focus.lerp(target, 0.45)
	var walk := create_tween().set_parallel()
	walk.tween_method(_ap_set_cam, 0.0, 6.6, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	walk.tween_method(_ap_set_focus, _ap_focus, mid, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await walk.finished
	# najazd na scenę, reflektor się zapala
	var push := create_tween().set_parallel()
	push.tween_method(_ap_set_cam, 6.6, 9.8, 1.3).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	push.tween_method(_ap_set_focus, mid, target, 1.3).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	push.tween_property(spot, "color:a", 0.16, 0.5).set_delay(0.6)
	push.tween_property(_ap_world, "modulate", Color(0.86, 0.8, 0.96), 1.0)
	await push.finished
	await _wait(0.55)
	# upadek z góry na deski obok mównicy: przyspieszenie, cień rośnie, wstrząs i kurz
	Sfx.play("monstromi_appear")
	var fall := create_tween().set_parallel()
	fall.tween_property(mon, "position:y", APPEAR_LANDING.y, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(shadow, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(shadow, "color:a", 0.5, 0.5)
	await fall.finished
	_shake = 0.8
	_flash(0.4)
	_dust(_ap_world.position + APPEAR_LANDING * _ap_world.scale.x)
	var land := create_tween()
	land.tween_property(mon, "scale", Vector2(mon_scale * 1.16, mon_scale * 0.8), 0.07)
	land.tween_property(mon, "scale", Vector2(mon_scale * 0.95, mon_scale * 1.06), 0.12)
	land.tween_property(mon, "scale", Vector2.ONE * mon_scale, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await land.finished
	_idle.append([mon, mon.position, 0.0, 1.2])
	var glow := create_tween().set_loops()
	glow.tween_property(spot, "color:a", 0.12, 1.2).set_trans(Tween.TRANS_SINE)
	glow.tween_property(spot, "color:a", 0.19, 1.2).set_trans(Tween.TRANS_SINE)
	await _wait(0.4)


# ---------- zjazd do sali rozpraw ----------

const COFFIN_DIR := "res://art/cutscenes/coffins/"
const COFFIN_ROSTER := ["Abbey", "Clawd", "Clawdeen", "Cleo", "Deuce", "Draculaura", "Frankie", "Ghoulia",
		"Heath", "Jackson", "Lagoona", "Operetta", "Rochelle", "Scarah", "Spectra", "Toralei"]
const COFFIN_CODES := {"Abbey": "ABB", "Clawd": "CWD", "Clawdeen": "CLD", "Cleo": "CLE", "Deuce": "DEU",
		"Draculaura": "DRA", "Frankie": "FRA", "Ghoulia": "GHO", "Heath": "HEA", "Jackson": "JAC",
		"Lagoona": "LAG", "Operetta": "OPE", "Rochelle": "ROC", "Scarah": "SCA", "Spectra": "SPE",
		"Toralei": "TOR"}
## Wnętrze otwartej trumny (piksele locker_open.png), tabliczka na zamkniętej, środek korpusu.
## Obrys wyznaczony z grafiki: wewnętrzna krawędź jasnej obwódki (postać nie wchodzi na ramę).
const COFFIN_INSIDE := [Vector2(103, 78), Vector2(217, 78), Vector2(219, 80), Vector2(265, 246),
		Vector2(236, 529), Vector2(221, 668), Vector2(218, 676), Vector2(101, 676), Vector2(98, 669),
		Vector2(66, 368), Vector2(54, 243), Vector2(99, 84)]
const COFFIN_PLAQUE := Vector2(159, 209)
## Miny w trumnach: niepokój zamiast uśmiechu (nazwa pozy z art/sprites/<KOD>/<KOD>_NN_<poza>.png).
const COFFIN_POSES := {"Abbey": "surprised", "Clawd": "worried", "Clawdeen": "serious", "Cleo": "annoyed",
		"Deuce": "serious", "Draculaura": "scared", "Frankie": "troubled", "Ghoulia": "thinking",
		"Heath": "scared", "Jackson": "nervous", "Lagoona": "neutral", "Operetta": "scared",
		"Rochelle": "worried", "Scarah": "worried", "Spectra": "scared", "Toralei": "scared"}
const COFFIN_BODY_X := 160.0
const COFFIN_HINGE_X := 316.0


## Jedna szafka-trumna (punkt zaczepienia: środek korpusu u dołu).
func _coffin(who: String) -> Dictionary:
	var c := Node2D.new()
	var open_tex: Texture2D = load(COFFIN_DIR + "locker_open.png")
	var closed_tex: Texture2D = load(COFFIN_DIR + "locker_closed.png")
	var origin := Vector2(-COFFIN_BODY_X, -730)
	# łańcuch nad trumną (kilka odcinków w górę)
	var chain_tex: Texture2D = load(COFFIN_DIR + "chain.png")
	var chain := Node2D.new()
	for k in 4:
		var ch := Sprite2D.new()
		ch.texture = chain_tex
		ch.centered = false
		ch.position = Vector2(-chain_tex.get_width() / 2.0, -730 + 30 - chain_tex.get_height() * (k + 1))
		chain.add_child(ch)
	chain.modulate.a = 0.0
	c.add_child(chain)
	var open := Sprite2D.new()
	open.texture = open_tex
	open.centered = false
	open.position = origin
	c.add_child(open)
	# uczeń w środku, przycięty do wnętrza trumny
	var clip := Polygon2D.new()
	var pts := PackedVector2Array()
	for p in COFFIN_INSIDE:
		pts.append(p + origin)
	clip.polygon = pts
	clip.color = Color.WHITE
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	c.add_child(clip)
	var code: String = COFFIN_CODES.get(who, "")
	var path := _pose_path(code, COFFIN_POSES.get(who, "neutral"))
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		if tex == null:
			tex = load("res://art/sprites/%s/%s_00_neutral.png" % [code, code])
		if not _bbox_cache.has(path):
			_bbox_cache[path] = tex.get_image().get_used_rect()
		var bb: Rect2i = _bbox_cache[path]
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		var sc := 640.0 / bb.size.y
		sp.scale = Vector2.ONE * sc
		sp.position = Vector2(-(bb.position.x + bb.size.x / 2.0) * sc, -42.0 - bb.end.y * sc)
		sp.modulate = Color(0.86, 0.78, 0.92)
		clip.add_child(sp)
	# zamknięte wieko na zawiasie przy prawej krawędzi korpusu (zamykanie = skala X od 0 do 1)
	var hinge := Node2D.new()
	hinge.position = origin + Vector2(COFFIN_HINGE_X, 0)
	hinge.scale.x = 0.0
	hinge.visible = false
	var closed := Sprite2D.new()
	closed.texture = closed_tex
	closed.centered = false
	closed.position = Vector2(-COFFIN_HINGE_X, 0)
	hinge.add_child(closed)
	var sk_path := "res://art/ui/skulettes/%s.png" % who
	if ResourceLoader.exists(sk_path):
		var sk_tex: Texture2D = load(sk_path)
		var sk := Sprite2D.new()
		sk.texture = sk_tex
		sk.scale = Vector2.ONE * 46.0 / maxf(sk_tex.get_width(), sk_tex.get_height())
		sk.position = COFFIN_PLAQUE
		closed.add_child(sk)
	c.add_child(hinge)
	return {"node": c, "open": open, "clip": clip, "closed": hinge, "chain": chain}


## Ścieżka sprite'a postaci w danej pozie (gdy brak - neutral).
static var _bbox_cache := {}     # ścieżka sprite'a -> obszar bez przezroczystości (get_image jest wolne)


func _pose_path(code: String, pose: String) -> String:
	var dir := "res://art/sprites/%s/" % code
	for f in DirAccess.get_files_at(dir):
		var name := f.trim_suffix(".import")
		if name.ends_with("_%s.png" % pose):
			return dir + name
	return dir + "%s_00_neutral.png" % code


func _full_rect(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = Vector2(1920, 1080)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Monstromi wezwała wszystkich do holu: każdy żywy uczeń wchodzi do swojej szafki-trumny,
## wieka się zatrzaskują, trumny zjeżdżają szybem na łańcuchach do katakumb.
## Trumien jest tyle, ilu żywych (GameState.trial_absent), więc z każdą rozprawą mniej.
func _scene_coffins() -> void:
	var alive: Array = []
	for who in COFFIN_ROSTER:
		if not GameState.trial_absent.get(who, false):
			alive.append(who)
	alive.erase("Frankie")
	alive.insert(alive.size() / 2, "Frankie")
	var n := alive.size()
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(black)
	# wszystko ciężkie wczytujemy od razu, na czarnym ekranie - potem scena już się nie zacina
	var wall_tex: Texture2D = load(COFFIN_DIR + "wall.png")
	var shaft_tex: Texture2D = load(COFFIN_DIR + "shaft.png")
	var floor_tex: Texture2D = load(COFFIN_DIR + "floor.png")
	var step := 440.0
	var items: Array = []
	var fi := alive.find("Frankie")
	for i in n:
		var d := _coffin(alive[i])
		(d.node as Node2D).position = Vector2(i * step, 0)
		items.append(d)
	await get_tree().process_frame

	# --- 1. hol z szafkami: ujęcie ogólne z wolnym najazdem ---
	var hall := _full_rect(load(COFFIN_DIR + "hall.png"))
	hall.pivot_offset = Vector2(960, 640)
	_root.add_child(hall)
	_root.move_child(black, -1)
	var t := create_tween()
	t.tween_property(black, "color:a", 0.0, 0.6)
	t.parallel().tween_property(hall, "scale", Vector2.ONE * 1.12, 2.6).set_trans(Tween.TRANS_SINE)
	await _wait(2.2)
	t = create_tween()
	t.tween_property(black, "color:a", 1.0, 0.35)
	await t.finished

	# --- 2. rząd szafek w półmroku; kamera sunie wzdłuż, wieka trzaskają jedno po drugim,
	#        na końcu zatrzymuje się na Frankie i jej wieko zatrzaskuje się jako ostatnie, potem ekran gaśnie ---
	var wall := _full_rect(wall_tex)            # goła ściana holu (bez obrazu, żyrandola i trumien)
	wall.modulate = Color(0.36, 0.3, 0.46)
	wall.pivot_offset = Vector2(960, 540)
	wall.scale = Vector2.ONE * 1.05             # zapas na wstrząsy: brzeg kadru nie odsłania poprzedniego ujęcia
	hall.visible = false
	_root.add_child(wall)
	var rig := Node2D.new()
	_root.add_child(rig)
	var vignette := TextureRect.new()           # ciemne brzegi kadru
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.02, 0.0, 0.04, 0.88))
	g.set_offset(0, 0.42)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 1.05)
	vignette.texture = gt
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.size = Vector2(1920, 1080)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(vignette)
	var glow := ColorRect.new()                  # migotanie świec na ścianie
	glow.color = Color(1.0, 0.55, 0.75, 0.0)
	glow.size = Vector2(1920, 1080)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	_root.add_child(glow)
	_root.move_child(glow, rig.get_index())
	var flick := create_tween().set_loops()
	for k in 6:
		flick.tween_property(glow, "color:a", randf_range(0.02, 0.09), randf_range(0.08, 0.22))
	_root.move_child(black, -1)
	for d in items:
		rig.add_child(d.node)
	var row_sc := 2.7                            # blisko: widać twarze i tułowie, nogi poza kadrem
	var y_floor := 60.0 + 700.0 * row_sc        # góra trumien tuż pod krawędzią kadru
	var start_x := 480.0
	var end_x := 960.0 - fi * step * row_sc      # Frankie na środku ekranu
	rig.scale = Vector2.ONE * row_sc
	rig.position = Vector2(start_x, y_floor)
	t = create_tween()
	t.tween_property(black, "color:a", 0.0, 0.6)
	await t.finished
	var pan_time := maxf(3.0, fi * 0.75)
	var pan := create_tween()
	pan.tween_property(rig, "position:x", end_x, pan_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# kolejność trzaśnięć: najpierw ci przed Frankie (gdy mijają środek), potem ci za nią (poza kadrem, słychać)
	var order: Array = []
	for i in n:
		if i != fi:
			order.append(i)
	var t0 := Time.get_ticks_msec() / 1000.0
	for i in order:
		var when: float
		if i < fi:
			when = 0.4 + (float(i) / maxf(fi, 1)) * (pan_time - 0.6)
		else:
			when = pan_time + 0.35 * (i - fi)
		var now := Time.get_ticks_msec() / 1000.0 - t0
		if when > now:
			await _wait(when - now)
		_slam(items[i], rig)  # bez await: kolejne wieka nie czekają na siebie
	await _wait(0.9)
	# Frankie: powolny najazd, szybkie trzaśnięcie wieka, potem ciemność
	var fn: Node2D = items[fi].node
	var focus := Vector2(960, 640)
	var zoom_sc := 3.3
	var push := create_tween().set_parallel()
	push.tween_property(rig, "scale", Vector2.ONE * zoom_sc, 1.6).set_trans(Tween.TRANS_SINE)
	push.tween_property(rig, "position", Vector2(focus.x - fn.position.x * zoom_sc, 20.0 + 700.0 * zoom_sc), 1.6).set_trans(Tween.TRANS_SINE)
	push.tween_property(wall, "modulate", Color(0.22, 0.18, 0.3), 1.6)
	await push.finished
	await _wait(0.25)
	_slam(items[fi], rig)
	await _wait(0.16)                            # tyle zamyka się wieko
	_shake = 0.35
	await _wait(0.45)
	var dark := create_tween()
	dark.tween_property(black, "color:a", 1.0, 0.25)
	await dark.finished
	flick.kill()
	await _wait(1.0)

	# --- 3. szyb: trumny na łańcuchach zjeżdżają na różnych wysokościach ---
	wall.visible = false
	glow.visible = false
	var shaft := Control.new()
	shaft.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in 3:
		var r := _full_rect(shaft_tex)
		r.position.y = k * 1080.0
		r.flip_v = k % 2 == 1
		shaft.add_child(r)
	# dno szybu: kamienna posadzka z holu przed salą rozpraw (catacombs.png), pod ostatnim odcinkiem
	var fl := TextureRect.new()
	fl.texture = floor_tex                       # wycinek posadzki z catacombs.png (bez urny i cokołów)
	fl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fl.stretch_mode = TextureRect.STRETCH_SCALE
	fl.size = Vector2(1920, floor_tex.get_height())
	fl.position.y = 3 * 1080.0
	fl.modulate = Color(1.15, 1.08, 1.2)
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shaft.add_child(fl)
	shaft.modulate = Color(0.78, 0.72, 0.86)
	_root.add_child(shaft)
	_root.move_child(shaft, rig.get_index())
	var sc := 0.5
	rig.scale = Vector2.ONE * sc
	rig.position = Vector2(960.0 - fi * step * sc, 740.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var d: Dictionary = items[i]
		var node: Node2D = d.node
		node.position.y = 0.0 if i == fi else rng.randf_range(-300.0, 240.0)
		(d.chain as Node2D).modulate.a = 1.0
		_idle.append([node, node.position, rng.randf() * TAU, rng.randf_range(4.0, 9.0)])
	Sfx.play("coffin_descend")
	var scroll := create_tween().set_loops()
	scroll.tween_property(shaft, "position:y", -2160.0, 1.1)
	scroll.tween_callback(func(): shaft.position.y = 0.0)
	t = create_tween()
	t.tween_property(black, "color:a", 0.0, 0.8)
	await _wait(3.2)
	# hamowanie: szyb zwalnia, trumny bujają się na łańcuchach i stają (bez podłogi, bez uderzenia)
	scroll.kill()
	var y0 := shaft.position.y
	var stop := create_tween()
	# zatrzymanie tak, by posadzka holu wjechała pod wiszące trumny (górna krawędź ok. y 880)
	stop.tween_property(shaft, "position:y", 880.0 - 3 * 1080.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _wait(1.0)
	Sfx.play("coffin_land")
	for it in _idle:
		if it[0] is Node2D and (it[0] as Node2D).get_parent() == rig:
			it[3] = float(it[3]) * 2.2          # szarpnięcie przy zatrzymaniu
	await _wait(0.3)
	var calm := create_tween()
	calm.tween_method(func(v: float):
		for it in _idle:
			if it[0] is Node2D and (it[0] as Node2D).get_parent() == rig:
				it[3] = v, 14.0, 2.0, 1.4)
	await _wait(1.2)
	var out := ColorRect.new()
	out.color = Color(0, 0, 0, 0)
	out.set_anchors_preset(Control.PRESET_FULL_RECT)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(out)
	var f := create_tween()
	f.tween_property(out, "color:a", 1.0, 0.7)
	await f.finished


## Początek zamykania: otwarte wieko znika (zostaje sam korpus), zamknięte wieko rusza z zawiasu.
func _lid_start(d: Dictionary) -> void:
	var op: Sprite2D = d.open
	op.region_enabled = true
	op.region_rect = Rect2(0, 0, COFFIN_HINGE_X - 6.0, op.texture.get_height())
	var hinge: Node2D = d.closed
	hinge.visible = true
	hinge.scale.x = 0.0


## Trzaśnięcie wieka jednej szafki.
func _slam(d: Dictionary, rig: Node2D) -> void:
	_lid_start(d)
	var hinge: Node2D = d.closed
	var sw := create_tween()
	sw.tween_property(hinge, "scale:x", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await sw.finished
	(d.clip as Node2D).visible = false
	(d.open as Sprite2D).visible = false
	var sq := create_tween()
	sq.tween_property(hinge, "scale", Vector2(1.03, 0.98), 0.05)
	sq.tween_property(hinge, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("coffin_close")
	_shake = maxf(_shake, 0.12)
	var p := rig.position + (d.node as Node2D).position * rig.scale.x + Vector2(0, -20)
	if p.x > -100.0 and p.x < 2020.0:
		_dust(p)


# ---------- Monstromi na monitorze w holu ----------

const MON_POSES := {
	"neutral": "res://art/sprites_half/MON/MON_00_neutral.png",
	"amused": "res://art/sprites_half/MON/MON_01_amused.png",
	"cheer": "res://art/sprites_half/MON/MON_02_cheer.png",
	"happy": "res://art/sprites_half/MON/MON_03_happy.png",
	"scary": "res://art/sprites_half/MON/MON_04_scary.png",
}
## monitor w tle holu (piksele entrance.png): sam ekran i kadr zbliżenia (16:9)
const MONITOR_SCREEN := Rect2(2452, 552, 456, 268)
const MONITOR_VIEW := Rect2(2280, 500, 800, 450)

var _tv: TextureRect                 # Monstromi na ekranie
var _tv_fx: ShaderMaterial
var _tv_base := Vector2.ZERO
var _talking := false
var _tv_image := false               # ogłoszenie: na ekranie stały obrazek zamiast popiersia


## Zmiana miny Monstromi na monitorze: [signal arg="cutscene pose scary"]
func set_pose(pose: String) -> void:
	if _tv == null or _tv_image or not MON_POSES.has(pose):
		return
	_tv.texture = _bust(MON_POSES[pose])
	if _tv_fx:                                # krótkie zakłócenie przy zmianie obrazu
		var tw := create_tween()
		tw.tween_method(func(v): _tv_fx.set_shader_parameter("static_amount", v), 0.7, 0.0, 0.25)


## Górna część postaci (popiersie) do pokazania na ekranie.
func _bust(path: String) -> AtlasTexture:
	var tex: Texture2D = load(path)
	var at := AtlasTexture.new()
	at.atlas = tex
	var w := tex.get_width()
	at.region = Rect2(0, 0, w, tex.get_height() * 0.6)     # głowa i tułów
	return at


func _scene_monitor() -> void:
	await _monitor("res://art/rooms/entrance.png", MONITOR_SCREEN, MONITOR_VIEW)


## Monitor na basenie (piksele pool.png): ogłoszenie o znalezieniu ciała w rozdziale 1.
func _scene_monitor_pool() -> void:
	await _monitor("res://art/rooms/pool.png", Rect2(2942, 694, 322, 172), Rect2(2823, 623, 560, 315))


## Pokój na cały ekran, kamera jedzie do monitora, ekran się włącza i pokazuje Monstromi.
## Uniwersalny monitor do cutscenek, widziany od przodu (nie widać, w jakim pokoju):
## art/cutscenes/monitor_frame.png (rama z czaszką i skrzydłami nietoperza).
const MONITOR_FRAME := "res://art/cutscenes/monitor_frame.png"
const MONITOR_FRAME_SCREEN := Rect2(256, 156, 832, 472)
const MONITOR_FRAME_VIEW := Rect2(182, 116, 980, 551)


## Ogłoszenie poranne / wieczorne: na ekranie monitora obrazek Monstromi w pokoju kamer.
## [signal arg="cutscene announcement"] ... [signal arg="cutscene end"]
const ANNOUNCEMENT_IMAGE := "res://art/cutscenes/announcement.jpg"


func _scene_announcement() -> void:
	_tv_image = true
	await _scene_monitor_wall()


func _scene_monitor_wall() -> void:
	var back := TextureRect.new()    # rama ma przezroczyste tło: za nią ceglana ściana zamiast pokoju
	back.texture = load("res://art/corridor/wall_bricks.png")
	back.stretch_mode = TextureRect.STRETCH_TILE
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.size = Vector2(1920, 1080)
	back.modulate = Color(0.55, 0.45, 0.65)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(back)
	await _monitor(MONITOR_FRAME, MONITOR_FRAME_SCREEN, MONITOR_FRAME_VIEW, 8.0)


func _monitor(room_png: String, screen_rect: Rect2, view_rect: Rect2, corner := 0.0) -> void:
	var tex := AtlasTexture.new()
	tex.atlas = load(room_png)
	tex.region = Rect2(Vector2.ZERO, tex.atlas.get_size())
	var bg := TextureRect.new()
	bg.texture = tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = Vector2(1920, 1080)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(black)
	var tw := create_tween()
	tw.tween_property(black, "color:a", 0.0, 0.4)
	tw.tween_interval(0.3)
	tw.tween_property(tex, "region", view_rect, 1.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(bg, "modulate", Color(0.82, 0.78, 0.92), 1.7)
	await tw.finished
	black.queue_free()

	# ekran monitora w zbliżeniu
	var k := 1920.0 / view_rect.size.x
	var screen: Control
	if corner > 0.0:            # zaokrąglony ekran (kineskop): dzieci przycięte do kształtu panelu
		screen = Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color.WHITE
		sb.set_corner_radius_all(int(corner * k))
		sb.corner_detail = 12
		screen.add_theme_stylebox_override("panel", sb)
		screen.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	else:
		screen = Control.new()
		screen.clip_contents = true
	screen.position = (screen_rect.position - view_rect.position) * k
	screen.size = screen_rect.size * k
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(screen)
	var glow_bg := ColorRect.new()
	glow_bg.size = screen.size
	glow_bg.color = Color(0.16, 0.06, 0.22)
	screen.add_child(glow_bg)
	_tv = TextureRect.new()
	_tv.texture = load(ANNOUNCEMENT_IMAGE) if _tv_image else _bust(MON_POSES.neutral)
	_tv.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tv.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if _tv_image else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tv.size = screen.size * Vector2(1.0, 1.0)
	_tv.pivot_offset = Vector2(screen.size.x / 2, screen.size.y)
	_tv.modulate.a = 0.0
	_tv_base = _tv.position
	screen.add_child(_tv)
	var fx := ColorRect.new()                 # linie, szum, winieta i odblask szyby
	fx.size = screen.size
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tv_fx = ShaderMaterial.new()
	_tv_fx.shader = Shader.new()
	_tv_fx.shader.code = """shader_type canvas_item;
uniform float static_amount = 1.0;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float n = rnd(floor(uv * vec2(320.0, 180.0)) + floor(TIME * 30.0));
	float lines = 0.5 + 0.5 * sin(uv.y * 520.0 + TIME * 6.0);
	float roll = smoothstep(0.0, 0.04, abs(fract(uv.y - TIME * 0.18) - 0.5));
	float vig = smoothstep(0.85, 0.35, distance(uv, vec2(0.5)));
	float glare = smoothstep(0.02, 0.0, abs(uv.x * 0.6 + uv.y - 0.55)) * 0.10
		+ smoothstep(0.06, 0.0, abs(uv.x * 0.6 + uv.y - 0.72)) * 0.06;
	vec3 col = mix(vec3(0.0), vec3(n), static_amount);
	float a = static_amount * 0.95 + (1.0 - static_amount) * (0.10 * lines + 0.25 * (1.0 - vig) + 0.05 * (1.0 - roll));
	col = mix(col, vec3(0.05, 0.0, 0.08), (1.0 - static_amount) * (1.0 - vig) * 0.6);
	col += vec3(0.9, 0.85, 1.0) * glare;
	COLOR = vec4(col, clamp(a + glare, 0.0, 1.0));
}"""
	fx.material = _tv_fx
	screen.add_child(fx)
	# ekran się włącza: błysk, szum, potem obraz
	_flash(0.25)
	await _wait(0.5)
	_tv.modulate.a = 1.0
	var on := create_tween()
	on.tween_method(func(v): _tv_fx.set_shader_parameter("static_amount", v), 1.0, 0.0, 0.6)
	await on.finished
	# Monstromi "mówi", gdy w dialogu leci jego kwestia (na obrazku ogłoszenia nic nie podskakuje)
	if Dialogic.has_subsystem("Text") and not _tv_image:
		Dialogic.Text.text_started.connect(_on_text_started)
		Dialogic.Text.text_finished.connect(_on_text_finished)
	await _wait(0.3)


## Wielki napis jak w Danganronpie ("A BODY HAS BEEN DISCOVERED!"): różowy pas wjeżdża
## na skos przez ekran, napis w środku, po chwili pas wyjeżdża. [signal arg="cutscene banner body"]
const BANNERS := {"body": "A BODY HAS BEEN DISCOVERED!"}


func show_banner(key: String) -> void:
	var text: String = BANNERS.get(key, key)
	Sfx.play("body_announce")
	var band := Control.new()
	band.size = Vector2(2600, 230)
	band.pivot_offset = band.size / 2
	band.position = Vector2(960, 470) - band.size / 2
	band.rotation_degrees = -8.0
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(band)
	var ink := Color("#1d1024")
	band.draw.connect(func():
		band.draw_rect(Rect2(0, 0, band.size.x, band.size.y), ink)
		band.draw_rect(Rect2(0, 14, band.size.x, band.size.y - 28), Color("#ff2e9a"))
		var x := 0.0
		while x < band.size.x:                  # białe przeszycie
			band.draw_line(Vector2(x, 26), Vector2(x + 22, 26), Color(1, 1, 1, 0.9), 3.0)
			band.draw_line(Vector2(x, band.size.y - 26), Vector2(x + 22, band.size.y - 26), Color(1, 1, 1, 0.9), 3.0)
			x += 36.0
		var font: Font = Fonts.STAMP
		var fs := 112
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var base := Vector2((band.size.x - tw) / 2.0, band.size.y / 2.0 + fs * 0.36)
		band.draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 18, ink)
		band.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE))
	band.scale = Vector2(1.0, 0.0)
	_flash(0.5)
	_shake = 0.6
	var tw := create_tween()
	tw.tween_property(band, "scale", Vector2(1.0, 1.15), 0.14).set_trans(Tween.TRANS_BACK)
	tw.tween_property(band, "scale", Vector2.ONE, 0.1)
	tw.tween_interval(1.6)
	tw.tween_property(band, "scale", Vector2(1.0, 0.0), 0.18)
	tw.tween_callback(band.queue_free)
	await tw.finished


func _on_text_started(info: Dictionary) -> void:
	var ch = info.get("character")
	_talking = ch != null and String(ch.resource_path).get_file().get_basename() == "Monstromi"


func _on_text_finished(_info: Dictionary) -> void:
	_talking = false


func _exit_tree() -> void:
	if Dialogic.has_subsystem("Text") and Dialogic.Text.text_started.is_connected(_on_text_started):
		Dialogic.Text.text_started.disconnect(_on_text_started)
		Dialogic.Text.text_finished.disconnect(_on_text_finished)


# ---------- montaż przed rozprawą (jak w DRV3: ukośne panele z uczniami) ----------
## montage1 / montage2 / montage3: trzy plansze z żywymi uczniami (bez zmarłych z
## GameState.trial_absent); Frankie w środku ostatniej. Każda plansza zostaje na ekranie
## pod oknem dialogu, aż przyjdzie następna albo "cutscene end".

const MONTAGE_SLICES := [
	[Vector2(0, 0), Vector2(620, 0), Vector2(500, 440), Vector2(0, 560)],
	[Vector2(0, 560), Vector2(500, 440), Vector2(330, 1080), Vector2(0, 1080)],
	[Vector2(620, 0), Vector2(1240, 0), Vector2(1140, 440), Vector2(1020, 1080), Vector2(330, 1080), Vector2(500, 440)],
	[Vector2(1240, 0), Vector2(1920, 0), Vector2(1920, 400), Vector2(1140, 440)],
	[Vector2(1140, 440), Vector2(1920, 400), Vector2(1920, 1080), Vector2(1020, 1080)],
]
## Gdzie w panelu jest czubek głowy postaci, jak wysoka jest cała postać (px) i obrót (stopnie).
## Dolne kawałki mają głowy wysoko, bo dół ekranu zasłania okno dialogu.
const MONTAGE_SLOTS := [
	[Vector2(300, 30), 1750.0, -6.0],
	[Vector2(200, 470), 1500.0, 7.0],
	[Vector2(790, 20), 2300.0, 0.0],
	[Vector2(1590, 10), 1550.0, 6.0],
	[Vector2(1520, 430), 1500.0, -5.0],
]
## Szósty kawałek, gdy na planszę przypada sześć osób: prawy dolny dzielony na dwa.
const MONTAGE_SPLIT := [
	[Vector2(1140, 440), Vector2(1540, 420), Vector2(1470, 1080), Vector2(1020, 1080)],
	[Vector2(1540, 420), Vector2(1920, 400), Vector2(1920, 1080), Vector2(1470, 1080)],
]
const MONTAGE_SPLIT_SLOTS := [
	[Vector2(1300, 440), 1400.0, -4.0],
	[Vector2(1735, 420), 1400.0, 5.0],
]
const MONTAGE_POSES := ["serious", "determined", "neutral"]
const MONTAGE_BG := """
shader_type canvas_item;
uniform vec4 base : source_color = vec4(0.07, 0.03, 0.10, 1.0);
uniform vec4 line : source_color = vec4(0.33, 0.11, 0.36, 1.0);
void fragment() {
	vec2 p = FRAGCOORD.xy / 170.0;
	float v = sin(p.x * 1.3 + sin(p.y * 0.9 + TIME * 0.12) * 2.0) + sin(p.y * 1.7 + sin(p.x * 0.7 - TIME * 0.08) * 2.2);
	float band = abs(fract(v * 1.15) - 0.5);
	vec3 c = mix(base.rgb, line.rgb, smoothstep(0.11, 0.03, band));
	vec2 g = floor(FRAGCOORD.xy / 24.0);
	float r = fract(sin(dot(g, vec2(12.9898, 78.233))) * 43758.5453);
	if (r > 0.982) {
		vec2 f = fract(FRAGCOORD.xy / 24.0) - 0.5;
		c += vec3(1.0, 0.55, 0.85) * smoothstep(0.14, 0.0, length(f)) * (0.5 + 0.5 * sin(TIME * 2.0 + r * 40.0));
	}
	COLOR = vec4(c, 1.0);
}
"""
const MONTAGE_MONO := """
shader_type canvas_item;
uniform vec4 dark : source_color = vec4(0.06, 0.03, 0.11, 1.0);
uniform vec4 light : source_color = vec4(0.95, 0.89, 0.99, 1.0);
uniform bool dead = false;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = pow(dot(c.rgb, vec3(0.30, 0.59, 0.11)), 0.8);
	vec3 d = dead ? vec3(0.16, 0.0, 0.03) : dark.rgb;
	vec3 h = dead ? vec3(1.0, 0.36, 0.40) : light.rgb;
	COLOR = vec4(mix(d, h, l), c.a * COLOR.a);
}
"""

func _scene_montage1() -> void:
	await _montage(0)

func _scene_montage2() -> void:
	await _montage(1)

func _scene_montage3() -> void:
	await _montage(2)


## Wszyscy oprócz Frankie, także zmarli (ci na czerwono). Plansze mieszczą 5, 5 i 4 osoby
## (plus Frankie w ostatniej); nadmiar dostaje szósty kawałek, po kolei od pierwszej planszy.
func _montage_groups() -> Array:
	var others: Array = []
	for who in COFFIN_ROSTER:
		if who != "Frankie":
			others.append(who)
	var cap := [5, 5, 4]
	var extra := others.size() - 14
	for i in 3:
		if extra > 0:
			cap[i] += 1
			extra -= 1
	var out := []
	var at := 0
	for i in 3:
		out.append(others.slice(at, at + cap[i]))
		at += cap[i]
	return out


func _montage(panel: int) -> void:
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(1920, 1080)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(black)
	var stage := Node2D.new()
	_root.add_child(stage)
	var bg_mat := ShaderMaterial.new()
	bg_mat.shader = Shader.new()
	bg_mat.shader.code = MONTAGE_BG
	var mono := ShaderMaterial.new()
	mono.shader = Shader.new()
	mono.shader.code = MONTAGE_MONO
	var cast: Array = _montage_groups()[panel]
	var dead_mono := ShaderMaterial.new()
	dead_mono.shader = mono.shader
	dead_mono.set_shader_parameter("dead", true)
	var shapes: Array = MONTAGE_SLICES.duplicate()
	var places: Array = MONTAGE_SLOTS.duplicate()
	var need := cast.size() + (1 if panel == 2 else 0)
	if need > 5:                                   # szósta osoba: prawy dolny na dwa
		shapes[4] = MONTAGE_SPLIT[0]
		shapes.append(MONTAGE_SPLIT[1])
		places[4] = MONTAGE_SPLIT_SLOTS[0]
		places.append(MONTAGE_SPLIT_SLOTS[1])
	var slots: Array = [0, 1, 3, 4, 5, 2] if shapes.size() == 6 else [0, 1, 3, 4, 2]
	if panel == 2:
		slots.erase(2)                              # środek dla Frankie w ostatnim
	var who_in := {}
	for i in mini(cast.size(), slots.size()):
		who_in[slots[i]] = cast[i]
	if panel == 2:
		who_in[2] = "Frankie"
	var mirror := panel == 1                       # druga plansza w lustrze, żeby się różniły
	var slices: Array[Node2D] = []
	for i in shapes.size():
		var pts := PackedVector2Array()
		for p: Vector2 in shapes[i]:
			pts.append(Vector2(1920 - p.x, p.y) if mirror else p)
		var poly := Polygon2D.new()
		poly.polygon = pts
		poly.material = bg_mat
		poly.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		var holder := Node2D.new()                 # przesuwa się przy wlocie
		stage.add_child(holder)
		holder.add_child(poly)
		if who_in.has(i):
			var who: String = who_in[i]
			var code: String = COFFIN_CODES.get(who, "")
			var tex: Texture2D = null
			for pose in MONTAGE_POSES:
				var path := _pose_path(code, pose)
				if path.ends_with("_%s.png" % pose) or pose == "neutral":
					tex = load(path)
					break
			if tex:
				var fig := STORY_CAST.figure_rect(tex)
				var slot: Array = places[i]
				var head: Vector2 = slot[0]
				var rot: float = slot[2]
				if mirror:
					head.x = 1920 - head.x
					rot = -rot
				var s: float = slot[1] / maxf(fig.size.y, 1.0)
				var pivot := Node2D.new()
				pivot.position = head
				pivot.rotation_degrees = rot
				poly.add_child(pivot)
				var spr := Sprite2D.new()
				spr.texture = tex
				spr.centered = false
				spr.scale = Vector2(s, s)
				spr.material = dead_mono if GameState.trial_absent.get(who, false) else mono
				spr.position = -(Vector2(fig.position) + Vector2(fig.size.x * 0.5, 0)) * s
				pivot.add_child(spr)
				_idle.append([pivot, pivot.position, randf() * TAU, 3.0])
		var edge := Line2D.new()
		edge.points = pts
		edge.closed = true
		edge.width = 18.0
		edge.default_color = Color.BLACK
		poly.add_child(edge)
		slices.append(holder)
	# wlot: każdy kawałek wjeżdża z daleka od środka ekranu, po kolei
	var order := [2, 0, 4, 1, 3] if shapes.size() == 5 else [2, 0, 4, 1, 5, 3]
	var snd := AudioStreamPlayer.new()
	snd.stream = load("res://audio/sfx_library/DRV3_Character_Panels.mp3")
	snd.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	_root.add_child(snd)
	snd.play()
	for k in order.size():
		var i: int = order[k]
		var c := Vector2.ZERO
		for p: Vector2 in shapes[i]:
			c += p
		c /= shapes[i].size()
		if mirror:
			c.x = 1920 - c.x
		var dir := (c - Vector2(960, 540)).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2(0, 1)
		slices[i].position = dir * 2200.0
		var tw := slices[i].create_tween()
		tw.tween_interval(0.09 * k)
		tw.tween_property(slices[i], "position", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await _wait(0.09 * order.size() + 0.3)
	_flash(0.85)
	_shake = 0.25
	# powolne przybliżenie, póki plansza stoi pod tekstem
	stage.position = Vector2.ZERO
	var zoom := stage.create_tween()
	zoom.tween_property(stage, "scale", Vector2(1.05, 1.05), 14.0)
	zoom.parallel().tween_property(stage, "position", Vector2(-48, -27), 14.0)
	await _wait(0.4)
