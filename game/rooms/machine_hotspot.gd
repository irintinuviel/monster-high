extends Hotspot
## Hotspot automatu z prezentami: zamiast osi czasu otwiera ekran losowania.


func activate() -> void:
	_on_exit()
	GameState.examined["%s/%s" % [Router.current_room_id, name]] = true
	Sfx.play_item_click()
	Hud.open_present_machine()
