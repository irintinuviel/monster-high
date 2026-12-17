extends "res://game/ui/icoffin_sheet.gd"
## Ekran automatu z prezentami (sklep): osobny ekran z automatem narysowanym od przodu.
## Otwiera go Hud.open_present_machine() (hotspot "Machine" w school_shop.tscn).
##
## Jedna kula = COST monet (Skull Coins, GameState.coins). Kula wypada z automatu,
## toczy się, pęka i pokazuje losowy prezent z game/data/presents.gd (każdy tak samo
## prawdopodobny). Gdy lista prezentów jest pusta, kula jest pusta, a moneta wraca.
##
## Enter / Spacja / klik = przekręć korbę (i dalej po prezencie), Esc / prawy przycisk = wyjście.
## Monety daje oś czasu:  [signal arg="coins 3"]
## Dźwięki (przeglądarka F9): machine_coin, machine_crank, machine_drop, machine_open, present_get.

const DATA := preload("res://game/data/presents.gd")
const GLYPH := preload("res://art/ui/icoffin/v2/glyph_presents.png")
const ART := "res://art/ui/present_machine/"        # grafiki: tools/present_machine_art.py
const MACHINE_BACK := preload(ART + "machine_back.png")
const MACHINE_FRONT := preload(ART + "machine_front.png")
const CRANK := preload(ART + "crank.png")
const COIN := preload(ART + "coin.png")
const CAPSULE_BOTTOM := preload(ART + "capsule_bottom.png")
## Górne połówki kapsuł (kolor losowany).
const CAPSULE_TOPS: Array[Texture2D] = [preload(ART + "capsule_top_pink.png"), preload(ART + "capsule_top_purple.png"),
	preload(ART + "capsule_top_teal.png"), preload(ART + "capsule_top_lime.png")]
const ART_ORIGIN := Vector2(250, 90)       # lewy górny róg obrazków automatu
const CRANK_AXIS := Vector2(150, 64)       # oś korby w crank.png
const CAPSULE_FILE_R := 128.0              # promień kapsuły w plikach (plik ma 2R+16 px)
const COIN_FILE_R := 128.0                 # promień monety w coin.png (plik 2R+8 px)
const GLINT := preload("res://game/rooms/machine_glint.gdshader")

const COST := 1
## Automat (rysowany w kodzie, kolory jak automat w sklepie). M = środek automatu.
const M := 560.0
const GLOBE_C := Vector2(M, 420)            # szklana kula
const GLOBE_R := 240.0
const PLATE := Vector2(M - 92, 770)         # srebrna płytka z wrzutnią i korbą
const SLOT := Vector2(M - 92, 712)          # wrzutnia monet
const PIVOT := Vector2(M - 92, 792)         # oś korby
const CHUTE := Vector2(M, 922)              # wylot kul
const STAGE := Vector2(1330, 560)           # tu kula pęka
const INK := Color("#1d1024")

var _state := "idle"          # idle | busy | result
var _rig: Control            # cały automat (trzęsie się)
var _bg: Control
var _pile: Control           # kule w szklanej kuli
var _lamps: Control
var _crank: Sprite2D
var _pile_caps: Array = []   # [pozycja, kolor, obrót]
var _taken := -1             # kula, która właśnie wypadła
var _stir := 0.0             # 0..1 mieszanie kul przy kręceniu
var _time := 0.0
var _coin_label: Label
var _info: Label
var _hint: Label
var _cap: Control             # kula
var _cap_r := 26.0
var _cap_open := 0.0
var _cap_color := 0          # indeks w CAPSULE_TOPS
var _rays: Control
var _result: Control
var _prize: TextureRect
var _prize_name: Label
var _prize_info: Label
var _badge: Label
var _flash: ColorRect
var _title_box: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build()


func is_open() -> bool:
	return visible


func open() -> void:
	_state = "idle"
	_result.visible = false
	_cap.visible = false
	_rays.visible = false
	_crank.rotation = 0.0
	_taken = -1
	_update_coins()
	_set_info("")
	_set_hint()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func close() -> void:
	if not visible:
		return
	Sfx.play("ui_back")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(hide)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var click: bool = event is InputEventMouseButton and event.pressed
	var go: bool = event.is_action_pressed("ui_accept") or (click and event.button_index == MOUSE_BUTTON_LEFT)
	var back: bool = event.is_action_pressed("ui_cancel") or (click and event.button_index == MOUSE_BUTTON_RIGHT)
	if not (go or back or event is InputEventKey or click):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.echo:
		return
	match _state:
		"idle":
			if back:
				close()
			elif go:
				_turn()
		"result":
			if go or back:
				_back_to_idle()


