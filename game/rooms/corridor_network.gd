extends "res://game/rooms/corridor.gd"
## Parter jako jedna przestrzeń: korytarz zachodni, północny, wschodni i południowy
## połączone otwartymi przejściami - chodzi się między nimi bez wczytywania.
##
## Pliki hall_west / hall_north / hall_east / hall_south.tscn to ta sama przestrzeń;
## ich room_id mówi tylko, w którym korytarzu zacząć, gdy nie wiadomo, którymi drzwiami
## gracz wraca. Gdy gracz przechodzi z korytarza do korytarza, zmieniają się nazwa
## na HUD-zie, display_name (zapis gry) i Router.current_room_id (mapa, zapis).
##
## Układ (jak na mapie art/maps/floor_1.png, widok z góry, północ = -Z):
##   zachodni idzie na północ od holu i wchodzi z boku w północny,
##   północny idzie na wschód od toalet, na jego końcu skręca wschodni (na południe),
##   na końcu wschodniego skręca południowy (na wschód, do sklepu).
## Każdy korytarz to fragment corridor.gd (segment_mode); drzwi i dekoracje jak dawniej,
## a w miejscach połączeń są otwory {"style": "opening"} i otwarte końce.

const CORRIDOR := preload("res://game/rooms/corridor.gd")
const W := 7.0                   # szerokość korytarza (jak w corridor.gd)
const GAP := W + 0.8             # otwór = wnętrze + grubość ścian dochodzącego korytarza

const L_WEST := 38.0
const L_NORTH := 30.0
const L_EAST := 38.0
const L_SOUTH := 16.0
const NORTH_JOIN := 8.0          # zachodni wchodzi w północny tyle metrów od toalet

## yaw: obrót fragmentu (0 = idzie na północ, -90 = na wschód, 180 = na południe)
static func segments() -> Array:
	var zn := -L_WEST - W / 2.0                       # oś północnego
	var xe := -NORTH_JOIN + L_NORTH - W / 2.0         # oś wschodniego
	var zs := -L_WEST + L_EAST - W / 2.0              # oś południowego
	return [
		{"id": "hall_west", "name": "West Hallway", "length": L_WEST, "yaw": 0.0,
			"pos": Vector3(0, 0, 0), "open_end": true,
			"doors": [
				{"label": "Entrance Hall", "side": "back", "z": 0.0, "target": "entrance"},
				{"label": "Library", "side": "left", "z": -2.6, "target": "library"},
				{"label": "Stairs to 2F", "side": "left", "z": -6.2, "target": "hall_2f", "style": "passage", "stairs": "up"},
				{"label": "Dorms", "side": "left", "z": -11.0, "target": "dorms", "style": "dorms", "width": 3.2},
				{"label": "History Class", "side": "right", "z": -11.0, "target": "projector_room"},
				{"label": "Creepateria", "side": "right", "z": -30.0, "target": "creepateria", "style": "grand", "width": 3.2,
					"header": "res://art/rooms_3d/creepateria/sign.png"},
			],
			"decorations": [{"type": "trophies", "side": "right", "z": -20.0}, {"type": "fountain", "side": "left", "z": -22.0}]},
		{"id": "hall_north", "name": "North Hallway", "length": L_NORTH, "yaw": -90.0,
			"pos": Vector3(-NORTH_JOIN, 0, zn),
			"doors": [
				{"label": "Toilets", "side": "back", "z": 0.0, "target": "toilets", "style": "plain",
					"sign": "res://art/ui/toilet_signs/siren.png"},
				# toaleta chłopców: tylko drzwi, nie da się wejść
				{"label": "Boys' Toilets", "side": "end", "z": 0.0, "target": "boys_toilets", "style": "plain",
					"sign": "res://art/ui/toilet_signs/triton.png", "locked_timeline": "door_boys_toilets"},
				{"side": "right", "z": -NORTH_JOIN, "style": "opening", "width": GAP},
				{"label": "Casketball Court", "side": "left", "z": -15.0, "target": "casketball_court"},
				{"label": "Locker Room", "side": "left", "z": -21.5, "target": "locker_room"},
				{"side": "right", "z": -L_NORTH + W / 2.0, "style": "opening", "width": GAP},
			],
			"decorations": [{"type": "trophies", "side": "right", "z": -16.5}]},
		{"id": "hall_east", "name": "East Hallway", "length": L_EAST, "yaw": 180.0,
			"pos": Vector3(xe, 0, zn + W / 2.0), "open_back": true,
			"doors": [
				{"label": "Catacombs", "side": "left", "z": -24.0, "target": "catacombs", "style": "crypt", "width": 3.4},
				{"label": "History Class", "side": "right", "z": -27.0, "target": "projector_room"},
				{"side": "left", "z": -L_EAST + W / 2.0, "style": "opening", "width": GAP},
			],
			"decorations": [{"type": "fountain", "side": "left", "z": -10.0}, {"type": "trophies", "side": "right", "z": -13.0}]},
		{"id": "hall_south", "name": "South Hallway", "length": L_SOUTH, "yaw": -90.0,
			"pos": Vector3(xe + W / 2.0, 0, zs), "open_back": true,
			"doors": [
				{"label": "Entrance Hall", "side": "right", "z": -3.0, "target": "entrance"},
				{"label": "Auditorium", "side": "left", "z": -10.5, "target": "aula"},
				{"label": "Biteology", "side": "right", "z": -10.5, "target": "biteology"},
				{"label": "School Shop", "side": "end", "z": 0.0, "target": "school_shop", "double": false},
			],
			"decorations": []},
	]

