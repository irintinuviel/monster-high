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
## Pokaż oglądany przedmiot w okienku w prawym górnym rogu (śledztwo, jak w Danganronpie).
@export var frame := false
## Obrazek do okienka; puste = wycinek tła pokoju wokół kształtu hotspotu.
@export var frame_image: Texture2D

var _hover := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	input_pickable = true
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)
	Hud.scan_changed.connect(func(_on): queue_redraw())
	refresh_state(false)


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint() and Hud.scan_mode and visible:
		queue_redraw()                       # pulsowanie podświetlenia w trybie skanowania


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
		if await Flow.ask_leave():            # drzwi pytają, tak jak R
			Router.go_to(target_room, false, true)
		return
	var key := "%s/%s" % [Router.current_room_id, name]
	var t := timeline
	if GameState.examined.has(key) and timeline_repeat != "":
		t = timeline_repeat
	GameState.first_look(key, t != "")
	if t == "":
		Sfx.play("examine_empty")       # nic do powiedzenia: osobny dźwięk
	if t != "":
		Sfx.play_item_click()
		if frame:
			Hud.show_item(frame_image if frame_image else _crop_background())
		Flow.play(t)


## Wycinek tła pokoju (16:9) wokół kształtu hotspotu - obrazek do okienka z przedmiotem.
func _crop_background() -> Texture2D:
	var room := get_tree().current_scene
	var bg := room.get_node_or_null("Background") as Sprite2D if room else null
	var shape: CollisionPolygon2D = null
	for ch in get_children():
		if ch is CollisionPolygon2D:
			shape = ch
	if bg == null or bg.texture == null or shape == null or shape.polygon.is_empty():
		return null
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in shape.polygon:
		var q := bg.to_local(shape.to_global(p))      # piksele obrazka tła
		lo = lo.min(q)
		hi = hi.max(q)
	var img := bg.texture.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	var c := (lo + hi) / 2.0
	var size := (hi - lo) * 1.5
	size = Vector2(maxf(size.x, size.y * 16.0 / 9.0), maxf(size.y, size.x * 9.0 / 16.0))
	size = size.max(Vector2(320, 180)).min(Vector2(img.get_width(), img.get_height()))
	var pos := (c - size / 2.0).clamp(Vector2.ZERO, Vector2(img.get_width(), img.get_height()) - size)
	return ImageTexture.create_from_image(img.get_region(Rect2i(pos, size)))


## Środek kształtu (w układzie hotspotu) - tu stoi znacznik trybu skanowania.
func scan_center() -> Vector2:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for child in get_children():
		if child is CollisionPolygon2D:
			for p in child.transform * child.polygon:
				lo = lo.min(p)
				hi = hi.max(p)
	return (lo + hi) / 2.0 if lo.x < INF else Vector2.ZERO


func _on_enter() -> void:
	if not Flow.can_interact():
		return
	_hover = true
	Hud.show_tooltip(label)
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
	# po najechaniu nic się nie podświetla (tylko pasek z nazwą);
	# w trybie skanowania na środku rzeczy jest znacznik
	if not Engine.is_editor_hint():
		if Hud.scan_mode and Flow.can_interact():
			# znacznik w stałej wielkości na ekranie, niezależnie od powiększenia pokoju
			var zoom := get_global_transform_with_canvas().get_scale().x
			draw_set_transform(scan_center(), 0.0, Vector2.ONE / maxf(zoom, 0.01))
			Hud.draw_scan_marker(self, Vector2.ZERO, (get_global_transform_with_canvas() * scan_center()).x)
		return
	var color := Color(0.3, 1, 0.6, 0.8)
	for child in get_children():
		if child is CollisionPolygon2D and child.polygon.size() > 2:
			var pts: PackedVector2Array = child.transform * child.polygon
			pts.append(pts[0])
			draw_polyline(pts, color, 5.0, true)
