extends Node2D
## Grupa postaci w pokoju (dzieci typu RoomNpc). Obsługuje celowanie i „strzał”:
## postać pod celownikiem się podświetla (bez podpisu z imieniem), kliknięcie odpala
## efekt trafienia i rozmowę. Dzieci ułożone od tyłu do przodu: ta narysowana
## najwyżej (bliżej kamery) dostaje kliknięcie pierwsza.

const SHOT_TEXTURE := preload("res://art/ui/crosshair_lock.png")

@export_group("Światło i głębia")
## Kolor światła pokoju mnożony z kolorami postaci.
@export var light_tint := Color(0.88, 0.85, 0.98)
## Przyciemnienie ku stopom (0 = brak).
@export_range(0.0, 1.0) var floor_shade := 0.28
## Kolor „mgły” dla postaci stojących dalej.
@export var haze_color := Color(0.30, 0.26, 0.48)
## Siła mgły dla najdalszego rzędu.
@export_range(0.0, 1.0) var haze := 0.22
## Krycie miękkiego cienia pod stopami.
@export_range(0.0, 1.0) var contact_shadow := 0.8
## Krycie rzuconego cienia sylwetki (0 = bez).
@export_range(0.0, 1.0) var cast_shadow := 0.55
## Długość rzuconego cienia względem wzrostu postaci.
@export_range(0.05, 1.0) var shadow_length := 0.28
## Pozycja X głównego źródła światła w pokoju (np. okno); -1 = środek tła.
@export var light_x := -1.0
## Paralaksa: o ile szybciej od tła przesuwa się najbliższy rząd przy przewijaniu.
@export_range(0.0, 0.5) var parallax := 0.10

var _hovered: RoomNpc
var _busy := false


func _ready() -> void:
	var npcs := _npcs()
	if npcs.is_empty():
		return
	# głębia z pozycji stóp: najwyżej stojący rząd = 0, najniżej = 1
	var y0 := INF
	var y1 := -INF
	for npc in npcs:
		y0 = minf(y0, npc.position.y)
		y1 = maxf(y1, npc.position.y)
	var lx := light_x
	if lx < 0.0:
		var bg := get_parent().get_node_or_null("Background") as Sprite2D
		lx = bg.texture.get_width() * bg.scale.x / 2.0 if bg and bg.texture else 960.0
	for npc in npcs:
		npc.depth = inverse_lerp(y0, y1, npc.position.y) if y1 > y0 else 1.0
		npc.setup_look(self, lx)


func _npcs() -> Array[RoomNpc]:
	var out: Array[RoomNpc] = []
	for c in get_children():
		if c is RoomNpc:
			out.append(c)
	return out


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_hover(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_update_hover(event.position)
		if _hovered and Flow.can_interact() and not _busy:
			get_viewport().set_input_as_handled()
			_shoot(_hovered, event.position)


func _process(_delta: float) -> void:
	_apply_parallax()
	# Widok mógł się przewinąć pod nieruchomym kursorem, a dialog mógł się
	# zacząć lub skończyć: przelicz, w kogo celuje kursor.
	_update_hover(get_viewport().get_mouse_position())


## Bliższe postacie przesuwają się przy przewijaniu trochę szybciej niż tło.
func _apply_parallax() -> void:
	var room := get_parent()
	if parallax <= 0.0 or room.get("_cam") == null:
		return
	var view := get_viewport_rect().size
	var centre: Vector2 = get_canvas_transform().affine_inverse() * (view / 2.0)
	var rel: Vector2 = centre - room.get("_area") / 2.0
	for npc in _npcs():
		var k := parallax * npc.depth
		npc.position = npc.base_position - Vector2(rel.x * k, rel.y * k * 0.35)


func _npc_at(screen_pos: Vector2) -> RoomNpc:
	var world := get_canvas_transform().affine_inverse() * screen_pos
	var kids := get_children()
	for i in range(kids.size() - 1, -1, -1):
		var npc := kids[i] as RoomNpc
		if npc and npc.hit(world):
			return npc
	return null


func _update_hover(screen_pos: Vector2) -> void:
	_set_hovered(_npc_at(screen_pos) if Flow.can_interact() and not _busy else null)


func _set_hovered(npc: RoomNpc) -> void:
	if npc == _hovered:
		return
	if _hovered:
		_hovered.set_hover(false)
	_hovered = npc
	if npc:
		npc.set_hover(true)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	else:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _shoot(npc: RoomNpc, screen_pos: Vector2) -> void:
	Sfx.play("talk")
	_busy = true
	_set_hovered(null)
	# celownik „zaciska się” na postaci
	var mark := Sprite2D.new()
	mark.texture = SHOT_TEXTURE
	mark.z_index = 100
	mark.position = get_canvas_transform().affine_inverse() * screen_pos
	mark.scale = Vector2(2.2, 2.2)
	add_child(mark)
	var tw := mark.create_tween().set_parallel()
	tw.tween_property(mark, "scale", Vector2(0.9, 0.9), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(mark, "rotation", PI / 2, 0.18)
	tw.chain().tween_property(mark, "modulate:a", 0.0, 0.15)
	tw.chain().tween_callback(mark.queue_free)
	# widok płynnie najeżdża na rozmówcę (w pokojach, które się przewijają)
	var room := get_parent()
	if room.has_method("focus_on"):
		room.focus_on(npc.global_position - Vector2(0, npc.get_rect().size.y * npc.scale.y * 0.55))
	await get_tree().create_timer(npc.flash()).timeout
	_busy = false
	npc.talk()
