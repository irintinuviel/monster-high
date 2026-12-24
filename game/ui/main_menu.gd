extends Control
## Menu główne: New Game, Continue (ostatni zapis), Load Game, Options, Quit.
## Jak kartka z inspiracji (card.jpg): po bokach romby z twarzami uczniów, które co chwilę
## obracają się na inne postacie, w środku ciemny półprzezroczysty panel z logo i przyciskami,
## a pod spodem tło w kratę argyle.
## Twarze: art/ui/menu_faces/*.png (generuje je tools/make_menu_faces.py).

const CREST := preload("res://art/trial/mh_crest.png")
const PINK := Color("#ff2e8b")
const FACES_DIR := "res://art/ui/menu_faces/"
const FACE_SWAP_EVERY := 1.6     # co ile sekund jeden romb obraca się na inną postać

## Romby: środek, rozmiar, obrót (stopnie). Lewa kolumna; prawa to odbicie lustrzane.
const DIAMONDS := [
	[Vector2(120, 140), Vector2(300, 430), -6.0],
	[Vector2(330, 330), Vector2(270, 390), 5.0],
	[Vector2(120, 560), Vector2(300, 430), -4.0],
	[Vector2(330, 760), Vector2(270, 390), 6.0],
	[Vector2(130, 990), Vector2(300, 430), -6.0],
]

const DIAMOND_SHADER := """
shader_type canvas_item;
uniform float aspect = 0.7;      // szerokość / wysokość rombu
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = abs(p.x) + abs(p.y);
	vec2 uv = vec2(0.5 + (UV.x - 0.5) * aspect, UV.y);
	vec4 c = texture(TEXTURE, uv);
	c.rgb = mix(c.rgb, vec3(1.0), smoothstep(0.905, 0.915, d));     // białe obszycie
	c.rgb = mix(c.rgb, vec3(0.04, 0.0, 0.06), smoothstep(0.965, 0.975, d)); // czarny kontur
	COLOR = vec4(c.rgb, 1.0 - smoothstep(0.992, 1.0, d));
}
"""

const ARGYLE := """
shader_type canvas_item;
uniform float cell = 150.0;
uniform float speed = 12.0;
void fragment() {
	vec2 p = (FRAGCOORD.xy + vec2(TIME * speed, TIME * speed * 0.5)) / cell;
	vec2 q = vec2(p.x + p.y, p.y - p.x);            // obrót o 45 stopni -> romby
	vec2 id = floor(q);
	float k = mod(id.x + id.y, 2.0);
	float m = mod(id.x, 2.0);
	vec3 pink = vec3(1.0, 0.18, 0.55);
	vec3 blue = vec3(0.35, 0.78, 0.95);
	vec3 black = vec3(0.07, 0.03, 0.09);
	vec3 c = k < 0.5 ? black : (m < 0.5 ? pink : blue);
	// białe przeszycia po przekątnych
	vec2 f = fract(q);
	float st = step(abs(f.x - 0.5), 0.012) * step(0.5, fract((f.y) * 9.0));
	st += step(abs(f.y - 0.5), 0.012) * step(0.5, fract((f.x) * 9.0));
	c = mix(c, vec3(1.0), clamp(st, 0.0, 1.0) * 0.5);
	COLOR = vec4(c, 1.0);
}
"""

var _buttons: Array[Button] = []
var _continue: Button
var _load: Button
var _faces: Array[Texture2D] = []
var _tiles: Array[TextureRect] = []
var _swap_t := 0.0

const MENU_MUSIC := "res://audio/music/Fright-Song-Instrumental.ogg"   # bez śmiechu z początku


func _ready() -> void:
	Flow.mode = Flow.Mode.MENU
	Hud.set_room_name("")
	Hud.set_frame_visible(false)
	Hud.set_free_roam(false)
	Hud.close_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Hud.play_music(load(MENU_MUSIC), 1.0)
	_load_faces()
	_build()
	_refresh()
	(_continue if not _continue.disabled else _buttons[0]).grab_focus.call_deferred()