# ---------- losowanie ----------

func _turn() -> void:
	if GameState.coins < COST:
		_state = "busy"
		_play("door_locked")
		_set_info("You don't have any Skull Coins.")
		var tw := create_tween()
		tw.tween_property(_crank, "rotation", deg_to_rad(18), 0.08)
		tw.tween_property(_crank, "rotation", deg_to_rad(-6), 0.1)
		tw.tween_property(_crank, "rotation", 0.0, 0.1)
		tw.tween_callback(func(): _state = "idle")
		return
	_state = "busy"
	_set_hint()
	_set_info("")
	GameState.coins -= COST
	await _insert_coin()
	_update_coins()
	await _crank_turn()
	await _drop_capsule()
	_open_capsule()


func _insert_coin() -> void:
	var coin := Control.new()
	coin.size = Vector2(56, 56)
	coin.pivot_offset = coin.size / 2
	coin.draw.connect(func(): _draw_coin(coin, coin.size / 2, 26.0))
	coin.position = _coin_label.global_position + Vector2(-70, 4)
	add_child(coin)
	var to := SLOT - coin.size / 2
	var tw := create_tween()
	tw.tween_property(coin, "position", to, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(coin, "rotation", TAU * 2, 0.45)
	tw.tween_property(coin, "scale", Vector2(0.2, 1.0), 0.1)
	tw.tween_callback(func(): _play("machine_coin", "ui_click"))
	tw.tween_property(coin, "modulate:a", 0.0, 0.08)
	tw.tween_callback(coin.queue_free)
	await tw.finished


func _crank_turn() -> void:
	_play("machine_crank", "ui_move")
	var tw := create_tween()
	tw.tween_property(_crank, "rotation", TAU, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_method(func(v: float): _stir = sin(v * PI), 0.0, 1.0, 1.1)
	var shake := create_tween()
	for i in 10:
		shake.tween_property(_rig, "position", Vector2(randf_range(-5, 5), randf_range(-3, 3)), 0.09)
	shake.tween_property(_rig, "position", Vector2.ZERO, 0.08)
	await tw.finished
	_crank.rotation = 0.0
	_stir = 0.0
	# najniższa kula znika z kuli - to ona zaraz wypadnie
	var low := 0
	for i in _pile_caps.size():
		if _pile_caps[i][0].y > _pile_caps[low][0].y:
			low = i
	_taken = low
	_pile.queue_redraw()


func _drop_capsule() -> void:
	_cap_color = randi() % CAPSULE_TOPS.size()
	_cap_open = 0.0
	_cap_r = 26.0
	_cap.rotation = 0.0
	_cap.modulate.a = 1.0
	var start := CHUTE
	var floor_y := 1000.0
	_cap.position = start
	_cap_r = 30.0
	_cap.visible = true
	_play("machine_drop", "examine")
	# wypada z wylotu, odbija się dwa razy i toczy się na środek, rosnąc
	await create_tween().tween_method(func(t: float):
		var x := lerpf(start.x, STAGE.x, t)
		var hop := absf(sin(t * PI * 2.5)) * (1.0 - t) * 220.0
		var base := lerpf(lerpf(start.y, floor_y, minf(t * 5.0, 1.0)), STAGE.y, smoothstep(0.55, 1.0, t))
		_cap.position = Vector2(x, base - hop)
		_cap_r = lerpf(30.0, 150.0, t * t)
		_cap.rotation = t * TAU * 2.0
		_cap.queue_redraw(), 0.0, 1.0, 1.3).finished
	var tw := create_tween()
	for a in [0.28, -0.24, 0.16, -0.08, 0.0]:
		tw.tween_property(_cap, "rotation", TAU * 2.0 + a, 0.12)
	await tw.finished


func _open_capsule() -> void:
	# prezenty specjalne (4. pole = rozdział) nie wypadają z automatu
	var pool := DATA.LIST.filter(func(p: Array) -> bool: return p.size() < 4)
	var present: Array = pool.pick_random() if not pool.is_empty() else []
	var count := 0
	if present.is_empty():
		GameState.coins += COST
	else:
		count = GameState.present_count(present[0])
		GameState.add_present(present[0])
	_update_coins()
	_play("machine_open", "dlg_realize")
	_flash.modulate.a = 0.9
	create_tween().tween_property(_flash, "modulate:a", 0.0, 0.5)
	create_tween().tween_method(func(v: float):
		_cap_open = v
		_cap.queue_redraw(), 0.0, 1.0, 0.45).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(_cap, "modulate:a", 0.0, 0.45)

	if present.is_empty():
		_prize.texture = GLYPH
		_prize.modulate = Color(1, 1, 1, 0.25)
		_prize_name.text = "Empty...?"
		_prize_info.text = "There's nothing inside. The machine hasn't been stocked yet.\nYour Skull Coin was returned."
		_badge.visible = false
	else:
		var img := DATA.image(present[0])
		_prize.texture = img if img else GLYPH
		_prize.modulate = Color.WHITE
		_prize_name.text = present[1]
		_prize_info.text = "Added to Presents in your iCoffin.  (×%02d)" % (count + 1)
		_badge.visible = count == 0
		_play("present_get", "toast")
	_rays.visible = not present.is_empty()
	_rays.modulate.a = 0.0
	create_tween().tween_property(_rays, "modulate:a", 1.0, 0.3)
	_result.visible = true
	_result.modulate.a = 0.0
	_prize.scale = Vector2(0.2, 0.2)
	var tw := create_tween()
	tw.tween_property(_result, "modulate:a", 1.0, 0.2)
	tw.parallel().tween_property(_prize, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	_state = "result"
	_set_hint()


func _back_to_idle() -> void:
	_state = "busy"
	Sfx.play("ui_click")
	var tw := create_tween()
	tw.tween_property(_result, "modulate:a", 0.0, 0.2)
	tw.parallel().tween_property(_rays, "modulate:a", 0.0, 0.2)
	await tw.finished
	_result.visible = false
	_rays.visible = false
	_cap.visible = false
	_taken = -1
	_pile.queue_redraw()
	_state = "idle"
	_set_hint()


# ---------- budowa ----------

func _build() -> void:
	_bg = Control.new()
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.draw.connect(_draw_bg)
	add_child(_bg)

	_rays = Control.new()
	_rays.position = STAGE
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays.draw.connect(_draw_rays)
	add_child(_rays)

	_rig = Control.new()
	_rig.size = Vector2(1920, 1080)
	_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rig)
	_picture(_rig, MACHINE_BACK, ART_ORIGIN, MACHINE_BACK.get_size())
	_make_pile()
	_pile = Control.new()
	_pile.size = Vector2(1920, 1080)
	_pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pile.draw.connect(_draw_pile)
	_rig.add_child(_pile)
	var glint := ColorRect.new()
	glint.position = GLOBE_C - Vector2(GLOBE_R, GLOBE_R)
	glint.size = Vector2(GLOBE_R, GLOBE_R) * 2
	glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = GLINT
	m.set_shader_parameter("period", 3.5)
	glint.material = m
	_rig.add_child(glint)
	_picture(_rig, MACHINE_FRONT, ART_ORIGIN, MACHINE_FRONT.get_size())
	_lamps = Control.new()
	_lamps.size = Vector2(1920, 1080)
	_lamps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lamps.draw.connect(_draw_lamps)
	_rig.add_child(_lamps)
	_crank = Sprite2D.new()
	_crank.texture = CRANK
	_crank.centered = false
	_crank.offset = -CRANK_AXIS
	_crank.position = PIVOT
	_rig.add_child(_crank)

	# napisy po prawej
	_title_box = Control.new()
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_box)
	_picture(_title_box, GLYPH, Vector2(930, 56), Vector2(96, 96))
	var title := _label("Present Machine", _spaced(Fonts.BOLD, 8), 70, Color.WHITE)
	title.position = Vector2(1044, 46)
	title.size = Vector2(860, 110)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(LILAC, 0.35))
	title.add_theme_constant_override("outline_size", 16)
	_title_box.add_child(title)
	var line := ColorRect.new()
	line.color = LINE
	line.position = Vector2(930, 168)
	line.size = Vector2(990, 3)
	_title_box.add_child(line)
	var price := _label("%d Skull Coin per capsule" % COST, Fonts.HEADER, 34, CYAN)
	price.position = Vector2(934, 184)
	price.size = Vector2(600, 50)
	_title_box.add_child(price)
	var coin := Control.new()
	coin.position = Vector2(1540, 178)
	coin.size = Vector2(60, 60)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.draw.connect(func(): _draw_coin(coin, Vector2(30, 30), 26.0))
	_title_box.add_child(coin)
	_coin_label = _label("", Fonts.BOLD, 46, Color.WHITE)
	_coin_label.position = Vector2(1610, 176)
	_coin_label.size = Vector2(280, 64)
	_coin_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_box.add_child(_coin_label)
	_info = _label("", Fonts.TYPE, 34, PINK)
	_info.position = Vector2(934, 250)
	_info.size = Vector2(960, 50)
	_title_box.add_child(_info)

	_cap = Control.new()
	_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cap.draw.connect(_draw_capsule)
	add_child(_cap)

	# wynik
	_result = Control.new()
	_result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_result)
	_prize = _picture(_result, GLYPH, STAGE - Vector2(210, 210), Vector2(420, 420))
	_prize.pivot_offset = Vector2(210, 210)
	_badge = _label("NEW!", Fonts.HEADER, 52, Color.WHITE)
	_badge.position = STAGE + Vector2(130, -250)
	_badge.size = Vector2(150, 64)
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.rotation = deg_to_rad(12)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PINK
	_badge.add_theme_stylebox_override("normal", sb)
	_result.add_child(_badge)
	var banner := _panel(Vector2(STAGE.x - 460, 790), Vector2(920, 88), PURPLE)
	_result.add_child(banner)
	_prize_name = _label("", Fonts.HEADER, 56, Color.WHITE)
	_prize_name.size = banner.size
	_prize_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prize_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prize_name.clip_text = true
	banner.add_child(_prize_name)
	_prize_info = _label("", Fonts.TYPE, 30, Color.WHITE)
	_prize_info.position = Vector2(STAGE.x - 460, 890)
	_prize_info.size = Vector2(920, 90)
	_prize_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prize_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result.add_child(_prize_info)

	_flash = ColorRect.new()
	_flash.color = Color.WHITE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.modulate.a = 0.0
	add_child(_flash)

	_build_hint("")
	_hint = get_child(get_child_count() - 1).get_child(0)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_lamps.queue_redraw()
	_bg.queue_redraw()
	if _stir > 0.0:
		_pile.queue_redraw()
	if _rays.visible:
		_rays.rotation += delta * 0.35
		_rays.queue_redraw()


