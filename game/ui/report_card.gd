extends "res://game/ui/icoffin_sheet.gd"
## Pełnoekranowa karta ucznia (Report Card), otwierana z iCoffina (Report Cards -> uczeń).
##
## Wygląd wspólny z regulaminem: game/ui/icoffin_sheet.gd (tło, nagłówek, pasek Q / E).
##
## Góra: pasek skulettes wszystkich uczniów (Q/E, PageUp/PageDown, LB/RB albo klik = zmiana ucznia).
## Pas z imieniem i sercem z kawałków: wypełnione kawałki = poziom przyjaźni.
## Zakładki 1..7 (strzałki lewo/prawo albo klik): 1 = podstawowe dane, 2..7 = teksty
## odblokowywane z kolejnymi poziomami przyjaźni. Prawa strona: portret.
## Dane: game/data/report_cards.gd, poziom: zmienna Dialogic friendship.<Imię>.

const DATA := preload("res://game/data/report_cards.gd")
const NAME_FONT := Fonts.NAME
const SKULETTES := "res://art/ui/skulettes/"
const CODES := {"Abbey": "ABB", "Clawd": "CWD", "Clawdeen": "CLD", "Cleo": "CLE", "Deuce": "DEU",
		"Draculaura": "DRA", "Frankie": "FRA", "Ghoulia": "GHO", "Heath": "HEA", "Jackson": "JAC",
		"Lagoona": "LAG", "Operetta": "OPE", "Rochelle": "ROC", "Scarah": "SCA", "Spectra": "SPE",
		"Toralei": "TOR"}

## dodatkowe miejsce nad głową w portrecie (część wysokości kadru) dla postaci z wysokimi
## fryzurami/uszami, które inaczej dotykają górnej krawędzi
const PORTRAIT_HEADROOM := {"Clawdeen": 0.09, "Draculaura": 0.08, "Ghoulia": 0.07}

const LEFT_W := 1252.0
const ROW_GAP := 9.0

var students: Array = []          # [id, pełne imię, tytuł] (z iCoffina)
var index := 0
var tab := 0

var _strip: Control
var _tiles: Array[Control] = []
var _name: Label
var _heart: Control
var _tabs: Array[Panel] = []
var _content: Control
var _portrait: TextureRect
var _portrait_cache := {}
var _t := 0.0


func _ready() -> void:
	_build()


func open(list: Array, i: int) -> void:
	students = list
	_build_strip()
	show_student(i)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func current_id() -> String:
	return students[index][0]


# ---------- budowa ----------

