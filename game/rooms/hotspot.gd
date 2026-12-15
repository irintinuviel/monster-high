@tool
class_name Hotspot
extends Area2D
## Klikalny obszar w pokoju. Kształt rysujesz jako CollisionPolygon2D
## (dziecko tego węzła) dokładnie na obiekcie namalowanym w tle.
## Po najechaniu kursorem obrys się podświetla i pojawia się nazwa.

## Nazwa pokazywana po najechaniu kursorem.
@export var label := ""
## Oś czasu po kliknięciu (nazwa, np. "ch1_pool_puddle", albo ścieżka .dtl).
@export var timeline := ""
## Oś czasu przy kolejnych kliknięciach (puste = ta sama co wyżej).
@export var timeline_repeat := ""
## Jeśli ustawione, hotspot jest wyjściem do innego pokoju (room_id).
@export var target_room := ""
## Warunek widoczności, np. "ch1.zbrodnia" albo "!ch1.drzwi_otwarte".
@export var show_if := ""

var _hover := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	input_pickable = true
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)
	refresh_state(false)


func refresh_state(_animated: bool) -> void:
	visible = GameState.check(show_if)
	input_pickable = visible
	if not visible:
		_on_exit()


func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Flow.can_interact():
			activate()
			get_viewport().set_input_as_handled()


func activate() -> void:
	_on_exit()
	if target_room != "":
		Router.go_to(target_room)
		return
	var key := "%s/%s" % [Router.current_room_id, name]
	var t := timeline
	if GameState.examined.has(key) and timeline_repeat != "":
		t = timeline_repeat
	GameState.first_look(key, t != "")
	if t != "":
		Sfx.play("examine")
		Flow.play(t)


func _on_enter() -> void:
	if not Flow.can_interact():
		return
	_hover = true
	Hud.show_tooltip(label if target_room == "" else "→ " + label)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	queue_redraw()


func _on_exit() -> void:
	if not _hover:
		return
	_hover = false
	Hud.hide_tooltip()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	queue_redraw()


func _draw() -> void:
	if not _hover and not Engine.is_editor_hint():
		return
	var color := Color(1, 1, 1, 0.95) if not Engine.is_editor_hint() else Color(0.3, 1, 0.6, 0.8)
	for child in get_children():
		if child is CollisionPolygon2D and child.polygon.size() > 2:
			var pts: PackedVector2Array = child.transform * child.polygon
			pts.append(pts[0])
			draw_polyline(pts, color, 5.0, true)
			if not Engine.is_editor_hint():
				draw_colored_polygon(child.transform * child.polygon, Color(1, 1, 1, 0.12))
