extends MenuWindow
## Zapis / wczytanie gry: 6 slotów z miniaturą, datą, rozdziałem i pokojem.
## mode = "save" (z iCoffina) albo "load" (z menu głównego lub iCoffina).
## Zapis usuwa się przyciskiem "Delete" na karcie albo klawiszem Delete / przyciskiem Y na padzie.

const CARD := Vector2(500, 330)

var mode := "load"
var _grid: GridContainer
var _cards: Array[Button] = []
var _back: Button


func _build() -> void:
	title("Save Game" if mode == "save" else "Load Game")
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 24)
	_grid.add_theme_constant_override("v_separation", 24)
	body.add_child(_grid)
	for slot in range(1, SaveGame.SLOTS + 1):
		var c := Button.new()
		c.custom_minimum_size = CARD
		style_button(c)
		c.pressed.connect(_on_slot.bind(slot))
		_grid.add_child(c)
		_cards.append(c)
		_fill(slot)
	var hint := label("Delete / Y  -  delete the selected save", 22, Color(LILAC, 0.85), Fonts.HAND)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(hint)
	var back := button("Back", close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size.x = 260
	_back = back
	var first := 0
	if mode == "load":
		var latest := SaveGame.latest_slot()
		first = latest - 1 if latest > 0 else 0
	_focus_card.call_deferred(first)


func _focus_card(i: int) -> void:
	if not _cards[i].disabled:
		_cards[i].grab_focus()
	else:
		for c in _cards:
			if not c.disabled:
				c.grab_focus()
				return


## wypełnia kartę slotu: miniatura, „Slot N”, rozdział · pokój, data
func _fill(slot: int) -> void:
	var c := _cards[slot - 1]
	for ch in c.get_children():
		ch.queue_free()
	var info := SaveGame.slot_info(slot)
	c.disabled = mode == "load" and info.is_empty()
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14
	v.offset_top = 12
	v.offset_right = -14
	v.offset_bottom = -10
	v.add_theme_constant_override("separation", 4)
	c.add_child(v)
	var thumb := TextureRect.new()
	thumb.custom_minimum_size = Vector2(0, 230)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb.texture = SaveGame.thumbnail(slot)
	if thumb.texture == null:
		var empty := label("— Empty —", 34, Color(LILAC, 0.6), Fonts.HAND)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.set_anchors_preset(Control.PRESET_FULL_RECT)
		thumb.add_child(empty)
	v.add_child(thumb)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	var name := label("Slot %d" % slot, 30, Color.WHITE, Fonts.HEADER)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name)
	if not info.is_empty():
		top.add_child(label("Ch. %s" % info.get("chapter", "?"), 26, Color.WHITE, Fonts.HEADER))
		var where := label("%s  ·  %s" % [info.get("room_name", "?"), info.get("date", "")], 20, Color(INK, 0.85))
		where.clip_text = true
		where.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(where)
	for ch in v.find_children("*", "Control", true, false):
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not info.is_empty():
		# przycisk usuwania w rogu miniatury (tylko myszą; z klawiatury: Delete / Y)
		var del := Button.new()
		del.text = "Delete"
		del.focus_mode = Control.FOCUS_NONE
		del.add_theme_font_override("font", Fonts.HEADER)
		del.add_theme_font_size_override("font_size", 24)
		for st in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("#1a0d24") if st == "normal" else PINK
			sb.border_color = PINK
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(8)
			sb.content_margin_left = 12
			sb.content_margin_right = 12
			del.add_theme_stylebox_override(st, sb)
		del.add_theme_color_override("font_color", PINK)
		del.add_theme_color_override("font_hover_color", Color.WHITE)
		del.anchor_left = 1.0
		del.anchor_right = 1.0
		del.offset_left = -112
		del.offset_right = -20
		del.offset_top = 20
		del.offset_bottom = 58
		del.pressed.connect(_delete.bind(slot))
		c.add_child(del)


func _on_slot(slot: int) -> void:
	if mode == "save":
		if SaveGame.has_save(slot) and not await Hud.confirm("Overwrite Slot %d?" % slot):
			_cards[slot - 1].grab_focus()
			return
		if SaveGame.save(slot):
			Sfx.play("toast")
			_fill(slot)
			Hud.toast("Game saved to Slot %d" % slot)
		else:
			Hud.toast("You can only save while exploring.")
		_cards[slot - 1].grab_focus()
	else:
		if Flow.mode != Flow.Mode.MENU and not await Hud.confirm("Load Slot %d?\nUnsaved progress will be lost." % slot):
			_cards[slot - 1].grab_focus()
			return
		SaveGame.load_slot(slot)


func _input(event: InputEvent) -> void:
	if Hud.is_confirm_open():
		return
	var del_key: bool = event is InputEventKey and event.pressed and not event.echo \
			and event.keycode in [KEY_DELETE, KEY_BACKSPACE]
	var del_pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y
	if del_key or del_pad:
		var i := _cards.find(get_viewport().gui_get_focus_owner())
		if i >= 0 and SaveGame.has_save(i + 1):
			get_viewport().set_input_as_handled()
			_delete(i + 1)
		return
	super._input(event)


func _delete(slot: int) -> void:
	if not await Hud.confirm("Delete Slot %d?\nThis cannot be undone." % slot):
		_cards[slot - 1].grab_focus()
		return
	SaveGame.delete(slot)
	Sfx.play("ui_back")
	Hud.toast("Slot %d deleted" % slot)
	_fill(slot)
	if not _cards[slot - 1].disabled:
		_cards[slot - 1].grab_focus()
	elif _cards.any(func(c: Button): return not c.disabled):
		_focus_card(slot - 1)
	else:
		_back.grab_focus()
