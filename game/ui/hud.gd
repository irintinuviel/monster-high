extends CanvasLayer
## Interfejs nad pokojami: nazwa pokoju, przyciski Mapa i Kule Prawdy,
## dymek z nazwą hotspotu, plansze rozdziałów, komunikaty i ściemnianie.
## Mapa szkoły to osobna scena (game/ui/map.tscn), którą edytujesz w edytorze.

const MAP_SCENE := preload("res://game/ui/map.tscn")
const TITLE_FONT := preload("res://art/ui/fonts/Creepster-Regular.ttf")
const NAME_FONT := preload("res://game/ui/dialog/font_name.tres")
const ICOFFIN := preload("res://game/ui/icoffin.gd")
const TRUTH_BULLETS := preload("res://game/ui/truth_bullets.gd")
const PRESENT_MACHINE := preload("res://game/ui/present_machine.gd")
const FREE_TIME := preload("res://game/ui/free_time_banner.gd")
const PRESENT_PICKER := preload("res://game/ui/present_picker.gd")
const FRAGMENT := preload("res://game/ui/friendship_fragment.gd")
const WHOS_LEFT := preload("res://game/ui/whos_left.gd")
const NONSTOP_DEBATE := preload("res://game/ui/nonstop_debate.gd")
const PICK_CANCEL := "#cancel"

## Pory dnia: identyfikator -> [ikona, napis na tabliczce].
const TIMES := {
	"day": ["res://art/ui/time_day.png", "DAYTIME"],
	"evening": ["res://art/ui/time_evening.png", "EVENING"],
	"night": ["res://art/ui/time_night.png", "NIGHTTIME"],
}

## Wzory paska bocznego: art/ui/bars/<Postać>.png (nazwa pliku postaci .dch).
## Brak pliku = domyślna krata (Mama Hopsia, nieznajomi, narrator).
const BAR_DIR := "res://art/ui/bars/"

## Ładne tytuły piosenek (nazwa pliku -> tytuł). Pliki spoza listy dostają
## tytuł z nazwy pliku: bez numeru ścieżki, myślniki zamienione na spacje.
const SONG_TITLES := {
	# "1-09.-Homicide.ogg": "Homicide",
	"1-08.-Class-Trial-Dawn-Edition-Vol3.mp3": "Class Trial (Dawn Edition Vol.3)",
}
## Kolor tekstu: wypowiedzi (z imieniem) i myśli Frankie (linie bez imienia).
const SPEECH_COLOR := Color.WHITE
const THOUGHT_COLOR := Color("#7fdcff")

## Okienko dialogu: zwykłe (obok paska z suwakiem) i na całą szerokość (gdy paska nie widać).
const BOX := preload("res://game/ui/dialog/box_panel.tres")
const BOX_WIDE := preload("res://game/ui/dialog/box_panel_wide.tres")
const SONG_SCROLL_SPEED := 70.0  # px/s

## Celownik zamiast kursora w swobodnym zwiedzaniu (zwykły i „namierzony” nad postacią).
const CROSSHAIR := preload("res://art/ui/crosshair.png")
const CROSSHAIR_LOCK := preload("res://art/ui/crosshair_lock.png")

var _frame: Control
var _bar: Control
var _bar_pattern: TextureRect
var _bar_key := ""
var _bar_shown := false
var _textbox_on := false
var _thinking := true     # tekst bez imienia = myśli Frankie: pasek z suwakiem jest wtedy schowany
var _cg_on := false  # pełnoekranowa ilustracja z Dialogic (np. Frankie przed szkołą)
var _song_clip: TextureRect
var _song_label: Label
var _song_tween: Tween
var _bubble: TextureRect
var _chapter_num: Label
var _time_label: Label
var _time_icon: TextureRect

