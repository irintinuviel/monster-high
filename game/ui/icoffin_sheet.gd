extends Control
## Wspólny wygląd pełnoekranowych kart iCoffina: Report Card (report_card.gd), Regulations
## (regulations.gd), Truth Bullets (truth_bullets.gd) i Presents (presents.gd). Tło (w karcie ucznia w kratkę), nagłówek, pasek z przyciskami Q / E, kolory, panele i napisy.

const PURPLE := Color("#9b45c9")
const PURPLE_DARK := Color("#5a2580")
const GREY := Color("#4a4550")
const GREY_DARK := Color("#2b2730")
const PINK := Color("#ff2e8b")
const LILAC := Color("#c9a2ec")
const CYAN := Color("#3ee6e6")
const LINE := Color("#8d3fc0")

const TILE := 92.0
const STRIP_Y := 176.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


## Tło, nagłówek (ikona albo null, tytuł, napisy po prawej), linie i przyciski Q / E.
## Pusty on_step = ekran bez paska Q / E.
func _build_sheet(title: String, icon: Texture2D, corner: String,
		on_step: Callable, with_grid := true) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#130a1c")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var grid := Control.new()                      # ciemna kratka w tle
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.draw.connect(func():
		for x in range(0, 1920, 48):
			grid.draw_line(Vector2(x, 0), Vector2(x, 1080), Color(1, 1, 1, 0.035), 2)
		for y in range(0, 1080, 48):
			grid.draw_line(Vector2(0, y), Vector2(1920, y), Color(1, 1, 1, 0.035), 2))
	grid.visible = with_grid
	add_child(grid)

	if icon:
		_picture(self, icon, Vector2(24, 18), Vector2(126, 126))
	var head := _label(title, _spaced(Fonts.BOLD, 12), 78, Color.WHITE)
	head.position = Vector2(176 if icon else 40, 24)
	head.size.y = 110
	head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_theme_color_override("font_outline_color", Color(LILAC, 0.35))
	head.add_theme_constant_override("outline_size", 18)
	add_child(head)
	for spec in [[corner, Fonts.HEADER, 32, 28.0, 40.0], ["iCoffin", Fonts.BOLD, 66, 60.0, 90.0]]:
		var l := _label(spec[0], spec[1], spec[2], CYAN)
		l.position = Vector2(1300, spec[3])
		l.size = Vector2(580, spec[4])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(l)

	for y in ([STRIP_Y - 8, STRIP_Y + TILE + 6, 1052.0] if on_step.is_valid() else [STRIP_Y - 8, 1052.0]):
		var line := ColorRect.new()
		line.color = LINE
		line.position = Vector2(0, y)
		line.size = Vector2(1920, 4)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
	if not on_step.is_valid():
		return
	for side in [-1, 1]:
		var chip := Button.new()
		chip.focus_mode = Control.FOCUS_NONE
		chip.text = "Q" if side < 0 else "E"
		chip.add_theme_font_override("font", Fonts.BOLD)
		chip.add_theme_font_size_override("font_size", 40)
		chip.add_theme_color_override("font_color", Color("#2a1638"))
		chip.add_theme_color_override("font_hover_color", PURPLE_DARK)
		for st in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color.WHITE if st != "hover" else Color("#f1dcff")
			sb.corner_radius_top_left = 40
			sb.corner_radius_top_right = 40
			sb.corner_radius_bottom_left = 8
			sb.corner_radius_bottom_right = 8
			chip.add_theme_stylebox_override(st, sb)
		chip.size = Vector2(104, 66)
		chip.position = Vector2(40 if side < 0 else 1776, STRIP_Y + 13)
		chip.pressed.connect(on_step.bind(side))
		add_child(chip)


## Puste kafelki na pasku Q / E; klik w kafelek woła on_pick(numer).
func _build_tiles(parent: Control, count: int, on_pick: Callable) -> Array[Control]:
	var out: Array[Control] = []
	var x0 := (1920 - count * TILE) / 2.0
	for i in count:
		var t := Panel.new()
		t.position = Vector2(x0 + i * TILE, STRIP_Y)
		t.size = Vector2(TILE, TILE)
		t.pivot_offset = t.size / 2
		t.mouse_filter = Control.MOUSE_FILTER_STOP
		t.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				on_pick.call(i))
		parent.add_child(t)
		out.append(t)
	return out


