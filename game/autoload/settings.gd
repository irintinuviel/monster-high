extends Node
## Ustawienia gracza (menu główne > Options). Zapisywane w user://settings.cfg.
##
## Głośność to suwak 0..1 względem poziomu z default_bus_layout.tres
## (1 = poziom ustawiony w projekcie, 0 = cisza).

const PATH := "user://settings.cfg"
const BUSES := {"master": "Master", "music": "Music", "sfx": "SFX", "voice": "Voice"}
## [nazwa, mnożnik opóźnienia liter w Dialogic] - 0 = tekst od razu
const TEXT_SPEEDS := [["Slow", 1.8], ["Normal", 1.0], ["Fast", 0.45], ["Instant", 0.0]]

var volume := {"master": 1.0, "music": 1.0, "sfx": 1.0, "voice": 1.0}
var text_speed := 1
var fullscreen := false
var _base_db := {}


func _ready() -> void:
	for k in BUSES:
		var idx := AudioServer.get_bus_index(BUSES[k])
		_base_db[k] = AudioServer.get_bus_volume_db(idx) if idx >= 0 else 0.0
	_load()
	apply_all()


func apply_all() -> void:
	for k in BUSES:
		_apply_volume(k)
	_apply_text_speed()
	_apply_fullscreen()


func set_volume(key: String, value: float) -> void:
	volume[key] = clampf(value, 0.0, 1.0)
	_apply_volume(key)
	save()


func set_text_speed(index: int) -> void:
	text_speed = posmod(index, TEXT_SPEEDS.size())
	_apply_text_speed()
	save()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_fullscreen()
	save()


func text_speed_name() -> String:
	return TEXT_SPEEDS[text_speed][0]


func _apply_volume(key: String) -> void:
	var idx := AudioServer.get_bus_index(BUSES[key])
	if idx < 0:
		return
	var v: float = volume[key]
	AudioServer.set_bus_volume_db(idx, _base_db[key] + linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(idx, v <= 0.001)


func _apply_text_speed() -> void:
	if Dialogic.has_subsystem("Settings"):
		Dialogic.Settings.text_speed = TEXT_SPEEDS[text_speed][1]


func _apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want and (fullscreen or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(want)


func save() -> void:
	var cf := ConfigFile.new()
	for k in volume:
		cf.set_value("audio", k, volume[k])
	cf.set_value("text", "speed", text_speed)
	cf.set_value("display", "fullscreen", fullscreen)
	cf.save(PATH)


func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	for k in volume:
		volume[k] = float(cf.get_value("audio", k, 1.0))
	text_speed = int(cf.get_value("text", "speed", 1))
	fullscreen = bool(cf.get_value("display", "fullscreen", false))