var _room_label: Label
var _confirm: Control
var _confirm_label: Label
var _confirm_yes: Button
signal _confirm_answer(yes: bool)
var _buttons: HBoxContainer
var _hotkeys_on := false     # skróty Tab / M / E działają tylko w swobodnym zwiedzaniu
var _corner: Control         # różowy róg z głośnikiem i tytułem piosenki (zawsze widoczny w grze)
var _tooltip: Label
var _toast: Label
var _card: Control
var _card_title: Label
var _card_sub: Label
var _fade: ColorRect
var _flash: ColorRect
var _shake_t := 0.0
var _shake_total := 1.0
var _shake_amp := 0.0
var _shake_applied := {}       # obiekt -> przesunięcie dodane w tej klatce
var _map: Control
var _evidence: Control
var _music: AudioStreamPlayer
var _duck_tween: Tween
var _frame_tween: Tween
var _bar_tween: Tween
var _icoffin: CanvasLayer
var _machine: Control          # automat z prezentami w sklepie
var _free_time: Control        # plansza FREE TIME (game/ui/free_time_banner.gd)
var _picker: Control           # wybór prezentu dla ucznia (game/ui/present_picker.gd)
var _fragment: Control         # plansza "Friendship Fragment obtained!"
var _whos_left: Control        # plansza "Who's left?" (game/ui/whos_left.gd)
var _debate: Control           # Nonstop Debate na rozprawie (game/ui/nonstop_debate.gd)
var _last_chapter := ""        # ostatnia plansza rozdziału (do "Who's left?")
var _last_chapter_sub := ""
var _icoffin_button: Button
var _time_state := ["day", ""]


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_icoffin = ICOFFIN.new()
	add_child(_icoffin)
	_machine = PRESENT_MACHINE.new()
	add_child(_machine)
	var ft_layer := CanvasLayer.new()          # nad dialogami, pod ściemnianiem ekranu
	ft_layer.layer = 95
	add_child(ft_layer)
	_free_time = FREE_TIME.new()
	ft_layer.add_child(_free_time)
	_whos_left = WHOS_LEFT.new()
	ft_layer.add_child(_whos_left)
	_debate = NONSTOP_DEBATE.new()
	ft_layer.add_child(_debate)
	var pick_layer := CanvasLayer.new()
	pick_layer.layer = 89
	add_child(pick_layer)
	_picker = PRESENT_PICKER.new()
	pick_layer.add_child(_picker)
	_fragment = FRAGMENT.new()
	pick_layer.add_child(_fragment)
	Dialogic.Text.speaker_updated.connect(_on_speaker)
	Dialogic.Text.text_started.connect(_on_text_started)
	Dialogic.Text.about_to_show_text.connect(func(info: Dictionary): _on_speaker(info.get("character")))
	Dialogic.Backgrounds.background_changed.connect(_on_background_changed)
	set_free_roam(false)


func _input(event: InputEvent) -> void:
	# Truth Bullets otwarte klawiszem E (z iCoffina obsługuje je iCoffin)
	if not _evidence.visible or is_confirm_open() or menu_open():
		return
	var right: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	if right or event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_evidence"):
		toggle_evidence()
	elif not _evidence.call("handle_input", event):
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _icoffin.is_open() or _machine.visible:
		return          # skróty M / E nie otwierają nic pod iCoffinem
	if event.is_action_pressed("open_icoffin") and _hotkeys_on and ICOFFIN.unlocked() and not overlay_open():
		toggle_icoffin()
	elif event.is_action_pressed("open_map") and _hotkeys_on:
		toggle_map()
	elif event.is_action_pressed("open_evidence") and _hotkeys_on:
		toggle_evidence()
	elif event.is_action_pressed("ui_cancel") and is_confirm_open():
		get_viewport().set_input_as_handled()
		_answer(false)
	elif event.is_action_pressed("ui_cancel") and overlay_open():
		_map.hide()
		_evidence.hide()


