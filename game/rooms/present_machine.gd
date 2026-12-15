extends Node2D
## Automat z prezentami w sklepie (school_shop.tscn): błysk na szklanej kuli.
## Kliknięcie obsługuje hotspot "Machine" (machine_hotspot.gd), który otwiera
## ekran losowania game/ui/present_machine.gd.

const GLINT := preload("res://game/rooms/machine_glint.gdshader")
## Szklana kula w pikselach pokoju.
const GLOBE := Rect2(2055, 551, 446, 349)


func _ready() -> void:
	var r := ColorRect.new()
	r.position = GLOBE.position
	r.size = GLOBE.size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = GLINT
	r.material = m
	add_child(r)
