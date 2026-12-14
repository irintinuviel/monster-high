class_name MenuWindow
extends CanvasLayer
## Baza okien menu (Options, Save/Load, Backlog): przyciemnienie, panel w stylu MH,
## tytuł, zamykanie Esc / B / prawym przyciskiem myszy. Sterowanie fokusem:
## strzałki / krzyżak, Enter / A. Zamknięte okno emituje `closed`.

signal closed

const PINK := Color("#ff2e8b")
const PANEL_BG := Color("#1d1426")
const INK := Color("#f3e9ff")
const LILAC := Color("#b9a9e0")
const DARK := Color("#2b1d38")

var panel: PanelContainer
var body: VBoxContainer
var _focus_before: Control


func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("menu_window")


func _ready() -> void:
	_focus_before = get_viewport().gui_get_focus_owner()
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.0, 0.07, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = PINK
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(44)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 24
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	panel.add_child(body)
	_build()
	panel.resized.connect(_center)
	_center.call_deferred()
	panel.modulate.a = 0.0
	panel.scale = Vector2.ONE * 0.96
	var tw := create_tween().set_parallel()
	tw.tween_property(panel, "modulate:a", 1.0, 0.15)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("ui_click")


## do nadpisania: buduje zawartość w `body`
func _build() -> void:
	pass


func _center() -> void:
	var view := get_viewport().get_visible_rect().size
	panel.pivot_offset = panel.size / 2
	panel.position = (view - panel.size) / 2


func close() -> void:
	if is_queued_for_deletion():
		return
	Sfx.play("ui_back")
	closed.emit()
	if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()
	queue_free()


func _input(event: InputEvent) -> void:
	if Hud.is_confirm_open():
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed
			and event.button_index == MOUSE_BUTTON_RIGHT):
		get_viewport().set_input_as_handled()
		close()


# ---------- elementy ----------

func title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Fonts.HEADER)
	l.add_theme_font_size_override("font_size", 78)
	l.add_theme_color_override("font_color", PINK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(l)
	return l


func label(text: String, size := 30, color := INK, font: Font = Fonts.BOLD) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func style_button(b: Button, size := 32) -> void:
	b.add_theme_font_override("font", Fonts.BOLD)
	b.add_theme_font_size_override("font_size", size)
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(12)
		s.set_border_width_all(4)
		s.set_content_margin_all(14)
		s.content_margin_left = 28
		s.content_margin_right = 28
		var hot: bool = st in ["hover", "focus", "pressed"]
		s.border_color = Color(PINK, 0.35) if st == "disabled" else PINK
		s.bg_color = PINK if hot else DARK
		b.add_theme_stylebox_override(st, s)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(LILAC, 0.45))
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	b.focus_entered.connect(func(): Sfx.play("ui_move", -4.0, 0.05))


func button(text: String, cb: Callable, parent: Control = null, size := 32) -> Button:
	var b := Button.new()
	b.text = text
	style_button(b, size)
	b.pressed.connect(func(): Sfx.play("ui_click", 0.0, 0.04))
	b.pressed.connect(cb)
	(parent if parent else body).add_child(b)
	return b