func _process(delta: float) -> void:
	_shake_step(delta)
	_check_textbox()
	# przycisk iCoffin pojawia się dopiero po odblokowaniu w fabule
	if _icoffin_button:
		_icoffin_button.visible = ICOFFIN.unlocked()
	if _tooltip.visible:
		_tooltip.position = get_viewport().get_mouse_position() + Vector2(24, 12)


# ---------- API dla reszty gry ----------

## Ramka gry (lewy pasek i tabliczka rozdziału). Ukryta w menu.
func set_frame_visible(on: bool) -> void:
	if _frame_tween:
		_frame_tween.kill()
	_frame.modulate.a = 1.0
	_frame.visible = on
	_update_box()


## Łagodne pojawienie się ramki (z osi czasu: [signal arg="hud on"] / [signal arg="hud off"]).
func fade_frame_in(time := 0.6) -> void:
	set_frame_visible(true)
	_frame.modulate.a = 0.0
	_frame_tween = create_tween()
	_frame_tween.tween_property(_frame, "modulate:a", 1.0, time)


## Numer rozdziału na tabliczce, np. "01" albo "05".
func set_chapter(number: String) -> void:
	_chapter_num.text = number


## Pora dnia: "day", "evening", "night" albo własny napis (np. set_time("night", "TRIAL")).
func set_time(kind: String, custom_text := "") -> void:
	_time_state = [kind, custom_text]
	var info: Array = TIMES.get(kind, TIMES["day"])
	_time_icon.texture = load(info[0])
	_time_label.text = custom_text if custom_text != "" else info[1]


func get_chapter() -> String:
	return _chapter_num.text


func get_time_text() -> String:
	return _time_label.text


## [rodzaj, własny napis] - do zapisu gry
func get_time_state() -> Array:
	return _time_state.duplicate()


func current_music() -> AudioStream:
	return _music.stream if _music.playing else null


## Okna menu (Options, Save/Load, Backlog) - zapisują się tu same, gdy są otwarte.
func menu_open() -> bool:
	return not get_tree().get_nodes_in_group("menu_window").is_empty()


## Zamyka wszystkie okna nakładki (przy wczytywaniu gry i powrocie do menu).
func close_all() -> void:
	_map.hide()
	_evidence.hide()
	if _icoffin:
		_icoffin.close()
	_machine.hide()
	for w in get_tree().get_nodes_in_group("menu_window"):
		w.queue_free()
	hide_tooltip()


func set_room_name(text: String) -> void:
	_room_label.text = text


func set_free_roam(on: bool) -> void:
	var hot := CROSSHAIR.get_size() / 2
	Input.set_custom_mouse_cursor(CROSSHAIR if on else null, Input.CURSOR_ARROW, hot)
	Input.set_custom_mouse_cursor(CROSSHAIR_LOCK if on else null, Input.CURSOR_POINTING_HAND, hot)
	if not on:
		if _icoffin:
			_icoffin.close()
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_hotkeys_on = on
	_buttons.visible = false         # bez napisów iCoffin / Map / Truth Bullets na górze ekranu
	_room_label.visible = false      # nazwa pokoju nie jest pokazywana na ekranie
	if not on:
		hide_tooltip()
		_map.hide()
		_evidence.hide()


## Czy kursor jest nad przyciskami HUD (wtedy pokój nie przewija się krawędzią ekranu).
func mouse_over_ui() -> bool:
	return _buttons.visible and _buttons.get_global_rect().grow(12).has_point(
		_buttons.get_viewport().get_mouse_position())


func overlay_open() -> bool:
	return (_map.visible and not _map.get("live")) or _evidence.visible or is_confirm_open() or menu_open() \
			or (_icoffin != null and _icoffin.is_open()) or (_machine != null and _machine.visible) \
			or (_free_time != null and _free_time.visible) or (_picker != null and _picker.visible) \
			or (_fragment != null and _fragment.visible) or (_whos_left != null and _whos_left.visible) \
			or (_debate != null and _debate.is_running())


