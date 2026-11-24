@tool
class_name MapButton
extends Button
## Niewidzialny przycisk położony na pokoju na mapie piętra.
## Ustaw room_id = nazwa pliku sceny pokoju (game/rooms/<room_id>.tscn).
## Przesuwaj i zmieniaj rozmiar w edytorze, żeby pokrywał pokój na obrazku.

@export var room_id := "":
	set(v):
		room_id = v
		tooltip_text = v
		queue_redraw()


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	if not Engine.is_editor_hint():
		pressed.connect(_on_pressed)


func refresh() -> void:
	disabled = not Router.room_exists(room_id)
	queue_redraw()


func _on_pressed() -> void:
	Hud.toggle_map()
	Router.go_to(room_id)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if Engine.is_editor_hint():
		# W edytorze widać ramki i nazwy, żeby łatwo je ustawiać.
		draw_rect(r, Color(1, 0.85, 0.3, 0.9), false, 3.0)
		draw_string(get_theme_default_font(), Vector2(6, 22), room_id, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.85, 0.3))
		return
	if disabled:
		return
	if is_hovered():
		draw_rect(r, Color(1, 1, 1, 0.25), true)
		draw_rect(r, Color.WHITE, false, 5.0)
	if room_id == Router.current_room_id:
		draw_circle(Vector2(size.x - 18, 18), 10, Color("#ffd166"))
