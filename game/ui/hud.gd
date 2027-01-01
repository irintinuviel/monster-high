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
const SESSION := preload("res://game/ui/session_splash.gd")
const TRIAL_MUSIC := preload("res://game/data/trial_music.gd")
const TRIAL_PREP := preload("res://game/ui/trial_prep.gd")
const TRIAL_FIGHT := preload("res://game/ui/trial_fight.gd")
const WHEREABOUTS := preload("res://game/ui/whereabouts.gd")
const VOTE := preload("res://game/ui/vote.gd")
const TRIAL_ANAGRAM := preload("res://game/ui/trial_anagram.gd")
const TRIAL_SPOT := preload("res://game/ui/trial_spot.gd")
const CLOSING_ARGUMENT := preload("res://game/ui/closing_argument.gd")
const TRIAL_EVIDENCE := preload("res://game/ui/trial_evidence.gd")
const TRIAL_QUESTION := preload("res://game/ui/trial_question.gd")
const NONSTOP_DEBATE := preload("res://game/ui/nonstop_debate.gd")
const TALK_BLUR_SHADER := preload("res://game/ui/talk_blur.gdshader")
const TALK_BLUR := 4.5          # rozmycie tła podczas rozmowy (px przy 1080p; 0 = wyłączone)
const TALK_BLUR_TIME := 0.25    # jak szybko się pojawia i znika (s)
const ITEM_FRAME := preload("res://game/ui/item_frame.gd")
const PICK_CANCEL := "#cancel"

## Pory dnia: identyfikator -> [ikona, napis na tabliczce].
const TIMES := {
	# na tabliczce są tylko dwie pory: DAYTIME i NIGHTTIME (morning/evening zostają dla muzyki)
	"morning": ["res://art/ui/time_day.png", "DAYTIME"],
	"day": ["res://art/ui/time_day.png", "DAYTIME"],
	"evening": ["res://art/ui/time_day.png", "DAYTIME"],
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
## Bez bocznego paska (myśli, cała rozprawa): suwak biegnie przez całą górę i lewym bokiem do dołu ekranu.
const BOX_ZIP := preload("res://game/ui/dialog/box_panel_zip.tres")
const SONG_SCROLL_SPEED := 70.0  # px/s

## Celownik zamiast kursora w swobodnym zwiedzaniu (zwykły i „namierzony” nad postacią).
const CROSSHAIR := preload("res://art/ui/crosshair.png")
const CROSSHAIR_LOCK := preload("res://art/ui/crosshair_lock.png")

var _frame: Control
var _bar: Control
var _bar_pattern: TextureRect
var _profile: TrialProfile      # na rozprawie zamiast paska: twarz i imię mówiącego
var _trial_on := false
var _cutscene_on := false
var _speaker_key := ""
var _bar_key := ""
var _bar_shown := false
var _textbox_on := false
var _thinking := true     # tekst bez imienia = myśli Frankie: pasek z suwakiem jest wtedy schowany
var _cg_on := false  # pełnoekranowa ilustracja z Dialogic (np. Frankie przed szkołą)
var _song_clip: TextureRect
var _song_label: Label
var _song_tween: Tween
var _bubble: TextureRect
var _badge: TextureRect         # tabliczka CHAPTER + pora dnia
var _trial_badge: Control       # mała tabliczka na rozprawie: CHAPTER 1 TRIAL
var _chapter_num: Label
var _chapter_word: Label         # "CHAPTER", w prologu "PROLOGUE" (bez numeru)
var _time_label: Label
var _time_icon: TextureRect

var _room_label: Label
var _confirm: Control
var _confirm_label: Label
var _confirm_yes: Button
signal _confirm_answer(yes: bool)
var _buttons: HBoxContainer
var _hotkeys_on := false     # skróty Tab / M / E działają tylko w swobodnym zwiedzaniu
var _corner: Control         # różowy róg z głośnikiem i tytułem piosenki (widoczny w grze, oprócz rozprawy)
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
var _shake_front := false
var _shake_applied := {}       # obiekt -> przesunięcie dodane w tej klatce
var _map: Control
var _evidence: Control
var _music: AudioStreamPlayer
var _music_old: AudioStreamPlayer   # poprzedni utwór, który właśnie cichnie
var _music_old_tween: Tween
var _ducked := false            # muzyka przyciszona (duck_music)
var _music_in_tween: Tween
var _music_end := 0.0           # sekunda, w której utwór przechodzi w swój początek (0 = zwykła pętla)
var _duck_tween: Tween
var _frame_tween: Tween
var _bar_tween: Tween
var _icoffin: CanvasLayer
var _machine: Control          # automat z prezentami w sklepie
var _free_time: Control        # plansza FREE TIME (game/ui/free_time_banner.gd)
var _picker: Control           # wybór prezentu dla ucznia (game/ui/present_picker.gd)
var _fragment: Control         # plansza "Friendship Fragment obtained!"
var _item_frame: Control       # okienko z przedmiotem i animacja zdobycia Kuli Prawdy
var _whos_left: Control        # plansza "Who's left?" (game/ui/whos_left.gd)
var _question: Control         # pytanie z odpowiedziami na czas (game/ui/trial_question.gd)
var _evidence_pick: Control    # pytanie, na które odpowiada się dowodem (game/ui/trial_evidence.gd)
var _fight: Control            # walka z culpritem w rytm muzyki (game/ui/trial_fight.gd)
var _anagram: Control          # litery słowa ukryte na naszywkach (game/ui/trial_anagram.gd)
var _spot_pick: Control        # wskazywanie miejsca na obrazku pokoju (game/ui/trial_spot.gd)
var _closing: Control          # Closing Argument: komiks ze zbrodnią (game/ui/closing_argument.gd)
var _where: Control            # WHO STOOD WHERE?: łamigłówka z planem miejsca (game/ui/whereabouts.gd)
var _vote: Control             # VOTING TIME: głosowanie na końcu rozprawy (game/ui/vote.gd)
var _results: Control          # wyniki rozprawy z Report Card (game/ui/trial_results.gd)
var _prep: CanvasLayer         # ekran przed rozprawą (game/ui/trial_prep.gd)
var _ft_layer: CanvasLayer     # pełnoekranowe plansze
var _debate: Control           # Nonstop Debate na rozprawie (game/ui/nonstop_debate.gd)
var _last_chapter := ""        # ostatnia plansza rozdziału (do "Who's left?")
var _last_chapter_sub := ""
var _icoffin_button: Button
var _time_state := ["day", ""]
## Tryb skanowania (Q / X na padzie): rzeczy do zbadania w pokoju świecą.
signal scan_changed(on: bool)
var scan_mode := false
var _scan_badge: Control
const FULL_NAMES := {
	"Abbey": "Abbey Bominable", "Clawd": "Clawd Wolf", "Clawdeen": "Clawdeen Wolf", "Cleo": "Cleo de Nile",
	"Deuce": "Deuce Gorgon", "Draculaura": "Draculaura", "Frankie": "Frankie Stein", "Ghoulia": "Ghoulia Yelps",
	"Heath": "Heath Burns", "Jackson": "Jackson Jekyll", "Lagoona": "Lagoona Blue", "Operetta": "Operetta",
	"Rochelle": "Rochelle Goyle", "Scarah": "Scarah Screams", "Spectra": "Spectra Vondergeist", "Toralei": "Toralei Stripe",
}
var _banner: Control           # pasek z nazwą rzeczy pod kursorem (dół ekranu, jak w Danganronpie)
var _banner_text := ""
var _banner_talk := false
## Tryb auto (A w dialogu albo przycisk AUTO przy oknie dialogu): dialog przewija się sam.
var auto_mode := false
var _auto_button: Control       # napis AUTO w miejscu czaszki "dalej" (tylko gdy auto włączone)
var _skull_off := Vector2.ZERO  # środek czaszki "dalej" względem prawego dolnego rogu okna dialogu
var _ui_hidden := false        # interfejs schowany w dialogu (H / środkowy przycisk myszy / R3)
var _ui_hidden_nodes: Array = []
var _ui_paused_before := false
var _dlg_menu_pause := false       # dialog czeka na zamknięcie iCoffina / menu otwartego w trakcie rozmowy


## Skróty deweloperskie (F4-F11): tylko w wersji testowej i w trybie Demo - Free Roam
## (oraz w menu głównym), nigdy w fabule (New Game / wczytany zapis).
func dev_keys() -> bool:
	return OS.is_debug_build() and (GameState.demo or Flow.mode == Flow.Mode.MENU)


var _quit_asking := false

## Zamknięcie okna gry (X, Alt+F4): w trakcie gry pyta, czy na pewno.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		ask_quit()


func ask_quit() -> void:
	if _quit_asking or is_confirm_open():
		return
	_quit_asking = true
	var q := "Quit the game?" if Flow.mode == Flow.Mode.MENU \
			else "Quit the game?\nUnsaved progress will be lost."
	var yes: bool = await confirm(q)
	_quit_asking = false
	if yes:
		get_tree().quit()


func _ready() -> void:
	get_tree().auto_accept_quit = false       # zamknięcie okna najpierw pyta (ask_quit)
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_talk_blur()
	_build()
	_icoffin = ICOFFIN.new()
	add_child(_icoffin)
	_machine = PRESENT_MACHINE.new()
	add_child(_machine)
	var ft_layer := CanvasLayer.new()          # nad dialogami, pod ściemnianiem ekranu
	ft_layer.layer = 95
	_ft_layer = ft_layer
	add_child(ft_layer)
	_free_time = FREE_TIME.new()
	ft_layer.add_child(_free_time)
	_whos_left = WHOS_LEFT.new()
	ft_layer.add_child(_whos_left)
	_debate = NONSTOP_DEBATE.new()
	ft_layer.add_child(_debate)
	_question = TRIAL_QUESTION.new()
	ft_layer.add_child(_question)
	_evidence_pick = TRIAL_EVIDENCE.new()
	ft_layer.add_child(_evidence_pick)
	_spot_pick = TRIAL_SPOT.new()
	ft_layer.add_child(_spot_pick)
	_closing = CLOSING_ARGUMENT.new()
	ft_layer.add_child(_closing)
	_where = WHEREABOUTS.new()
	ft_layer.add_child(_where)
	_vote = VOTE.new()
	ft_layer.add_child(_vote)
	_results = preload("res://game/ui/trial_results.gd").new()
	ft_layer.add_child(_results)
	_anagram = TRIAL_ANAGRAM.new()
	ft_layer.add_child(_anagram)
	_fight = TRIAL_FIGHT.new()
	ft_layer.add_child(_fight)
	var item_layer := CanvasLayer.new()       # okienko z przedmiotem: nad pokojem, obok okna dialogu
	item_layer.layer = 88
	add_child(item_layer)
	_item_frame = ITEM_FRAME.new()
	item_layer.add_child(_item_frame)
	var pick_layer := CanvasLayer.new()
	pick_layer.layer = 89
	add_child(pick_layer)
	_picker = PRESENT_PICKER.new()
	pick_layer.add_child(_picker)
	_fragment = FRAGMENT.new()
	pick_layer.add_child(_fragment)
	Dialogic.Text.speaker_updated.connect(_on_speaker)
	Dialogic.VAR.variable_changed.connect(func(_i): refresh_chapter_badge())
	Dialogic.Text.text_started.connect(_on_text_started)
	Dialogic.Text.about_to_show_text.connect(func(info: Dictionary): _on_speaker(info.get("character")))
	Dialogic.Backgrounds.background_changed.connect(_on_background_changed)
	set_free_roam(false)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_keyboard_used = false
	elif (event is InputEventKey or event is InputEventMouseButton) and event.pressed and event.device != Pad.DEVICE_EMU:
		_keyboard_used = true
	# TEST (F7): zjazd trumnami przed rozprawą; łapany tu, zanim przechwyci go pokój lub dialog
	# (F12 na Windowsie bywa zarezerwowany dla debuggera)
	if dev_keys() and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_F7:
		get_viewport().set_input_as_handled()
		preview_coffin_scene()
		return
	if _ui_hidden:
		# dowolny klawisz, klik albo przycisk pada przywraca interfejs (i nie przewija dialogu)
		var any: bool = (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) \
				and event.is_pressed() and not event.is_echo()
		if any:
			get_viewport().set_input_as_handled()
			show_ui()
		elif event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_A, KEY_Q] \
			and _textbox_on and not _hotkeys_on and not overlay_open() and not menu_open():
		get_viewport().set_input_as_handled()
		toggle_auto()
		return
	if _hide_ui_pressed(event) and _textbox_on and not overlay_open() and not is_confirm_open() \
			and not _icoffin.is_open() and not _machine.visible and not menu_open():
		get_viewport().set_input_as_handled()
		hide_ui()
		return
	# Truth Bullets otwarte klawiszem E (z iCoffina obsługuje je iCoffin)
	if not _evidence.visible or is_confirm_open() or menu_open():
		return
	var right: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	if right or event.is_action_pressed("ui_cancel"):
		toggle_evidence()
	elif not _evidence.call("handle_input", event):
		return
	get_viewport().set_input_as_handled()