## Ekran automatu z prezentami (hotspot w sklepie: game/rooms/machine_hotspot.gd).
func open_present_machine() -> void:
	_machine.open()


func is_confirm_open() -> bool:
	return _confirm != null and _confirm.visible


## Okienko z pytaniem Yes/No. Zwraca true dla Yes.
## Mysz: klik w przycisk; klawiatura/pad: strzałki wybór, Enter/A zatwierdza, Esc/B = No.
func confirm(question: String) -> bool:
	if _confirm == null:
		_build_confirm()
	_confirm_label.text = question
	_confirm.show()
	_confirm.modulate.a = 0.0
	create_tween().tween_property(_confirm, "modulate:a", 1.0, 0.12)
	_confirm_yes.grab_focus()
	var yes: bool = await _confirm_answer
	_confirm.hide()
	return yes


func _answer(yes: bool) -> void:
	if is_confirm_open():
		_confirm_answer.emit(yes)


func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm.hide()
	# własna warstwa: pytanie musi być nad iCoffinem i oknami menu
	var confirm_layer := CanvasLayer.new()
	confirm_layer.layer = 90
	add_child(confirm_layer)
	confirm_layer.add_child(_confirm)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.02, 0.08, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.add_child(dim)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1d1426")
	sb.border_color = Color("#ff2e8b")
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(40)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 18
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(620, 0)
	panel.position = Vector2(650, 390)
	_confirm.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 34)
	panel.add_child(box)
	_confirm_label = _label(box, 46, Color.WHITE)
	_confirm_label.add_theme_font_override("font", Fonts.MARKER)
	_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	box.add_child(row)
	_confirm_yes = _confirm_button(row, "Yes", true)
	var no := _confirm_button(row, "No", false)
	_confirm_yes.focus_neighbor_right = no.get_path()
	no.focus_neighbor_left = _confirm_yes.get_path()


func _confirm_button(parent: Control, text: String, yes: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 70)
	b.add_theme_font_override("font", Fonts.NAME)
	b.add_theme_font_size_override("font_size", 34)
	for st in ["normal", "hover", "focus", "pressed"]:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(10)
		s.set_border_width_all(4)
		s.border_color = Color("#ff2e8b")
		s.bg_color = Color("#ff2e8b") if st in ["focus", "hover", "pressed"] else Color("#2b1d38")
		b.add_theme_stylebox_override(st, s)
	b.add_theme_color_override("font_color", Color("#ffd1e8"))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(_answer.bind(yes))
	parent.add_child(b)
	return b


func show_tooltip(text: String) -> void:
	if text == "":
		return
	_tooltip.text = text
	_tooltip.show()


func is_tooltip_visible() -> bool:
	return _tooltip != null and _tooltip.visible


func hide_tooltip() -> void:
	_tooltip.hide()


func toast(text: String) -> void:
	Sfx.play("toast")
	_toast.text = text
	_toast.modulate.a = 0.0
	_toast.show()
	var tw := create_tween()
	tw.tween_property(_toast, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.2)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_toast.hide)


## Wybór prezentu dla ucznia: id prezentu, "" (bez prezentu) albo PICK_CANCEL.
func pick_present(who: String) -> String:
	return await _picker.pick(who)


## Plansza "Friendship Fragment obtained!" z sercem z Report Card; czeka na klik.
func friendship_fragment(who: String, old_level: int, new_level: int) -> void:
	await _fragment.play(who, old_level, new_level)


## Nonstop Debate (dane: game/data/debates.gd). Dialog czeka, aż gracz trafi właściwy punkt.
func nonstop_debate(id: String) -> void:
	if _debate.is_running():
		return
	Dialogic.paused = true
	await _debate.play(id)
	Dialogic.paused = false


## Plansza "Who's left?"; newly = kto odpada teraz. Dialog czeka, aż gracz ją zamknie.
func whos_left(newly: Array) -> void:
	var paused_before: bool = Dialogic.paused
	Dialogic.paused = true
	var ch := _last_chapter if _last_chapter != "" else "Chapter " + str(int(get_chapter()))
	await _whos_left.play(newly, ch, _last_chapter_sub)
	Dialogic.paused = paused_before


