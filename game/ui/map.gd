extends Control
## Mapa szkoły z zakładkami pięter. Każde piętro to węzeł Floor* z obrazkiem
## i przyciskami MapButton. Pokoje bez gotowej sceny są nieaktywne.

@onready var _floors: Array[Control] = [$Floor1, $Floor2, $FloorB]


func _ready() -> void:
	$Tabs/Parter.pressed.connect(show_floor.bind(0))
	$Tabs/Pietro2.pressed.connect(show_floor.bind(1))
	$Tabs/Katakumby.pressed.connect(show_floor.bind(2))
	$Close.pressed.connect(Hud.toggle_map)
	show_floor(0)


func refresh() -> void:
	for f in _floors:
		for b in f.get_children():
			if b is MapButton:
				b.refresh()
	# Otwórz mapę na piętrze, na którym jest gracz.
	for i in _floors.size():
		for b in _floors[i].get_children():
			if b is MapButton and b.room_id == Router.current_room_id:
				show_floor(i)
				return


func show_floor(index: int) -> void:
	for i in _floors.size():
		_floors[i].visible = i == index
