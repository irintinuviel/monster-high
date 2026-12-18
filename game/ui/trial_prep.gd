extends CanvasLayer
## Ekran przed rozprawą (sygnał: trial_prep). Dialog czeka, aż gracz wybierze Begin Class Trial.
## Po nim leci plansza CLASS TRIAL IN SESSION (game/ui/session_splash.gd).
## Menu: Skills (game/data/skills.gd), Save Game, Show Bullets, Begin Class Trial.
## Pasek u góry: tytuł rozdziału i ofiara z game/data/trials.gd.
##
## Strzałki / W S / mysz = wybór, Enter / klik = zatwierdź, Esc / prawy przycisk = powrót.

signal begun

const TRIALS := preload("res://game/data/trials.gd")
const SKILLS := preload("res://game/data/skills.gd")
const BULLETS := preload("res://game/ui/truth_bullets.gd")
const SESSION := preload("res://game/ui/session_splash.gd")
const SAVE_MENU := preload("res://game/ui/menus/save_menu.gd")
const BG := preload("res://art/ui/trial/prep_bg.png")
const HEART := preload("res://art/ui/trial/heart_outline.png")
const HEART_A := preload("res://art/ui/trial/heart_a.png")
const HEART_B := preload("res://art/ui/trial/heart_b.png")
const PINK := Color("ff4fae")
const CYAN := Color("39d6ff")
const INK := Color("#150a1e")
const DARK := Color(0.07, 0.03, 0.11, 0.9)
const GREY := Color("a99bb5")
const BANNER := Rect2(102, 178, 1716, 250)
const ITEMS := [["skills", "Skills"], ["save", "Save Game"], ["bullets", "Show Bullets"], ["begin", "Begin Class Trial"]]
const LIST := Rect2(112, 206, 720, 544)
const MIDDLE := Rect2(850, 206, 330, 544)
const SETS := Rect2(1198, 206, 612, 544)
const ROW := 68.0
## Barwi obrazek na róż i czerń; "right" = gdzie zaczyna znikać ku prawej.
const DUOTONE := """shader_type canvas_item;
uniform float right = 2.0;
uniform float gain = 1.0;
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float g = clamp(dot(t.rgb, vec3(0.3, 0.5, 0.2)) * gain, 0.0, 1.0);
	vec3 c = g < 0.5 ? mix(vec3(0.06, 0.0, 0.1), vec3(0.85, 0.1, 0.55), g * 2.0) : mix(vec3(0.85, 0.1, 0.55), vec3(1.0, 0.85, 0.96), g * 2.0 - 1.0);
	COLOR = vec4(c, t.a * COLOR.a * (1.0 - smoothstep(right - 0.35, right, UV.x)));
}"""

var _page := "menu"              # menu | skills | bullets | leaving
var _t := 0.0
var _sel := 0
var _skill := 0
var _menu_a := 1.0               # widoczność menu i listy umiejętności
var _skills_a := 0.0
var _flash := 0.0                # mignięcie zatwierdzonej pozycji
var _got := 0.0                  # napis OBTAINED! po zakupie
var _busy := false
var _view: Control
var _banner: Control
var _caption: Label
var _caption_w := 0.0
var _black: ColorRect
var _bullets: Control
var _trial := {}


func _ready() -> void:
	layer = 38                                 # pod oknem zapisu (40) i pytaniami Yes / No (90)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Hud.trial_music("prep")
	_trial = TRIALS.TRIALS.get(Hud.get_chapter(), {})
	var bg := TextureRect.new()
	bg.texture = BG
	_full(bg)
	add_child(bg)
	_view = Control.new()
	_full(_view)
	_view.draw.connect(_draw_view)
	add_child(_view)
	_build_banner()
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_full(_black)
	add_child(_black)
	create_tween().tween_property(_black, "modulate:a", 0.0, 0.25)
	Sfx.play("prep_open")