func _process(delta: float) -> void:
	_swap_t += delta
	if _swap_t >= FACE_SWAP_EVERY and _faces.size() > _tiles.size():
		_swap_t = 0.0
		_flip(_tiles.pick_random())


func _load_faces() -> void:
	for f in DirAccess.get_files_at(FACES_DIR):
		var name := f.trim_suffix(".import")
		if name.ends_with(".png") and not _faces.any(func(t): return t.resource_path.ends_with(name)):
			_faces.append(load(FACES_DIR + name))
	_faces.shuffle()


func _build() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = ARGYLE
	bg.material = mat
	add_child(bg)
	var shade := ColorRect.new()                # lekkie przyciemnienie kraty
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.01, 0.09, 0.35)
	add_child(shade)

	# romby z twarzami: lewa kolumna i jej lustrzane odbicie po prawej
	var diamond_shader := Shader.new()
	diamond_shader.code = DIAMOND_SHADER
	var i := 0
	for side in [1, -1]:
		for d in DIAMONDS:
			var c: Vector2 = d[0]
			if side < 0:
				c.x = 1920 - c.x
				c.y = 1080 - c.y + 40
			var t := TextureRect.new()
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_SCALE
			t.size = d[1]
			t.position = c - t.size / 2
			t.pivot_offset = t.size / 2
			t.rotation_degrees = d[2] * side
			var m := ShaderMaterial.new()
			m.shader = diamond_shader
			m.set_shader_parameter("aspect", t.size.x / t.size.y)
			t.material = m
			if not _faces.is_empty():
				t.texture = _faces[i % _faces.size()]
			add_child(t)
			_tiles.append(t)
			i += 1

	# ciemny półprzezroczysty panel na środku (krata prześwituje)
	var panel_size := Vector2(1000, 1000)
	var panel := ColorRect.new()
	panel.color = Color(0.03, 0.0, 0.05, 0.78)
	panel.size = panel_size
	panel.position = Vector2(460, 40)
	add_child(panel)
	var rim := Panel.new()                       # różowa ramka panelu
	var rs := StyleBoxFlat.new()
	rs.draw_center = false
	rs.border_color = PINK
	rs.set_border_width_all(10)
	rim.add_theme_stylebox_override("panel", rs)
	rim.size = panel_size
	panel.add_child(rim)

	# logo: MONSTER [herb] HIGH
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.size = Vector2(panel_size.x, 200)
	row.position = Vector2(0, 28)
	panel.add_child(row)
	row.add_child(_logo_word("MONSTER"))
	var crest := TextureRect.new()
	crest.texture = CREST
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.custom_minimum_size = Vector2(170, 170)
	row.add_child(crest)
	row.add_child(_logo_word("HIGH"))

	# podtytuł gry pod logo
	var sub := Label.new()
	sub.text = "Killing Scaremester"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", Fonts.CREEPY)
	sub.add_theme_font_size_override("font_size", 58)
	sub.add_theme_color_override("font_color", Color.WHITE)
	sub.add_theme_color_override("font_outline_color", Color(0.04, 0.0, 0.06))
	sub.add_theme_constant_override("outline_size", 10)
	sub.add_theme_color_override("font_shadow_color", PINK)
	sub.add_theme_constant_override("shadow_offset_x", 5)
	sub.add_theme_constant_override("shadow_offset_y", 6)
	sub.size = Vector2(panel_size.x, 90)
	sub.position = Vector2(0, 200)
	panel.add_child(sub)

	var box := VBoxContainer.new()
	box.size = Vector2(560, 0)
	box.position = Vector2((panel_size.x - 560) / 2, 300)
	box.add_theme_constant_override("separation", 22)
	panel.add_child(box)
	_add(box, "New Game", _on_new_game)
	if not OS.has_feature("prologue"):     # w wersji dla graczy bez trybu demo
		_add(box, "Demo - Free Roam", _on_demo)
	_continue = _add(box, "Continue", _on_continue)
	_load = _add(box, "Load Game", _open.bind("res://game/ui/menus/save_menu.gd"))
	_add(box, "Options", _open.bind("res://game/ui/menus/options_menu.gd"))
	_add(box, "Quit", Hud.ask_quit)


