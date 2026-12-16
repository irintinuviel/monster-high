extends Node
## Efekty dźwiękowe. Każdy efekt ma nazwę („slot”), np. "door" albo "trial_shake".
## Który plik gra pod daną nazwą, ustawiasz w przeglądarce dźwięków:
##     game/tools/sfx_browser.tscn  (w edytorze: otwórz scenę i F6, w grze: F9)
## Przypisania są w audio/sfx/sfx_map.json, pliki w audio/sfx_library/.
## Nieprzypisany slot po prostu milczy, więc wywołania mogą stać w kodzie zawczasu.
##
## Z kodu:            Sfx.play("door")
## Z osi czasu:       [signal arg="sfx door"]

const MAP_PATH := "res://audio/sfx/sfx_map.json"
const LIBRARY := "res://audio/sfx_library/"

## Sloty, które gra sama odtwarza (nazwa -> kiedy). Własne nazwy też działają.
const SLOTS := {
	"ui_click": "button pressed / iCoffin app opened",
	"ui_move": "moving the selection in the iCoffin",
	"ui_back": "going back / closing a menu",
	"icoffin_open": "iCoffin slides in",
	"map_open": "map opened",
	"evidence_open": "Truth Bullets opened",
	"toast": "short on-screen notice",
	"chapter_card": "chapter title card",
	"free_time": "FREE TIME banner",
	"friendship_up": "friendship fragment obtained",
	"whos_left": "WHO'S LEFT? screen appears",
	"whos_left_mark": "WHO'S LEFT?: a student's silhouette flashes red",
	"whos_left_cross": "WHO'S LEFT?: the student is crossed out",
	"report_card_updated": "friendship fragment: 'Report Card updated' appears",
	"character_intro": "character introduction card (own version: character_intro_<Name>)",
	"door": "walking into another room",
	"door_locked": "trying a locked door",
	"examine": "clicking a hotspot to examine it",
	"machine_coin": "present machine: coin drops into the slot",
	"machine_crank": "present machine: turning the crank (capsules rattle)",
	"machine_drop": "present machine: capsule falls out and bounces",
	"machine_open": "present machine: capsule pops open",
	"present_get": "present machine: you got a present",
	"trial_shake": "trial: camera shake (Objection! / Hold it!)",
	"trial_focus": "trial: camera swings to a speaker",
	"trial_spin": "trial: full camera spin around the court",
	"debate_shoot": "nonstop debate: firing a Truth Bullet",
	"debate_focus": "nonstop debate: Concentration starts (time slows down)",
	"debate_load": "nonstop debate: a Truth Bullet loads into the cylinder (start of the debate)",
	"debate_fast": "nonstop debate: fast-forward starts",
	"debate_timeout": "nonstop debate: time ran out",
	"debate_bullet_switch": "nonstop debate: switching to another Truth Bullet",
	"debate_break": "nonstop debate: the right weak spot shatters",
	"debate_counter": "nonstop debate: NO, THAT'S WRONG! cut-in",
	"debate_agree": "nonstop debate: I AGREE! cut-in",
	"debate_wrong_hit": "nonstop debate: bullet hits a decoy / wrong bullet",
	"heart_lose": "trial: Frankie loses a piece of her stitched heart",
	# --- efekty dialogowe w stylu Danganronpy (w osi czasu: [signal=sfx <slot>] w tekście) ---
	"dlg_word": "dialog: yellow keyword appears in the text",
	"dlg_shock": "dialog: big shock sting (!!)",
	"dlg_surprise": "dialog: small surprise (!)",
	"dlg_realize": "dialog: realization / idea (lightbulb)",
	"dlg_question": "dialog: confusion (?)",
	"dlg_angry": "dialog: anger outburst",
	"dlg_nervous": "dialog: nervous sweat drop",
	"dlg_sad": "dialog: sad, sorrowful sting",
	"dlg_dread": "dialog: ominous low hit (despair)",
	"dlg_laugh": "dialog: Monstromi's laugh",
	"dlg_impact": "dialog: hit / punch / heavy thud",
	"dlg_jump": "dialog: character jumps or pops up",
	"screen_shake": "screen shakes (signal: shake)",
	"screen_flash": "white flash (signal: flash)",
	"blackout": "losing consciousness / short circuit",
	"announce_chime": "school announcement ding-dong",
	"monitor_on": "monitor switches on",
	"monitor_off": "monitor switches off",
	"monstromi_appear": "Monstromi pops in",
	"monstromi_leave": "Monstromi disappears",
	"fire": "fire bursts out",
	"heartbeat": "heartbeat",
	"wind": "cold draft / wind",
	"page_flip": "page turning",
	"wood_knock": "knocking on wooden boards",
}

var map := {}                  # slot -> nazwa pliku w LIBRARY
var _cache := {}
var _players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_players.append(p)
	reload()


func reload() -> void:
	map.clear()
	_cache.clear()
	if FileAccess.file_exists(MAP_PATH):
		var data = JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH))
		if data is Dictionary:
			map = data


func save_map() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MAP_PATH.get_base_dir()))
	var keys := map.keys()
	keys.sort()
	var sorted := {}
	for k in keys:
		sorted[k] = map[k]
	var f := FileAccess.open(MAP_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(sorted, "\t"))
	f.close()
	_cache.clear()


func stream_for(slot: String) -> AudioStream:
	if _cache.has(slot):
		return _cache[slot]
	var stream: AudioStream = null
	if map.has(slot):
		stream = load_file(map[slot])
	_cache[slot] = stream
	return stream


func load_file(file: String) -> AudioStream:
	var path := LIBRARY + file
	if ResourceLoader.exists(path):
		return load(path)
	# plik dodany po ostatnim imporcie: wczytaj go bezpośrednio
	if FileAccess.file_exists(path):
		return AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(path))
	return null


## Odtwórz slot. pitch_jitter lekko zmienia wysokość, żeby powtarzane kliknięcia nie męczyły.
## Zwraca odtwarzacz (albo null, gdy slot milczy), np. dla fade_out().
func play(slot: String, volume_db := 0.0, pitch_jitter := 0.0) -> AudioStreamPlayer:
	return play_stream(stream_for(slot), volume_db, pitch_jitter)


func play_stream(stream: AudioStream, volume_db := 0.0, pitch_jitter := 0.0) -> AudioStreamPlayer:
	if stream == null:
		return null
	var p := _free_player()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()
	return p


## Wycisz łagodnie dźwięk zwrócony przez play(). Nic nie robi, jeśli już się skończył
## albo odtwarzacz gra w międzyczasie coś innego.
func fade_out(p: AudioStreamPlayer, stream: AudioStream, time := 0.5) -> void:
	if p == null or not p.playing or p.stream != stream:
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -50.0, time)
	await tw.finished
	if p.stream == stream:
		p.stop()


func stop_all() -> void:
	for p in _players:
		p.stop()


func _free_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	# wszystkie zajęte: przerwij ten, który gra najdłużej
	var oldest := _players[0]
	for p in _players:
		if p.get_playback_position() > oldest.get_playback_position():
			oldest = p
	return oldest


func _unhandled_key_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_F9:
		var browser := get_tree().root.get_node_or_null("SfxBrowser")
		if browser:
			browser.queue_free()
		else:
			var b: Node = load("res://game/tools/sfx_browser.tscn").instantiate()
			b.name = "SfxBrowser"
			get_tree().root.add_child(b)