func _update_coins() -> void:
	_coin_label.text = "×%02d" % GameState.coins


func _set_info(text: String) -> void:
	_info.text = text


func _set_hint() -> void:
	match _state:
		"idle":
			_hint.text = "Enter   Turn the crank      Esc   Leave"
		"result":
			_hint.text = "Enter   Continue"
		_:
			_hint.text = ""


## Dźwięk ze slotu; gdy slot nie ma przypisanego pliku, zastępczy.
func _play(slot: String, fallback := "") -> void:
	if Sfx.stream_for(slot) == null and fallback != "":
		slot = fallback
	Sfx.play(slot)


# ---------- rysowanie ----------

## Kule w szklanej kuli: ciasno ułożone od dołu.
func _make_pile() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var r := 37.0
	var row := 0
	var y := GLOBE_C.y + GLOBE_R - r - 14
	while y > GLOBE_C.y - 40:
		var x := GLOBE_C.x - GLOBE_R + (r if row % 2 == 0 else r * 2) - 6
		while x < GLOBE_C.x + GLOBE_R:
			var p := Vector2(x + rng.randf_range(-6, 6), y + rng.randf_range(-5, 5))
			if p.distance_to(GLOBE_C) < GLOBE_R - r - 10:
				_pile_caps.append([p, rng.randi() % CAPSULE_TOPS.size(), rng.randf_range(-0.9, 0.9)])
			x += r * 2 + 1
		y -= r * 1.72
		row += 1


