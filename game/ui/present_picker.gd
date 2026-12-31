extends Control
## Wybór prezentu dla ucznia w czasie Free Time (game/data/gifts.gd).
## Otwiera pełnoekranowe menu Presents z iCoffina (game/ui/presents.gd) w trybie wręczania.
## pick(imię) zwraca id prezentu albo CANCEL (Esc / prawy przycisk = rezygnacja z prezentu).

const SHEET := preload("res://game/ui/presents.gd")
const CANCEL := "#cancel"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()


func pick(who: String) -> String:
	# własna warstwa nad całym HUD (ramka rozdziału, muzyka): menu jak w iCoffinie, na całym ekranie
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color("#130a1c")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(bg)
	var sheet: Control = SHEET.new()
	layer.add_child(sheet)
	show()
	var id: String = await sheet.pick(who, CANCEL)
	var tw := create_tween()
	tw.tween_property(sheet, "modulate:a", 0.0, 0.15)
	tw.parallel().tween_property(bg, "modulate:a", 0.0, 0.15)
	await tw.finished
	hide()
	layer.queue_free()
	return id