## W trakcie zwykłego dialogu (bez animacji, rozprawy, planszy) można otworzyć iCoffin i menu
## z zapisem - dialog wtedy czeka, a zapis wraca dokładnie do tej kwestii.
func dialog_menu_ok() -> bool:
	return Flow.mode == Flow.Mode.DIALOG and Dialogic.current_timeline != null and not Dialogic.paused \
			and not _cutscene_on and not _trial_on and not overlay_open() and not _ui_hidden \
			and Router.current_room_id != "" and not Router.is_busy()


## Czy dialog czeka, bo gracz otworzył iCoffin / menu (wtedy wolno zapisać grę).
func dialog_paused_for_menu() -> bool:
	return _dlg_menu_pause


func _pause_dialog_for_menu() -> void:
	if not _dlg_menu_pause:
		_dlg_menu_pause = true
		Dialogic.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if _icoffin.is_open() or _machine.visible:
		return          # skróty M / E nie otwierają nic pod iCoffinem
	if event.is_action_pressed("open_icoffin") and ICOFFIN.unlocked() and not overlay_open() \
			and (_hotkeys_on or dialog_menu_ok()):
		get_viewport().set_input_as_handled()
		if not _hotkeys_on:
			_pause_dialog_for_menu()
		toggle_icoffin()
	elif event.is_action_pressed("open_map") and _hotkeys_on:
		toggle_map()
	# Truth Bullets nie mają już własnego klawisza: otwiera się je tylko z iCoffina
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q \
			and _hotkeys_on and not overlay_open() and _scan_room():
		get_viewport().set_input_as_handled()
		scan_pulse()
	elif event.is_action_pressed("ui_cancel") and is_confirm_open():
		get_viewport().set_input_as_handled()
		_answer(false)
	elif event.is_action_pressed("ui_cancel") and overlay_open():
		_map.hide()
		_evidence.hide()
	elif event.is_action_pressed("ui_cancel") and not overlay_open() \
			and ((_hotkeys_on and Flow.mode == Flow.Mode.FREE and not Dialogic.current_timeline) or dialog_menu_ok()):
		SaveGame.capture_scene()             # miniatura zapisu: kadr gry sprzed otwarcia menu
		if Flow.mode == Flow.Mode.DIALOG:
			_pause_dialog_for_menu()
		# Esc w korytarzu i w pokojach: duże menu (zapis, backlog, opcje, powrót do tytułu).
		# Z pokoju wychodzi się R (pad: B - pokój łapie go wcześniej).
		get_viewport().set_input_as_handled()
		if _map.visible:
			_map.hide()
		get_tree().root.add_child(load("res://game/ui/menus/pause_menu.gd").new())