func _logo_word(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Fonts.NAME)
	l.add_theme_font_size_override("font_size", 130)
	l.add_theme_color_override("font_color", PINK)
	l.add_theme_color_override("font_outline_color", Color.WHITE)
	l.add_theme_constant_override("outline_size", 18)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 6)
	l.add_theme_constant_override("shadow_offset_y", 8)
	return l


## Romb obraca się „na drugą stronę” i pokazuje inną postać (taką, której nie ma na ekranie).
func _flip(t: TextureRect) -> void:
	var shown := _tiles.map(func(x): return x.texture)
	var free := _faces.filter(func(f): return not f in shown)
	if free.is_empty():
		return
	var tw := create_tween()
	tw.tween_property(t, "scale:x", 0.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): t.texture = free.pick_random())
	tw.tween_property(t, "scale:x", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _add(box: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	_style_menu_button(b)
	b.pressed.connect(func(): Sfx.play("ui_click", 0.0, 0.04))
	b.pressed.connect(cb)
	box.add_child(b)
	_buttons.append(b)
	return b


## Przycisk na panelu: jasny napis, po najechaniu różowy pasek z białym napisem.
func _style_menu_button(b: Button) -> void:
	b.add_theme_font_override("font", Fonts.HEADER)
	b.add_theme_font_size_override("font_size", 62)
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		var hot: bool = st in ["hover", "focus", "pressed"]
		sb.bg_color = PINK if hot else Color(0, 0, 0, 0)
		sb.set_corner_radius_all(10)
		sb.skew = Vector2(-0.18, 0)
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		if hot:
			sb.shadow_color = Color(0.1, 0.0, 0.15, 0.85)
			sb.shadow_offset = Vector2(6, 6)
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", Color("#f3e9ff"))
	for c in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.73, 0.66, 0.88, 0.4))
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	b.focus_entered.connect(func(): Sfx.play("ui_move", -4.0, 0.05))


func _refresh() -> void:
	var any := SaveGame.any_save()
	_continue.disabled = not any
	_load.disabled = not any
	# strzałki pomijają nieaktywne przyciski
	var active := _buttons.filter(func(b: Button): return not b.disabled)
	for i in active.size():
		var b: Button = active[i]
		b.focus_neighbor_top = b.get_path_to(active[posmod(i - 1, active.size())])
		b.focus_neighbor_bottom = b.get_path_to(active[posmod(i + 1, active.size())])


func _open(script_path: String) -> void:
	var w: MenuWindow = load(script_path).new()
	if script_path.ends_with("save_menu.gd"):
		w.mode = "load"
	get_tree().root.add_child(w)
	w.closed.connect(func():
		if is_inside_tree():
			_refresh())


func _on_new_game() -> void:
	for b in _buttons:
		b.disabled = true
	# menu znika pod czernią, zanim ruszy prolog - inaczej prześwituje między
	# planszą rozdziału a pierwszym tłem dialogu
	await Hud.fade_out(0.35)
	for c in get_children():
		c.hide()
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	Flow.new_game()
	Hud.fade_in(0.35)


## Demo: od razu cała szkoła do zwiedzania (Flow.new_demo).
func _on_demo() -> void:
	for b in _buttons:
		b.disabled = true
	await Hud.fade_out(0.35)
	for c in get_children():
		c.hide()
	Flow.new_demo()


func _on_continue() -> void:
	for b in _buttons:
		b.disabled = true
	SaveGame.load_slot(SaveGame.latest_slot())