func _full(c: Control) -> void:
	c.size = Vector2(1920, 1080)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_banner() -> void:
	_banner = Control.new()
	_banner.position = BANNER.position
	_banner.size = BANNER.size + Vector2(0, 54)
	_banner.clip_contents = true
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	for spec in [["back", Rect2(0, -330, 1716, 958), 0.95, 1.5], ["victim", Rect2(60, -40, 0, 1150), 2.0, 1.1]]:
		var path: String = _trial.get(spec[0], "")
		if path == "" or not ResourceLoader.exists(path):
			continue
		var r := TextureRect.new()
		r.texture = load(path)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		r.position = spec[1].position
		r.size = spec[1].size
		if r.size.x == 0.0:
			r.size.x = r.size.y * r.texture.get_width() / r.texture.get_height()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = DUOTONE
		m.set_shader_parameter("right", spec[2])
		m.set_shader_parameter("gain", spec[3])
		r.material = m
		_banner.add_child(r)
	var strip := ColorRect.new()
	strip.color = Color(INK, 0.88)
	strip.position = Vector2(0, BANNER.size.y)
	strip.size = Vector2(BANNER.size.x, 54)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(strip)
	_caption = Label.new()
	_caption.text = _trial.get("text", "")
	_caption.add_theme_font_override("font", Fonts.BOLD)
	_caption.add_theme_font_size_override("font_size", 36)
	_caption.add_theme_color_override("font_color", Color("ff9fd2"))
	_caption.position = Vector2(16, BANNER.size.y + 1)
	_banner.add_child(_caption)
	_caption_w = Fonts.BOLD.get_string_size(_caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta * 5.0, 0.0)
	_got = maxf(_got - delta, 0.0)
	var k := 1.0 - exp(-14.0 * delta)
	_menu_a = lerpf(_menu_a, 1.0 if _page == "menu" else 0.0, k)
	_skills_a = lerpf(_skills_a, 1.0 if _page == "skills" else 0.0, k)
	_banner.modulate.a = _menu_a * clampf((_t - 0.1) / 0.2, 0.0, 1.0)
	# za długie zdanie po chwili przewija się w kółko
	var extra := _caption_w + 32.0 - BANNER.size.x
	if extra > 0.0:
		var loop := extra / 90.0 + 5.0
		_caption.position.x = 16.0 - clampf((fmod(_t, loop) - 2.5) * 90.0, 0.0, extra)
	_view.queue_redraw()


# ---------------------------------------------------------------- sterowanie

func _input(event: InputEvent) -> void:
	if Hud.menu_open() or Hud.is_confirm_open():
		return                                   # okno zapisu i pytania obsługują się same
	if event is InputEventKey and event.physical_keycode >= KEY_F1 and event.physical_keycode <= KEY_F12:
		return
	if _page == "bullets":
		if not _is_back(event):
			if _bullets.handle_input(event) or not event is InputEventMouse:
				get_viewport().set_input_as_handled()
			return                               # klik i kółko trafiają w listę dowodów
		Sfx.play("ui_back")
		_bullets.hide()
		_page = "menu"
	elif _t > 0.35 and not _busy and _page != "leaving":
		if event is InputEventMouseMotion:
			_point(event.position, false)
		elif _is_back(event):
			if _page == "skills":
				Sfx.play("ui_back")
				_page = "menu"
		elif event is InputEventMouseButton and event.pressed:
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					_point(event.position, true)
				MOUSE_BUTTON_WHEEL_UP:
					_step(-1)
				MOUSE_BUTTON_WHEEL_DOWN:
					_step(1)
		elif event is InputEventKey and event.pressed and not event.echo:
			match event.physical_keycode:
				KEY_UP, KEY_W:
					_step(-1)
				KEY_DOWN, KEY_S:
					_step(1)
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					_accept()
		elif event is InputEventJoypadButton and event.pressed:
			match event.button_index:
				JOY_BUTTON_DPAD_UP:
					_step(-1)
				JOY_BUTTON_DPAD_DOWN:
					_step(1)
				JOY_BUTTON_A:
					_accept()
	get_viewport().set_input_as_handled()


func _is_back(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed
			and event.button_index == MOUSE_BUTTON_RIGHT)


