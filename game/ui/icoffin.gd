extends CanvasLayer
## iCoffin: telefon-trumienka jako menu gry (jak e-Handbook w Danganronpie).
##
## Dostępny dopiero po odblokowaniu w fabule: zmienna Dialogic {items.icoffin} = true
## (ustawiana w prologu). Otwiera się klawiszem Tab (akcja "open_icoffin") albo
## przyciskiem iCoffin w HUD, tylko w swobodnym zwiedzaniu.
##
## Sterowanie: strzałki / WASD / najechanie myszą = wybór, Enter / Spacja / klik = otwórz,
## Esc / prawy przycisk / fioletowy przycisk z czaszką = wstecz, Tab = zamknij.
##
## Aplikacje: Presents (game/ui/presents.gd), Regulations (slajdy, game/ui/regulations.gd), System, Report Cards (karty uczniów,
## game/ui/report_card.gd), Truth Bullets (game/ui/truth_bullets.gd), Map (otwiera mapę z HUD).
## Grafiki: art/ui/icoffin/v2/ (generator _backup_placeholdery/icoffin_v2_assets.py).

const INTRO := preload("res://game/ui/character_intro.gd")
const DIR := "res://art/ui/icoffin/v2/"
const NUNITO := preload("res://art/ui/fonts/Nunito.ttf")
const CARD_FONT := preload("res://art/ui/fonts/Graduate-Regular.ttf")
const PINK := Color("#ff2084")
const INK := Color("#3b3846")
const HEADER := Color("#93609f")
const STATUS := Color("#2f3e4c")
const SCREEN_BG := Color("#a8d8f5")

const SCALE := 1.25
## ekran w pikselach frame.png (kształt trumny); treść jest przycinana maską screen_mask.png
const SCREEN := Rect2(63, 62, 474, 636)
const STATUS_H := 30.0
const HEADER_H := 70.0
const HOME_BUTTON := Vector2(300, 770)

const APPS := [
	["presents", "Presents"], ["rules", "Regulations"], ["system", "System"],
	["cards", "Report Cards"], ["map", "Map"], ["bullets", "Truth Bullets"],
]
const COLS := 3

## Karta ucznia: dane w game/data/report_cards.gd, poziom przyjaźni w zmiennej friendship.<Imię>.
const REPORT_CARD := preload("res://game/ui/report_card.gd")

const TRUTH_BULLETS := preload("res://game/ui/truth_bullets.gd")
const PRESENTS := preload("res://game/ui/presents.gd")
const REGULATIONS := preload("res://game/ui/regulations.gd")
## Regulamin: każda pozycja to jeden slajd (game/ui/regulations.gd).
const RULES := [
	"Students must stay inside Monster High at all times. The outside world is not safe.",
	"Night time lasts from 10 p.m. to 7 a.m. Some areas are off-limits at night, so wandering the halls is... discouraged.",
	"Do not damage the security cameras or the monitors. Monstromi is always watching.",
	"Violence against Headmistress Monstromi is strictly forbidden.",
	"If a student takes the life of a classmate, a Class Trial will be held after a short investigation.",
	"If the culprit is exposed at the Class Trial, only the culprit will be punished. If not, the culprit may leave the school and everyone else will be punished.",
	"Monstromi may add new rules at any time.",
]

var _device: Control
var _screen: Control
var _dim: ColorRect
var _header: Label
var _body: Control
var _bold: FontVariation
var _state := "home"
var _sel := 0
var _items: Array[Control] = []          # wybieralne elementy bieżącego ekranu
var _students: Array = []                # [id, pełne imię, tytuł]
var _report: Control
var _regulations: Control
var _bullets: Control
var _presents: Control
var _open := false
var _anim: Tween


func _ready() -> void:
	layer = 20
	visible = false
	_bold = FontVariation.new()
	_bold.base_font = NUNITO
	_bold.variation_embolden = 0.9
	for id in INTRO.INTROS:
		if id == "Holt":
			continue                     # Holt to druga połowa Jacksona
		var data: Array = INTRO.INTROS[id]
		_students.append([id, String(data[0]).replace("\n", " ").capitalize(), data[1]])
	_students.sort_custom(func(a, b): return a[1] < b[1])
	_build()


func is_open() -> bool:
	return _open


## Pełnoekranowa karta, regulamin, dowody albo prezenty (na padzie A wtedy klika, zamiast zatwierdzać kafelek).
func is_report_open() -> bool:
	return _open and _state in ["cards", "rules", "bullets", "presents"]


