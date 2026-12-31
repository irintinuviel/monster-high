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
	"bullet_obtained": "investigation: OBTAINED TRUTH BULLET! (bullet flies through the item frame)",
	"toast": "short on-screen notice",
	"chapter_card": "chapter title card",
	"free_time": "FREE TIME banner",
	"investigation_start": "INVESTIGATION START! banner",
	"friendship_up": "friendship fragment obtained",
	"whos_left": "WHO'S LEFT? screen appears",
	"whos_left_mark": "WHO'S LEFT?: a student's silhouette flashes red",
	"whos_left_cross": "WHO'S LEFT?: the student is crossed out",
	"report_card_updated": "friendship fragment: 'Report Card updated' appears",
	"character_intro": "character introduction card (own version: character_intro_<Name>)",
	"door": "walking into another room",
	"door_locked": "trying a locked door",
	"examine": "clicking a hotspot to examine it",
	"talk": "clicking a student to talk to them",
	"examine_empty": "clicking an object that has nothing to say (no dialogue)",
	"story_glop": "story: a thick shake slowly glops into a glass",
	"story_body_slide": "story: someone faints and slides off a bench",
	"story_spoon_drop": "story: a spoon clatters into a bowl",
	"story_spoon_down": "story: a spoon is quietly put down in silence",
	"story_glass_clink": "story: glass jar lid clinks / small cut",
	"story_croak": "story: faint frog croaking",
	"story_splash": "story: small splashes (frogs into water)",
	"story_bolt_click": "story: Frankie's neck bolt is turned, click",
	"story_whoosh": "story: a pole swished through the air",
	"story_footsteps": "story: careful footsteps (walking transition)",
	"npc_walk_off": "corridor: a student turns away and walks off after a talk (footsteps)",
	"story_creak": "story: long high metal creak (frozen lock)",
	"story_crack": "story: metal / bone crack",
	"story_pop": "story: wet hollow pop (shoulder back in)",
	"story_rip": "story: fabric rips",
	"story_clock": "story: a clock ticking in a quiet room",
	"story_fork": "story: a fork moves by itself (small metal scrape)",
	"story_ladle": "story: a ladle falls off its hook",
	"story_knock": "story: knock on a bedroom door",
	"story_flipflops": "story: flip-flops slapping away down a corridor",
	"story_spark": "story: small electric spark / zap",
	"story_steel_door": "story: heavy steel door slams shut far away",
	"story_organ": "story: four bars of a distant organ, stopping and starting again",
	"story_organ_key": "story: one organ key pressed in an empty hall",
	"story_twang": "story: a string plucked: dull twang, then a clear ping",
	"story_guitar_tune": "story: four quiet bars on an old acoustic guitar (the film's tune)",
	"story_applause": "story: applause from an old record",
	"story_thump": "story: soft thump into old curtains, cloud of dust",
	"story_seat_fold": "story: a theatre seat folds itself up, gently",
	"story_board_pull": "story: a knife wrenching at a nailed board, wood creaks",
	"story_lock_click": "story: a hairpin in a big lock, tiny useless click",
	"story_bracelet_clang": "story: a gold bracelet hits a metal screen, clang",
	"story_claw_file": "story: claws filed on a metal locker edge, rasp rasp",
	"story_case_slam": "story: a guitar case lid slams shut on a thumb",
	"story_snake_hiss": "story: a small snake hisses and snaps",
	"item_click": "clicking a thing to examine (if empty, \"examine\" plays)",
	"object_knock": "slap (E / Space / RB) hits a small object in a room",
	"object_miss": "slap (E / Space / RB) hits nothing",
	"machine_coin": "present machine: coin drops into the slot",
	"hover": "cursor lands on something to examine - the name bar pops up at the bottom",
	"scan_on": "scan (Q / X): a wave sweeps across the room",
	"body_announce": "A BODY HAS BEEN DISCOVERED! banner on the monitor announcement",
	"body_found": "a body is discovered (scream sting / alarm)",
	"file_get": "Monstromi File arrives on the iCoffin (iCoffin pops up in the item frame)",
	"file_page": "Monstromi File scrolls to the Situation page",
	"file_open": "Monstromi File unlocks (swipe on the iCoffin screen)",
	"auto_on": "auto mode on (dialogue advances by itself)",
	"auto_off": "auto mode off",
	"scan_found": "scan wave passes a thing to examine and its marker pops up (one sound per thing)",
	"coin_found": "a Skull Coin found (every 5 new things examined) - coin pops up in the middle of the screen",
	"machine_crank": "present machine: turning the crank (capsules rattle)",
	"machine_drop": "present machine: capsule falls out and bounces",
	"machine_open": "present machine: capsule pops open",
	"present_get": "present machine: you got a present",
	"trial_shake": "trial: camera shake (Objection! / Hold it!)",
	"trial_focus": "trial: camera swings to a speaker",
	"trial_insight": "trial: important discovery (tilted zoom on Frankie with a flash)",
	"trial_spin": "trial: full camera spin around the court",
	"prep_open": "trial preparation: the screen opens",
	"prep_begin": "trial preparation: Begin Class Trial",
	"session_title": "CLASS TRIAL IN SESSION: the title lights up",
	"session_gavel": "CLASS TRIAL IN SESSION: the judge's gavel when IN SESSION lands",
	"skill_buy": "trial preparation: skill obtained",
	"skill_set": "trial preparation: skill put on",
	"lucky_bolt": "trial: the Lucky Bolt skill saves a heart",
	"question_open": "trial question: the answer panel opens (the coffin hourglass spins)",
	"question_evidence": "trial question: the evidence list slides in",
	"question_spot": "trial spot selection: the room picture appears out of the fog",
	"question_confirm": "trial question: an answer is confirmed",
	"question_tick": "trial question: last 5 seconds, every second",
	"question_right": "trial question: GOT IT! panel",
	"question_wrong": "trial question: wrong answer",
	"anagram_start": "anagram: the Scrambled Stitches title",
	"anagram_light": "anagram: the light starts moving and shows the letters",
	"anagram_pick": "anagram: a right letter flies to its place",
	"anagram_right": "anagram: CORRECT!",
	"anagram_wrong": "anagram: WRONG! (the patch rips apart)",
	"anagram_skulette": "anagram: the hidden skulette is found",
	"anagram_complete": "anagram: the whole word is ready, COMPLETE!",
	"fight_start": "COFFIN CLASH (fight with the culprit): the title slams together",
	"fight_hit": "fight: HIT!",
	"fight_critical": "fight: CRITICAL!",
	"fight_miss": "fight: MISS",
	"fight_word": "fight: a long sentence is caught / a word of the final answer",
	"fight_ready": "fight: the bolt is full",
	"fight_overcharge": "fight: OVERCHARGE starts",
	"fight_armor": "fight: the culprit's armor breaks",
	"fight_final": "fight: the FINAL STITCH! band",
	"trial_wide": "trial: the whole hall fades in from a blur before the next line",
	"debate_shoot": "nonstop debate: firing a Truth Bullet",
	"debate_alert": "nonstop debate: a weak spot is shot - time stops, green ALERT screen",
	"debate_noise_shot": "nonstop debate: quick flash shot at pink noise or at nothing",
	"debate_noise_block": "nonstop debate: the weak spot is still covered by pink noise, the shot bounces off",
	"debate_noise_break": "nonstop debate: pink noise shatters (+2 sec.)",
	"debate_focus": "nonstop debate: Concentration starts (time slows down)",
	"debate_load": "nonstop debate: a Truth Bullet loads into the cylinder (start of the debate)",
	"debate_fast": "nonstop debate: fast-forward starts",
	"debate_timeout": "nonstop debate: time ran out",
	"debate_bullet_switch": "nonstop debate: choosing a Truth Bullet (Q / E / wheel / LB / RB)",
	"debate_break": "nonstop debate: shooting the right answer (the right weak spot shatters)",
	"debate_counter": "nonstop debate: NO, THAT'S WRONG! cut-in",
	"debate_agree": "nonstop debate: AGREE! panel with Frankie and the other student",
	"debate_agree_alert": "nonstop debate: a blue agree point is hit (picture freezes)",
	"debate_crack": "nonstop debate hit: the screen cracks",
	"debate_shatter": "nonstop debate hit: the screen shatters into shards",
	"debate_break_word": "nonstop debate hit: BREAK! (glowing word on black)",
	"trial_defeat": "trial: Frankie lost all her hearts (Monstromi takes over)",
	"trial_vote": "trial: voting (Monstromi announces the vote result)",
	"trial_game_over": "trial: GAME OVER screen appears",
	"debate_wrong_hit": "nonstop debate: bullet hits a decoy / wrong bullet",
	"heart_lose": "trial: Frankie loses a piece of her stitched heart",
	# --- efekty dialogowe w stylu Danganronpy (w osi czasu: [signal=sfx <slot>] w tekście) ---
	"dlg_advance": "dialog: clicking to the next line (or skipping the typing)",
	"dlg_word": "dialog: yellow keyword appears in the text",
	"door_bell": "free time: Frankie knocks / rings at a student's dorm door",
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
	"coffin_close": "trip to the trial: a coffin-locker lid slams shut",
	"coffin_descend": "trip to the trial: coffins rattle down on chains",
	"coffin_land": "trip to the trial: coffins jolt to a stop at the bottom of the shaft (chains creak)",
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
## Kliknięcie w rzecz do zbadania: slot "item_click", a gdy pusty - "examine".
func play_item_click() -> void:
	play("item_click" if stream_for("item_click") != null else "examine")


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
	if Hud.dev_keys() and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_F9:
		var browser := get_tree().root.get_node_or_null("SfxBrowser")
		if browser:
			browser.queue_free()
		else:
			var b: Node = load("res://game/tools/sfx_browser.tscn").instantiate()
			b.name = "SfxBrowser"
			get_tree().root.add_child(b)