func _point(pos: Vector2, click: bool) -> void:
	if _page == "menu":
		for i in ITEMS.size():
			if _item_rect(i).has_point(pos):
				_select(i)
				if click:
					_accept()
				return
	elif _page == "skills":
		for i in SKILLS.LIST.size():
			if _skill_rect(i).has_point(pos):
				_select(i)
				if click:
					_accept()
				return
		if click and Rect2(MIDDLE.position, Vector2(MIDDLE.size.x, 250)).has_point(pos):
			_accept()


func _select(i: int) -> void:
	if i != (_sel if _page == "menu" else _skill):
		Sfx.play("ui_move", -4.0, 0.05)
	if _page == "menu":
		_sel = i
	else:
		_skill = i


func _step(dir: int) -> void:
	if _page == "menu":
		_select(posmod(_sel + dir, ITEMS.size()))
	else:
		_select(posmod(_skill + dir, SKILLS.LIST.size()))


func _accept() -> void:
	if _page == "skills":
		_use_skill()
		return
	_flash = 1.0
	Sfx.play("ui_click")
	match ITEMS[_sel][0]:
		"skills":
			_page = "skills"
		"save":
			SaveGame.capture_scene()             # miniatura: ten ekran
			var w: MenuWindow = SAVE_MENU.new()
			w.mode = "save"
			add_child(w)
		"bullets":
			_page = "bullets"
			if _bullets == null:
				_bullets = BULLETS.new()
				add_child(_bullets)
				move_child(_bullets, _black.get_index())
			_bullets.show()
			Sfx.play("evidence_open")
			_bullets.open()
		"begin":
			_begin()


func _begin() -> void:
	_busy = true
	var yes := await Hud.confirm("Start the Class Trial?")
	_busy = false
	if not yes:
		return
	_page = "leaving"
	Hud.trial_music("stop", 0.6)
	Sfx.play("prep_begin")
	GameState.start_trial()
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(_black, "modulate:a", 1.0, 0.45)
	await tw.finished
	var splash := SESSION.new()
	add_child(splash)
	await splash.play()
	splash.queue_free()                          # pod spodem jest czarny ekran
	begun.emit()
	# czarny ekran zostaje, aż zmieni się pokój (sygnał room zaraz po trial_prep)
	await get_tree().process_frame
	await get_tree().process_frame
	if Router.is_busy():
		await Router.room_changed
		queue_free()
		return
	_view.hide()
	_banner.hide()
	get_child(0).hide()
	tw = create_tween()
	tw.tween_property(_black, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)


# ---------------------------------------------------------------- umiejętności

## buy | poor (za mało fragmentów) | set | full (brak miejsca) | remove
func _action(s: Dictionary) -> String:
	if GameState.skills_set.has(s.id):
		return "remove"
	if GameState.skills_owned.has(s.id):
		return "set" if GameState.skill_slots_used() + s.cost <= SKILLS.SLOTS else "full"
	return "buy" if GameState.fragments_left() >= s.cost else "poor"


func _use_skill() -> void:
	var s: Dictionary = SKILLS.LIST[_skill]
	match _action(s):
		"remove":
			GameState.skills_set.erase(s.id)
			Sfx.play("ui_back")
		"set":
			GameState.skills_set[s.id] = true
			Sfx.play("skill_set")
		"buy":
			_busy = true
			if await Hud.confirm("Get this skill?\n\n%s\nFriendship Fragments: %d" % [s.name, s.cost]):
				GameState.skills_owned[s.id] = true
				_got = 1.4
				Sfx.play("skill_buy")
			_busy = false
		_:
			Sfx.play("ui_back")
			return
	_flash = 1.0


# ---------------------------------------------------------------- rysowanie

func _item_rect(i: int) -> Rect2:
	return Rect2(420, 856, 1080, 84) if i == 3 else Rect2(112, 500 + i * 110, 1040, 98)


func _skill_rect(i: int) -> Rect2:
	return Rect2(LIST.position.x, LIST.position.y + i * ROW, LIST.size.x, ROW - 4)