func _process(delta: float) -> void:
	if _dlg_menu_pause and not _icoffin.is_open() and not menu_open() and not is_confirm_open():
		_dlg_menu_pause = false            # iCoffin / menu zamknięte: dialog rusza dalej
		Dialogic.paused = false
	_loop_music()
	_shake_step(delta)
	_check_textbox()
	_update_talk_blur(delta)
	if auto_mode and _auto_button and _auto_button.visible:      # AUTO miga, gdy jest włączone
		_auto_button.modulate.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() / 1000.0 * 2.6))
		for n in _next_indicators():
			n.modulate.a = 0.0
			var panel: Control = n.get_parent() as Control
			if panel == null or not panel.is_visible_in_tree():
				continue                       # inny, schowany układ okna dialogu
			var tr: Control = n.get_node_or_null("Texture")
			var r: Rect2 = tr.get_global_rect() if tr else n.get_global_rect()
			var pr := panel.get_global_rect()
			if _skull_off == Vector2.ZERO and n.is_visible_in_tree() and pr.has_point(r.get_center()):   # raz: czaszka podskakuje
				_skull_off = r.get_center() - pr.end   # gdzie zwykle stoi czaszka "dalej", względem rogu okna
			if _skull_off != Vector2.ZERO:
				_auto_button.position = pr.end + _skull_off - _auto_button.size / 2.0
	# przycisk iCoffin pojawia się dopiero po odblokowaniu w fabule
	if _icoffin_button:
		_icoffin_button.visible = ICOFFIN.unlocked()


# ---------- rozmycie tła podczas rozmowy ----------

var _talk_blur: ColorRect
var _talk_blur_k := 0.0


func _build_talk_blur() -> void:
	var blur_layer := CanvasLayer.new()
	blur_layer.layer = 1        # nad pokojem, pod postaciami i oknem Dialogic (ta sama warstwa, później w drzewie)
	add_child(blur_layer)
	_talk_blur = ColorRect.new()
	_talk_blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:      # zapas na wstrząsy ekranu, które przesuwają warstwy
		_talk_blur.set_offset(side, -80)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		_talk_blur.set_offset(side, 80)
	_talk_blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk_blur.material = ShaderMaterial.new()
	_talk_blur.material.shader = TALK_BLUR_SHADER
	_talk_blur.hide()
	blur_layer.add_child(_talk_blur)


## Rozmowa = na ekranie stoi portret postaci. Same myśli Frankie nie rozmywają tła,
## a w sali rozpraw postacie są częścią sceny 3D, więc tam rozmycia nie ma.
func _is_talking() -> bool:
	if Dialogic.current_timeline == null or not Dialogic.has_subsystem("Portraits"):
		return false
	var scene := get_tree().current_scene
	if scene and scene.has_method("trial_command"):
		return false
	if Flow.asking():
		return false
	return not Dialogic.Portraits.portraits.is_empty()


func _update_talk_blur(delta: float) -> void:
	_talk_blur_k = move_toward(_talk_blur_k, 1.0 if _is_talking() else 0.0, delta / TALK_BLUR_TIME)
	_talk_blur.visible = _talk_blur_k > 0.0 and TALK_BLUR > 0.0
	_talk_blur.material.set_shader_parameter("radius", TALK_BLUR * smoothstep(0.0, 1.0, _talk_blur_k))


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
## Tabliczka w rogu: w prologu (ch0.w_prologu) "PROLOGUE" zamiast "CHAPTER 01".
func refresh_chapter_badge() -> void:
	if _chapter_word == null:
		return
	var pro := GameState.check("ch0.w_prologu")
	_chapter_word.text = "PROLOGUE" if pro else "CHAPTER"
	_chapter_num.visible = not pro


func set_chapter(number: String) -> void:
	_chapter_num.text = number
	refresh_chapter_badge()
	_trial_badge.queue_redraw()


## Rozprawa: zamiast dużej tabliczki z porą dnia mała "CHAPTER 1 TRIAL" (włącza ją trial_hall.gd).
func set_trial_mode(on: bool) -> void:
	_trial_on = on
	_update_frame_parts()
	if not on:
		_profile.dismiss(true)
		_show_name_plate(true)


## Cutscenka: znikają pora dnia i głośnik z tytułem piosenki (pasek mówiącego zostaje).
func set_cutscene(on: bool) -> void:
	_cutscene_on = on
	_update_frame_parts()


func in_cutscene() -> bool:
	return _cutscene_on


func _update_frame_parts() -> void:
	_badge.visible = not _trial_on and not _cutscene_on and not _cg_on
	_trial_badge.visible = _trial_on and not _cutscene_on and not _cg_on
	_corner.visible = not _trial_on and not _cutscene_on and not _cg_on    # na rozprawie bez głośnika z tytułem piosenki


func _draw_trial_badge() -> void:
	var c := _trial_badge
	var w := c.size.x
	var h := c.size.y
	var ink := Color("#120a12")
	# skośny lewy brzeg jak w dużej tabliczce, prawy wychodzi za ekran
	var shape := PackedVector2Array([Vector2(0, 0), Vector2(w + 6, 0), Vector2(w + 6, h), Vector2(28, h)])
	c.draw_colored_polygon(shape, Color("#ff2e8b"))
	shape.append(shape[0])
	c.draw_polyline(shape, ink, 4.0, true)
	c.draw_dashed_line(Vector2(40, h - 7), Vector2(w, h - 7), Color("#ffd1ea"), 2.0, 8.0)
	var fs := 34
	var parts := [["CHAPTER ", ink], [str(int(_chapter_num.text)), Color.WHITE], [" TRIAL", ink]]
	var total := 0.0
	for p in parts:
		total += TITLE_FONT.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := 14.0 + (w - 14.0 - total) / 2.0
	for p in parts:
		c.draw_string(TITLE_FONT, Vector2(x, 34), p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, p[1])
		x += TITLE_FONT.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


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
	_scan_badge.visible = false


## Czy kursor jest nad przyciskami HUD (wtedy pokój nie przewija się krawędzią ekranu).
func mouse_over_ui() -> bool:
	return _buttons.visible and _buttons.get_global_rect().grow(12).has_point(
		_buttons.get_viewport().get_mouse_position())


func overlay_open() -> bool:
	return (_map.visible and not _map.get("live")) or _evidence.visible or is_confirm_open() or menu_open() \
			or (_icoffin != null and _icoffin.is_open()) or (_machine != null and _machine.visible) \
			or (_free_time != null and _free_time.visible) or (_picker != null and _picker.visible) \
			or (_fragment != null and _fragment.visible) or (_whos_left != null and _whos_left.visible) \
			or (_debate != null and _debate.is_running()) or (_question != null and _question.is_running()) \
			or (_evidence_pick != null and _evidence_pick.is_running()) \
			or (_spot_pick != null and _spot_pick.is_running()) \
			or (_closing != null and _closing.is_running()) \
			or (_where != null and _where.is_running()) \
			or (_vote != null and _vote.is_running()) \
			or (_anagram != null and _anagram.is_running()) or (_fight != null and _fight.is_running()) or prep_open()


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
	_confirm_label = _label(box, 40, Color.WHITE)
	_confirm_label.add_theme_font_override("font", Fonts.BOLD)      # prosta, czytelna (Nunito)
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
	b.add_theme_font_override("font", Fonts.BOLD)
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


## Pasek z nazwą na dole ekranu. talk = postać (ikonka rozmowy przed imieniem).
func show_tooltip(text: String, talk := false) -> void:
	if text == "":
		return
	if _banner_text != text or _banner_talk != talk or not _banner.visible:
		Sfx.play("hover")
	_banner_text = text
	_banner_talk = talk
	_tooltip.text = text
	_banner.show()
	_banner.queue_redraw()


func is_tooltip_visible() -> bool:
	return _banner != null and _banner.visible


func hide_tooltip() -> void:
	_tooltip.hide()
	if _banner:
		_banner.hide()
		_banner_text = ""


## Imię postaci po najechaniu: pełne imię i nazwisko, jeśli Frankie już z nią rozmawiała.
func student_name(first: String) -> String:
	if not GameState.knows(first):
		return "???"
	return FULL_NAMES.get(first, first)


func _scan_room() -> bool:
	var r := get_tree().current_scene
	if r == null:
		return false
	return r.has_method("_card_at") or r.find_children("*", "Hotspot", true, false).size() > 0


