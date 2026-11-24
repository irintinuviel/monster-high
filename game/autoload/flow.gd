extends Node
## Łączy osie czasu Dialogic z resztą gry.
##
## Kolejność scen układasz w edytorze Dialogic. Gra reaguje na zdarzenie
## „Signal” z tekstowym argumentem. Dostępne polecenia:
##
##   room <id>                          przejdź do pokoju (dialog trwa dalej)
##   explore <id> <następna_oś> <a,b,c> swobodne zwiedzanie; gdy zmienne a,b,c
##                                      będą true, sama startuje następna oś
##   free                               swobodne zwiedzanie bez celu
##   title <tytuł>|<podtytuł>           plansza rozdziału
##   toast <tekst>                      krótki komunikat na ekranie
##   music <ścieżka.ogg> / music stop   muzyka w tle
##   menu                               powrót do menu głównego
##   intro <Postać>                     plansza przedstawienia postaci (np. intro Clawdeen)
##   cutscene <nazwa> / cutscene end    animowana scena (game/ui/cutscene.gd), zostaje pod dialogiem do "end"
##
## Przykład w osi czasu:  [signal arg="explore pool ch1_03 ch1.kaluza,ch1.krata"]

enum Mode { MENU, DIALOG, FREE }

const START_TIMELINE := "prolog_01"

var mode := Mode.MENU
var explore_next := ""
var explore_vars := PackedStringArray()
## Chwila wejścia w swobodne zwiedzanie: kliknięcie, które zamknęło dialog,
## nie może od razu kliknąć postaci lub hotspotu pod kursorem.
var _free_since_ms := 0


func _ready() -> void:
	# Odśwież spis osi czasu i postaci, żeby nowe pliki działały od razu,
	# także gdy edytor jeszcze nie zdążył ich zarejestrować.
	DialogicResourceUtil.update_directory("dtl")
	DialogicResourceUtil.update_directory("dch")
	Dialogic.signal_event.connect(_on_signal)
	Dialogic.timeline_started.connect(_on_timeline_started)
	Dialogic.timeline_ended.connect(_on_timeline_ended)


func new_game() -> void:
	Dialogic.VAR.reset()
	GameState.examined.clear()
	explore_next = ""
	play(START_TIMELINE)


## Uruchom oś czasu po nazwie (np. "ch1_01") albo po ścieżce res://.
func play(timeline: String, label := "") -> void:
	Dialogic.start(timeline, label)


func can_interact() -> bool:
	return (mode == Mode.FREE and not Hud.overlay_open()
			and Time.get_ticks_msec() - _free_since_ms > 250)


func _on_timeline_started() -> void:
	mode = Mode.DIALOG
	Hud.set_frame_visible(true)
	Hud.set_free_roam(false)


func _on_timeline_ended() -> void:
	if mode == Mode.MENU:
		return
	mode = Mode.FREE
	_free_since_ms = Time.get_ticks_msec()
	Hud.set_free_roam(true)
	if explore_next != "" and GameState.all_true(explore_vars):
		var next := explore_next
		explore_next = ""
		play.call_deferred(next)


func _on_signal(arg: Variant) -> void:
	if typeof(arg) != TYPE_STRING:
		return
	var text := (arg as String).strip_edges()
	var parts := text.split(" ", false)
	if parts.is_empty():
		return
	var rest := text.substr(parts[0].length()).strip_edges()
	match parts[0]:
		"room":
			_go_room(parts[1])
		"explore":
			explore_next = parts[2] if parts.size() > 2 else ""
			explore_vars = parts[3].split(",", false) if parts.size() > 3 else PackedStringArray()
			_go_room(parts[1])
		"free":
			explore_next = ""
		"title":
			var t := rest.split("|")
			Hud.chapter_card(t[0], t[1] if t.size() > 1 else "")
		"toast":
			Hud.toast(rest)
		"music":
			Hud.play_music(null if rest == "stop" else load(rest))
		"intro":
			_show_intro(parts[1] if parts.size() > 1 else "")
		"cutscene":
			_cutscene(parts[1] if parts.size() > 1 else "end")
		"menu":
			mode = Mode.MENU
			Dialogic.end_timeline()
			Router.go_to_menu()
		_:
			push_warning("Flow: unknown signal command: " + text)


func _show_intro(character_id: String) -> void:
	# dialog stoi, dopóki plansza postaci nie zniknie
	Dialogic.paused = true
	var card: CanvasLayer = preload("res://game/ui/character_intro.gd").new()
	get_tree().root.add_child(card)
	await card.play(character_id)
	Dialogic.paused = false


var _cutscene_node: CanvasLayer


func _cutscene(scene_name: String) -> void:
	if scene_name == "end":
		if is_instance_valid(_cutscene_node):
			var c := _cutscene_node
			_cutscene_node = null
			await c.finish()
		return
	if is_instance_valid(_cutscene_node):
		_cutscene_node.queue_free()
	Dialogic.paused = true
	if Dialogic.has_subsystem("Text"):
		Dialogic.Text.hide_textbox(true)
	var c: CanvasLayer = preload("res://game/ui/cutscene.gd").new()
	_cutscene_node = c
	get_tree().root.add_child(c)
	# pod oknem dialogu: ta sama warstwa co układ Dialogic, ale wcześniej w drzewie
	var layout = get_tree().get_meta("dialogic_layout_node", null)
	if is_instance_valid(layout) and layout.get_parent() == c.get_parent():
		c.layer = layout.get("layer") if layout.get("layer") != null else 1
		c.get_parent().move_child(c, layout.get_index())
	await c.play(scene_name)
	Dialogic.paused = false


func _go_room(room_id: String) -> void:
	if room_id == Router.current_room_id:
		return
	# Wstrzymaj dialog na czas przejścia, żeby tekst nie leciał w trakcie ściemniania.
	Dialogic.paused = true
	await Router.go_to(room_id)
	Dialogic.paused = false
