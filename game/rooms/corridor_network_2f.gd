extends "res://game/rooms/corridor_network.gd"
## Drugie piętro: ten sam kształt co parter (corridor_network.gd) - korytarz zachodni,
## północny, wschodni i południowy, jedna przestrzeń bez wczytywania.
## Schody na parter stoją dokładnie nad schodami z parteru (korytarz zachodni),
## schody na strych w korytarzu południowym.
##
## Pliki hall_2f / hall_2f_north / hall_2f_east / hall_2f_south.tscn to ta sama przestrzeń;
## ich room_id mówi tylko, w którym korytarzu zacząć.


func _init() -> void:
	benches = false
	# jasnoróżowa posadzka (art/corridor/floor_tiles_pink.png - przebarwione floor_tiles.png)
	floor_texture = load("res://art/corridor/floor_tiles_pink.png")
	floor_shiny = true


func _layout() -> Array:
	var zn := -L_WEST - W / 2.0
	var xe := -NORTH_JOIN + L_NORTH - W / 2.0
	var zs := -L_WEST + L_EAST - W / 2.0
	return [
		{"id": "hall_2f", "name": "2F West Hallway", "length": L_WEST, "yaw": 0.0,
			"pos": Vector3(0, 0, 0), "open_end": true,
			"doors": [
				{"label": "Stairs to 1F", "side": "left", "z": -6.2, "target": "hall_west", "style": "passage", "stairs": "down"},
				{"label": "Dead Languages", "side": "right", "z": -9.0, "target": "dead_languages"},
				{"label": "Clawculus", "side": "left", "z": -16.5, "target": "clawculus"},
				{"label": "Greenhouse", "side": "right", "z": -27.0, "target": "greenhouse", "double": true},
				{"label": "Art Class", "side": "left", "z": -28.0, "target": "art_class"},
			],
			"decorations": [{"type": "trophies", "side": "right", "z": -18.0}]},
		{"id": "hall_2f_north", "name": "2F North Hallway", "length": L_NORTH, "yaw": -90.0,
			"pos": Vector3(-NORTH_JOIN, 0, zn),
			"doors": [
				{"side": "right", "z": -NORTH_JOIN, "style": "opening", "width": GAP},
				{"label": "Recreation Room", "side": "left", "z": -9.0, "target": "recreation_room"},
				{"label": "Teachers' Lounge", "side": "left", "z": -20.0, "target": "teachers_lounge"},
				{"side": "right", "z": -L_NORTH + W / 2.0, "style": "opening", "width": GAP},
			],
			"decorations": [{"type": "fountain", "side": "right", "z": -17.0}]},
		{"id": "hall_2f_east", "name": "2F East Hallway", "length": L_EAST, "yaw": 180.0,
			"pos": Vector3(xe, 0, zn + W / 2.0), "open_back": true,
			"doors": [
				{"label": "Egyptology", "side": "left", "z": -9.0, "target": "egyptology"},
				{"label": "Mad Science", "side": "left", "z": -21.0, "target": "mad_science"},
				{"side": "left", "z": -L_EAST + W / 2.0, "style": "opening", "width": GAP},
			],
			"decorations": [{"type": "trophies", "side": "right", "z": -15.0}]},
		{"id": "hall_2f_south", "name": "2F South Hallway", "length": L_SOUTH, "yaw": -90.0,
			"pos": Vector3(xe + W / 2.0, 0, zs), "open_back": true,
			"doors": [
				{"label": "Stairs to Attic", "side": "left", "z": -6.0, "target": "attic", "style": "passage", "stairs": "up"},
				{"label": "Infirmary", "side": "right", "z": -8.0, "target": "infirmary"},
				{"label": "Headmistress' Office", "side": "end", "z": 0.0, "target": "headmistress_office", "double": true},
			],
			"decorations": []},
	]