func _build() -> void:
	_build_sheet("Report Card", null, "MONSTER HIGH STUDENT DIRECTORY", switch_student)
	_strip = Control.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)

	# pas z imieniem
	var banner := _panel(Vector2(20, 286), Vector2(LEFT_W, 156), PURPLE)
	add_child(banner)
	_name = _label("", NAME_FONT, 104, Color.WHITE)
	_name.position = Vector2(30, 0)
	_name.size = Vector2(LEFT_W - 220, 156)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.add_theme_color_override("font_shadow_color", Color(0.2, 0.05, 0.3, 0.6))
	_name.add_theme_constant_override("shadow_offset_x", 4)
	_name.add_theme_constant_override("shadow_offset_y", 4)
	banner.add_child(_name)
	_heart = Control.new()
	_heart.position = Vector2(LEFT_W - 100, 68)
	_heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heart.draw.connect(_draw_heart)
	banner.add_child(_heart)

	# zakładki
	var tw := (LEFT_W - 6 * 8.0) / 7.0
	for k in 7:
		var p := _panel(Vector2(20 + k * (tw + 8), 452), Vector2(tw, 84), GREY_DARK)
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				show_tab(k))
		var n := _label(str(k + 1), Fonts.BOLD, 48, Color.WHITE)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.size = p.size
		p.add_child(n)
		add_child(p)
		_tabs.append(p)
	var under := ColorRect.new()
	under.color = PURPLE
	under.position = Vector2(20, 536)
	under.size = Vector2(LEFT_W, 6)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(under)
	_content = Control.new()
	_content.position = Vector2(20, 552)
	_content.size = Vector2(LEFT_W, 492)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)

	# portret w kratce pikseli
	var frame := _pixel_frame(Vector2(1290, 286), Vector2(610, 758))
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.size = frame.size
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type canvas_item;
// lekki fioletowy odcień i kratka jak na ekranie
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	vec3 duo = mix(vec3(0.16, 0.08, 0.3), vec3(1.0, 0.86, 0.98), l);
	c.rgb = mix(c.rgb, duo, 0.4);
	vec2 g = fract(FRAGCOORD.xy / 9.0);
	if (g.x < 0.12 || g.y < 0.12) c.rgb *= 0.86;
	COLOR = c;
}"""
	_portrait.material = mat
	frame.add_child(_portrait)


func _build_strip() -> void:
	for c in _strip.get_children():
		c.queue_free()
	_tiles = _build_tiles(_strip, students.size(), show_student)
	for i in students.size():
		var skull := AtlasTexture.new()             # bez pustego marginesu wokół krążka
		skull.atlas = load(SKULETTES + "%s.png" % students[i][0])
		skull.region = Rect2(20, 10, 216, 216)
		_picture(_tiles[i], skull, Vector2(5, 5), _tiles[i].size - Vector2(10, 10))


# ---------- zawartość ----------

func level() -> int:
	var v = GameState.get_var("friendship." + current_id())
	return clampi(int(v) if (v is int or v is float) else 0, 0, DATA.MAX_LEVEL)


func tab_unlocked(k: int) -> bool:
	return k == 0 or level() >= k


func switch_student(dir: int) -> void:
	show_student(posmod(index + dir, students.size()))


func show_student(i: int) -> void:
	index = i
	_style_tiles(_tiles, index)
	var s: Array = students[index]
	_name.text = String(s[1]).to_upper()
	_portrait.texture = _portrait_for(s[0])
	_heart.queue_redraw()
	show_tab(0 if not tab_unlocked(tab) else tab)


func show_tab(k: int) -> void:
	if not tab_unlocked(k):
		return
	tab = k
	var lv := level()
	for j in _tabs.size():
		var open := j == 0 or lv >= j
		var sb := StyleBoxFlat.new()
		sb.bg_color = PURPLE if j == tab else (GREY if open else GREY_DARK)
		if j == tab:
			sb.expand_margin_bottom = 8
		_tabs[j].add_theme_stylebox_override("panel", sb)
		var n: Label = _tabs[j].get_child(0)
		n.text = str(j + 1) if open else "?"
		n.modulate = Color.WHITE if open else Color(1, 1, 1, 0.25)
		_tabs[j].mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if open else Control.CURSOR_ARROW
	for c in _content.get_children():
		c.queue_free()
	var card: Dictionary = DATA.CARDS.get(current_id(), {})
	if tab == 0:
		var h := (_content.size.y - 3 * ROW_GAP) / 4.0
		var half := (LEFT_W - ROW_GAP) / 2.0
		_row(Rect2(0, 0, half - 120, h), "Age", card.get("age", ""), 160)
		_row(Rect2(half - 120 + ROW_GAP, 0, half + 120, h), "Monster Type", card.get("type", ""), 290)
		var y := h + ROW_GAP
		for f in [["Freaky Flaw", "flaw"], ["Likes", "likes"], ["Dislikes", "dislikes"]]:
			_row(Rect2(0, y, LEFT_W, h), f[0], card.get(f[1], ""), 340)
			y += h + ROW_GAP
	else:
		var texts: Array = card.get("levels", [])
		var txt: String = texts[tab - 1] if tab - 1 < texts.size() else ""
		var head := _panel(Vector2.ZERO, Vector2(LEFT_W, 78), PURPLE)
		_content.add_child(head)
		var hl := _outlined(_label("Friendship Level %d" % tab, Fonts.HEADER, 50, Color.WHITE))
		hl.position = Vector2(18, 8)
		head.add_child(hl)
		var body := _panel(Vector2(0, 78 + ROW_GAP), Vector2(LEFT_W, _content.size.y - 78 - ROW_GAP), GREY)
		_content.add_child(body)
		var tl := _label(txt if txt != "" else "???", Fonts.HAND, 40, Color.WHITE)
		tl.position = Vector2(22, 16)
		tl.size = body.size - Vector2(44, 32)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(tl)


func _row(r: Rect2, key: String, value: String, key_w: float) -> void:
	var k := _panel(r.position, Vector2(key_w, r.size.y), PURPLE)
	_content.add_child(k)
	var kl := _outlined(_label(key, Fonts.HEADER, 48, Color.WHITE))
	kl.position = Vector2(14, 0)
	kl.size = k.size - Vector2(14, 0)
	kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	k.add_child(kl)
	var v := _panel(r.position + Vector2(key_w + ROW_GAP, 0), Vector2(r.size.x - key_w - ROW_GAP, r.size.y), GREY)
	_content.add_child(v)
	var vl := _label(value if value != "" else "???", Fonts.TYPE, 36, Color.WHITE)
	vl.position = Vector2(20, 0)
	vl.size = v.size - Vector2(36, 0)
	vl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if value.length() > 60:
		vl.add_theme_font_size_override("font_size", 27)
	v.add_child(vl)


func _outlined(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color("#1c0c26"))
	l.add_theme_constant_override("outline_size", 10)
	return l


## Portret: górna część pełnej postaci (głowa i tułów), wyliczana raz na ucznia.
func _portrait_for(id: String) -> Texture2D:
	if _portrait_cache.has(id):
		return _portrait_cache[id]
	var code: String = CODES.get(id, "")
	var path := ""
	var dir := "res://art/sprites/%s/" % code
	var files := Array(ResourceLoader.list_directory(dir)).filter(func(f): return f.ends_with(".png") and "_00_" in f)
	files.sort()
	for f in files:
		if "neutral" in f:
			path = dir + f
	if path == "" and not files.is_empty():
		path = dir + files[0]
	if path == "":
		return null
	var tex: Texture2D = load(path)
	var used := tex.get_image().get_used_rect()
	var h := used.size.y * 0.5
	var w := h * 610.0 / 758.0
	var at := AtlasTexture.new()
	at.atlas = tex
	var top := used.position.y - h * (0.03 + float(PORTRAIT_HEADROOM.get(id, 0.0)))
	# nad obrazkiem nie ma już pikseli: ta część kadru to pusty margines
	var pad := maxf(0.0, -top)
	at.region = Rect2(used.get_center().x - w / 2, top + pad, w, h - pad)
	at.margin = Rect2(0, pad, 0, pad)
	_portrait_cache[id] = at
	return at


# ---------- serce z kawałków ----------

func _process(delta: float) -> void:
	_t += delta
	if visible:
		_heart.queue_redraw()


func _heart_points(scale: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 72:
		var t := TAU * k / 72.0
		var x := 16 * pow(sin(t), 3)
		var y := -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))
		pts.append(Vector2(x, y + 2) * scale)
	return pts


func _draw_heart() -> void:
	var lv := level()
	var n := DATA.MAX_LEVEL
	var pulse := 1.0 + 0.03 * sin(_t * 3.0) * (1.0 if lv > 0 else 0.0)
	var s := 4.1 * pulse
	var heart := _heart_points(s)
	# cień i biała obwódka
	_heart.draw_colored_polygon(Geometry2D.offset_polygon(heart, 9)[0], Color("#2a0f3d"))
	_heart.draw_colored_polygon(Geometry2D.offset_polygon(heart, 5)[0], Color.WHITE)
	_heart.draw_colored_polygon(heart, Color("#3a1d4e"))
	# kawałki: kliny z poszarpanymi brzegami, od środka serca
	var c := Vector2(0, 1) * s
	for k in n:
		var a0 := -PI / 2 + TAU * k / n
		var a1 := -PI / 2 + TAU * (k + 1) / n
		var wedge := PackedVector2Array([c])
		wedge.append_array(_crack(c, a0, s, k))
		var far := 40.0 * s
		for j in 9:
			var a := lerpf(a0, a1, j / 8.0)
			wedge.append(c + Vector2(cos(a), sin(a)) * far)
		var back := _crack(c, a1, s, (k + 1) % n)
		back.reverse()
		wedge.append_array(back)
		for frag in Geometry2D.intersect_polygons(heart, wedge):
			var shrunk := Geometry2D.offset_polygon(frag, -2.2)
			if shrunk.is_empty():
				continue
			var p: PackedVector2Array = shrunk[0]
			if k < lv:
				_heart.draw_colored_polygon(p, PINK)
				# odblask w górnej części kawałka
				var hi := Geometry2D.offset_polygon(p, -5.0)
				if not hi.is_empty():
					var top := Geometry2D.intersect_polygons(hi[0], PackedVector2Array([
						Vector2(-200, -200), Vector2(200, -200), Vector2(200, -12 * s), Vector2(-200, -2 * s)]))
					for tp in top:
						_heart.draw_colored_polygon(tp, Color(1, 0.62, 0.82))
			else:
				_heart.draw_colored_polygon(p, Color("#4b2a63"))
			var outline := p.duplicate()
			outline.append(p[0])
			_heart.draw_polyline(outline, Color("#1c0c26") if k < lv else Color("#7a4f99"), 2.0, true)


## Poszarpana linia pęknięcia od środka serca w kierunku a.
func _crack(c: Vector2, a: float, s: float, seed_k: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var dir := Vector2(cos(a), sin(a))
	var nrm := Vector2(-dir.y, dir.x)
	var offs := [0.0, 1.6, -1.4, 1.2, -1.0, 0.0]
	for j in range(1, 6):
		var o: float = offs[j] * (1.0 if seed_k % 2 == 0 else -1.0)
		pts.append(c + dir * (j * 5.0 * s) + nrm * o * s)
	pts.append(c + dir * 40.0 * s)
	return pts


# ---------- sterowanie (wywoływane z iCoffina) ----------

## Zwraca true, gdy zdarzenie zostało obsłużone.
func handle_input(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed):
		return false
	match event.physical_keycode:
		KEY_LEFT, KEY_A:
			_step_tab(-1)
		KEY_RIGHT, KEY_D:
			_step_tab(1)
		KEY_Q, KEY_PAGEUP:
			switch_student(-1)
		KEY_E, KEY_PAGEDOWN:
			switch_student(1)
		_:
			return false
	return true


func _step_tab(dir: int) -> void:
	var k := tab
	for _i in 7:
		k = posmod(k + dir, 7)
		if tab_unlocked(k):
			show_tab(k)
			return
