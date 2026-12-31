extends CanvasLayer
## Przeglądarka efektów dźwiękowych (narzędzie dla twórcy, nie dla gracza).
## Otwórz: F9 w trakcie gry albo otwórz tę scenę w edytorze i naciśnij F6.
##
## Po lewej wszystkie pliki z audio/sfx_library/ z podpowiedziami modelu AI
## (audio/sfx_library/ai_tags.json), po prawej sloty gry (Sfx.SLOTS + własne).
## Wybierz dźwięk, wybierz slot, Enter = przypisz. Zapis od razu do audio/sfx/sfx_map.json.
##
## Klawisze: strzałki - lista dźwięków (gra od razu), Spacja - zagraj ponownie,
## Tab - przejście między listami, Enter na slocie - przypisz, Delete - wyczyść slot,
## Esc / F9 - zamknij.

const TAGS_PATH := "res://audio/sfx_library/ai_tags.json"
const PINK := Color("ff3fa4")
const INK := Color("f3e9ff")
const DIM := Color("a493b8")

const CATEGORIES := {
	"": "All sounds",
	"click": "Short clicks / UI",
	"jingle": "Tonal jingles / chimes",
	"whoosh": "Whooshes / swishes",
	"impact": "Low impacts / thuds",
	"sequence": "Sequences (steps, knocks…)",
	"ambience": "Long ambience / loops",
	"#drv3_trial": "DRV3: Class Trial sounds",
	"#assigned": "Assigned to a slot",
	"#free": "Not assigned yet",
}

## Które etykiety AudioSet sugerują który slot (pierwsze trafienie wygrywa).
const HINTS := [
	[["Laughter", "Giggle", "Chuckle, chortle", "Belly laugh", "Snicker"], "dlg_laugh"],
	[["Fire", "Crackle", "Burst, pop"], "fire"],
	[["Heart sounds, heartbeat", "Heart murmur"], "heartbeat"],
	[["Wind", "Howl", "Rustling leaves"], "wind"],
	[["Paper rustling", "Book"], "page_flip"],
	[["Wood", "Knock", "Hammer"], "wood_knock"],
	[["Electricity", "Buzz", "Static", "Hum", "Mains hum"], "blackout"],
	[["Boing", "Spring", "Bouncing"], "dlg_jump"],
	[["Gong", "Timpani", "Drum roll", "Bass drum"], "dlg_dread"],
	[["Punch", "Slap, smack", "Thump, thud"], "dlg_impact"],
	[["Doorbell", "Ding-dong"], "announce_chime"],
	[["Glockenspiel", "Tubular bells", "Chime", "Wind chime", "Ding"], "dlg_realize"],
	[["Whip", "Whoosh, swoosh, swish"], "dlg_surprise"],
	[["Television", "Radio", "Static"], "monitor_on"],
	[["Door", "Knock", "Sliding door", "Cupboard open or close"], "door"],
	[["Slam"], "door_locked"],
	[["Explosion", "Boom", "Thump, thud", "Smash, crash", "Bang", "Gunshot, gunfire"], "trial_shake"],
	[["Whoosh, swoosh, swish", "Whip", "Wind", "Air"], "trial_focus"],
	[["Breaking", "Glass", "Shatter", "Crack"], "trial_shake"],
	[["Doorbell", "Ding-dong", "Bell", "Chime", "Jingle bell", "Glockenspiel", "Tubular bells", "Wind chime"], "toast"],
	[["Zipper (clothing)", "Rustle", "Paper rustling"], "icoffin_open"],
	[["Click", "Tick", "Tick-tock", "Typing", "Computer keyboard", "Clicking"], "ui_click"],
	[["Beep, bleep", "Ping", "Ding"], "ui_move"],
	[["Camera", "Single-lens reflex camera", "Shutter"], "examine"],
	[["Fanfare", "Trumpet", "Brass instrument", "Orchestra"], "chapter_card"],
	[["Footsteps", "Walk, footsteps", "Run"], "door"],
]

## Prawa lista: wszystkie sloty albo tylko sloty rozprawy (przedrostki niżej).
const SLOT_FILTERS := {"": "All slots", "#trial": "Class Trial slots only"}
const TRIAL_PREFIXES := ["trial_", "debate_", "question_", "anagram_", "fight_", "heart_", "lucky_",
		"session_", "prep_", "skill_", "screen_"]

## etykiety, które nic nie mówią - pomijane w skrócie na liście
const GENERIC := ["Sound effect", "Music", "Musical instrument", "Speech"]

var _tags := {}                 # plik -> {duration, category, tags}
var _files: PackedStringArray = []
var _shown: PackedStringArray = []
var _slots: PackedStringArray = []
var _player: AudioStreamPlayer

