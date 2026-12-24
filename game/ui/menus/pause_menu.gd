extends MenuWindow
## Menu pod Esc w swobodnym zwiedzaniu: te same opcje co aplikacja System w iCoffinie
## (zapis, wczytanie, backlog, opcje, powrót do tytułu), tylko na dużym ekranie.

var _first: Button


func _build() -> void:
	title("Paused")
	var can_save := SaveGame.can_save()
	for spec in [["Resume", close, false],
			["Save Game", _open_save.bind("save"), not can_save],
			["Load Game", _open_save.bind("load"), not SaveGame.any_save()],
			["Backlog", _open_backlog, false],
			["Options", _open_options, false],
			["Return to Title", _return_to_title, false]]:
		var b := button(spec[0], spec[1], null, 38)
		b.disabled = spec[2]
		b.custom_minimum_size = Vector2(560, 0)
		if _first == null and not b.disabled:
			_first = b
	_first.grab_focus.call_deferred()


func _sub(w: Node) -> void:
	visible = false
	get_tree().root.add_child(w)
	if w.has_signal("closed"):
		w.closed.connect(func():
			if is_instance_valid(self):
				visible = true
				_first.grab_focus())
	else:
		w.tree_exited.connect(func():
			if is_instance_valid(self):
				visible = true
				_first.grab_focus())


func _open_save(mode: String) -> void:
	var w: MenuWindow = load("res://game/ui/menus/save_menu.gd").new()
	w.mode = mode
	_sub(w)


func _open_options() -> void:
	_sub(load("res://game/ui/menus/options_menu.gd").new())


func _open_backlog() -> void:
	_sub(load("res://game/ui/menus/backlog.gd").new())


func _return_to_title() -> void:
	if not await Hud.confirm("Return to the title screen?\nUnsaved progress will be lost."):
		_first.grab_focus()
		return
	close()
	Flow.mode = Flow.Mode.MENU
	Dialogic.end_timeline()
	Router.go_to_menu()


func _input(event: InputEvent) -> void:
	if not visible:
		return          # otwarte okno podrzędne (zapis, opcje...) samo obsługuje Esc
	super(event)
