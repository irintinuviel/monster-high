extends Node
## Przechodzenie między pokojami. Pokój = scena game/rooms/<id>.tscn.

signal room_changed(room_id: String)

const ROOM_DIR := "res://game/rooms/"
const POPUP_ROOMS := preload("res://game/data/popup_rooms.gd")

var current_room_id := ""
## pokój, z którego przyszliśmy (korytarze 3D ustawiają gracza przed jego drzwiami)
var previous_room_id := ""
## muzyka na najbliższe wejście do pokoju zamiast jego własnej (sygnał: room <id> <ścieżka muzyki>)
var next_music: AudioStream
var keep_music := false          # pokój zmieniony przez dialog: nie ruszaj tego, co teraz gra
## Muzyka obszaru (sygnał "area_music"): gra zamiast własnej muzyki pokoi, dopóki ktoś jej nie wyłączy.
var area_music: AudioStream
var _busy := false
var _preloaded: Array = []       # trzyma wczytane w tle zasoby, dopóki nowy pokój ich nie weźmie


func room_path(room_id: String) -> String:
	return ROOM_DIR + room_id + ".tscn"


func room_exists(room_id: String) -> bool:
	return ResourceLoader.exists(room_path(room_id))


func is_busy() -> bool:
	return _busy


## force: wczytaj pokój ponownie, nawet gdy już w nim jesteśmy (wczytanie gry).
## door: przejście przez drzwi (tylko wtedy dźwięk drzwi; mapa, fabuła, wczytanie - bez).
func go_to(room_id: String, force := false, door := false) -> void:
	if _busy or (room_id == current_room_id and not force):
		return
	if Flow.leave_handover():                  # wyjście z pokoju zaczyna następną scenę
		return
	if not room_exists(room_id):
		Hud.toast("Room \"%s\" does not exist yet (%s)" % [room_id, room_path(room_id)])
		return
	_busy = true
	if door and not Hud.in_cutscene():         # np. zjazd trumnami: nikt nie przechodzi przez drzwi
		Sfx.play("door")
	# Scena i obrazki pokoju wczytują się w tle już podczas wygaszania ekranu (wcześniej gra
	# zamarzała na czarnym ekranie, a na słabszych komputerach przejście wyraźnie szarpało).
	var paths := _room_resources(room_id)
	for p in paths:
		ResourceLoader.load_threaded_request(p)
	await Hud.fade_out()
	var scene: PackedScene = await _collect(paths)
	previous_room_id = current_room_id
	if scene:
		get_tree().change_scene_to_packed(scene)
	else:
		get_tree().change_scene_to_file(room_path(room_id))
	# Zmiana sceny jest odroczona do końca klatki.
	await get_tree().process_frame
	await get_tree().process_frame
	current_room_id = room_id
	room_changed.emit(room_id)
	_preloaded.clear()
	await Hud.fade_in()
	_busy = false


## Plik sceny pokoju + (dla pokojów-wycinanek) jego tło i wycinki.
func _room_resources(room_id: String) -> Array:
	var paths: Array = [room_path(room_id)]
	var d: Dictionary = POPUP_ROOMS.ROOMS.get(room_id, {})
	if not d.is_empty():
		var files := ["background"]
		for it in d.get("items", []):
			if it.has("file"):
				files.append(it.file)
		for f in files:
			var p: String = d.dir + str(f) + ".png"
			if not paths.has(p) and ResourceLoader.exists(p):
				paths.append(p)
	return paths


## Czeka (kolejne klatki, ekran już czarny), aż wszystko z listy się wczyta; zwraca scenę.
func _collect(paths: Array) -> PackedScene:
	var waiting := paths.duplicate()
	while not waiting.is_empty():
		for p in waiting.duplicate():
			var st := ResourceLoader.load_threaded_get_status(p)
			if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				waiting.erase(p)
		if not waiting.is_empty():
			await get_tree().process_frame
	var scene: PackedScene = null
	for p in paths:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
			var r := ResourceLoader.load_threaded_get(p)
			_preloaded.append(r)
			if p == paths[0]:
				scene = r as PackedScene
	return scene


## Muzyka korytarzy wg pory dnia; w czasie wolnym wszędzie Become Friends.
const MUSIC_CORRIDOR := "res://audio/music/1-12.-Beautiful-Lie.mp3"
const MUSIC_MORNING := "res://audio/music/1-18.-Cool-Morning.mp3"
const MUSIC_EVENING := "res://audio/music/1-05-Beautiful-Death.ogg"
const MUSIC_FREE_TIME := "res://audio/music/1-10.-Become-Friends.mp3"
var in_corridor := false


## Wołane przez pokój na starcie: jego własna muzyka albo ta zamówiona w next_music.
## Korytarz (corridor = true) gra muzykę wg pory dnia zamiast własnej.
func play_room_music(own: AudioStream, corridor := false) -> void:
	in_corridor = corridor
	if keep_music:
		keep_music = false
		next_music = null
		return
	var stream: AudioStream = next_music
	next_music = null
	if stream == null:
		stream = area_music               # muzyka ustawiona przez dialog (area_music)
	if stream == null:
		stream = _rule_music()
	if stream == null:
		stream = own
	if stream:
		Hud.play_music(stream)


## Po scenie w korytarzu (albo zmianie pory / czasu wolnego) wraca muzyka wg zasad.
func refresh_rule_music() -> void:
	var stream := _rule_music()
	if stream:
		Hud.play_music(stream, 1.0)


## Czas wolny: Become Friends wszędzie. Korytarz: rano Cool Morning, wieczorem i w nocy
## Beautiful Death, w dzień Beautiful Lie. Pokój poza czasem wolnym: null (jego własna).
func _rule_music() -> AudioStream:
	if area_music:
		return null                       # dialog ustawił muzykę zwiedzania: zostaje
	if GameState.free_time_left > 0:
		return load(MUSIC_FREE_TIME)
	if not in_corridor:
		return null
	match str(Hud.get_time_state()[0]):
		"morning":
			return load(MUSIC_MORNING)
		"evening", "night":
			return load(MUSIC_EVENING)
	return load(MUSIC_CORRIDOR)


func go_to_menu() -> void:
	await Hud.fade_out()
	current_room_id = ""
	get_tree().change_scene_to_file("res://game/ui/main_menu.tscn")
	await get_tree().process_frame
	await Hud.fade_in()
