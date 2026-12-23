extends Node
## Przechodzenie między pokojami. Pokój = scena game/rooms/<id>.tscn.

signal room_changed(room_id: String)

const ROOM_DIR := "res://game/rooms/"

var current_room_id := ""
## pokój, z którego przyszliśmy (korytarze 3D ustawiają gracza przed jego drzwiami)
var previous_room_id := ""
## muzyka na najbliższe wejście do pokoju zamiast jego własnej (sygnał: room <id> <ścieżka muzyki>)
var next_music: AudioStream
## Muzyka obszaru (sygnał "area_music"): gra zamiast własnej muzyki pokoi, dopóki ktoś jej nie wyłączy.
var area_music: AudioStream
var _busy := false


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
	if not room_exists(room_id):
		Hud.toast("Room \"%s\" does not exist yet (%s)" % [room_id, room_path(room_id)])
		return
	_busy = true
	if door and not Hud.in_cutscene():         # np. zjazd trumnami: nikt nie przechodzi przez drzwi
		Sfx.play("door")
	await Hud.fade_out()
	previous_room_id = current_room_id
	get_tree().change_scene_to_file(room_path(room_id))
	# Zmiana sceny jest odroczona do końca klatki.
	await get_tree().process_frame
	await get_tree().process_frame
	current_room_id = room_id
	room_changed.emit(room_id)
	await Hud.fade_in()
	_busy = false


## Wołane przez pokój na starcie: jego własna muzyka albo ta zamówiona w next_music.
func play_room_music(own: AudioStream) -> void:
	var stream := next_music if next_music else (area_music if area_music else own)
	next_music = null
	if stream:
		Hud.play_music(stream)


func go_to_menu() -> void:
	await Hud.fade_out()
	current_room_id = ""
	get_tree().change_scene_to_file("res://game/ui/main_menu.tscn")
	await get_tree().process_frame
	await Hud.fade_in()