static func unlocked() -> bool:
	return true       # Frankie ma iCoffina od początku gry (w prologu część aplikacji jest wyszarzona)


## Prolog: Truth Bullets, Presents i Regulations są wyszarzone, mapa pokazuje tylko parter bez szybkiej podróży.
static func prologue() -> bool:
	return not GameState.demo and GameState.check("ch0.w_prologu")


static func app_locked(app: String) -> bool:
	return prologue() and app in ["bullets", "presents", "rules"]


func toggle() -> void:
	if _open:
		close()
	elif unlocked():
		open()


func open() -> void:
	SaveGame.capture_scene()             # kadr gry bez telefonu - miniatura zapisu
	_open = true
	visible = true
	Sfx.play("icoffin_open")
	Hud.hide_tooltip()
	_show_home()
	if _anim:
		_anim.kill()
	_device.position.y = 1100
	_dim.modulate.a = 0.0
	_anim = create_tween().set_parallel()
	_anim.tween_property(_device, "position:y", 8.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim.tween_property(_dim, "modulate:a", 1.0, 0.2)


func close() -> void:
	if not _open:
		return
	_open = false
	Sfx.play("ui_back")
	for sheet in [_report, _regulations, _bullets, _presents]:
		if sheet:
			sheet.visible = false
	if _anim:
		_anim.kill()
	_anim = create_tween().set_parallel()
	_anim.tween_property(_device, "position:y", 1100.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_anim.tween_property(_dim, "modulate:a", 0.0, 0.2)
	_anim.chain().tween_callback(func(): visible = _open)


# ---------- budowa urządzenia ----------

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.0, 0.08, 0.55)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)

	var frame_tex: Texture2D = load(DIR + "frame.png")
	_device = Control.new()
	_device.scale = Vector2.ONE * SCALE
	_device.size = frame_tex.get_size()
	_device.position = Vector2(960 - frame_tex.get_width() * SCALE / 2.0, 8)
	_device.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_device)

	# ekran: wszystko przycinane do trumiennego kształtu
	var mask := TextureRect.new()
	mask.texture = load(DIR + "screen_mask.png")
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_device.add_child(mask)
	_screen = Control.new()
	_screen.position = SCREEN.position
	_screen.size = SCREEN.size
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_child(_screen)
	_rect(_screen, Vector2.ZERO, SCREEN.size, SCREEN_BG)
	_body = Control.new()
	_body.position = Vector2(0, STATUS_H + HEADER_H)
	_body.size = SCREEN.size - Vector2(0, STATUS_H + HEADER_H)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_body)
	# pasek statusu (wifi, bateria) i fioletowy nagłówek
	_rect(_screen, Vector2.ZERO, Vector2(SCREEN.size.x, STATUS_H), STATUS)
	var status := TextureRect.new()
	status.texture = load(DIR + "status.png")
	status.position = Vector2(SCREEN.size.x - 150, 0)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(status)
	_rect(_screen, Vector2(0, STATUS_H), Vector2(SCREEN.size.x, HEADER_H), HEADER)
	_rect(_screen, Vector2(90, STATUS_H + HEADER_H - 12), Vector2(SCREEN.size.x - 180, 2), Color(1, 1, 1, 0.8))
	_header = _label("", 44, Color.WHITE, Fonts.HEADER)
	_header.add_theme_color_override("font_shadow_color", Color(0.25, 0.12, 0.3, 0.8))
	_header.add_theme_constant_override("shadow_offset_y", 2)
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_header.position = Vector2(0, STATUS_H)
	_header.size = Vector2(SCREEN.size.x, HEADER_H - 10)
	_screen.add_child(_header)
	# odblask szyby na wierzchu
	for g in [[Vector2(0, 420), Vector2(474, 230), Vector2(474, 262), Vector2(0, 452)],
			[Vector2(0, 520), Vector2(474, 330), Vector2(474, 342), Vector2(0, 532)]]:
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array(g)
		p.color = Color(1, 1, 1, 0.12)
		_screen.add_child(p)

	# ramka nad ekranem (ekran w ramce jest przezroczysty)
	var frame := TextureRect.new()
	frame.texture = frame_tex
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_device.add_child(frame)
	# fioletowy przycisk z czaszką = wstecz / zamknij
	var home := Button.new()
	home.flat = true
	home.focus_mode = Control.FOCUS_NONE
	home.size = Vector2(80, 80)
	home.position = HOME_BUTTON - home.size / 2.0
	for st in ["normal", "hover", "pressed"]:
		home.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	home.pressed.connect(_back)
	_device.add_child(home)