## Skanowanie (Q / X): fala przechodzi przez pokój od lewej do prawej, a gdy minie rzecz do
## zbadania, pojawia się na niej znacznik (z dźwiękiem). Po chwili znaczniki gasną.
## W pokojach 3D (popup_room.gd) fala idzie w głąb pokoju po ścianach, podłodze i suficie.
## Kolejne skanowanie można zacząć dopiero, gdy zgasną znaczniki poprzedniego (SCAN_COOLDOWN).
func scan_pulse() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - scan_t0 < scan_wave_len + SCAN_HOLD + SCAN_FADE + SCAN_COOLDOWN:
		Sfx.play("ui_back")
		return
	scan_t0 = now
	scan_mode = true
	scan_changed.emit(true)
	Sfx.play("scan_on")
	var room := get_tree().current_scene
	var delays := []
	if room != null and room.has_method("scan_wave_3d"):
		scan_wave_len = room.scan_wave_3d()
		delays = room.scan_screen_marks().map(func(m): return m.delay)
	else:
		scan_wave_len = SCAN_WAVE
		_scan_wave()
		for x in _scan_screen_xs():
			if x >= 0.0 and x <= 1920.0:         # poza ekranem: bez znacznika i bez dźwięku
				delays.append(_wave_delay(x))
	var t0 := scan_t0
	for d in delays:
		get_tree().create_timer(d).timeout.connect(func():
			if scan_t0 == t0 and get_tree().current_scene == room:
				Sfx.play("scan_found", 0.0, 0.04))
	get_tree().create_timer(scan_wave_len + SCAN_HOLD + SCAN_FADE).timeout.connect(func():
		if scan_t0 == t0:
			scan_mode = false
			scan_changed.emit(false))


const SCAN_WAVE := 0.9          # czas przejścia fali przez ekran
const SCAN_HOLD := 2.6          # jak długo znaczniki zostają po przejściu fali
const SCAN_FADE := 0.5
const SCAN_COOLDOWN := 1.0      # przerwa po zgaśnięciu znaczników, zanim można skanować znowu
var scan_t0 := -100.0
var scan_wave_len := SCAN_WAVE  # ile szła ostatnia fala (w pokojach 3D dłużej)


func _wave_delay(screen_x: float) -> float:
	return clampf(screen_x / 1920.0, 0.0, 1.0) * SCAN_WAVE


## Położenia (x na ekranie) rzeczy do zbadania w bieżącym pokoju.
func _scan_screen_xs() -> Array:
	var r := get_tree().current_scene
	if r == null:
		return []
	if r.has_method("scan_screen_points"):
		return r.scan_screen_points().map(func(p): return p.x)
	return scan_hotspots().map(func(h): return (h.get_global_transform_with_canvas() * h.scan_center()).x)


## Różowa fala przesuwająca się przez ekran.
func _scan_wave() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.7, 0.93, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.18, 0.6, 0.0), Color(1.0, 0.18, 0.6, 0.22), Color(1.0, 0.85, 0.95, 0.75), Color(1, 1, 1, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	var wave := TextureRect.new()
	wave.texture = gt
	wave.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wave.stretch_mode = TextureRect.STRETCH_SCALE
	wave.size = Vector2(420, 1080)
	wave.position = Vector2(-420, 0)
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.get_parent().add_child(wave)
	_banner.get_parent().move_child(wave, 0)
	var tw := create_tween()
	tw.tween_property(wave, "position:x", 1920.0 - 420.0 * 0.07, SCAN_WAVE)
	tw.tween_property(wave, "modulate:a", 0.0, 0.25)
	tw.tween_callback(wave.queue_free)


## Widoczne hotspoty pokoju w kolejności pojawiania się znaczników (od lewej).
func scan_hotspots() -> Array:
	var r := get_tree().current_scene
	if r == null:
		return []
	var hs := r.find_children("*", "Hotspot", true, false).filter(func(h): return h.visible)
	hs.sort_custom(func(a, b): return a.global_position.x + a.scan_center().x < b.global_position.x + b.scan_center().x)
	return hs


func _draw_banner() -> void:
	var font: Font = Fonts.NAME
	var fs := 40
	var tw: float = font.get_string_size(_banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var icon := 56.0 if _banner_talk else 0.0
	var w: float = maxf(360.0, tw + icon + 110.0)
	var h := 64.0
	var x0 := 960.0 - w / 2.0
	var x1 := 960.0 + w / 2.0
	var y0 := 6.0
	var ink := Color("#1d1024")
	var c := _banner
	# końce wstążki (ciemniejsze, niżej, z wcięciem w jaskółczy ogon)
	for side in [-1, 1]:
		var e: float = x0 if side < 0 else x1
		var o: float = -side
		var tail := PackedVector2Array([
			Vector2(e + o * 22.0, y0 + 12), Vector2(e + side * 58.0, y0 + 12),
			Vector2(e + side * 38.0, y0 + 12 + h / 2.0), Vector2(e + side * 58.0, y0 + 12 + h),
			Vector2(e + o * 22.0, y0 + 12 + h)])
		var tl := tail.duplicate(); tl.append(tail[0])
		c.draw_colored_polygon(tail, Color("#b3135f"))
		c.draw_polyline(tl, ink, 4.0, true)
		# zagięcie wstążki
		c.draw_colored_polygon(PackedVector2Array([Vector2(e, y0 + h), Vector2(e + side * 22.0, y0 + 12 + h), Vector2(e + side * 22.0, y0 + h)]), Color("#6d0b3a"))
	# główny pas: cień, róż, połysk, obrys
	c.draw_rect(Rect2(x0 + 6, y0 + 7, w, h), Color(0.05, 0.0, 0.08, 0.5))
	c.draw_rect(Rect2(x0, y0, w, h), Color("#ff2e9a"))
	c.draw_rect(Rect2(x0, y0, w, h * 0.38), Color(1, 0.75, 0.9, 0.28))
	c.draw_rect(Rect2(x0, y0, w, h), ink, false, 4.0)
	# białe przeszycie wzdłuż górnej i dolnej krawędzi
	for yy in [y0 + 9.0, y0 + h - 9.0]:
		var x := x0 + 12.0
		while x < x1 - 12.0:
			c.draw_line(Vector2(x, yy), Vector2(minf(x + 12.0, x1 - 12.0), yy), Color(1, 1, 1, 0.9), 2.5)
			x += 20.0
	var tx := 960.0 - (tw + icon) / 2.0 + icon
	var base := Vector2(tx, y0 + h / 2.0 + fs * 0.34)
	if _banner_talk:
		_draw_talk_icon(c, Vector2(tx - icon + 20, y0 + h / 2.0))
	c.draw_string_outline(font, base, _banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, ink)
	c.draw_string(font, base, _banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


## Znacznik trybu skanowania (jak w Danganronpie): różowy romb z celownikiem, pulsuje.
## Rysowany przez pokoje na rzeczach do zbadania.
func draw_scan_marker(c: CanvasItem, at: Vector2, screen_x: float, delay := -1.0) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var age := t - scan_t0 - (delay if delay >= 0.0 else _wave_delay(screen_x))
	if age < 0.0:
		return                                   # fala jeszcze tu nie doszła
	var life := t - scan_t0 - scan_wave_len - SCAN_HOLD
	var out := clampf(1.0 - life / SCAN_FADE, 0.0, 1.0) if life > 0.0 else 1.0
	if out <= 0.0:
		return
	var pop := clampf(age / 0.25, 0.0, 1.0)
	pop = 1.0 + 0.35 * sin(pop * PI) if pop < 1.0 else 1.0     # wyskoczenie
	var k := 1.45 * pop * (1.0 + 0.06 * sin(t * 4.0))
	var fade := 0.6 * out                         # przezroczystość całego znacznika
	var ink := Color(0.11, 0.06, 0.14, 0.7 * fade)
	var r := 34.0 * k
	var dia := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
	var halo := PackedVector2Array()
	for p in dia:
		halo.append(at + (p - at) * (1.35 + 0.15 * sin(t * 4.0)))
	var white := Color(1, 1, 1, 0.85 * fade)
	c.draw_colored_polygon(halo, Color(1.0, 0.18, 0.6, 0.12 * fade))
	c.draw_colored_polygon(dia, Color(1.0, 0.18, 0.6, 0.3 * fade))
	var ol := dia.duplicate(); ol.append(dia[0])
	c.draw_polyline(ol, ink, 3.0 * k, true)
	c.draw_polyline(ol, Color(1, 0.82, 0.92, 0.8 * fade), 1.5 * k, true)
	c.draw_arc(at, 17.0 * k, 0, TAU, 32, ink, 5.0 * k, true)
	c.draw_arc(at, 17.0 * k, 0, TAU, 32, white, 2.5 * k, true)
	var sp := t * 1.6                       # obracające się łuki celownika
	for i in 4:
		var a0 := sp + i * TAU / 4.0
		c.draw_arc(at, 25.0 * k, a0, a0 + 0.7, 8, white, 2.0 * k, true)
	c.draw_circle(at, 3.5 * k, white)


func _draw_talk_icon(c: CanvasItem, at: Vector2) -> void:
	var r := 18.0
	var pts := PackedVector2Array()
	for i in 28:
		var ang := TAU * i / 28.0
		pts.append(at + Vector2(cos(ang) * r * 1.2, sin(ang) * r * 0.9))
	var tail := PackedVector2Array([at + Vector2(-11, 10), at + Vector2(-1, 14), at + Vector2(-17, 25)])
	var ol := pts.duplicate(); ol.append(pts[0])
	c.draw_colored_polygon(tail, Color("#1d1024"))
	c.draw_polyline(ol, Color("#1d1024"), 8.0, true)
	c.draw_colored_polygon(pts, Color.WHITE)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-9, 9), at + Vector2(-2, 12), at + Vector2(-13, 20)]), Color.WHITE)
	for i in 3:
		c.draw_circle(at + Vector2(-9 + i * 9, 0), 3.2, Color("#ff2e9a"))