func _style_tiles(tiles: Array[Control], current: int) -> void:
	for k in tiles.size():
		var on := k == current
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#b36ae0") if on else PURPLE
		sb.border_color = Color.WHITE if on else Color("#6a2c95")
		sb.set_border_width_all(6 if on else 2)
		tiles[k].add_theme_stylebox_override("panel", sb)
		tiles[k].scale = Vector2.ONE * (1.08 if on else 1.0)      # mieści się między liniami paska
		tiles[k].z_index = 1 if on else 0
		tiles[k].modulate = Color.WHITE if on else Color(0.82, 0.78, 0.88)


## Okienko z fioletową kratką pikseli (pod portretem ucznia).
func _pixel_frame(pos: Vector2, size_px: Vector2) -> Control:
	var frame := Control.new()
	frame.position = pos
	frame.size = size_px
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var dots := Control.new()
	dots.size = frame.size
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(func():
		var c := frame.size / 2
		for y in range(0, int(frame.size.y), 22):
			for x in range(0, int(frame.size.x), 22):
				var d := (Vector2(x, y) - c).length() / c.length()
				var a := clampf(0.55 - d * 0.5 + 0.12 * sin(x * 0.37 + y * 0.21), 0.04, 0.5)
				dots.draw_rect(Rect2(x + 2, y + 2, 18, 18), Color(0.55, 0.22, 0.6, a)))
	frame.add_child(dots)
	return frame


## Okienko z gładką fioletową poświatą (pod herbem regulaminu i zdjęciem dowodu).
func _glow_frame(pos: Vector2, size_px: Vector2) -> Control:
	var frame := Control.new()
	frame.position = pos
	frame.size = size_px
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("#5b2478"), Color("#341548"), Color("#1d0d2a")])
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var glow := GradientTexture2D.new()
	glow.gradient = ramp
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = int(size_px.x / 2)
	glow.height = int(size_px.y / 2)
	_picture(frame, glow, Vector2.ZERO, size_px).stretch_mode = TextureRect.STRETCH_SCALE
	return frame


func _picture(parent: Control, tex: Texture2D, pos: Vector2, size_px: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = pos
	t.size = size_px
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


func _panel(pos: Vector2, size_px: Vector2, color: Color) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	p.add_theme_stylebox_override("panel", sb)
	p.position = pos
	p.size = size_px
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _label(text: String, font: Font, size_px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Obszar przewijany z fioletowym suwakiem po prawej.
func _scroll_area(parent: Control, r: Rect2) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.position = r.position
	s.size = r.size
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(s)
	var bar := s.get_v_scroll_bar()
	bar.custom_minimum_size.x = 14
	for st in [["scroll", GREY_DARK], ["grabber", PURPLE], ["grabber_highlight", Color("#b36ae0")], ["grabber_pressed", LILAC]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = st[1]
		sb.content_margin_left = 7
		sb.content_margin_right = 7
		bar.add_theme_stylebox_override(st[0], sb)
	return s


## Ścięty pasek z podpowiedzią klawiszy w prawym dolnym rogu.
func _build_hint(text: String) -> void:
	var bar := Control.new()
	bar.position = Vector2(1180, 998)
	bar.size = Vector2(720, 46)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func():
		bar.draw_colored_polygon(PackedVector2Array([Vector2(36, 0), Vector2(720, 0), Vector2(720, 46), Vector2(10, 46)]), GREY_DARK)
		bar.draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(26, 0), Vector2(0, 46), Vector2(-10, 46)]), PINK))
	add_child(bar)
	var l := _label(text, Fonts.BOLD, 25, Color.WHITE)
	l.position = Vector2(40, 0)
	l.size = Vector2(664, 46)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(l)


## Ten sam font z szerszymi odstępami między literami.
func _spaced(font: FontVariation, spacing: int) -> FontVariation:
	var f: FontVariation = font.duplicate()
	f.spacing_glyph = spacing
	return f