func _rect(parent: Control, pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _clear_body() -> void:
	for c in _body.get_children():
		c.queue_free()
	_items.clear()
	_sel = 0


func _style(bg: Color, border: Color, width: int, radius := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	return s


func _label(text: String, size: int, color := INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font else _bold)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ---------- ekrany ----------

func _show_home() -> void:
	_state = "home"
	_clear_body()
	var tile_px := 112.0
	var gap := 22.0
	var x0 := (SCREEN.size.x - (COLS * tile_px + (COLS - 1) * gap)) / 2.0
	for i in APPS.size():
		var tile := Control.new()
		tile.position = Vector2(x0 + (i % COLS) * (tile_px + gap), 50 + (i / COLS) * (tile_px + 34))
		tile.size = Vector2(tile_px, tile_px)
		tile.pivot_offset = tile.size / 2.0
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		tile.mouse_entered.connect(_select.bind(i))
		tile.gui_input.connect(_on_item_input.bind(i))
		var bg := TextureRect.new()
		bg.texture = load(DIR + "tile.png")
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.size = tile.size
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(bg)
		var glyph := TextureRect.new()
		glyph.texture = load(DIR + "glyph_%s.png" % APPS[i][0])
		glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glyph.size = tile.size * 0.82
		glyph.position = tile.size * 0.09 - Vector2(0, 3)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(glyph)
		if app_locked(APPS[i][0]):
			tile.modulate = Color(0.45, 0.45, 0.5, 0.75)     # wyszarzona: jeszcze niedostępna
		_body.add_child(tile)
		_items.append(tile)
	_select(0)


func _show_cards() -> void:
	# pełnoekranowe karty uczniów nad iCoffinem (game/ui/report_card.gd);
	# otwierają się na ostatnio oglądanym uczniu
	_state = "cards"
	if _report == null:
		_report = REPORT_CARD.new()
		add_child(_report)
	_report.visible = true
	# tylko uczniowie, których Frankie już poznała (plansza przedstawienia)
	var known := _students.filter(func(s): return GameState.knows(s[0]))
	if known.is_empty():
		known = _students.filter(func(s): return s[0] == "Frankie")
	_report.open(known, mini(_report.index, known.size() - 1))


func _show_rules() -> void:
	# pełnoekranowe slajdy z zasadami nad iCoffinem (game/ui/regulations.gd)
	_state = "rules"
	if _regulations == null:
		_regulations = REGULATIONS.new()
		add_child(_regulations)
	_regulations.visible = true
	_regulations.open(RULES)


func _show_bullets() -> void:
	# pełnoekranowa lista dowodów nad iCoffinem (game/ui/truth_bullets.gd)
	_state = "bullets"
	if _bullets == null:
		_bullets = TRUTH_BULLETS.new()
		add_child(_bullets)
	_bullets.visible = true
	Sfx.play("evidence_open")
	_bullets.open()


func _show_presents() -> void:
	# pełnoekranowa lista prezentów nad iCoffinem (game/ui/presents.gd)
	_state = "presents"
	if _presents == null:
		_presents = PRESENTS.new()
		add_child(_presents)
	_presents.visible = true
	_presents.open()


func _show_system() -> void:
	_state = "system"
	_header.text = "System"
	_clear_body()
	var v := VBoxContainer.new()
	v.position = Vector2(70, 40)
	v.size = Vector2(_body.size.x - 140, 0)
	v.add_theme_constant_override("separation", 18)
	_body.add_child(v)
	var can_save := SaveGame.can_save()
	for spec in [["Save Game", _open_save.bind("save"), not can_save],
			["Load Game", _open_save.bind("load"), not SaveGame.any_save()],
			["Backlog", _open_backlog, false],
			["Options", _open_options, false],
			["Return to Title", _return_to_title, false]]:
		var b := Button.new()
		b.text = spec[0]
		b.disabled = spec[2]
		b.custom_minimum_size = Vector2(0, 66)
		b.add_theme_font_override("font", Fonts.HEADER)
		b.add_theme_font_size_override("font_size", 38)
		b.add_theme_stylebox_override("normal", _style(HEADER, HEADER, 0, 12))
		b.add_theme_stylebox_override("disabled", _style(Color(HEADER, 0.35), Color(HEADER, 0.35), 0, 12))
		for st in ["hover", "focus", "pressed"]:
			b.add_theme_stylebox_override(st, _style(PINK, PINK, 0, 12))
		for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			b.add_theme_color_override(c, Color.WHITE)
		b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.5))
		b.pressed.connect(spec[1])
		var idx := _items.size()
		b.mouse_entered.connect(func(): if not b.disabled: _select(idx))
		v.add_child(b)
		_items.append(b)
	var first := 0
	while first < _items.size() - 1 and (_items[first] as Button).disabled:
		first += 1
	_select(first)


