extends Node
## Przechodzenie między pokojami. Pokój = scena game/rooms/<id>.tscn.

signal room_changed(room_id: String)

const ROOM_DIR := "res://game/rooms/"

var current_room_id := ""
var _busy := false


func room_path(room_id: String) -> String:
	return ROOM_DIR + room_id + ".tscn"


func room_exists(room_id: String) -> bool:
	return ResourceLoader.exists(room_path(room_id))


func go_to(room_id: String) -> void:
	if _busy or room_id == current_room_id:
		return
	if not room_exists(room_id):
		Hud.toast("Room \"%s\" does not exist yet (%s)" % [room_id, room_path(room_id)])
		return
	_busy = true
	await Hud.fade_out()
	get_tree().change_scene_to_file(room_path(room_id))
	# Zmiana sceny jest odroczona do końca klatki.
	await get_tree().process_frame
	await get_tree().process_frame
	current_room_id = room_id
	room_changed.emit(room_id)
	await Hud.fade_in()
	_busy = false


func go_to_menu() -> void:
	await Hud.fade_out()
	current_room_id = ""
	get_tree().change_scene_to_file("res://game/ui/main_menu.tscn")
	await get_tree().process_frame
	await Hud.fade_in()