## Podgląd planszy "Who's left?" (klawisz F10, tylko w wersji testowej): Lagoona i Draculaura
## odpadają na niby - lista zmarłych (GameState.trial_absent) wraca potem do stanu sprzed podglądu.
func preview_whos_left() -> void:
	if _whos_left.visible:
		return
	var saved: Dictionary = GameState.trial_absent.duplicate()
	GameState.trial_absent.clear()
	if _last_chapter == "":
		_last_chapter = "Chapter 1"
		_last_chapter_sub = "Family First"
	await whos_left(["Lagoona", "Draculaura"])
	GameState.trial_absent = saved


func _unhandled_key_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_F10:
		get_viewport().set_input_as_handled()
		preview_whos_left()


## Plansza FREE TIME; dialog czeka, aż zniknie.
func free_time_banner() -> void:
	var paused_before: bool = Dialogic.paused
	Dialogic.paused = true
	await _free_time.play()
	Dialogic.paused = paused_before


func chapter_card(title: String, subtitle := "") -> void:
	_last_chapter = title
	_last_chapter_sub = subtitle
	_card_title.text = title
	_card_sub.text = subtitle
	Sfx.play("chapter_card")
	_card.modulate.a = 0.0
	_card.show()
	var paused_before: bool = Dialogic.paused
	Dialogic.paused = true
	var tw := create_tween()
	tw.tween_property(_card, "modulate:a", 1.0, 0.6)
	tw.tween_interval(2.0)
	tw.tween_property(_card, "modulate:a", 0.0, 0.6)
	await tw.finished
	_card.hide()
	Dialogic.paused = paused_before


## Wstrząs całego ekranu: kamera pokoju (2D albo 3D) i warstwy z dialogiem.
func screen_shake(strength := 1.0, time := 0.45) -> void:
	Sfx.play("screen_shake")
	_shake_amp = 18.0 * strength
	_shake_total = maxf(time, 0.05)
	_shake_t = _shake_total


## Krótki błysk w kolorze, który od razu gaśnie.
func screen_flash(color := Color.WHITE, time := 0.5) -> void:
	Sfx.play("screen_flash")
	_flash.color = color
	_flash.modulate.a = 1.0
	_flash.show()
	var tw := create_tween()
	tw.tween_property(_flash, "modulate:a", 0.0, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(_flash.hide)


func _shake_step(delta: float) -> void:
	if _shake_t <= 0.0 and _shake_applied.is_empty():
		return
	_shake_t = maxf(_shake_t - delta, 0.0)
	# zdejmij poprzednie przesunięcie
	for obj in _shake_applied:
		if is_instance_valid(obj):
			_shake_set(obj, _shake_get(obj) - _shake_applied[obj])
	_shake_applied.clear()
	if _shake_t <= 0.0:
		return
	var k := _shake_t / _shake_total
	var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_amp * k
	var targets: Array = []
	var vp := get_viewport()
	if vp.get_camera_2d():
		targets.append(vp.get_camera_2d())
	if vp.get_camera_3d():
		targets.append(vp.get_camera_3d())
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if layer.layer < 90 and layer.visible:
			targets.append(layer)
	for obj in targets:
		var d: Vector2 = off * (0.004 if obj is Camera3D else 1.0)
		if obj is Camera2D:
			d = -d
		_shake_set(obj, _shake_get(obj) + d)
		_shake_applied[obj] = d


func _shake_get(obj: Object) -> Vector2:
	if obj is Camera3D:
		return Vector2(obj.h_offset, obj.v_offset)
	return obj.offset


func _shake_set(obj: Object, v: Vector2) -> void:
	if obj is Camera3D:
		obj.h_offset = v.x
		obj.v_offset = v.y
	else:
		obj.offset = v


func fade_out(time := 0.35) -> void:
	_fade.show()
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, time)
	await tw.finished