## Układ korytarzy tego piętra (corridor_network_2f.gd podaje własny).
func _layout() -> Array:
	return segments()


## którymi drzwiami gracz ostatnio wyszedł: {"room": dokąd, "seg": z którego korytarza}
static var _last_exit := {}

var _segs: Array[Node3D] = []
var _cur: Node3D


## Ławki na pustych kawałkach ścian (parter tak, 2. piętro nie - corridor_network_2f.gd).
func _init() -> void:
	benches = true


func _ready() -> void:
	CorridorProps.water_materials.clear()
	for s in _layout():
		var c: Node3D = CORRIDOR.new()
		c.name = s.id
		c.segment_mode = true
		c.room_id = s.id
		c.display_name = s.name
		c.length = s.length
		c.width = W
		c.open_back = s.get("open_back", false)
		c.open_end = s.get("open_end", false)
		c.locked_timeline = locked_timeline
		c.benches = benches
		if floor_texture:
			c.floor_texture = floor_texture
			c.floor_shiny = floor_shiny
		var ds: Array[Dictionary] = []
		ds.assign(s.doors)
		c.doors = ds
		var dec: Array[Dictionary] = []
		dec.assign(s.decorations)
		c.decorations = dec
		var cast: Array[Dictionary] = []
		cast.assign(STORY_CAST.CAST.get(s.id, []))
		c.npcs = cast
		c.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(s.yaw)), s.pos)
		add_child(c)
		_segs.append(c)
	Router.play_room_music(music, true)
	_build_environment()
	_build_player()
	_build_ui()
	_update_segment(true)
	_bake_static()


func _process(delta: float) -> void:
	super(delta)
	_update_segment()


## Korytarz, w którym stoi punkt (albo null).
func _segment_at(p: Vector3) -> Node3D:
	for c in _segs:
		var l: Vector3 = c.to_local(p)
		if absf(l.x) <= W / 2.0 + 0.1 and l.z <= 0.1 and l.z >= -float(c.length) - 0.1:
			return c
	return null


func _segment(id: String) -> Node3D:
	for c in _segs:
		if c.room_id == id:
			return c
	return _segs[0]


func _update_segment(force := false) -> void:
	var c := _segment_at(_player.global_position)
	if c and (c != _cur or force):
		_cur = c
		display_name = c.display_name
		Hud.set_room_name(c.display_name)
	# Router ustawia current_room_id na id pliku sceny po jej wczytaniu - poprawiamy na korytarz,
	# w którym gracz naprawdę stoi (mapa i zapis gry)
	if _cur and not Router._busy and Router.current_room_id != _cur.room_id:
		Router.current_room_id = _cur.room_id


func _shoot(door: Door3D) -> void:
	var seg := door.get_parent()
	_last_exit = {"room": door.data.get("target", ""), "seg": seg.get("room_id")}
	await super(door)


## Gracz staje przed drzwiami pokoju, z którego wyszedł. Gdy kilka drzwi prowadzi
## do tego pokoju (hol, sala historii), wybiera te, którymi wychodził, a potem te
## w korytarzu z room_id tej sceny.
func _place_at_previous_door() -> void:
	var prev := Router.previous_room_id
	var best: Node3D = null
	var best_door := {}
	var best_score := -1
	for c in _segs:
		for d in c.doors:
			if d.get("style", "") == "opening" or prev == "" or d.get("target", "") != prev:
				continue
			var score := 0
			if _last_exit.get("room", "") == prev and _last_exit.get("seg", "") == c.room_id:
				score = 2
			elif c.room_id == room_id:
				score = 1
			if score > best_score:
				best_score = score
				best = c
				best_door = d
	if best == null:
		_place_in(_segment(room_id), Vector3(0, 0, -1.8), 0.0)
		return
	var xf: Transform3D = best._door_transform(best_door)
	var pos := xf.origin + xf.basis.z * 1.8
	pos.x = clampf(pos.x, -W / 2 + 1.0, W / 2 - 1.0)
	pos.z = clampf(pos.z, -float(best.length) + 1.2, -1.2)
	_place_in(best, pos, 0.0 if pos.z > -float(best.length) / 2.0 else PI)


## local: pozycja w układzie korytarza c, yaw: 0 = twarzą w głąb korytarza.
func map_position() -> Dictionary:
	var c := _segment_at(_player.global_position) if _player else null
	return _map_pos_in(c if c else _cur) if (c or _cur) else {}


func _place_in(c: Node3D, local: Vector3, yaw: float) -> void:
	local.y = 0.0
	_player.global_position = c.to_global(local)
	_player.rotation.y = c.rotation.y + yaw


func apply_save_state(d: Dictionary) -> void:
	super(d)
	if _segment_at(_player.global_position) == null:      # zapis sprzed połączenia korytarzy
		_place_in(_segment(room_id), Vector3(0, 0, -1.8), 0.0)
	_update_segment(true)
