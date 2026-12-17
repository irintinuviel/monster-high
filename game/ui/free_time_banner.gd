extends Control
## Plansza FREE TIME (wolny czas z uczniami), w stylu Monster High:
## czarny pas z różowymi ikonkami i brzegami w kratę argyle wjeżdża ukosem przez ekran,
## napis FREE [skulette] TIME wpada z obu stron, czaszka wyskakuje, potem całość odjeżdża w lewo.
##
## Wywołanie: Hud.free_time_banner() albo w dialogu [signal arg="freetime"].
## Dialog czeka, aż plansza zniknie. Klik / Enter przyspiesza wyjście.
## Grafiki: art/ui/free_time/*.png (generuje je tools/free_time_art.py).

const ART := "res://art/ui/free_time/"
const BAND := preload(ART + "band.png")
const ST_SKULL := preload(ART + "sticker_skull.png")
const PINK := Color("#ff2e8b")
const INK := Color("#1d1024")
const TILT := -5.0                     # pochylenie pasa (stopnie)
const HOLD := 2.2                      # ile sekund plansza stoi
const CENTER := Vector2(960, 540)

var _dim: ColorRect
var _rig: Control                      # pochylony pas ze wszystkim, co na nim leży
var _band: TextureRect
var _word_l: Label
var _word_r: Label
var _skull: TextureRect
var _skip := false
var _running := false
var _t := 0.0
var _settled := false              # wszystko już wskoczyło na miejsce: czaszka pulsuje
var _dir := 1.0                    # 1: pas wjeżdża z prawej, -1: z lewej

## Wariant planszy INVESTIGATION START!: pas pochylony w drugą stronę, wjeżdża z lewej,
## różowe elementy pasa przebarwione na turkus, a niebieskie w argyle na fiolet.
const HUE_SHADER := """shader_type canvas_item;
uniform float shift = 0.0;
uniform float sat = 1.0;
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 h = rgb2hsv(c.rgb);
	h.x = fract(h.x + shift);
	h.y = clamp(h.y * sat, 0.0, 1.0);
	COLOR = vec4(hsv2rgb(h), c.a) * COLOR;
}"""
var _hue: ShaderMaterial


func _set_variant(investigation: bool) -> void:
	if _hue == null:
		_hue = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = HUE_SHADER
		_hue.shader = sh
	_hue.set_shader_parameter("shift", -0.40)
	_band.material = _hue if investigation else null
	_dir = -1.0 if investigation else 1.0
	_rig.rotation_degrees = -TILT if investigation else TILT
	for l in [_word_l, _word_r]:
		l.add_theme_color_override("font_color", Color.WHITE if investigation else PINK)
		l.add_theme_color_override("font_outline_color", Color("#16c7d6") if investigation else Color.WHITE)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.0, 0.04, 0.55)
	_dim.size = size
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	_rig = Control.new()
	_rig.size = size
	_rig.pivot_offset = CENTER
	_rig.rotation_degrees = TILT
	_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rig)

	_band = _tex(BAND)
	_band.position = CENTER - BAND.get_size() / 2
	_rig.add_child(_band)

	_word_l = _word("FREE")
	_word_r = _word("TIME")
	_skull = _tex(ST_SKULL)
	_skull.pivot_offset = ST_SKULL.get_size() / 2
	_rig.add_child(_word_l)
	_rig.add_child(_skull)
	_rig.add_child(_word_r)


func _tex(tex: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.size = tex.get_size()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _word(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Fonts.NAME)
	l.add_theme_font_size_override("font_size", 215)
	l.add_theme_color_override("font_color", PINK)
	l.add_theme_color_override("font_outline_color", Color.WHITE)
	l.add_theme_constant_override("outline_size", 22)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 7)
	l.add_theme_constant_override("shadow_offset_y", 9)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Ułożenie napisu FREE [czaszka] TIME na środku pasa.
## Długie napisy (np. INVESTIGATION START!) dostają mniejszy font, żeby zmieścić się na pasie.
func _layout_title() -> void:
	var sk := ST_SKULL.get_size()
	var gap := -4.0
	for fs in [215, 190, 165, 145, 125, 110]:
		for l in [_word_l, _word_r]:
			l.add_theme_font_size_override("font_size", fs)
			l.size = Vector2.ZERO
			l.size = l.get_minimum_size()
			l.pivot_offset = l.size / 2
		if _word_l.size.x + sk.x + _word_r.size.x + gap * 2 <= 1700.0:
			break
	var total := _word_l.size.x + gap + sk.x + gap + _word_r.size.x
	var x := CENTER.x - total / 2
	_word_l.position = Vector2(x, CENTER.y - _word_l.size.y / 2 - 6)
	x += _word_l.size.x + gap
	_skull.position = Vector2(x, CENTER.y - sk.y / 2 - 4)
	x += sk.x + gap
	_word_r.position = Vector2(x, CENTER.y - _word_r.size.y / 2 - 6)


func is_running() -> bool:
	return _running


## Pokazuje planszę i czeka, aż zniknie.
## Ten sam pas służy też innym planszom, np. play("INVESTIGATION", "START!", "investigation_start").
func play(left := "FREE", right := "TIME", sfx_slot := "free_time") -> void:
	if _running:
		return
	_running = true
	_skip = false
	_settled = false
	_word_l.text = left
	_word_r.text = right
	_set_variant(sfx_slot == "investigation_start")
	_layout_title()
	show()
	_play_sfx(sfx_slot, "chapter_card")

	# stan początkowy
	_dim.modulate.a = 0.0
	_rig.position = Vector2(2300.0 * _dir, 0)
	var l_home := _word_l.position
	var r_home := _word_r.position
	_word_l.position.x = l_home.x - 1400
	_word_r.position.x = r_home.x + 1400
	_word_l.modulate.a = 0.0
	_word_r.modulate.a = 0.0
	_skull.scale = Vector2.ZERO

	var tw := create_tween()
	tw.tween_property(_dim, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(_rig, "position:x", 0.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# słowa wpadają z boków
	tw.tween_property(_word_l, "position:x", l_home.x, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_word_l, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(_word_r, "position:x", r_home.x, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.08)
	tw.parallel().tween_property(_word_r, "modulate:a", 1.0, 0.12).set_delay(0.08)
	# czaszka wyskakuje z obrotem
	tw.tween_callback(func(): _skull.rotation_degrees = -40.0)
	tw.tween_property(_skull, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_skull, "rotation_degrees", 8.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	_settled = true

	# postój (klik skraca)
	var wait := 0.0
	while wait < HOLD and not _skip:
		await get_tree().process_frame
		wait += get_process_delta_time()

	var out := create_tween()
	_settled = false
	_skull.scale = Vector2.ONE
	out.tween_property(_rig, "position:x", -2400.0 * _dir, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	out.parallel().tween_property(_dim, "modulate:a", 0.0, 0.3).set_delay(0.12)
	await out.finished
	_word_l.position = l_home
	_word_r.position = r_home
	hide()
	_running = false


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	# czaszka pulsuje
	if not _settled:
		return
	_skull.scale = Vector2.ONE * (1.0 + sin(_t * 5.0) * 0.03)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_skip = true
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
		_skip = true
		get_viewport().set_input_as_handled()


func _play_sfx(slot: String, fallback: String) -> void:
	if Sfx.stream_for(slot) == null and fallback != "":
		slot = fallback
	Sfx.play(slot)
