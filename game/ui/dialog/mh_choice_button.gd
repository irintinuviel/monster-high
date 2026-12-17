extends DialogicNode_ChoiceButton
## Przycisk wyboru w dialogach (Yes / No itd.), układ jak w Danganronpie:
## wybory stoją po prawej nad okienkiem dialogu, przed każdym jest romb,
## wybrany ma różowy pasek ciągnący się do prawej krawędzi ekranu.
## Używa go warstwa game/ui/dialog/mh_choice_layer.tscn (styl Dialogic mh_style.tres).

const PINK := Color("#ff2e8b")
const INK := Color("#1d1024")
const ICON_X := 44.0          # środek rombu od lewej krawędzi przycisku
const ICON_R := 22.0


func _ready() -> void:
	super._ready()
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_theme_font_override("font", Fonts.BOLD)
	add_theme_font_size_override("font_size", 36)
	add_theme_color_override("font_color", Color.WHITE)
	add_theme_color_override("font_hover_color", Color.WHITE)
	add_theme_color_override("font_focus_color", Color.WHITE)
	add_theme_color_override("font_pressed_color", Color.WHITE)
	add_theme_color_override("font_outline_color", INK)
	add_theme_constant_override("outline_size", 9)
	var normal := StyleBoxFlat.new()          # niewybrany: pełny ciemny pasek (bez przezroczystości)
	normal.bg_color = Color("#2a1430")
	normal.border_color = INK
	normal.border_width_top = 3
	normal.border_width_bottom = 3
	normal.skew = Vector2(0.35, 0)
	var on := StyleBoxFlat.new()
	on.bg_color = PINK
	on.border_color = INK
	on.border_width_top = 3
	on.border_width_bottom = 3
	on.skew = Vector2(0.35, 0)
	for sb in [normal, on]:
		sb.content_margin_left = ICON_X + ICON_R + 26
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		sb.expand_margin_left = -ICON_X        # pasek zaczyna się pod rombem
		sb.expand_margin_right = 40            # i wychodzi poza prawą krawędź ekranu
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("disabled", normal)
	for st in ["hover", "focus", "pressed", "hover_pressed"]:
		add_theme_stylebox_override(st, on)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var on := has_focus()
	var c := Vector2(ICON_X, size.y / 2)
	var r := ICON_R * (1.15 if on else 1.0)
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	var outer := PackedVector2Array()
	for p in pts:
		outer.append(c + (p - c) * 1.3)
	draw_colored_polygon(outer, Color.WHITE if on else PINK)
	draw_colored_polygon(pts, INK)
	if on:
		var inner := PackedVector2Array()
		for p in pts:
			inner.append(c + (p - c) * 0.42)
		draw_colored_polygon(inner, PINK)