func fade_in(time := 0.35) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, time)
	await tw.finished
	_fade.hide()


## Przycisz muzykę w tle (np. pod gitarą na planszy postaci) albo przywróć ją.
func duck_music(on: bool, time := 0.3) -> void:
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_property(_music, "volume_db", -40.0 if on else 0.0, time)


func play_music(stream: AudioStream) -> void:
	if stream == null:
		_music.stop()
		_set_song(null)
		return
	if _music.stream == stream and _music.playing:
		return
	_music.stream = stream
	_music.play()
	_set_song(stream)


## iCoffin (menu-telefon). Otwiera się tylko po odblokowaniu: {items.icoffin} = true.
func toggle_icoffin() -> void:
	_map.hide()
	_evidence.hide()
	_icoffin.toggle()


## live_ok = true (klawisz M): w korytarzu 3D mapa jest półprzezroczysta i można dalej chodzić.
## Z iCoffina (live_ok = false) zawsze zwykła, pełna mapa - także w korytarzu.
func toggle_map(live_ok := true) -> void:
	_evidence.hide()
	_map.visible = not _map.visible
	Sfx.play("map_open" if _map.visible else "ui_back")
	if _map.visible:
		var scene := get_tree().current_scene
		_map.call("set_live", live_ok and scene != null and scene.has_method("map_position"))
		_map.call("refresh")


func toggle_evidence() -> void:
	_map.hide()
	_evidence.visible = not _evidence.visible
	Sfx.play("evidence_open" if _evidence.visible else "ui_back")
	if _evidence.visible:
		_evidence.call("open")


# ---------- budowa interfejsu ----------

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_frame(root)

	_room_label = _label(root, 30, Color("#ff9fcf"))
	_room_label.add_theme_font_override("font", Fonts.HEADER)
	_room_label.add_theme_font_size_override("font_size", 38)
	_room_label.add_theme_color_override("font_outline_color", Color("#120a12"))
	_room_label.add_theme_constant_override("outline_size", 10)
	_room_label.position = Vector2(1400, 168)

	_buttons = HBoxContainer.new()
	_buttons.position = Vector2(360, 24)
	_buttons.add_theme_constant_override("separation", 16)
	root.add_child(_buttons)
	_icoffin_button = _button(_buttons, "iCoffin [Tab]", toggle_icoffin)
	_button(_buttons, "Map [M]", toggle_map)
	_button(_buttons, "Truth Bullets [E]", toggle_evidence)

	_tooltip = _label(root, 26, Color.WHITE)
	_tooltip.add_theme_font_override("font", Fonts.BOLD)
	_tooltip.add_theme_color_override("font_outline_color", Color("#2b2f47"))
	_tooltip.add_theme_constant_override("outline_size", 10)
	_tooltip.hide()

	_toast = _label(root, 34, Color.WHITE)
	_toast.add_theme_font_override("font", Fonts.MARKER)
	_toast.position = Vector2(360, 110)
	_toast.size = Vector2(1200, 60)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override("font_outline_color", Color("#2b2f47"))
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.hide()

	_map = MAP_SCENE.instantiate()
	root.add_child(_map)
	_map.hide()

	_evidence = TRUTH_BULLETS.new()
	root.add_child(_evidence)
	_evidence.hide()

	_card = ColorRect.new()
	_card.color = Color("#1b1d2c")
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_card)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_card.add_child(box)
	_card_title = _label(box, 104, Color("#ff2e8b"))
	_card_title.add_theme_font_override("font", Fonts.DISPLAY)
	_card_sub = _label(box, 46, Color("#e9ddff"))
	_card_sub.add_theme_font_override("font", Fonts.FASHION)
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.hide()

	# Ściemnianie na osobnej warstwie, nad dialogami.
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_fade.hide()
	fade_layer.add_child(_fade)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.hide()
	fade_layer.add_child(_flash)

	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"  # osobny kanał muzyki (default_bus_layout.tres)
	add_child(_music)


