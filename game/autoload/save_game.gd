extends Node
## Zapis i wczytanie gry: 6 slotów w user://saves/.
##
## Zapisywać można w swobodnym zwiedzaniu (iCoffin > System > Save Game) i na ekranie przed
## rozprawą (game/ui/trial_prep.gd); po wczytaniu takiego zapisu wraca ten ekran.
## Slot = slot_N.save (stan gry), slot_N_dialogic.tres (zmienne i stan Dialogic),
## slot_N.png (miniatura - kadr sprzed otwarcia iCoffina).
## Pokój może dodać własne dane: get_save_state() -> Dictionary i apply_save_state(d)
## (np. korytarz zapamiętuje, gdzie stoi gracz).

const DIR := "user://saves/"
const SLOTS := 6
const VERSION := 1
const THUMB := Vector2i(384, 216)

## true w trakcie wczytywania (np. sala rozpraw nie puszcza wtedy sceny pokazowej)
var loading := false
var _shot: Image


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)


func _path(slot: int, ext: String) -> String:
	return DIR + "slot_%d%s" % [slot, ext]


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(_path(slot, ".save"))


func any_save() -> bool:
	return latest_slot() >= 0


func latest_slot() -> int:
	var best := -1
	var best_t := -1.0
	for s in range(1, SLOTS + 1):
		var info := slot_info(s)
		if not info.is_empty() and float(info.get("time", 0)) > best_t:
			best_t = float(info.get("time", 0))
			best = s
	return best


## {time, date, chapter, time_of_day, room, room_name} albo {} dla pustego slotu
func slot_info(slot: int) -> Dictionary:
	var data := _read(slot)
	return data.get("info", {})


func thumbnail(slot: int) -> Texture2D:
	var p := _path(slot, ".png")
	if not FileAccess.file_exists(p):
		return null
	var img := Image.load_from_file(p)
	return ImageTexture.create_from_image(img) if img else null


## Kadr gry do miniatury - iCoffin woła to tuż przed pojawieniem się telefonu.
func capture_scene() -> void:
	_shot = get_viewport().get_texture().get_image()


func can_save() -> bool:
	return (Flow.mode == Flow.Mode.FREE or Hud.prep_open() or Hud.dialog_paused_for_menu()) \
			and Router.current_room_id != ""