func _draw_pile() -> void:
	for i in _pile_caps.size():
		if i == _taken:
			continue
		var c: Array = _pile_caps[i]
		var off := Vector2(sin(_time * 14.0 + i) * 12.0, -absf(sin(_time * 9.0 + i * 1.7)) * 34.0) * _stir
		var at: Vector2 = c[0] + off
		if at.distance_to(GLOBE_C) > GLOBE_R - 40:
			at = GLOBE_C + (at - GLOBE_C).limit_length(GLOBE_R - 40)
		_draw_cap(_pile, at, 37.0, c[1], 0.0, c[2] + _stir * sin(_time * 7.0 + i) * 0.8)


## Lampki na kołnierzu: biegnące światełka.
func _draw_lamps() -> void:
	for i in 9:
		var at := Vector2(M - 168 + i * 42, 661)
		var on := int(_time * 6.0) % 9 == i or int(_time * 6.0 + 4) % 9 == i
		if on:
			_lamps.draw_circle(at, 22, Color(1, 0.9, 0.55, 0.16))
			_lamps.draw_circle(at, 14, Color(1, 0.92, 0.6, 0.35))
			_lamps.draw_circle(at, 9, Color("#fff6c2"))
			_lamps.draw_circle(at + Vector2(-3, -3), 3, Color.WHITE)
		else:
			_lamps.draw_circle(at, 9, Color("#5a2047"))
			_lamps.draw_circle(at + Vector2(-3, -3), 2.5, Color(1, 1, 1, 0.35))