## Przyciski w podpowiedziach: [scan], [map], [icoffin], [evidence], [confirm], [back] zamieniają się
## na klawisz albo przycisk pada - zależnie od tego, czy pad jest podłączony i używany.
const KEY_NAMES := {
	"scan": ["Q", "X"],
	"map": ["M", "View"],
	"icoffin": ["Tab", "Menu"],
	"confirm": ["Left Click", "A"],
	"back": ["Esc", "B"],
	"leave": ["R", "B"],
}

func _key_names(text: String) -> String:
	var pad := not Input.get_connected_joypads().is_empty() and not _keyboard_used
	for k in KEY_NAMES:
		text = text.replace("[%s]" % k, KEY_NAMES[k][1 if pad else 0])
	return text


var _keyboard_used := false     # pad podłączony, ale gracz gra klawiaturą/myszą

var _toast_queue: Array[String] = []
var _toast_busy := false

## Podpowiedź u góry ekranu. Kilka naraz idzie po kolei, każda wyświetla się w całości.
func toast(text: String) -> void:
	_toast_queue.append(text)
	if not _toast_busy:
		_next_toast()


func _next_toast() -> void:
	if _toast_queue.is_empty():
		_toast_busy = false
		return
	_toast_busy = true
	var text: String = _key_names(_toast_queue.pop_front())
	Sfx.play("toast")
	_toast.text = text
	_toast.modulate.a = 0.0
	_toast.show()
	var tw := create_tween()
	tw.tween_property(_toast, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.2)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_toast.hide)
	tw.tween_callback(_next_toast)


## Okienko z przedmiotem w prawym górnym rogu (oglądanie dowodu); znika po końcu dialogu.
func show_item(tex: Texture2D) -> void:
	_item_frame.show_item(tex)


func hide_item() -> void:
	_item_frame.hide_item()


## Animacja „OBTAINED TRUTH BULLET!” z obrazkiem dowodu (albo tym, który jest w okienku).
func obtain_bullet(tex: Texture2D, title: String) -> void:
	_item_frame.obtain(tex, title)