func save(slot: int) -> bool:
	if not can_save():
		return false
	var scene := get_tree().current_scene
	var info := {
		"time": Time.get_unix_time_from_system(),
		"date": Time.get_datetime_string_from_system(false, true),
		"chapter": Hud.get_chapter(),
		"time_of_day": Hud.get_time_text(),
		"room": Router.current_room_id,
		"room_name": String(scene.get("display_name")) if scene and scene.get("display_name") != null else Router.current_room_id,
	}
	var prep := ""                       # oś czasu z ekranem przed rozprawą
	if Hud.prep_open() and Dialogic.current_timeline:
		prep = Dialogic.current_timeline.resource_path
		info.room_name = "Trial Preparation"
	var music: AudioStream = Hud.current_music()
	# zapis w trakcie rozmowy: po wczytaniu pokoju dialog rusza od tej samej kwestii
	var in_dialog := prep == "" and Flow.mode == Flow.Mode.DIALOG and Dialogic.current_timeline != null
	var data := {
		"version": VERSION,
		"info": info,
		"prep": prep,
		"dialog": in_dialog,
		"game": {
			"examined": GameState.examined.duplicate(),
			"trial_absent": GameState.trial_absent.duplicate(),
			"presents": GameState.presents.duplicate(),
			"coins": GameState.coins,
			"demo": GameState.demo,
			"area_music": Router.area_music.resource_path if Router.area_music else "",
			"looks_toward_coin": GameState.looks_toward_coin,
			"trial_mistakes": GameState.trial_mistakes,
			"trial_hp": GameState.trial_hp,
			"trial_mood": GameState.trial_mood,
			"skills_owned": GameState.skills_owned.duplicate(),
			"skills_set": GameState.skills_set.duplicate(),
			"free_time_left": GameState.free_time_left,
			"free_time_next": GameState.free_time_next,
			"backlog": GameState.backlog.duplicate(),
			"explore_next": Flow.explore_next,
			"explore_vars": Flow.explore_vars,
			"explore_leave": Flow.explore_leave,
			"explore_leave_room": Flow.explore_leave_room,
			"arrive_room": Flow.arrive_room,
			"arrive_next": Flow.arrive_next,
			"chapter": Hud.get_chapter(),
			"time": Hud.get_time_state(),
			"music": music.resource_path if music else "",
		},
		"room_state": scene.call("get_save_state") if scene and scene.has_method("get_save_state") else {},
	}
	var state: DialogicSaveState = Dialogic.get_full_state()
	if prep != "":                       # oś czasu ruszy dopiero po wczytaniu pokoju (load_slot)
		state.timeline = ""
		state.event_index = -1
	if ResourceSaver.save(state, _path(slot, "_dialogic.tres")) != OK:
		return false
	var f := FileAccess.open(_path(slot, ".save"), FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(data)
	f.close()
	var img: Image = _shot if _shot else get_viewport().get_texture().get_image()
	if img:
		img = img.duplicate()
		img.resize(THUMB.x, THUMB.y, Image.INTERPOLATE_BILINEAR)
		img.save_png(_path(slot, ".png"))
	return true


func load_slot(slot: int) -> bool:
	var data := _read(slot)
	if data.is_empty():
		return false
	var state = ResourceLoader.load(_path(slot, "_dialogic.tres"), "", ResourceLoader.CACHE_MODE_IGNORE)
	if not state is DialogicSaveState:
		return false
	loading = true
	Hud.close_all()
	var game: Dictionary = data.get("game", {})
	Flow.mode = Flow.Mode.MENU            # żeby koniec bieżącego dialogu nic nie uruchomił
	Dialogic.end_timeline()
	var in_dialog: bool = data.get("dialog", false) and state.timeline != ""
	var dlg_timeline: String = state.timeline
	var dlg_index: int = state.event_index
	if in_dialog:                         # najpierw same zmienne, dialog dopiero w gotowym pokoju
		state.timeline = ""
		state.event_index = -1
	Dialogic.paused = false
	await Dialogic.load_full_state(state)
	GameState.ensure_vars()
	if in_dialog:
		GameState.set_var("ch1.scena", _scene_part_at(dlg_timeline, dlg_index))
	GameState.examined = game.get("examined", {}).duplicate()
	GameState.trial_absent = game.get("trial_absent", {}).duplicate()
	GameState.presents = game.get("presents", {}).duplicate()
	GameState.coins = int(game.get("coins", 0))
	GameState.demo = bool(game.get("demo", false))
	var am := str(game.get("area_music", ""))
	Router.area_music = load(am) if am != "" and ResourceLoader.exists(am) else null
	GameState.looks_toward_coin = int(game.get("looks_toward_coin", 0))
	GameState.trial_mistakes = int(game.get("trial_mistakes", 0))
	GameState.skills_owned = game.get("skills_owned", {}).duplicate()
	GameState.skills_set = game.get("skills_set", {}).duplicate()
	GameState.trial_mood = str(game.get("trial_mood", "dawn"))
	GameState.trial_hp = int(game.get("trial_hp", GameState.TRIAL_HEART_PIECES))
	GameState.free_time_left = int(game.get("free_time_left", 0))
	GameState.free_time_next = String(game.get("free_time_next", ""))
	GameState.backlog = game.get("backlog", []).duplicate()
	Flow.explore_next = game.get("explore_next", "")
	Flow.explore_vars = game.get("explore_vars", PackedStringArray())
	Flow.explore_leave = game.get("explore_leave", false)
	Flow.explore_leave_room = game.get("explore_leave_room", "")
	Flow.arrive_room = String(game.get("arrive_room", ""))
	Flow.arrive_next = String(game.get("arrive_next", ""))
	# zapisy sprzed zmiany: śniadanie dnia 2 startowało samo po wejściu do creepaterii,
	# teraz wszyscy tam stoją i zaczyna się po kliknięciu kogokolwiek
	if Flow.arrive_next == "ch1_day2_02":
		Flow.arrive_room = ""
		Flow.arrive_next = ""
		GameState.set_var("ch1.d2_sniadanie", true)
	Hud.set_chapter(game.get("chapter", "01"))
	var t: Array = game.get("time", ["day", ""])
	Hud.set_time(t[0], t[1])
	await Router.go_to(data.info.room, true)
	var scene := get_tree().current_scene
	var room_state: Dictionary = data.get("room_state", {})
	if scene and scene.has_method("apply_save_state") and not room_state.is_empty():
		scene.call("apply_save_state", room_state)
	var music_path: String = game.get("music", "")
	if music_path != "" and ResourceLoader.exists(music_path):
		Hud.play_music(load(music_path))
	else:
		Hud.play_music(null, 0.8)          # w chwili zapisu była cisza - nie zostawiaj muzyki z menu
	loading = false
	if in_dialog:
		state.timeline = dlg_timeline
		state.event_index = dlg_index
		var part := _scene_part_at(dlg_timeline, dlg_index)
		await Dialogic.load_full_state(state)   # postacie, tło, okienko i ta sama kwestia
		GameState.ensure_vars()
		GameState.set_var("ch1.scena", part)   # zmienne ze stanu nadpisałyby część sceny
		# ta sama kwestia wraca bez zdarzenia "event_handled": kamera na mówiącego jak w trakcie gry
		await get_tree().process_frame
		var tl := Dialogic.current_timeline
		if tl and Dialogic.current_event_idx >= 0 and Dialogic.current_event_idx < tl.events.size():
			var ev = tl.events[Dialogic.current_event_idx]
			var sc := get_tree().current_scene
			for m in ["_on_dialog_event", "_on_talk_event"]:
				if sc and sc.has_method(m):
					sc.call(m, ev)
	elif data.get("prep", "") == "" or not Flow.resume_trial_prep(data.prep):
		Flow.enter_free()
	return true


## Która część sceny (ch1.scena) trwa w tym miejscu osi czasu: ostatnie "set {ch1.scena}"
## przed kwestią. Także zapisy sprzed rozstawiania postaci w pokojach.
func _scene_part_at(timeline_path: String, index: int) -> String:
	var tl: DialogicTimeline = load(timeline_path) if ResourceLoader.exists(timeline_path) else null
	if tl == null:
		return ""
	tl.process()
	var part := ""
	for i in mini(index + 1, tl.events.size()):
		var ev = tl.events[i]
		if ev is DialogicVariableEvent and str(ev.name) == "ch1.scena":
			part = str(ev.value).trim_prefix("\"").trim_suffix("\"")
	return part


func delete(slot: int) -> void:
	for ext in [".save", "_dialogic.tres", ".png"]:
		if FileAccess.file_exists(_path(slot, ext)):
			DirAccess.remove_absolute(_path(slot, ext))


func _read(slot: int) -> Dictionary:
	var p := _path(slot, ".save")
	if not FileAccess.file_exists(p):
		return {}
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var d = f.get_var()
	return d if d is Dictionary and d.get("version", 0) == VERSION else {}