func _build_frame(root: Control) -> void:
	_frame = Control.new()
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_frame)
	# Pasek boczny: widoczny tylko, gdy ktoś mówi (nie przy myślach Frankie).
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_bar)
	_bar_pattern = TextureRect.new()
	_bar_pattern.stretch_mode = TextureRect.STRETCH_TILE
	_bar_pattern.size = Vector2(124, 1080)
	_bar_pattern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_bar_pattern)
	_image(_bar, "res://art/ui/bar_overlay.png", Vector2(0, 0))
	_bubble = _image(_bar, "res://art/ui/bubble_icon.png", Vector2(0, 920))
	# Różowy róg (270 px) nachodzący na suwak, w nim głośnik-trumna i tytuł piosenki.
	# Róg jest osobno od paska, więc widać go także przy chodzeniu po szkole.
	_corner = Control.new()
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_corner)
	_image(_corner, "res://art/ui/bar_corner.png", Vector2(0, 0))
	# Głośnik-trumna na środku rogu, pod nim biała wstęga z przewijanym tytułem.
	var speaker := _image(_corner, "res://art/ui/coffin_speaker.png", Vector2.ZERO)
	speaker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	speaker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	speaker.size = Vector2(96, 128)
	speaker.position = Vector2(108, 66) - speaker.size / 2
	var ribbon := _image(_corner, "res://art/ui/song_ribbon.png", Vector2(-4, 90))
	ribbon.size = ribbon.texture.get_size()
	ribbon.pivot_offset = ribbon.size / 2
	ribbon.rotation = deg_to_rad(-7)
	# maska = wnętrze pasa wstęgi; tytuł jest przycinany do jej kształtu
	_song_clip = _image(ribbon, "res://art/ui/song_ribbon_mask.png", Vector2(37, 20))
	_song_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_song_label = _label(_song_clip, 22, Color("#120a12"))
	_song_label.add_theme_font_override("font", Fonts.HEADER)
	_song_label.add_theme_font_size_override("font_size", 26)
	_song_label.add_theme_constant_override("outline_size", 0)
	_set_bar_pattern("default", false)
	_bar.hide()
	_bar.modulate.a = 0.0
	var badge := _image(_frame, "res://art/ui/chapter_badge.png", Vector2(1280, 0))
	var word := _title_label(badge, "CHAPTER", 52, Color("#120a12"))
	word.position = Vector2(62, 30)
	_chapter_num = _title_label(badge, "01", 52, Color.WHITE)
	_chapter_num.position = Vector2(262, 30)
	_time_label = _title_label(badge, "DAYTIME", 46, Color("#ff2e8b"))
	_time_label.position = Vector2(150, 94)
	_time_icon = _image(badge, "res://art/ui/time_day.png", Vector2(488, 42))
	_frame.hide()


## Sprawdzamy samo okienko, a nie sygnał Dialogic: animacje (cutscene) chowają je
## natychmiast i bez sygnału, a wtedy zostawał pasek ostatnio mówiącej postaci.
func _check_textbox() -> void:
	var on := false
	for text in get_tree().get_nodes_in_group("dialogic_dialog_text"):
		if text.is_visible_in_tree():
			on = true
	if on == _textbox_on:
		return
	_textbox_on = on
	if not on:
		# bez wygaszania: okienko już zniknęło
		if _bar_tween:
			_bar_tween.kill()
		_bar_shown = false
		_bar.modulate.a = 0.0
		_bar.hide()
	_update_bar()


## Pasek chowa się na pełnoekranowych ilustracjach (zdarzenie Background w Dialogic),
## nawet jeśli w tym czasie leci dialog.
func _on_background_changed(info: Dictionary) -> void:
	_cg_on = str(info.get("scene", "")) != "" or str(info.get("argument", "")) != ""
	_update_bar()