## Znaleziona moneta: srebrna Skull Coin wyskakuje na środku ekranu, obraca się i znika w górę.
## Nie zatrzymuje gry ani dialogu.
func coin_found(n := 1, at := Vector2(960, 470)) -> void:
	Sfx.play("coin_found")
	var layer := CanvasLayer.new()
	layer.layer = 96
	add_child(layer)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.position = at.clamp(Vector2(200, 200), Vector2(1720, 860))
	layer.add_child(root)
	var glow := TextureRect.new()                  # różowa poświata za monetą
	glow.texture = _coin_glow()
	glow.size = Vector2(360, 360)
	glow.position = -glow.size / 2
	glow.pivot_offset = glow.size / 2
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(glow)
	var coin := TextureRect.new()
	coin.texture = load("res://art/ui/present_machine/coin.png")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.size = Vector2(190, 190)
	coin.position = -coin.size / 2
	coin.pivot_offset = coin.size / 2
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(coin)
	var lbl := Label.new()
	lbl.text = "+%d Skull Coin%s" % [n, "" if n == 1 else "s"]
	lbl.add_theme_font_override("font", Fonts.HEADER)
	lbl.add_theme_font_size_override("font_size", 46)
	lbl.add_theme_color_override("font_color", Color("#ffe3f2"))
	lbl.add_theme_color_override("font_outline_color", Color("#1d1024"))
	lbl.add_theme_constant_override("outline_size", 12)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size = Vector2(600, 60)
	lbl.position = Vector2(-300, 112)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(lbl)
	root.scale = Vector2(0.2, 0.2)
	root.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel()
	tw.tween_property(root, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "modulate:a", 1.0, 0.15)
	# moneta obraca się jak rzucona (ściskanie w poziomie)
	tw.tween_method(func(t: float): coin.scale = Vector2(absf(cos(t * TAU * 2.0)) * 0.9 + 0.1, 1.0), 0.0, 1.0, 0.9)
	tw.tween_property(glow, "rotation", PI, 1.8)
	tw.chain().tween_interval(0.55)
	tw.chain().tween_property(root, "position:y", root.position.y - 90.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(root, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(layer.queue_free)


func _coin_glow() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.45, 0.75, 0.75))
	g.set_color(1, Color(1.0, 0.45, 0.75, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 256
	t.height = 256
	return t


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
	var next := _next_speaker()
	await _debate.play(id)
	await _wide_shot(next, true)
	Dialogic.paused = false


## WHO STOOD WHERE? (game/data/whereabouts.gd); dialog czeka, aż plansza będzie ułożona.
func whereabouts(id: String) -> void:
	if _where.is_running():
		return
	Dialogic.paused = true
	var next := _next_speaker()
	await _where.play(id)
	await _wide_shot(next, true)
	Dialogic.paused = false


## VOTING TIME (game/data/votes.gd); dialog czeka, aż głos będzie dobry i koło stanie na sprawcy.
func vote(id: String) -> void:
	if _vote.is_running():
		return
	Dialogic.paused = true
	var next := _next_speaker()
	await _vote.play(id)
	await _wide_shot(next, true)
	Dialogic.paused = false


## Wyniki rozprawy (game/ui/trial_results.gd); dialog czeka, aż gracz przejdzie dalej.
func trial_results(case_no: int) -> void:
	if _results.is_running():
		return
	Dialogic.paused = true
	await _results.call("play", case_no)
	Dialogic.paused = false


## Walka z ujawnionym culpritem (game/data/fights.gd); dialog czeka do wygranej.
func trial_fight(id: String) -> void:
	if _fight.is_running():
		return
	Dialogic.paused = true
	var next := _next_speaker()
	await _fight.play(id)
	await _wide_shot(next, true)
	Dialogic.paused = false


## Przejście z widoku całej sali do osoby, która zaraz się odezwie (trial_hall.gd: wide).
func _wide_shot(who: String, from_black: bool) -> void:
	var hall := get_tree().current_scene
	if who != "" and hall != null and hall.has_method("wide") and Flow.mode != Flow.Mode.MENU:
		await hall.wide(who, from_black)


func _next_speaker() -> String:
	var hall := get_tree().current_scene
	return hall.next_speaker() if hall != null and hall.has_method("next_speaker") else ""


## Ekran przed rozprawą; dialog czeka na Begin Class Trial.
func trial_prep() -> void:
	if prep_open():
		return
	Dialogic.paused = true
	_prep = TRIAL_PREP.new()
	add_child(_prep)
	await _prep.begun
	Dialogic.paused = false


## Plansza CLASS TRIAL IN SESSION bez ekranu przygotowań (np. druga część rozprawy).
func trial_session() -> void:
	var paused_before: bool = Dialogic.paused
	Dialogic.paused = true
	var splash := SESSION.new()
	_ft_layer.add_child(splash)
	await splash.play()
	Dialogic.paused = paused_before
	splash.leave()


func prep_open() -> bool:
	return is_instance_valid(_prep) and not _prep.is_queued_for_deletion()


## Pytanie na rozprawie (dane: game/data/questions.gd). Dialog czeka na dobrą odpowiedź.
func trial_question(id: String) -> void:
	if _question.is_running() or _evidence_pick.is_running() or _spot_pick.is_running() or _anagram.is_running():
		return
	var q: Dictionary = TRIAL_QUESTION.QDATA.QUESTIONS.get(id, {})
	Dialogic.paused = true
	var screen := _anagram if q.has("word") else _spot_pick if q.has("spot") else _evidence_pick if q.has("evidence") else _question
	var next := _next_speaker()
	await screen.play(id)
	await _wide_shot(next, false)
	Dialogic.paused = false


## Closing Argument (game/data/closing.gd): komiks ze zbrodnią; dialog czeka, aż będzie ułożony i opowiedziany.
func closing_argument(id: String) -> void:
	if _closing.is_running():
		return
	Dialogic.paused = true
	var next := _next_speaker()
	await _closing.play(id)
	await _wide_shot(next, true)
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
		_last_chapter_sub = "First Bite, Last Sunrise"
	await whos_left(["Lagoona", "Draculaura"])
	GameState.trial_absent = saved


func _unhandled_key_input(event: InputEvent) -> void:
	if dev_keys() and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode in [KEY_F4, KEY_F5, KEY_F6, KEY_F8, KEY_F10, KEY_F11]:
		get_viewport().set_input_as_handled()
		if event.keycode == KEY_F4:
			preview_vote()
		elif event.keycode == KEY_F5:
			preview_where()
		elif event.keycode == KEY_F6:
			preview_closing()
		elif event.keycode == KEY_F8:
			preview_results()
		elif event.keycode == KEY_F10:
			preview_whos_left()
		else:
			preview_file_scene()


## TEST (F4): głosowanie z rozdziału 1 (game/data/votes.gd), od razu, gdziekolwiek jesteś.
func preview_vote() -> void:
	if _vote.is_running():
		return
	var paused: bool = Dialogic.paused
	await _vote.play("ch1")
	Dialogic.paused = paused


## TEST (F8): wyniki rozprawy z przykładowymi częściami (bez monet - stan rozprawy wraca jak był).
func preview_results() -> void:
	if _results.is_running():
		return
	var saved := [GameState.trial_log.duplicate(true), GameState.trial_hits, GameState.trial_mistakes, GameState.coins]
	var now := Time.get_ticks_msec()
	GameState.trial_log = [
		{"kind": "debate", "hits0": 0, "hits1": 0, "t0": now - 40000, "t1": now - 10000},
		{"kind": "debate", "hits0": 0, "hits1": 1, "t0": now - 40000, "t1": now - 5000},
		{"kind": "question", "hits0": 1, "hits1": 1, "t0": now - 9000, "t1": now},
		{"kind": "evidence", "hits0": 1, "hits1": 1, "t0": now - 20000, "t1": now},
		{"kind": "spot", "hits0": 1, "hits1": 1, "t0": now - 12000, "t1": now},
		{"kind": "anagram", "hits0": 1, "hits1": 2, "t0": now - 60000, "t1": now},
		{"kind": "where", "hits0": 2, "hits1": 2, "t0": now - 90000, "t1": now},
		{"kind": "fight", "hits0": 2, "hits1": 2, "t0": now - 30000, "t1": now},
		{"kind": "closing", "hits0": 2, "hits1": 2, "t0": now - 50000, "t1": now},
		{"kind": "vote", "hits0": 2, "hits1": 2, "t0": now - 8000, "t1": now},
	]
	GameState.trial_hits = 2
	GameState.trial_mistakes = 2
	var paused: bool = Dialogic.paused
	await _results.call("play", 1)
	Dialogic.paused = paused
	GameState.trial_log = saved[0]
	GameState.trial_hits = saved[1]
	GameState.trial_mistakes = saved[2]
	GameState.coins = saved[3]


## TEST (F5): WHO STOOD WHERE? z rozdziału 1 (game/data/whereabouts.gd), od razu, gdziekolwiek jesteś.
func preview_where() -> void:
	if _where.is_running():
		return
	var paused: bool = Dialogic.paused
	await _where.play("ch1_pool")
	Dialogic.paused = paused


## TEST (F6): Closing Argument z rozdziału 1 (game/data/closing.gd), od razu, gdziekolwiek jesteś.
func preview_closing() -> void:
	if _closing.is_running():
		return
	var paused: bool = Dialogic.paused
	await _closing.play("ch1")
	Dialogic.paused = paused



## TEST (F11): basen i scena z Monstromi File z rozdziału 1 (od kwestii Monstromi).
## F7 (test): ogłoszenie końca śledztwa, zjazd trumnami, hol katakumb i sala rozpraw.
func preview_coffin_scene() -> void:
	if Dialogic.current_timeline:
		Dialogic.end_timeline()
	if Router.current_room_id != "bathrooms":
		await Router.go_to("bathrooms")
		await get_tree().create_timer(0.5).timeout
	Flow.play("ch1_03_narada")


func preview_file_scene() -> void:
	if Dialogic.current_timeline:
		Dialogic.end_timeline()
	if Router.current_room_id != "bathrooms":
		await Router.go_to("bathrooms")
		await get_tree().create_timer(0.5).timeout
	Flow.play("ch1_02", "file_test")


## Plansza FREE TIME; dialog czeka, aż zniknie.
func free_time_banner() -> void:
	var paused_before: bool = Dialogic.paused
	Dialogic.paused = true
	await _free_time.play()
	Dialogic.paused = paused_before


## Plansza INVESTIGATION START! (ten sam pas co FREE TIME); dialog czeka, aż zniknie.
func investigation_banner() -> void:
	var paused_before: bool = Dialogic.paused
	Dialogic.paused = true
	await _free_time.play("INVESTIGATION", "START!", "investigation_start")
	Dialogic.paused = paused_before


func chapter_card(title: String, subtitle := "") -> void:
	_last_chapter = title
	if subtitle.strip_edges().to_lower() != "end":     # plansza END nie nadpisuje tytułu rozdziału
		_last_chapter_sub = subtitle
	_card_title.text = title
	_card_sub.text = subtitle
	var paused_before: bool = Dialogic.paused
	Dialogic.paused = true
	# plansza rozdziału jak w Danganronpie (game/ui/chapter_splash.gd); podtytuł "End" = plansza końca
	var splash: CanvasLayer = load("res://game/ui/chapter_splash.gd").new()
	get_tree().root.add_child(splash)
	await splash.play(title, subtitle, subtitle.strip_edges().to_lower() == "end")
	Dialogic.paused = paused_before


## Regulamin z iCoffina na pełnym ekranie: zasady przełączają się po kolei same (co RULE_TIME s),
## klik / Enter od razu pokazuje następną; po ostatniej klik zamyka. Dialog czeka.
const RULE_TIME := 5.0

func show_rules() -> void:
	var paused_before: bool = Dialogic.paused
	Dialogic.paused = true
	var layer := CanvasLayer.new()
	layer.layer = 110
	get_tree().root.add_child(layer)
	var sheet: Control = load("res://game/ui/regulations.gd").new()
	layer.add_child(sheet)
	var rules: Array = load("res://game/ui/icoffin.gd").RULES
	sheet.open(rules)
	var hint := Label.new()
	hint.add_theme_font_override("font", Fonts.BOLD)
	hint.add_theme_font_size_override("font_size", 30)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 8)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hint)
	hint.text = "Click to continue"
	hint.position = Vector2(1560, 1030)
	var clicker := _RulesClicker.new()
	layer.add_child(clicker)
	Sfx.play("ui_click")
	for i in rules.size():
		if i > 0:
			sheet.show_rule(i)
		clicker.hit = false
		var t := 0.0
		var last := i == rules.size() - 1
		while not clicker.hit and (last or t < RULE_TIME):
			await get_tree().process_frame
			t += get_process_delta_time()
	Sfx.play("ui_back")
	var tw := create_tween()
	tw.tween_property(sheet, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(hint, "modulate:a", 0.0, 0.3)
	await tw.finished
	layer.queue_free()
	Dialogic.paused = paused_before


class _RulesClicker extends Node:
	var hit := false
	func _input(e: InputEvent) -> void:
		if e.is_action_pressed("ui_accept") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
			hit = true
			get_viewport().set_input_as_handled()


## Plansza fazy rozdziału: "daily" (DAILY LIFE) albo "deadly" (DEADLY LIFE), game/ui/life_banner.gd.
## Tytuł rozdziału bez osobnej planszy (bierze go plansza DAILY/DEADLY LIFE i plansza END).
## Czy na ekranie jest pełnoekranowa ilustracja (wtedy bez sprite'ów postaci).
func cg_on() -> bool:
	return _cg_on


## Ilustracja z postaciami na obrazku (nie sama czerń): wtedy bez sprite'ów Dialogic.
func cg_picture() -> bool:
	return _cg_on and not _cg_black

var _cg_black := false


func set_chapter_title(title: String, subtitle := "") -> void:
	_last_chapter = title
	_last_chapter_sub = subtitle


## Tytuły rozdziałów - gdy sygnał "life" przyjdzie bez tytułu (np. po zapisie w edytorze Dialogica).
const CHAPTER_TITLES := {"Chapter 1": "First Bite, Last Sunrise"}


func life_banner(kind: String) -> void:
	var paused_before: bool = Dialogic.paused
	Dialogic.paused = true
	# po planszy "Prologue End" pamiętany jest jeszcze prolog - baner rozdziału bierze wtedy numer rozdziału
	var ch := _last_chapter
	var sub := _last_chapter_sub
	if ch == "" or ch == "Prologue":
		ch = "Chapter " + str(int(get_chapter()))
		sub = CHAPTER_TITLES.get(ch, "")
	var b: CanvasLayer = load("res://game/ui/life_banner.gd").new()
	get_tree().root.add_child(b)
	await b.play(kind, ch, sub)
	Dialogic.paused = paused_before


## Koniec rozdziału: plansza END, a zaraz po niej "Who's left?" (newly = kto odpada teraz).
func chapter_end(newly: Array) -> void:
	var paused_before: bool = Dialogic.paused
	Dialogic.paused = true
	var ch := _last_chapter if _last_chapter != "" else "Chapter " + str(int(get_chapter()))
	await chapter_card(ch, "End")
	await whos_left(newly)
	Dialogic.paused = paused_before


## Wstrząs całego ekranu: kamera pokoju (2D albo 3D) i warstwy z dialogiem.
## quiet: bez dźwięku; front: trzęsą się też plansze rozprawy (debata), normalnie stoją w miejscu.
func screen_shake(strength := 1.0, time := 0.45, quiet := false, front := false) -> void:
	if not quiet:
		Sfx.play("screen_shake")
	_shake_front = front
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
		if (layer.layer < 90 or (_shake_front and layer == _ft_layer)) and layer.visible:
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
	_ducked = on
	_duck_tween = create_tween()
	_duck_tween.tween_property(_music, "volume_db", -40.0 if on else 0.0, time)


## fade > 0: poprzedni utwór cichnie przez tyle sekund, a nowy wchodzi na jego miejsce.
func play_music(stream: AudioStream, fade := 0.0) -> void:
	if stream == null:
		_retire_music(fade)
		_set_song(null)
		return
	if _music.stream == stream and _music.playing:
		return
	_start_music(stream, fade)
	_set_song(stream)


func _start_music(stream: AudioStream, fade: float) -> void:
	var fresh := not _music.playing
	_retire_music(fade)
	_music.stream = stream
	_music.volume_db = -40.0 if _ducked else 0.0
	_music.play()
	if fade > 0.0 and not fresh and not _ducked:
		_music.volume_linear = 0.0
		_music_in_tween = create_tween()
		_music_in_tween.tween_property(_music, "volume_linear", 1.0, fade * 0.6)
	_music_end = TRIAL_MUSIC.end_of(stream.resource_path)


## Grający utwór przechodzi na drugi odtwarzacz i tam cichnie; _music jest wolny.
func _retire_music(fade: float) -> void:
	for tw in [_music_in_tween, _music_old_tween, _duck_tween]:
		if tw:
			tw.kill()
	_music_old.stop()
	if not _music.playing:
		return
	var old := _music
	_music = _music_old
	_music_old = old
	if fade <= 0.0:
		old.stop()
		return
	_music_old_tween = create_tween()
	_music_old_tween.tween_property(old, "volume_linear", 0.0, fade)
	_music_old_tween.tween_callback(old.stop)


## Utwory z wyciszeniem na końcu: zanim zrobi się cicho, wchodzi początek.
func _loop_music() -> void:
	if _music_end > 0.0 and _music.playing and _music.get_playback_position() >= _music_end:
		_start_music(_music.stream, 1.6)


## Muzyka rozprawy według nazwy (game/data/trial_music.gd); tematy rozmowy zapamiętują się.
func trial_music(mood: String, fade := 0.8) -> void:
	if mood == "stop":
		play_music(null, fade)
		return
	if not TRIAL_MUSIC.MOODS.has(mood):
		push_warning("Nie ma muzyki rozprawy '%s' (game/data/trial_music.gd)" % mood)
		return
	if mood in TRIAL_MUSIC.TALK:
		GameState.trial_mood = mood
	play_music(load(TRIAL_MUSIC.MOODS[mood][0]), fade)


## Po debacie, anagramie albo porażce wraca ostatni temat rozmowy.
func trial_music_back(fade := 0.8) -> void:
	trial_music(GameState.trial_mood, fade)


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
		# w korytarzach i pokojach 3D mapa jest półprzezroczysta i można dalej rozglądać się kamerą
		_map.call("set_live", live_ok and scene is Node3D)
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
	_button(_buttons, "Truth Bullets", toggle_evidence)

	_tooltip = _label(root, 26, Color.WHITE)
	_tooltip.add_theme_font_override("font", Fonts.BOLD)
	_tooltip.add_theme_color_override("font_outline_color", Color("#2b2f47"))
	_tooltip.add_theme_constant_override("outline_size", 10)
	_tooltip.hide()
	_tooltip.visible = false
	_banner = Control.new()
	_banner.position = Vector2(0, 900)
	_banner.size = Vector2(1920, 80)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.draw.connect(_draw_banner)
	_banner.hide()
	root.add_child(_banner)
	_scan_badge = Label.new()
	_scan_badge.text = "SCANNING"
	_scan_badge.add_theme_font_override("font", Fonts.HEADER)
	_scan_badge.add_theme_font_size_override("font_size", 34)
	_scan_badge.add_theme_color_override("font_color", Color("#ffd1ea"))
	_scan_badge.add_theme_color_override("font_outline_color", Color("#1d1024"))
	_scan_badge.add_theme_constant_override("outline_size", 10)
	_scan_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scan_badge.size = Vector2(400, 50)
	_scan_badge.position = Vector2(760, 26)
	_scan_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scan_badge.hide()
	root.add_child(_scan_badge)
	_auto_button = Control.new()
	_auto_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_auto_button.size = Vector2(84, 30)
	_auto_button.position = Vector2(1800, 1014)
	_auto_button.draw.connect(_draw_auto_button)
	_auto_button.hide()
	root.add_child(_auto_button)
	_update_auto_button()

	_toast = _label(root, 34, Color.WHITE)
	_toast.add_theme_font_override("font", Fonts.BOLD)       # prosta, czytelna (Nunito), jak tekst dialogów
	_toast.position = Vector2(360, 190)     # pod panelem rozdziału w prawym górnym rogu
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
	_music_old = AudioStreamPlayer.new()
	_music_old.bus = &"Music"
	add_child(_music_old)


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
	speaker.position = Vector2(86, 66) - speaker.size / 2
	speaker.pivot_offset = speaker.size / 2
	speaker.rotation_degrees = -14.0          # głośnik lekko przechylony w lewo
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
	_profile = TrialProfile.new()
	_frame.add_child(_profile)
	_set_bar_pattern("default", false)
	_bar.hide()
	_bar.modulate.a = 0.0
	_badge = _image(_frame, "res://art/ui/chapter_badge.png", Vector2(1280, 0))
	var badge := _badge
	var word := _title_label(badge, "CHAPTER", 52, Color("#120a12"))
	word.position = Vector2(62, 30)
	_chapter_word = word
	_chapter_num = _title_label(badge, "01", 52, Color.WHITE)
	_chapter_num.position = Vector2(262, 30)
	_time_label = _title_label(badge, "DAYTIME", 46, Color("#ff2e8b"))
	_time_label.position = Vector2(150, 94)
	_time_icon = _image(badge, "res://art/ui/time_day.png", Vector2(488, 42))
	_trial_badge = Control.new()
	_trial_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trial_badge.size = Vector2(310, 50)
	_trial_badge.position = Vector2(1920 - 310, 24)
	_trial_badge.draw.connect(_draw_trial_badge)
	_trial_badge.hide()
	_frame.add_child(_trial_badge)
	_frame.hide()


## Sprawdzamy samo okienko, a nie sygnał Dialogic: animacje (cutscene) chowają je
## natychmiast i bez sygnału, a wtedy zostawał pasek ostatnio mówiącej postaci.
func toggle_auto(on := not auto_mode) -> void:
	auto_mode = on
	Sfx.play("auto_on" if on else "auto_off")
	var aa = Dialogic.Inputs.auto_advance
	aa.per_character_delay = 0.035        # czas na przeczytanie: krótka linijka ~1,5 s, długa ~4 s
	aa.fixed_delay = 1.0
	aa.await_playing_voice = true          # i zawsze do końca kwestii mówionej
	aa.enabled_forced = on
	_update_auto_button()


func _update_auto_button() -> void:
	if _auto_button == null:
		return
	_auto_button.visible = auto_mode and _textbox_on and not _cg_on
	_auto_button.modulate.a = 1.0
	# czaszka "dalej" ustępuje miejsca napisowi AUTO
	for n in _next_indicators():
		n.modulate.a = 0.0 if auto_mode else 1.0
	_auto_button.queue_redraw()


## Przycisk AUTO jak plakietka z imieniem przy oknie dialogu: wydłużony sześciokąt ze szpicami.
## Włączony: różowy, z białym napisem, miga. Wyłączony: ciemny z różowym obrysem.
var _indicators: Array = []


## Czaszki "dalej" z okna dialogu Dialogic (węzły DialogicNode_NextIndicator).
func _next_indicators() -> Array:
	_indicators = _indicators.filter(func(n): return is_instance_valid(n))
	if _indicators.is_empty():
		var stack: Array = [get_tree().root]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is DialogicNode_NextIndicator:
				_indicators.append(n)
			stack.append_array(n.get_children())
	return _indicators


func _draw_auto_button() -> void:
	var c := _auto_button
	var w := c.size.x
	var h := c.size.y
	var p := 12.0
	var hex := PackedVector2Array([Vector2(p, 0), Vector2(w - p, 0), Vector2(w, h / 2), Vector2(w - p, h), Vector2(p, h), Vector2(0, h / 2)])
	var ink := Color("#1d1024")
	var ol := hex.duplicate(); ol.append(hex[0])
	c.draw_colored_polygon(hex, Color("#ff2e9a") if auto_mode else Color("#2a1430"))
	if auto_mode:
		c.draw_colored_polygon(PackedVector2Array([Vector2(p, 0), Vector2(w - p, 0), Vector2(w - p * 0.6, h * 0.3), Vector2(p * 0.6, h * 0.3)]), Color(1, 0.8, 0.92, 0.35))
	c.draw_polyline(ol, ink, 5.0, true)
	c.draw_polyline(ol, Color("#ffd1ea") if auto_mode else Color(1.0, 0.18, 0.6, 0.85), 2.0, true)
	var font: Font = Fonts.NAME
	var fs := 22
	var tw: float = font.get_string_size("AUTO", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var base := Vector2((w - tw) / 2.0, h / 2.0 + fs * 0.36)
	c.draw_string_outline(font, base, "AUTO", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, ink)
	c.draw_string(font, base, "AUTO", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE if auto_mode else Color(1.0, 0.55, 0.8, 0.8))


func _hide_ui_pressed(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		return true
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE


## Chowa okno dialogu i cały interfejs (zostają tło i postacie), żeby obejrzeć scenę.
func hide_ui() -> void:
	if _ui_hidden:
		return
	_ui_hidden = true
	_ui_paused_before = Dialogic.paused
	Dialogic.paused = true                  # dialog stoi, dopóki interfejs jest schowany
	_ui_hidden_nodes.clear()
	var layers := {}
	for group in ["dialogic_dialog_text", "dialogic_choice_button"]:
		for n in get_tree().get_nodes_in_group(group):
			var l: Node = n
			while l and not (l is DialogicLayoutLayer):
				l = l.get_parent()
			if l:
				layers[l] = true
	for l in layers:
		if l.visible:
			_ui_hidden_nodes.append(l)
	_ui_hidden_nodes.append(self)
	for c in get_children():
		if c is CanvasLayer and c.visible and c != _fade.get_parent():
			_ui_hidden_nodes.append(c)
	for n in _ui_hidden_nodes:
		n.visible = false


func show_ui() -> void:
	if not _ui_hidden:
		return
	_ui_hidden = false
	for n in _ui_hidden_nodes:
		if is_instance_valid(n):
			n.visible = true
	_ui_hidden_nodes.clear()
	Dialogic.paused = _ui_paused_before


func _check_textbox() -> void:
	var on := false
	for text in get_tree().get_nodes_in_group("dialogic_dialog_text"):
		if text.is_visible_in_tree():
			on = true
	if on == _textbox_on:
		return
	_textbox_on = on
	_update_auto_button()
	if not on:
		# bez wygaszania: okienko już zniknęło
		if _bar_tween:
			_bar_tween.kill()
		_bar_shown = false
		_bar.modulate.a = 0.0
		_bar.hide()
		_profile.dismiss(true)
	_update_bar()


## Pasek chowa się na pełnoekranowych ilustracjach (zdarzenie Background w Dialogic),
## nawet jeśli w tym czasie leci dialog.
func _on_background_changed(info: Dictionary) -> void:
	_cg_on = str(info.get("scene", "")) != "" or str(info.get("argument", "")) != ""
	_cg_black = str(info.get("argument", "")).ends_with("/black.png")
	_update_bar()
	_update_frame_parts()        # na ilustracji bez tabliczki rozdziału i głośnika z piosenką


func _update_bar() -> void:
	var want := _textbox_on and not _cg_on and not _thinking
	if _trial_on:                                # rozprawa: profil mówiącego, okienko zawsze szerokie
		_show_name_plate(false)
		if want:
			_profile.present(_speaker_key)
		else:
			_profile.dismiss()
		want = false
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


## Plakietka z imieniem przy okienku; na rozprawie imię jest w profilu.
func _show_name_plate(on: bool) -> void:
	for label in get_tree().get_nodes_in_group("dialogic_name_label"):
		var plate := label.get_parent() as CanvasItem
		if plate:
			plate.self_modulate.a = 1.0 if on else 0.0
			label.self_modulate.a = 1.0 if on else 0.0


## Gdy paska nie widać, okienko dialogu zajmuje całą szerokość ekranu.
func _update_box() -> void:
	if not _textbox_on:
		return          # okienko właśnie znika - nie zmieniaj go w trakcie
	var box: StyleBox = BOX if _bar_shown and _frame.visible else BOX_ZIP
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
	if character:
		_speaker_key = character.resource_path.get_file().get_basename()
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
