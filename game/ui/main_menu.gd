extends Control
## Menu główne.


func _ready() -> void:
	Flow.mode = Flow.Mode.MENU
	Hud.set_room_name("")
	Hud.set_frame_visible(false)
	Hud.set_free_roam(false)
	$Box/NewGame.pressed.connect(_on_new_game)
	$Box/Quit.pressed.connect(get_tree().quit)


func _on_new_game() -> void:
	$Box/NewGame.disabled = true
	Flow.new_game()