func _text(at: Vector2, text: String, font: Font, fs: int, col: Color, outline := 8, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_view.draw_string_outline(font, at, text, align, w, fs, outline, Color(INK, col.a))
	_view.draw_string(font, at, text, align, w, fs, col)


## Neonowa linia, która na wejściu rysuje się od a do b.
func _neon(a: Vector2, b: Vector2, col: Color, delay: float) -> void:
	var k := clampf((_t - delay) / 0.22, 0.0, 1.0)
	if k <= 0.0:
		return
	b = a.lerp(b, k)
	var c := Color.WHITE.lerp(col, clampf((_t - delay - 0.15) / 0.2, 0.0, 1.0))
	_view.draw_line(a, b, Color(c, 0.16), 18)
	_view.draw_line(a, b, Color(c, 0.35), 9)
	_view.draw_line(a, b, c, 3.5)


func _draw_view() -> void:
	var v := _view
	v.draw_rect(Rect2(0, 0, 1920, 122), Color(INK, 0.9))
	for x in [[0.0, 98.0, CYAN], [1822.0, 98.0, Color("7b2bd6")]]:      # boczne pasy
		v.draw_rect(Rect2(x[0], 124, x[1], 720), Color(INK, 0.5))
		v.draw_rect(Rect2(x[0], 124, x[1], 360), Color(x[2], 0.22))
		v.draw_rect(Rect2(x[0], 844, x[1], 236), Color(PINK, 0.14))
		for j in 30:                                                    # ścieg na pasach
			var y := 140.0 + j * 32.0
			v.draw_line(Vector2(x[0] + 49, y), Vector2(x[0] + 49, y + 17), Color(1, 0.75, 0.9, 0.22), 3)
	_draw_drum(Vector2(1620, 900), 560.0)
	if _menu_a > 0.01:
		_draw_menu(_menu_a)
	if _skills_a > 0.01:
		_draw_skills(_skills_a)
	_neon(Vector2(0, 122), Vector2(1920, 122), PINK, 0.0)
	_neon(Vector2(100, 1080), Vector2(100, 0), CYAN, 0.08)
	_neon(Vector2(1820, 0), Vector2(1820, 1080), Color("b45cff"), 0.14)
	if _menu_a > 0.5:
		_neon(Vector2(0, 486), Vector2(1920, 486), CYAN, 0.12)
		_neon(Vector2(0, 844), Vector2(1920, 844), PINK, 0.18)
		_neon(Vector2(1920, 952), Vector2(0, 952), CYAN, 0.22)
	_neon(Vector2(1920, 1060), Vector2(0, 1060), PINK, 0.26)
	_draw_title()


## TRIAL PREPARATION na różowej i błękitnej plamie farby.
func _draw_title() -> void:
	_splat(Rect2(96, 18, 130, 92), PINK, 3, 1.0)
	var w := Fonts.CREEPY.get_string_size("Trial ", HORIZONTAL_ALIGNMENT_LEFT, -1, 78).x
	_splat(Rect2(112 + w, 22, 124, 84), CYAN.darkened(0.15), 8, 1.0)
	_text(Vector2(122, 94), "Trial", Fonts.CREEPY, 78, Color.WHITE, 12)
	_text(Vector2(122 + w, 94), "Preparation", Fonts.CREEPY, 78, Color.WHITE, 12)


## Plama farby: poszarpane brzegi i krople, zawsze tak samo dla danego seed.
func _splat(r: Rect2, col: Color, seed_n: int, a: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var n := maxi(int(r.size.x / 22.0), 4)
	for i in n + 1:
		var x := r.position.x + r.size.x * i / n
		top.append(Vector2(x, r.position.y + rng.randf_range(0.0, r.size.y * 0.16)))
		bottom.append(Vector2(x, r.end.y - rng.randf_range(0.0, r.size.y * 0.16)))
	var c := r.get_center().y
	top.insert(0, Vector2(r.position.x - 16, c - 8))
	top.append(Vector2(r.end.x + 22, c + 4))
	bottom.reverse()
	top.append_array(bottom)
	_view.draw_colored_polygon(top, Color(col, a))
	for i in 9:
		var side := r.position.x - 20 if i % 2 == 0 else r.end.x + 14
		_view.draw_circle(Vector2(side + rng.randf_range(-14, 24), r.position.y + rng.randf_range(0, r.size.y)),
				rng.randf_range(2.5, 8.0), Color(col, a))


## Bęben na Kule Prawdy w prawym dolnym rogu: świecący obrys, powoli się obraca.
func _draw_drum(c: Vector2, r: float) -> void:
	var v := _view
	var rot := _t * 0.12
	v.draw_circle(c, r, Color(0.1, 0.35, 0.6, 0.16))
	for layer_w in [[16.0, 0.12], [8.0, 0.25], [3.5, 0.75]]:
		var col := Color(CYAN, layer_w[1])
		v.draw_arc(c, r, 0, TAU, 96, col, layer_w[0])
		v.draw_arc(c, 92, 0, TAU, 48, col, layer_w[0])
		for i in 6:
			v.draw_arc(c + Vector2.from_angle(rot + i * TAU / 6.0) * r * 0.6, 138, 0, TAU, 48, col, layer_w[0])


func _draw_menu(a: float) -> void:
	var v := _view
	v.draw_rect(Rect2(102, 126, 1716, 52), Color(INK, 0.92 * a))
	var chapter := "Chapter %d" % int(Hud.get_chapter())
	if _trial.has("title"):
		chapter += "  \"%s\"" % _trial.title
	_text(Vector2(118, 166), chapter, Fonts.BOLD, 36, Color(PINK, a))
	for i in ITEMS.size():
		var show := clampf((_t - 0.12 - i * 0.05) / 0.15, 0.0, 1.0) * a
		var r := _item_rect(i)
		var on := i == _sel and _t > 0.4
		v.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
				PackedColorArray([Color(INK, 0.8 * show), Color(INK, 0.0 if i < 3 else 0.8 * show), Color(INK, 0.0 if i < 3 else 0.8 * show), Color(INK, 0.8 * show)]))
		if on:
			_splat(r.grow_individual(-18, -8, -24, -8), PINK.lerp(Color.WHITE, _flash * 0.85), 21, show)
			for j in int((r.size.x - 120) / 34.0):           # przeszycie, jak przy odpowiedziach na rozprawie
				var x := r.position.x + 50 + j * 34.0
				v.draw_line(Vector2(x, r.end.y - 26), Vector2(x + 18, r.end.y - 26), Color(1, 0.85, 0.95, 0.75 * show), 2.5)
		var col := Color(Color.WHITE if on else GREY, show)
		if i == 3:
			_text(Vector2(r.position.x, r.position.y + 58), ITEMS[i][1], Fonts.BOLD, 48, col, 10, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			_text(Vector2(r.position.x + 56, r.position.y + 64), ITEMS[i][1], Fonts.BOLD, 48, col, 10)


func _head(r: Rect2, title: String, col: Color, a: float) -> void:
	var v := _view
	var y := r.position.y
	v.draw_rect(Rect2(r.position.x, y - 62, r.size.x, r.size.y + 62), Color(DARK, DARK.a * a))
	v.draw_rect(Rect2(r.position.x, y - 62, r.size.x, r.size.y + 62), Color(col, a), false, 4)
	v.draw_line(Vector2(r.position.x, y - 8), Vector2(r.end.x, y - 8), Color(col, a), 4)
	_text(Vector2(r.position.x + 18, y - 18), title, Fonts.HEADER, 44, Color(col, a))


## Zszyte serduszko jako znak Friendship Fragment.
func _fragment(at: Vector2, side: float, a: float, part := 2, col := PINK) -> void:
	var r := Rect2(at, Vector2(side, side))
	if part > 0:
		_view.draw_texture_rect(HEART_A, r, false, Color(col, a))
	if part > 1:
		_view.draw_texture_rect(HEART_B, r, false, Color(col, a))
	_view.draw_texture_rect(HEART, r, false, Color(1, 1, 1, a))


func _draw_skills(a: float) -> void:
	var v := _view
	_head(LIST, "SKILL LIST", CYAN, a)
	_fragment(Vector2(LIST.end.x - 250, LIST.position.y - 56), 42, a, 1)
	_text(Vector2(LIST.end.x - 200, LIST.position.y - 20), "Fragments: %d" % GameState.fragments_left(), Fonts.BOLD, 30, Color(1, 1, 1, a), 6)
	for i in SKILLS.LIST.size():
		var s: Dictionary = SKILLS.LIST[i]
		var r := _skill_rect(i).grow_individual(-4, 0, -4, 0)
		var on := i == _skill
		var act := _action(s)
		var bg := PINK.lerp(Color.WHITE, _flash * 0.7) if on else Color(1, 1, 1, 0.06)
		v.draw_rect(r, Color(bg, bg.a * a))
		var col := Color.WHITE if on or act != "poor" else GREY.darkened(0.2)
		if act == "remove":                                   # założona: ptaszek
			v.draw_polyline(PackedVector2Array([r.position + Vector2(16, 32), r.position + Vector2(28, 46), r.position + Vector2(50, 16)]), Color("ffd23c", a), 7)
		_text(r.position + Vector2(66, 46), s.name, Fonts.BOLD, 36, Color(col, a))
		if GameState.skills_owned.has(s.id):
			_text(r.position + Vector2(r.size.x - 130, 44), "OWNED", Fonts.HEADER, 34, Color(Color.WHITE if on else CYAN, a), 6)
		else:
			_fragment(Vector2(r.end.x - 112, r.position.y + 12), 40, a, 1, Color("ffd23c") if on else PINK)
			_text(r.position + Vector2(r.size.x - 58, 46), str(s.cost), Fonts.BOLD, 36, Color(col, a))
	_draw_middle(a)
	# założone
	_head(SETS, "SET SKILLS", Color("b45cff"), a)
	_text(Vector2(SETS.position.x, SETS.position.y - 19), "Slots %d / %d" % [GameState.skill_slots_used(), SKILLS.SLOTS],
			Fonts.BOLD, 32, Color("ffd23c", a), 6, SETS.size.x - 20, HORIZONTAL_ALIGNMENT_RIGHT)
	var n := 0
	for s in SKILLS.LIST:
		if GameState.skills_set.has(s.id):
			var y := SETS.position.y + n * ROW
			v.draw_rect(Rect2(SETS.position.x + 4, y, SETS.size.x - 8, ROW - 4), Color(0.7, 0.36, 1, 0.3 * a))
			_text(Vector2(SETS.position.x + 28, y + 46), s.name, Fonts.BOLD, 36, Color(1, 1, 1, a))
			_text(Vector2(SETS.position.x, y + 46), str(s.cost), Fonts.BOLD, 36, Color("ffd23c", a), 8, SETS.size.x - 28, HORIZONTAL_ALIGNMENT_RIGHT)
			n += 1
	for i in range(n, 8):
		v.draw_rect(Rect2(SETS.position.x + 4, SETS.position.y + i * ROW, SETS.size.x - 8, ROW - 4), Color(1, 1, 1, 0.05 * a))
	# opis
	var box := Rect2(112, 776, 1698, 218)
	v.draw_rect(box, Color(DARK, DARK.a * a))
	v.draw_rect(box, Color(CYAN, a), false, 4)
	var cur: Dictionary = SKILLS.LIST[_skill]
	_text(box.position + Vector2(36, 56), cur.name, Fonts.HEADER, 48, Color(PINK, a))
	var lines: PackedStringArray = String(cur.text).split("\n")
	for i in lines.size():
		_text(box.position + Vector2(36, 112 + i * 48), lines[i], Fonts.BOLD, 34, Color(1, 1, 1, a), 6)
	_text(Vector2(112, 1036), "Friendship Fragments come from Free Time with your friends.", Fonts.BOLD, 26, Color(GREY, a), 6)
	_text(Vector2(1110, 1036), "ENTER  Select     ESC  Return", Fonts.BOLD, 30, Color(1, 1, 1, a), 6, 700, HORIZONTAL_ALIGNMENT_RIGHT)


## Środek: neonowy przycisk z tym, co zrobi Enter, i podgląd serc oraz Skupienia.
func _draw_middle(a: float) -> void:
	var v := _view
	var act := _action(SKILLS.LIST[_skill])
	var word: String = {"buy": "GET IT!", "poor": "NOT ENOUGH\nFRAGMENTS", "set": "SET!", "full": "NO FREE\nSLOTS", "remove": "REMOVE"}[act]
	var col: Color = {"buy": PINK, "set": CYAN, "remove": Color("b45cff")}.get(act, GREY)
	if _got > 0.0:
		word = "SKILL\nOBTAINED!"
		col = Color("ffd23c")
	var c := MIDDLE.position + Vector2(MIDDLE.size.x / 2, 125)
	var s := 1.0 + 0.02 * sin(_t * 5.0)
	var shape := PackedVector2Array()                        # trumienka na boku jak strzałka
	for p in [Vector2(-156, -58), Vector2(76, -90), Vector2(158, -48), Vector2(158, 48), Vector2(76, 90), Vector2(-156, 58), Vector2(-156, -58)]:
		var q: Vector2 = p * s
		shape.append(c + (Vector2(-q.x, q.y) if act == "remove" and _got <= 0.0 else q))
	v.draw_colored_polygon(shape, Color(INK, 0.9 * a))
	v.draw_polyline(shape, Color(col, 0.3 * a), 16)
	v.draw_polyline(shape, Color(col, a), 6)
	var lines := word.split("\n")
	var fs := 60 if lines.size() == 1 else 36
	for i in lines.size():
		_text(Vector2(MIDDLE.position.x, c.y + fs * 0.35 + (i - (lines.size() - 1) / 2.0) * fs * 1.15), lines[i], Fonts.HEADER, fs,
				Color(Color.WHITE if col != GREY else GREY, a), 10, MIDDLE.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# podgląd z umiejętnościami, które są założone, i z tą wskazaną
	var now: String = SKILLS.LIST[_skill].id
	var up := func(id: String) -> bool: return now == id and not GameState.skills_set.has(id)
	var hearts: int = GameState.trial_hp_max() / 2 + (1 if up.call("extra_heart") else 0)
	var y := MIDDLE.position.y + 286
	v.draw_rect(Rect2(MIDDLE.position.x, y, MIDDLE.size.x, 116), Color(DARK, DARK.a * a))
	v.draw_rect(Rect2(MIDDLE.position.x, y, MIDDLE.size.x, 116), Color(PINK, a), false, 4)
	_text(Vector2(MIDDLE.position.x + 14, y + 40), "Hearts", Fonts.HEADER, 34, Color(PINK, a), 6)
	for i in hearts:
		var blink := 0.5 + 0.5 * sin(_t * 8.0) if i == hearts - 1 and up.call("extra_heart") else 1.0
		_fragment(Vector2(MIDDLE.position.x + 14 + i * 51, y + 56), 46, a * blink)
	y += 138
	v.draw_rect(Rect2(MIDDLE.position.x, y, MIDDLE.size.x, 116), Color(DARK, DARK.a * a))
	v.draw_rect(Rect2(MIDDLE.position.x, y, MIDDLE.size.x, 116), Color("b45cff", a), false, 4)
	_text(Vector2(MIDDLE.position.x + 14, y + 40), "Focus", Fonts.HEADER, 34, Color("d9a6ff", a), 6)
	var focus := 0.6 + (0.4 if GameState.has_skill("focus_long") or now == "focus_long" else 0.0)
	var glow := 0.6 + 0.4 * sin(_t * 8.0) if up.call("focus_long") or up.call("focus_fast") else 1.0
	v.draw_rect(Rect2(MIDDLE.position.x + 14, y + 62, 302, 30), Color(1, 1, 1, 0.1 * a))
	v.draw_rect(Rect2(MIDDLE.position.x + 14, y + 62, 302 * focus, 30), Color("b45cff", a * glow))