var _list: ItemList
var _slot_list: ItemList
var _search: LineEdit
var _cat: OptionButton
var _slot_filter: OptionButton
var _slot_search: LineEdit
var _autoplay: CheckBox
var _title: Label
var _info: RichTextLabel
var _status: Label
var _custom: LineEdit

var _paused_before := false
var _mouse_before := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_paused_before = get_tree().paused
	get_tree().paused = true
	_mouse_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var music := AudioServer.get_bus_index("Music")
	if music >= 0:
		AudioServer.set_bus_mute(music, true)
	_player = AudioStreamPlayer.new()
	_player.bus = &"SFX"
	add_child(_player)
	_load_data()
	_build()
	_refresh_slots()
	_refresh_list()
	if _shown.size() > 0:
		_list.select(0)
		_on_sound_selected(0, false)
	_list.grab_focus.call_deferred()


func _exit_tree() -> void:
	get_tree().paused = _paused_before
	Input.mouse_mode = _mouse_before
	Settings.apply_all()             # przywraca głośność muzyki z opcji
	Sfx.reload()


# ---------- dane ----------

func _load_data() -> void:
	if FileAccess.file_exists(TAGS_PATH):
		var data = JSON.parse_string(FileAccess.get_file_as_string(TAGS_PATH))
		if data is Dictionary:
			_tags = data
	var seen := {}
	for f in DirAccess.get_files_at(Sfx.LIBRARY):
		var name := f.trim_suffix(".import").trim_suffix(".remap")
		if name.get_extension().to_lower() in ["wav", "ogg", "mp3"] and not seen.has(name):
			seen[name] = true
			_files.append(name)
	_files.sort()


func _info_for(file: String) -> Dictionary:
	return _tags.get(file, {})


func _suggest(file: String) -> String:
	var tags: Array = _info_for(file).get("tags", [])
	for t in tags:
		for h in HINTS:
			if String(t[0]) in h[0]:
				return h[1]
	return ""


func _slot_of(file: String) -> PackedStringArray:
	var out := PackedStringArray()
	for k in Sfx.map:
		if Sfx.map[k] == file:
			out.append(k)
	return out


# ---------- interfejs ----------

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.03, 0.09, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	root.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)

	var head := _label("SOUND EFFECT BROWSER", 34, PINK)
	col.add_child(head)
	col.add_child(_label("↑↓ browse (plays automatically) · Space replay · Tab switch list · Enter on a slot = assign · Delete clear slot · Esc / F9 close", 18, DIM))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 20)
	col.add_child(body)

	# lewa kolumna: dźwięki
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.35
	body.add_child(left)
	var bar := HBoxContainer.new()
	left.add_child(bar)
	_search = LineEdit.new()
	_search.placeholder_text = "Search file or AI tag (door, bell, whoosh…)"
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.add_theme_font_size_override("font_size", 20)
	_search.text_changed.connect(func(_t): _refresh_list())
	bar.add_child(_search)
	_cat = OptionButton.new()
	_cat.add_theme_font_size_override("font_size", 20)
	for k in CATEGORIES:
		_cat.add_item(CATEGORIES[k])
		_cat.set_item_metadata(_cat.item_count - 1, k)
	_cat.item_selected.connect(func(_i): _refresh_list())
	bar.add_child(_cat)
	_autoplay = CheckBox.new()
	_autoplay.text = "Autoplay"
	_autoplay.button_pressed = true
	_autoplay.add_theme_font_size_override("font_size", 20)
	bar.add_child(_autoplay)

	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_font_size_override("font_size", 19)
	_list.item_selected.connect(func(i): _on_sound_selected(i, _autoplay.button_pressed))
	_list.item_activated.connect(func(_i): _play_current())
	left.add_child(_list)

	# prawa kolumna: szczegóły + sloty
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)
	_title = _label("", 30, INK)
	right.add_child(_title)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.scroll_active = false
	_info.add_theme_font_size_override("normal_font_size", 19)
	_info.add_theme_font_size_override("bold_font_size", 19)
	_info.custom_minimum_size.y = 210
	right.add_child(_info)
	var play_row := HBoxContainer.new()
	right.add_child(play_row)
	_button(play_row, "▶ Play (Space)", _play_current)
	_button(play_row, "■ Stop", _player.stop)

	var slot_head := HBoxContainer.new()
	right.add_child(slot_head)
	var sl := _label("GAME SLOTS  -  pick one, then Enter / Assign", 22, PINK)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_head.add_child(sl)
	_slot_filter = OptionButton.new()
	_slot_filter.add_theme_font_size_override("font_size", 18)
	for k in SLOT_FILTERS:
		_slot_filter.add_item(SLOT_FILTERS[k])
		_slot_filter.set_item_metadata(_slot_filter.item_count - 1, k)
	_slot_filter.item_selected.connect(func(_i): _refresh_slots())
	slot_head.add_child(_slot_filter)
	_slot_search = LineEdit.new()
	_slot_search.placeholder_text = "Search slots (name or description: realization, door, word…)"
	_slot_search.add_theme_font_size_override("font_size", 18)
	_slot_search.clear_button_enabled = true
	_slot_search.text_changed.connect(func(_t): _refresh_slots())
	right.add_child(_slot_search)
	_slot_list = ItemList.new()
	_slot_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot_list.add_theme_font_size_override("font_size", 18)
	_slot_list.item_activated.connect(func(_i): _assign())
	right.add_child(_slot_list)
	var slot_row := HBoxContainer.new()
	right.add_child(slot_row)
	_button(slot_row, "Assign selected sound", _assign)
	_button(slot_row, "Play slot", _play_slot)
	_button(slot_row, "Clear slot", _clear_slot)
	var custom_row := HBoxContainer.new()
	right.add_child(custom_row)
	_custom = LineEdit.new()
	_custom.placeholder_text = "new slot name, e.g. objection"
	_custom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_custom.add_theme_font_size_override("font_size", 19)
	_custom.text_submitted.connect(func(_t): _add_custom())
	custom_row.add_child(_custom)
	_button(custom_row, "Add slot + assign", _add_custom)

	_status = _label("Saved automatically to " + Sfx.MAP_PATH, 18, DIM)
	col.add_child(_status)


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 19)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