func _draw_bg() -> void:
	var b := _bg
	for i in 27:
		var t := i / 26.0
		b.draw_rect(Rect2(0, i * 40, 1920, 41), Color("#1c0f2a").lerp(Color("#0a0510"), t))
	var rot := _time * 0.08
	for i in 16:
		var a := TAU * i / 16.0 + rot
		b.draw_colored_polygon(PackedVector2Array([GLOBE_C, GLOBE_C + Vector2(cos(a - 0.09), sin(a - 0.09)) * 1500,
			GLOBE_C + Vector2(cos(a + 0.09), sin(a + 0.09)) * 1500]), Color(LILAC, 0.035))
	for k in 8:
		b.draw_circle(GLOBE_C + Vector2(0, 120), 560 - k * 60, Color(PINK, 0.018 + k * 0.004))
	b.draw_rect(Rect2(0, 1000, 1920, 80), Color("#07040c"))
	b.draw_line(Vector2(0, 1000), Vector2(1920, 1000), Color(LINE, 0.6), 3)
	for k in 4:
		var w := 360.0 - k * 50
		var sh := PackedVector2Array()
		for i in 33:
			var a := TAU * i / 32.0
			sh.append(Vector2(M, 1012) + Vector2(cos(a) * w, sin(a) * (34 - k * 6)))
		b.draw_colored_polygon(sh, Color(0, 0, 0, 0.2))


func _draw_coin(c: CanvasItem, at: Vector2, r: float) -> void:
	var s := r * (2 * COIN_FILE_R + 8) / COIN_FILE_R
	c.draw_texture_rect(COIN, Rect2(at - Vector2(s, s) / 2, Vector2(s, s)), false)


func _draw_capsule() -> void:
	_draw_cap(_cap, Vector2.ZERO, _cap_r, _cap_color, _cap_open, 0.0)


## Kapsuła: perłowy dół, kolorowa góra ze skulette; open 0..1 rozdziela połówki.
func _draw_cap(c: CanvasItem, at: Vector2, r: float, color: int, open: float, rot: float) -> void:
	var s := r * (2 * CAPSULE_FILE_R + 16) / CAPSULE_FILE_R
	var rect := Rect2(-Vector2(s, s) / 2, Vector2(s, s))
	var base := Transform2D(rot, at)
	var lift := open * r * 1.4
	c.draw_set_transform_matrix(base * Transform2D(open * 0.5, Vector2(lift * 0.3, lift * 0.5)))
	c.draw_texture_rect(CAPSULE_BOTTOM, rect, false)
	c.draw_set_transform_matrix(base * Transform2D(-open * 0.9, Vector2(-lift * 0.4, -lift)))
	c.draw_texture_rect(CAPSULE_TOPS[color], rect, false)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_rays() -> void:
	for i in 12:
		var a := TAU * i / 12.0
		var col := Color(PINK, 0.22) if i % 2 == 0 else Color(LILAC, 0.16)
		_rays.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,
			Vector2(cos(a - 0.13), sin(a - 0.13)) * 900, Vector2(cos(a + 0.13), sin(a + 0.13)) * 900]), col)
	_rays.draw_circle(Vector2.ZERO, 250, Color(1, 0.85, 1, 0.10))