func _open_save(mode: String) -> void:
	var w: MenuWindow = load("res://game/ui/menus/save_menu.gd").new()
	w.mode = mode
	get_tree().root.add_child(w)
	w.closed.connect(func(): if _open and _state == "system": _show_system())


func _open_options() -> void:
	var w: MenuWindow = load("res://game/ui/menus/options_menu.gd").new()
	get_tree().root.add_child(w)
	w.closed.connect(func(): if _open and _state == "system": _show_system())


func _open_backlog() -> void:
	get_tree().root.add_child(load("res://game/ui/menus/backlog.gd").new())


func _return_to_title() -> void:
	if not await Hud.confirm("Return to the title screen?\nUnsaved progress will be lost."):
		_items[_sel].grab_focus()
		return
	close()
	Flow.mode = Flow.Mode.MENU
	Dialogic.end_timeline()
	Router.go_to_menu()


# ---------- wybór i sterowanie ----------

func _select(i: int) -> void:
	if _items.is_empty():
		return
	_sel = clampi(i, 0, _items.size() - 1)
	match _state:
		"home":
			_header.text = APPS[_sel][1]
			for k in _items.size():
				var on := k == _sel
				var bg: TextureRect = _items[k].get_child(0)
				bg.texture = load(DIR + ("tile_sel.png" if on else "tile.png"))
				_items[k].scale = Vector2.ONE * (1.06 if on else 1.0)
		"system":
			_items[_sel].grab_focus()


func _activate() -> void:
	if _state == "home" and app_locked(APPS[_sel][0]):
		Sfx.play("ui_back")
		var t: Control = _items[_sel]
		var tw := create_tween()
		for dx in [-8.0, 8.0, -5.0, 0.0]:
			tw.tween_property(t, "position:x", t.position.x + dx, 0.04)
		return
	Sfx.play("ui_click", 0.0, 0.04)
	match _state:
		"home":
			match APPS[_sel][0]:
				"map":
					close()
					Hud.toggle_map(false)
				"bullets":
					_show_bullets()
				"presents":
					_show_presents()
				"cards":
					_show_cards()
				"rules":
					_show_rules()
				"system":
					_show_system()
		"system":
			var item := _items[_sel]
			if item is BaseButton and not item.disabled:
				item.pressed.emit()


func _back() -> void:
	if _state != "home":
		Sfx.play("ui_back")
	match _state:
		"home":
			close()
		_:
			for sheet in [_report, _regulations, _bullets, _presents]:
				if sheet:
					sheet.visible = false
			var app := 0
			for i in APPS.size():
				if APPS[i][0] == _state:
					app = i
			_show_home()
			_select(app)


func _move(dir: String) -> void:
	if _state in ["home", "system"]:
		Sfx.play("ui_move", -4.0, 0.05)
	match _state:
		"home":
			var d := {"up": -COLS, "down": COLS, "left": -1, "right": 1}[dir] as int
			_select(posmod(_sel + d, _items.size()))
		"system":
			if dir in ["up", "down"]:
				var i := _sel
				var step := -1 if dir == "up" else 1
				while i + step >= 0 and i + step < _items.size():      # nieaktywne przyciski pomijamy
					i += step
					if not (_items[i] as Button).disabled:
						_select(i)
						break


func _on_item_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(i)
		_activate()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close()       # klik obok urządzenia zamyka iCoffin


func _input(event: InputEvent) -> void:
	if not _open or Hud.menu_open() or Hud.is_confirm_open():
		return
	var handled := true
	if _state == "cards" and _report.handle_input(event):
		pass
	elif _state == "rules" and _regulations.handle_input(event):
		pass
	elif _state == "bullets" and _bullets.handle_input(event):
		pass
	elif _state == "presents" and _presents.handle_input(event):
		pass
	elif event.is_action_pressed("open_icoffin"):
		close()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		_back()
	elif event.is_action_pressed("ui_accept") and _state not in ["system", "cards", "rules", "bullets", "presents"]:
		_activate()
	elif event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		if k in [KEY_UP, KEY_W]:
			_move("up")
		elif k in [KEY_DOWN, KEY_S]:
			_move("down")
		elif k in [KEY_LEFT, KEY_A]:
			_move("left")
		elif k in [KEY_RIGHT, KEY_D]:
			_move("right")
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and _state == "system":
			_activate()
		else:
			handled = false
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()