# ---------- listy ----------

func _refresh_list() -> void:
	var keep := _current()
	var query := _search.text.strip_edges().to_lower()
	var cat: String = _cat.get_item_metadata(_cat.selected)
	_shown.clear()
	_list.clear()
	for f in _files:
		var inf := _info_for(f)
		var slots := _slot_of(f)
		if cat == "#assigned" and slots.is_empty():
			continue
		if cat == "#free" and not slots.is_empty():
			continue
		if cat == "#drv3_trial" and not _is_drv3_trial(inf):
			continue
		if cat != "" and not cat.begins_with("#") and inf.get("category", "") != cat:
			continue
		var tag_names := PackedStringArray()
		for t in inf.get("tags", []):
			if not String(t[0]) in GENERIC:
				tag_names.append(String(t[0]))
		if query != "" and not (query in f.to_lower() or query in ", ".join(tag_names).to_lower()
				or query in ", ".join(slots).to_lower()):
			continue
		var text := "%s   %4.1fs   %s" % [f.get_basename(), float(inf.get("duration", 0.0)),
				" · ".join(tag_names.slice(0, 3))]
		if not slots.is_empty():
			text += "   → " + ", ".join(slots)
		var idx := _list.add_item(text)
		if not slots.is_empty():
			_list.set_item_custom_fg_color(idx, PINK)
		_shown.append(f)
	var at := _shown.find(keep)
	if at >= 0:
		_list.select(at)
		_list.ensure_current_is_visible()
	_status.text = "%d of %d sounds shown · map: %s" % [_shown.size(), _files.size(), Sfx.MAP_PATH]


func _refresh_slots() -> void:
	var sel := _selected_slot()
	_slots.clear()
	for k in Sfx.SLOTS:
		_slots.append(k)
	var custom: Array = Sfx.map.keys().filter(func(k): return not Sfx.SLOTS.has(k))
	custom.sort()
	for k in custom:
		_slots.append(k)
	if _slot_filter and _slot_filter.get_item_metadata(_slot_filter.selected) == "#trial":
		var only := PackedStringArray()
		for k in _slots:
			for pre in TRIAL_PREFIXES:
				if k.begins_with(pre):
					only.append(k)
					break
		_slots = only
	var q := _slot_search.text.strip_edges().to_lower() if _slot_search else ""
	if q != "":
		var hit := PackedStringArray()
		for k in _slots:
			var d := str(Sfx.SLOTS.get(k, "")).to_lower()
			var ok := true
			for w in q.split(" ", false):
				# "realization" ma też trafić "dlg_realize": porównujemy także rdzeń słowa (bez końcówki)
				var stem := w.substr(0, maxi(4, w.length() - 4)) if w.length() > 6 else w
				if not (w in k.to_lower() or w in d or stem in k.to_lower() or stem in d):
					ok = false
					break
			if ok:
				hit.append(k)
		_slots = hit
	_slot_list.clear()
	for k in _slots:
		var file: String = Sfx.map.get(k, "")
		var desc: String = Sfx.SLOTS.get(k, "custom (use: [signal arg=\"sfx %s\"])" % k)
		var idx := _slot_list.add_item("%s  -  %s   [%s]" % [k, desc, file.get_basename() if file != "" else "—"])
		_slot_list.set_item_custom_fg_color(idx, INK if file != "" else DIM)
	var at := _slots.find(sel)
	if at >= 0:
		_slot_list.select(at)