func _update_bar() -> void:
	var want := _textbox_on and not _cg_on and not _thinking
	if want != _bar_shown:
		_bar_shown = want
		_bar.show()
		if _bar_tween:
			_bar_tween.kill()
		_bar_tween = create_tween()
		_bar_tween.tween_property(_bar, "modulate:a", 1.0 if want else 0.0, 0.2)
		if not want:
			_bar_tween.tween_callback(_bar.hide)
	_update_box()


## Gdy paska nie widać, okienko dialogu zajmuje całą szerokość ekranu.
func _update_box() -> void:
	if not _textbox_on:
		return          # okienko właśnie znika - nie zmieniaj go w trakcie
	var box: StyleBox = BOX if _bar_shown and _frame.visible else BOX_WIDE
	for text in get_tree().get_nodes_in_group("dialogic_dialog_text"):
		var panel := text.get_parent() as PanelContainer
		if panel and panel.get_theme_stylebox("panel") != box:
			panel.add_theme_stylebox_override("panel", box)


## Tytuł aktualnej piosenki przewijany w poziomie w rogu paska.
func _set_song(stream: AudioStream) -> void:
	if _song_tween:
		_song_tween.kill()
	_song_label.text = _song_title(stream)
	if _song_label.text == "":
		return
	var w := _song_label.get_minimum_size().x
	var clip_w := _song_clip.size.x
	var y := (_song_clip.size.y - _song_label.get_minimum_size().y) / 2.0 + 1.0
	_song_label.position = Vector2(clip_w, y)
	_song_tween = create_tween().set_loops()
	_song_tween.tween_property(_song_label, "position:x", -w, (clip_w + w) / SONG_SCROLL_SPEED).from(clip_w)


func _song_title(stream: AudioStream) -> String:
	if stream == null:
		return ""
	var file := stream.resource_path.get_file()
	if SONG_TITLES.has(file):
		return SONG_TITLES[file]
	var title := file.get_basename()
	# "1-06.-Beautiful-Days-_Piano-Arrange_" -> "Beautiful Days (Piano Arrange)"
	title = RegEx.create_from_string("^[0-9]+[-. _]*[0-9]*[-. _]*").sub(title, "")
	title = title.replace("-_", " (").replace("_", ")").replace("-", " ")
	while title.contains("  "):
		title = title.replace("  ", " ")
	return title.strip_edges()


func _on_speaker(character: DialogicCharacter) -> void:
	_thinking = character == null
	if character:       # przy myślach zostaje stary wzór, pasek i tak właśnie znika
		_set_bar_pattern(character.resource_path.get_file().get_basename(), _bar_shown)
	_update_bar()


func _on_text_started(info: Dictionary) -> void:
	var color := SPEECH_COLOR if info.get("character") else THOUGHT_COLOR
	for text in get_tree().get_nodes_in_group("dialogic_dialog_text"):
		text.add_theme_color_override("default_color", color)


func _set_bar_pattern(key: String, animated: bool) -> void:
	if not ResourceLoader.exists(BAR_DIR + key + ".png"):
		key = "default"
	if key == _bar_key:
		return
	_bar_key = key
	_bar_pattern.texture = load(BAR_DIR + key + ".png")
	if animated:
		_bar_pattern.modulate.a = 0.0
		create_tween().tween_property(_bar_pattern, "modulate:a", 1.0, 0.25)


func _image(parent: Control, path: String, pos: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.position = pos
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


func _title_label(parent: Control, text: String, size: int, color: Color) -> Label:
	var l := _label(parent, size, color)
	l.add_theme_font_override("font", TITLE_FONT)
	l.text = text
	return l


func _label(parent: Control, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _button(parent: Control, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_font_override("font", Fonts.BOLD)
	b.pressed.connect(func(): Sfx.play("ui_click", 0.0, 0.04))
	b.pressed.connect(callback)
	parent.add_child(b)
	return b