## Dźwięk z rozpraw DRV3 (tak opisuje go audio/sfx_library/ai_tags.json).
func _is_drv3_trial(inf: Dictionary) -> bool:
	for t in inf.get("tags", []):
		if String(t[0]) == "DRV3 Class Trial":
			return true
	return false


func _current() -> String:
	var sel := _list.get_selected_items() if _list else PackedInt32Array()
	return _shown[sel[0]] if sel.size() > 0 and sel[0] < _shown.size() else ""


func _selected_slot() -> String:
	var sel := _slot_list.get_selected_items() if _slot_list else PackedInt32Array()
	return _slots[sel[0]] if sel.size() > 0 and sel[0] < _slots.size() else ""


func _on_sound_selected(i: int, play: bool) -> void:
	var f := _shown[i]
	var inf := _info_for(f)
	_title.text = f
	var dur := float(inf.get("duration", 0.0))
	if dur <= 0.0:
		var st := Sfx.load_file(f)
		dur = st.get_length() if st else 0.0
	var cat: String = inf.get("category", "")
	var txt := "[color=#a493b8]Length:[/color] %.2f s    [color=#a493b8]Type:[/color] %s\n" % [
			dur, CATEGORIES[cat] if cat != "" and CATEGORIES.has(cat) else "?"]
	var tags: Array = inf.get("tags", [])
	if tags.is_empty():
		txt += "[color=#a493b8]No AI tags (run the tagging script).[/color]\n"
	else:
		txt += "[color=#a493b8]AI hears:[/color]\n"
		for t in tags:
			var pct := int(round(float(t[1]) * 100.0))
			txt += "  [color=#ff3fa4]%s[/color] %s  %d%%\n" % ["█".repeat(maxi(1, pct / 8)), t[0], pct]
	var hint := _suggest(f)
	if hint != "":
		txt += "[b]AI suggests slot:[/b] [color=#ff3fa4]%s[/color]\n" % hint
	var slots := _slot_of(f)
	if not slots.is_empty():
		txt += "[b]Assigned to:[/b] %s\n" % ", ".join(slots)
	_info.text = txt
	# podpowiedź AI zaznacza slot, jeśli żaden nie jest jeszcze wybrany
	if hint != "" and _selected_slot() == "":
		var at := _slots.find(hint)
		if at >= 0:
			_slot_list.select(at)
			_slot_list.ensure_current_is_visible()
	if play:
		_play_current()


# ---------- akcje ----------

func _play_current() -> void:
	var f := _current()
	if f == "":
		return
	_player.stream = Sfx.load_file(f)
	_player.play()


func _play_slot() -> void:
	var k := _selected_slot()
	if k == "" or not Sfx.map.has(k):
		return
	_player.stream = Sfx.load_file(Sfx.map[k])
	_player.play()


func _assign() -> void:
	var f := _current()
	var k := _selected_slot()
	if f == "" or k == "":
		_status.text = "Pick a sound on the left and a slot on the right first."
		return
	Sfx.map[k] = f
	_save("%s → %s" % [f, k])


func _clear_slot() -> void:
	var k := _selected_slot()
	if k == "" or not Sfx.map.has(k):
		return
	Sfx.map.erase(k)
	_save("cleared " + k)


func _add_custom() -> void:
	var k := _custom.text.strip_edges().to_lower().replace(" ", "_")
	if k == "" or not k.is_valid_identifier():
		_status.text = "Slot names: letters, digits and _ only."
		return
	var f := _current()
	if f == "":
		return
	Sfx.map[k] = f
	_custom.text = ""
	_save("%s → %s" % [f, k])
	var at := _slots.find(k)
	if at >= 0:
		_slot_list.select(at)
	_list.grab_focus()


func _save(what: String) -> void:
	Sfx.save_map()
	_refresh_slots()
	_refresh_list()
	_status.text = "Saved: " + what


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit and event.keycode not in [KEY_ESCAPE, KEY_F9]:
		return
	match event.keycode:
		KEY_ESCAPE, KEY_F9:
			queue_free()
		KEY_SPACE:
			_play_current()
		KEY_DELETE:
			_clear_slot()
		KEY_TAB:
			(_slot_list if _list.has_focus() else _list).grab_focus()
		_:
			return
	get_viewport().set_input_as_handled()
