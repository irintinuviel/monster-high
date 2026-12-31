extends Control
## Mapa szkoły (plan pięter w stylu pixel-art, fioletowy).
##
## Obrazy pięter i dane pokoi generuje _backup_placeholdery/bake_map.py z Twoich
## map art/maps/floor_*.png -> art/maps/game/<piętro>.png, <piętro>_ids.png
## i game/ui/map_data.gd. Po zmianie układu pokoi uruchom skrypt jeszcze raz.
##
## Kliknięcie pokoju = przejście (Router.go_to). Pokój bez sceny jest szary.
## Przybliżanie: kółko myszy (wokół kursora), przesuwanie: przeciąganie myszą (dowolny
## przycisk). Pad: RT / LT = przybliż / oddal (wokół celownika), prawa gałka = przesuwanie.
## Schody przełączają piętro, tak samo zakładki, strzałki / krzyżak w lewo-prawo.
##
## W korytarzu 3D mapa jest półprzezroczysta i nie zatrzymuje gracza ("na żywo", set_live):
## można dalej chodzić, a różowa strzałka pokazuje, gdzie stoi i dokąd patrzy
## (mapa parteru i 2F jest rysowana z korytarzy 3D: tools/map3d/bake_map_1f.py i bake_map3d.py,
## pozycja w świecie przeliczana przez "world" w map_data.gd).
##
## W czasie wolnym (Flow.Mode.FREE) na planie widać skulette uczniów w pokojach, w których
## stoją: dzieci węzła "Characters" w scenach pokoi (z ich warunkiem show_if). Frankie nie ma
## ikony. Ikony: art/ui/skulettes/<Imię>.png.

const DATA := preload("res://game/ui/map_data.gd")
const STORY_CAST := preload("res://game/data/story_cast.gd")
const SHADER := preload("res://game/ui/map_floor.gdshader")
const LABEL_FONT := preload("res://art/ui/fonts/Graduate-Regular.ttf")
const SUB_FONT := preload("res://art/ui/fonts/Nunito.ttf")
const TITLE_FONT := preload("res://art/ui/fonts/Creepster-Regular.ttf")

const INK := Color("#2e1242")
const PINK := Color("#ff2e8b")
const PALE := Color("#ece0f7")
const LILAC := Color("#b98fe0")
const TAB_NAMES := {"1f": "1F", "2f": "2F", "3f": "3F", "b": "B"}
const MAP_AREA := Rect2(40, 120, 1350, 940)
const ICON_DIR := "res://art/ui/skulettes/"
const ROOM_DIR := "res://game/rooms/"
const PLAYER := "Frankie"
const ICON_MAX := 40.0          # największa ikona na planie (px)
const ROOM_ICON_MAX := 96.0     # największa ikona sali na planie (px)
const ZOOM_MAX := 4.0
const ZOOM_STEP := 1.18         # jeden ząbek kółka
const DRAG_START := 8.0         # px ruchu, po którym klik staje się przeciąganiem
## Szybka podróż: tylko do tych miejsc (pinezki na mapie, po najechaniu napis GO).
const FAST_TRAVEL := ["entrance", "dorms", "creepateria", "library", "school_shop",
		"recreation_room", "infirmary", "concert_hall"]
const PIN_HIT := 26.0           # promień klikania pinezki (px planu)

## room_id -> [{"name", "show_if"}] - kto stoi w którym pokoju (ze scen, raz na grę)
static var _cast := {}
var _here := {}                 # room_id -> imiona widoczne teraz
var _icons := {}                # imię -> tekstura
var _room_icons := {}           # ścieżka -> tekstura (pokoje w akademiku); wczytane przed rysowaniem

var _floor := 0
var _views: Array = []          # per piętro: {"tex": TextureRect, "img": Image, "mat": ShaderMaterial, "rooms": {index: room}}
var _tabs: Array[Button] = []
var _hover := -1
var _hover_ok := false
var _pin_hover := ""            # id miejsca, nad którego pinezką jest kursor
var _pins := []                 # per piętro: [{"id", "at"}] w pikselach planu

var _floor_big: Label
var _floor_name: Label
var _room_name: Label
var _room_info: Label

var _clip: Control              # obszar planu (przycina przybliżony plan)
var _zoom := 1.0
var _pan := Vector2.ZERO        # przesunięcie środka planu względem środka obszaru
var _drag_button := 0           # przycisk trzymany nad planem (0 = brak)
var _drag_from := Vector2.ZERO
var _dragging := false
var _press_idx := -1
var live := false                 # półprzezroczysta mapa w korytarzu, gracz chodzi dalej
var _dim: ColorRect
var _marker: Control              # strzałka gracza (dziecko planu bieżącego piętra)
var _marker_at := {}              # ostatnia pozycja {"floor", "pos", "dir"}
var _blink := 0.0
var _live_room := ""              # korytarz, dla którego ostatnio podświetlono mapę


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.025, 0.11, 1.0)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim = dim
	_build_header()
	_clip = Control.new()
	_clip.position = MAP_AREA.position
	_clip.size = MAP_AREA.size
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_STOP
	_clip.gui_input.connect(_on_clip_input)
	add_child(_clip)
	for i in DATA.FLOORS.size():
		_views.append(_build_floor(DATA.FLOORS[i]))
	_build_panel()
	_marker = Control.new()
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.draw.connect(_draw_marker)
	show_floor(0)


# ---------- budowa ----------

func _build_header() -> void:
	var title := Label.new()
	title.text = "School Map"
	title.position = Vector2(44, 22)
	title.add_theme_font_override("font", Fonts.GOTHIC)
	title.add_theme_font_size_override("font_size", 66)
	title.add_theme_color_override("font_color", PINK)
	title.add_theme_color_override("font_outline_color", Color("#1d0a2a"))
	title.add_theme_constant_override("outline_size", 10)
	add_child(title)
	var row := HBoxContainer.new()
	row.position = Vector2(420, 34)
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	for i in DATA.FLOORS.size():
		var f: Dictionary = DATA.FLOORS[i]
		var b := _make_button("%s  %s" % [TAB_NAMES.get(f.key, f.key), f.title])
		b.pressed.connect(show_floor.bind(i))
		b.visible = false                  # mapa pokazuje tylko piętro, na którym jesteśmy
		row.add_child(b)
		_tabs.append(b)
	var close := _make_button("Close [Esc]")
	close.position = Vector2(1660, 34)
	close.pressed.connect(Hud.toggle_map)
	add_child(close)


func _make_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", LABEL_FONT)
	b.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": Color("#2a1440"), "hover": Color("#4a2468"), "pressed": PINK, "disabled": PINK}[state]
		sb.border_color = LILAC if state != "pressed" and state != "disabled" else Color.WHITE
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", PALE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color.WHITE)
	return b


func _build_floor(f: Dictionary) -> Dictionary:
	var tex: Texture2D = load("res://art/maps/game/%s.png" % f.key)
	var ids: Texture2D = load("res://art/maps/game/%s_ids.png" % f.key)
	var view := TextureRect.new()
	view.texture = tex
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.size = tex.get_size()
	view.position = ((MAP_AREA.size - tex.get_size()) / 2).round()
	view.mouse_filter = Control.MOUSE_FILTER_STOP
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("ids", ids)
	view.material = mat
	_clip.add_child(view)
	var rooms := {}
	for r in f.rooms:
		rooms[int(r.index)] = r
	var boxes := _room_boxes(ids.get_image(), tex.get_width() / float(ids.get_width()))
	for r in f.rooms:
		if r.has("icon") and not _room_icons.has(r.icon) and ResourceLoader.exists(r.icon):
			_room_icons[r.icon] = load(r.icon)
	var pins := []
	for r in f.rooms:
		var rid := String(r.id)
		if rid in FAST_TRAVEL and boxes.has(int(r.index)) and pins.filter(func(p): return p.id == rid).is_empty():
			var bx: Rect2 = boxes[int(r.index)]
			var c: Vector2 = r.pos if r.pos != null else bx.get_center()
			pins.append({"id": rid, "at": c - Vector2(0, minf(bx.size.y * 0.28, 46.0))})
	_pins.append(pins)
	var labels := Control.new()
	labels.set_anchors_preset(Control.PRESET_FULL_RECT)
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.draw.connect(_draw_labels.bind(labels, f, tex.get_size(), tex.get_width() / float(ids.get_width()), boxes))
	view.add_child(labels)
	var v := {"tex": view, "img": ids.get_image(), "mat": mat, "rooms": rooms, "labels": labels, "pins": pins}
	view.gui_input.connect(_on_floor_input.bind(v))
	view.mouse_exited.connect(func(): _set_pin_hover(v, ""); _set_hover(v, -1))
	return v


func _build_panel() -> void:
	var x := 1430.0
	_floor_big = _panel_label(Vector2(x, 130), TITLE_FONT, 150, PINK)
	_floor_name = _panel_label(Vector2(x + 6, 300), Fonts.GOTHIC, 46, PALE)
	_floor_big.visible = false             # bez numeru i nazwy piętra: nie zdradzamy, że są inne
	_floor_name.visible = false
	var line := ColorRect.new()
	line.color = LILAC
	line.position = Vector2(x + 6, 362)
	line.size = Vector2(430, 3)
	add_child(line)
	_room_name = _panel_label(Vector2(x + 6, 390), Fonts.HEADER, 44, Color.WHITE)
	_room_name.size.x = 440
	_room_name.autowrap_mode = TextServer.AUTOWRAP_WORD
	_room_info = _panel_label(Vector2(x + 6, 480), SUB_FONT, 24, LILAC)
	_room_info.size.x = 440
	_room_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	_help = _panel_label(Vector2(x + 6, 900), Fonts.HAND, 24, Color(LILAC, 0.85))
	_help.position.y = 820
	_update_help()


var _help: Label

func _update_help() -> void:
	if _help == null:
		return
	var travel := "" if Hud.ICOFFIN.prologue() else "Fast travel: click GO on a pin.\n"
	_help.text = travel + "Mouse wheel: zoom, drag: move.\nPad: RT / LT zoom, right stick moves.\nPink room: you are here."


func _panel_label(pos: Vector2, font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


# ---------- napisy na planie ----------

func _draw_labels(c: Control, f: Dictionary, img_size: Vector2, px: float, boxes: Dictionary) -> void:
	# px = piksele ekranu na komórkę planu
	var base := int(clampf(px * 6.0, 16, 26))
	# pokoje uczniów w akademiku: wszystkie skulette w jednym rozmiarze (najmniejszy pokój)
	var icon_s := INF
	for r in f.rooms:
		if r.pos != null and r.has("icon") and boxes.has(int(r.index)):
			var bx0: Rect2 = boxes[int(r.index)]
			icon_s = minf(icon_s, minf(bx0.size.x, bx0.size.y) * 0.86)
	for r in f.rooms:
		if r.pos != null and r.has("icon") and boxes.has(int(r.index)):
			# monochromatyczne skulette zamiast napisu, proporcje bez zmian
			var tex: Texture2D = _room_icons.get(r.icon)
			var bx: Rect2 = boxes[int(r.index)]
			# uczeń siedzi u siebie (czas wolny): jego kolorowa skuletta zamiast szarej
			var inside: Array = _here.get(String(r.id), []).filter(func(n): return _icon(n) != null)
			if not inside.is_empty():
				tex = _icon(inside[0])
			if tex:
				var ts := tex.get_size()
				var k := icon_s / maxf(ts.x, ts.y)
				var dsz := ts * k
				# środek wnętrza pokoju (pos z danych planu); prostokąt z obrazka id obejmuje też ścianę
				var mid: Vector2 = r.pos if r.pos != null else bx.get_center()
				c.draw_texture_rect(tex, Rect2(mid - dsz / 2.0, dsz), false)
			continue
		if r.pos == null and String(r.id) != "" and _here.has(String(r.id)) and boxes.has("in%d" % int(r.index)):
			# korytarz: ikony uczniów, którzy w nim stoją (bez napisu)
			var hn: Array = _here[String(r.id)].filter(func(n): return _icon(n) != null)
			if not hn.is_empty():
				var at: Vector2 = boxes["in%d" % int(r.index)]
				var g := Vector3(ICON_MAX * 0.8, mini(hn.size(), 4), ceili(hn.size() / 4.0))
				var ih := g.z * g.x * 0.82 + g.x * 0.18
				_draw_icons(c, hn, Rect2(at.x - 80.0, at.y - ih / 2.0, 160.0, ih), g)
			continue
		if r.pos == null or r.label == "":
			continue
		var pos: Vector2 = r.pos
		if String(r.id).begins_with("@"):
			continue                               # schody na inne piętra: bez napisu
			# schody: napis obok, na ciemnym tle
			var t := "to " + String(r.label)
			var w := LABEL_FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, base).x
			var left := pos.x < img_size.x / 2
			var at := Vector2(pos.x - w - 6 if left else pos.x + 6, pos.y + base * 0.35)
			if f.has("world"):                     # mapa z korytarzy 3D: napis wyśrodkowany nad schodami
				at = Vector2(pos.x - w / 2.0, pos.y)
			c.draw_string_outline(LABEL_FONT, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, base, 6, Color("#1d0a2a"))
			c.draw_string(LABEL_FONT, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, base, PALE)
			continue
		# ikona sali zamiast napisu (nazwa jest w panelu po prawej po najechaniu)
		var box: Rect2 = boxes.get(int(r.index), Rect2(pos - Vector2(r.w, r.w) / 2.0, Vector2(r.w, r.w)))
		var names: Array = _here.get(String(r.id), []).filter(func(n): return _icon(n) != null) if _here.has(String(r.id)) else []
		var room_tex := _room_icon(String(r.id))
		var side := clampf(minf(box.size.x, box.size.y) * (0.5 if names.is_empty() else 0.4), 18.0, ROOM_ICON_MAX)
		var grid := _icon_grid(names.size(), box.size.x - 8, box.size.y - side - 14) if not names.is_empty() else Vector3.ZERO
		var icons_h := grid.z * grid.x * 0.82 + grid.x * 0.18 + 4.0 if not names.is_empty() else 0.0
		var top := pos.y - (side + icons_h) / 2.0
		if room_tex:
			var rr := Rect2(Vector2(pos.x - side / 2.0, top), Vector2(side, side))
			c.draw_rect(rr.grow(2), Color("#1d0a2a"))
			c.draw_texture_rect(room_tex, rr, false)
		else:                                   # brak ikony: napis jak dawniej
			var size := base
			var lines := _fit(String(r.label), box.size.x - 8.0, size)
			while lines.is_empty() and size > 10:
				size -= 1
				lines = _fit(String(r.label), box.size.x - 8.0, size)
			var y := top + size * 0.85
			for ln in (lines if not lines.is_empty() else [String(r.label)]):
				c.draw_string(LABEL_FONT, Vector2(pos.x - box.size.x / 2.0, y), ln, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, size, INK)
				y += size * 1.1
		if not names.is_empty():
			_draw_icons(c, names, Rect2(pos.x - (box.size.x - 8) / 2.0, top + side + 6, box.size.x - 8, icons_h - 4), grid)
	if not Hud.ICOFFIN.prologue():
		for p in _pins[DATA.FLOORS.find(f)]:
			_draw_pin(c, p.at, p.id == _pin_hover, p.id == Flow.story_scene_room())


## Pinezka szybkiej podróży; po najechaniu nad nią dymek GO.
func _draw_pin(c: Control, tip: Vector2, hot: bool, blocked := false) -> void:
	if blocked:                       # obowiązkowa scena: tam się dochodzi samemu
		var hb := tip - Vector2(0, 26)
		c.draw_colored_polygon(PackedVector2Array([tip, hb + Vector2(-9, 4), hb + Vector2(9, 4)]), Color("#1d0a2a"))
		c.draw_circle(hb, 13.0, Color("#1d0a2a"))
		c.draw_circle(hb, 10.5, Color("#6b5a78"))
		c.draw_circle(hb, 4.0, Color("#b9aec4"))
		return
	var k := 1.25 if hot else 1.0
	var head := tip - Vector2(0, 26) * k
	c.draw_colored_polygon(PackedVector2Array([tip, head + Vector2(-9, 4) * k, head + Vector2(9, 4) * k]), Color("#1d0a2a"))
	c.draw_circle(head, 13.0 * k, Color("#1d0a2a"))
	c.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -3), head + Vector2(-7, 4) * k, head + Vector2(7, 4) * k]), PINK)
	c.draw_circle(head, 10.5 * k, PINK)
	c.draw_circle(head, 4.0 * k, Color.WHITE)
	if hot:
		var t := "GO"
		var fs := 26
		var w := LABEL_FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var r := Rect2(head - Vector2(w / 2.0 + 12, 13.0 * k + 44), Vector2(w + 24, 36))
		c.draw_rect(r.grow(3), Color("#1d0a2a"))
		c.draw_rect(r, PINK)
		c.draw_string(LABEL_FONT, Vector2(r.position.x, r.position.y + 28), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, Color.WHITE)


func _pin_at(v: Dictionary, pos: Vector2) -> String:
	if Hud.ICOFFIN.prologue():
		return ""
	var hit := PIN_HIT / maxf(_zoom, 1.0) * 1.0
	for p in v.pins:
		var head: Vector2 = p.at - Vector2(0, 26)
		if pos.distance_to(head) <= maxf(hit, 16.0) or pos.distance_to(p.at - Vector2(0, 10)) <= 14.0:
			return p.id
	return ""


## Ikona sali: art/ui/map_icons/<id>.png, a jeśli jej nie ma - tabliczka z drzwi (art/ui/room_icons/).
func _room_icon(id: String) -> Texture2D:
	if not _room_icons.has(id):
		var tex: Texture2D = null
		for dir in ["res://art/ui/map_icons/", "res://art/ui/room_icons/"]:
			if ResourceLoader.exists(dir + id + ".png"):
				tex = load(dir + id + ".png")
				break
		_room_icons[id] = tex
	return _room_icons[id]


## Rozmiar ikon (x), liczba kolumn (y) i rzędów (z) dla n ikon w podanym miejscu.
func _icon_grid(n: int, w: float, max_h: float) -> Vector3:
	var s := ICON_MAX
	max_h = maxf(max_h, 14.0)
	while s > 12:
		var cols := maxi(floori(w / (s * 0.82)), 1)
		if ceili(n / float(cols)) * s * 0.82 + s * 0.18 <= max_h:
			break
		s -= 1.0
	var c := maxi(floori(w / (s * 0.82)), 1)
	return Vector3(s, c, ceili(n / float(c)))


## Ikony w rzędach, wyśrodkowane w podanym prostokącie (lekko na siebie zachodzą).
func _draw_icons(c: Control, names: Array, area: Rect2, grid: Vector3) -> void:
	var s := grid.x
	var cols := int(grid.y)
	var step := s * 0.82
	var n := names.size()
	for i in n:
		var row := i / cols
		var in_row := mini(cols, n - row * cols)
		var x := area.get_center().x - (in_row - 1) * step / 2.0 + (i % cols) * step
		var y := area.position.y + s / 2.0 + row * step
		var tex := _icon(names[i])
		if tex:
			c.draw_texture_rect(tex, Rect2(x - s / 2.0, y - s / 2.0, s, s), false)


func _icon(name: String) -> Texture2D:
	if not _icons.has(name):
		var path := ICON_DIR + name + ".png"
		_icons[name] = load(path) if ResourceLoader.exists(path) else null
	return _icons[name]


## Prostokąt (piksele planu na ekranie) każdej części planu.
func _room_boxes(img: Image, px: float) -> Dictionary:
	var lo := {}
	var hi := {}
	var sum := {}
	var cnt := {}
	for y in img.get_height():
		for x in img.get_width():
			var idx := int(round(img.get_pixel(x, y).r * 255.0))
			if idx == 0:
				continue
			if not lo.has(idx):
				lo[idx] = Vector2i(x, y)
				hi[idx] = Vector2i(x, y)
				sum[idx] = Vector2.ZERO
				cnt[idx] = 0
			else:
				lo[idx] = lo[idx].min(Vector2i(x, y))
				hi[idx] = hi[idx].max(Vector2i(x, y))
			sum[idx] += Vector2(x, y)
			cnt[idx] += 1
	var out := {}
	for idx in lo:
		out[idx] = Rect2(Vector2(lo[idx]) * px, Vector2(hi[idx] - lo[idx] + Vector2i.ONE) * px)
	# punkt na pewno wewnątrz obszaru (np. korytarza w kształcie L): piksel najbliższy środka ciężkości
	var best := {}
	var best_d := {}
	for y in img.get_height():
		for x in img.get_width():
			var idx := int(round(img.get_pixel(x, y).r * 255.0))
			if idx == 0:
				continue
			var d: float = Vector2(x, y).distance_squared_to(sum[idx] / float(cnt[idx]))
			if not best_d.has(idx) or d < best_d[idx]:
				best_d[idx] = d
				best[idx] = Vector2(x, y)
	for idx in best:
		out["in%d" % idx] = (best[idx] + Vector2(0.5, 0.5)) * px
	return out


## Kto stoi w którym pokoju: postacie (Characters/*) ze wszystkich scen pokoi.
## Sceny tekstowe (.tscn) czytamy jako tekst - wczytanie sceny ciągnęłoby za sobą
## wielkie obrazki tła i mapa otwierałaby się kilka sekund.
static func _scan_cast() -> void:
	var dir := DirAccess.open(ROOM_DIR)
	if dir == null:
		return
	for f in dir.get_files():
		var remapped := f.ends_with(".remap")
		f = f.trim_suffix(".remap")
		if not f.ends_with(".tscn") or f.begins_with("_"):
			continue
		var list := _cast_from_text(ROOM_DIR + f) if not remapped else _cast_from_scene(ROOM_DIR + f)
		if not list.is_empty():
			_cast[f.get_basename()] = list
	# uczniowie rozstawieni przez fabułę (pokoje 3D i korytarze, np. w czasie wolnym)
	for room in STORY_CAST.CAST:
		var list: Array = _cast.get(room, [])
		for e in STORY_CAST.CAST[room]:
			var bd := str(e.get("behind_door", ""))
			if bd != "":          # siedzi u siebie: ikonka na jej / jego pokoju w akademiku
				var own: Array = _cast.get(bd, [])
				own.append({"name": str(e.get("who", "")), "show_if": str(e.get("show_if", ""))})
				_cast[bd] = own
				continue
			list.append({"name": str(e.get("who", "")), "show_if": str(e.get("show_if", ""))})
		_cast[room] = list


static func _cast_from_text(path: String) -> Array:
	var text := FileAccess.get_file_as_string(path)
	if not text.begins_with("[gd_scene"):
		return _cast_from_scene(path)              # scena binarna (np. po eksporcie)
	var list := []
	var info := {}
	for line in text.split("
"):
		if line.begins_with("["):
			if not info.is_empty():
				list.append(info)
			info = {}
			if line.begins_with("[node ") and line.contains('parent="Characters"'):
				info = {"name": _attr(line, "name"), "show_if": ""}
		elif not info.is_empty():
			if line.begins_with("label = "):
				var v := _attr(line, "label")
				if v != "":
					info.name = v
			elif line.begins_with("show_if = "):
				info.show_if = _attr(line, "show_if")
	if not info.is_empty():
		list.append(info)
	return list


## wartość w cudzysłowie po `klucz=` albo `klucz = `
static func _attr(line: String, key: String) -> String:
	var re := RegEx.create_from_string(key + r'\s*=\s*"((?:[^"\\]|\\.)*)"')
	var m := re.search(line)
	return m.get_string(1).c_unescape() if m else ""


static func _cast_from_scene(path: String) -> Array:
	var scene := load(path) as PackedScene
	if scene == null:
		return []
	var st := scene.get_state()
	var list := []
	for i in st.get_node_count():
		if String(st.get_node_path(i, true)) != "./Characters":
			continue
		var info := {"name": String(st.get_node_name(i)), "show_if": ""}
		for k in st.get_node_property_count(i):
			match st.get_node_property_name(i, k):
				&"label":
					if String(st.get_node_property_value(i, k)) != "":
						info.name = String(st.get_node_property_value(i, k))
				&"show_if":
					info.show_if = String(st.get_node_property_value(i, k))
		list.append(info)
	return list


func _update_here() -> void:
	_here.clear()
	if Flow.mode != Flow.Mode.FREE:
		return
	if _cast.is_empty():
		_scan_cast()
	for room in _cast:
		var id := _map_id(room)
		var names: Array = _here.get(id, [])
		for info in _cast[room]:
			if GameState.check(info.show_if) and not names.has(info.name) \
					and not GameState.examined.has(GameState.walk_off_key(info.name, info.show_if)):
				names.append(info.name)
		if not names.is_empty():
			_here[id] = names


## Pokój na planie: pokoje uczniów leżą w akademiku.
static func _map_id(room_id: String) -> String:
	if room_id.begins_with("dorm_"):
		for f in DATA.FLOORS:              # pokój ucznia narysowany na planie
			for r in f.rooms:
				if r.id == room_id:
					return room_id
		return "dorms"
	return room_id


## Dzieli napis na 1-2 linie mieszczące się w szerokości; [] gdy się nie da.
func _fit(text: String, max_w: float, size: int) -> Array:
	if LABEL_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_w:
		return [text]
	var words := text.split(" ")
	var best: Array = []
	var best_w := INF
	for i in range(1, words.size()):
		var a := " ".join(words.slice(0, i))
		var b := " ".join(words.slice(i))
		var w := maxf(LABEL_FONT.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x,
				LABEL_FONT.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		if w <= max_w and w < best_w:
			best = [a, b]
			best_w = w
	return best


# ---------- obsługa ----------

func refresh() -> void:
	_update_help()
	_update_here()
	for v in _views:
		v.labels.queue_redraw()
	var here := -1
	for i in _views.size():
		var cur := _indices_of(_views[i], _map_id(Router.current_room_id))
		if not cur.is_empty() and here < 0:
			here = i
		_views[i].mat.set_shader_parameter("current", _id_list(cur))
	if Hud.ICOFFIN.prologue():
		here = 0                           # prolog: tylko parter
	show_floor(here if here >= 0 else _floor)


func show_floor(index: int) -> void:
	_floor = wrapi(index, 0, _views.size())
	_zoom = 1.0
	_pan = Vector2.ZERO
	for i in _views.size():
		_views[i].tex.visible = i == _floor
		_tabs[i].disabled = i == _floor
	var f: Dictionary = DATA.FLOORS[_floor]
	_floor_big.text = TAB_NAMES.get(f.key, f.key)
	_floor_name.text = f.title
	_set_hover(_views[_floor], -1)
	_apply_zoom()


# ---------- przybliżanie i przesuwanie ----------

func _apply_zoom() -> void:
	var view: TextureRect = _views[_floor].tex
	var content := view.size * _zoom
	var lim := ((content - _clip.size) / 2.0).max(Vector2.ZERO)
	_pan = _pan.clamp(-lim, lim)
	view.scale = Vector2.ONE * _zoom
	view.position = ((_clip.size - content) / 2.0 + _pan).round()


## Przybliż o factor, tak żeby punkt pod `at` (współrzędne obszaru planu) został w miejscu.
func _zoom_at(at: Vector2, factor: float) -> void:
	var view: TextureRect = _views[_floor].tex
	var p := (at - view.position) / _zoom
	_zoom = clampf(_zoom * factor, 1.0, ZOOM_MAX)
	_pan = at - p * _zoom - (_clip.size - view.size * _zoom) / 2.0
	_apply_zoom()
	_set_hover(_views[_floor], _room_at(_views[_floor], (at - view.position) / _zoom))


## Wspólna obsługa kółka i przeciągania; pos = współrzędne obszaru planu.
## Zwraca true, gdy zdarzenie zostało zużyte.
func _nav_input(event: InputEvent, pos: Vector2) -> bool:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var f: float = event.factor if event.factor > 0.0 else 1.0
			_zoom_at(pos, pow(ZOOM_STEP, f if event.button_index == MOUSE_BUTTON_WHEEL_UP else -f))
			return true
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if event.pressed and _drag_button == 0:
				_drag_button = event.button_index
				_drag_from = event.global_position
				_dragging = event.button_index != MOUSE_BUTTON_LEFT
			elif not event.pressed and event.button_index == _drag_button:
				_drag_button = 0
				if _dragging:
					_dragging = false
					return true
	return false


func _input(event: InputEvent) -> void:
	# przeciąganie śledzimy globalnie, żeby działało też poza planem
	if not visible or _drag_button == 0 or not event is InputEventMouseMotion:
		return
	if not _dragging and event.global_position.distance_to(_drag_from) > DRAG_START:
		_dragging = true
		_press_idx = -1
		_press_pin = ""
	if _dragging:
		_pan += event.relative
		_apply_zoom()


func _on_clip_input(event: InputEvent) -> void:
	if _nav_input(event, event.position):
		accept_event()


func _process(delta: float) -> void:
	if not visible:
		return
	_update_marker(delta)
	if live or not get_window().has_focus():
		return
	var lt := 0.0
	var rt := 0.0
	for d in Input.get_connected_joypads():
		lt = maxf(lt, Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT))
		rt = maxf(rt, Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT))
	var r := Pad.right_stick()
	var z := (rt if rt > 0.15 else 0.0) - (lt if lt > 0.15 else 0.0)
	if absf(z) > 0.05:
		var at := _clip.get_local_mouse_position()
		if not Rect2(Vector2.ZERO, _clip.size).has_point(at):
			at = _clip.size / 2.0
		_zoom_at(at, exp(z * 2.2 * delta))
	if r != Vector2.ZERO:
		_pan -= r * 1100.0 * delta
		_apply_zoom()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or live or true:        # bez przełączania pięter (mapa pokazuje tylko bieżące)
		return
	if event.is_action_pressed("ui_left"):
		show_floor(_floor - 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		show_floor(_floor + 1)
		get_viewport().set_input_as_handled()


func _room_at(v: Dictionary, pos: Vector2) -> int:
	var img: Image = v.img
	var cell := Vector2i((pos / v.tex.size * Vector2(img.get_size())).floor())
	if cell.x < 0 or cell.y < 0 or cell.x >= img.get_width() or cell.y >= img.get_height():
		return -1
	var idx := int(round(img.get_pixel(cell.x, cell.y).r * 255.0))
	if not v.rooms.has(idx) or String(v.rooms[idx].id) == "":
		return -1
	return idx


func _on_floor_input(event: InputEvent, v: Dictionary) -> void:
	var view: TextureRect = v.tex
	if _nav_input(event, view.position + event.position * _zoom):
		accept_event()
		return
	if event is InputEventMouseMotion:
		if not _dragging:
			_set_pin_hover(v, _pin_at(v, event.position))
			_set_hover(v, _room_at(v, event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# szybka podróż tylko przez pinezki; klik działa przy puszczeniu, jeśli plan nie był przeciągany
		if event.pressed:
			_press_pin = _pin_at(v, event.position)
			return
		var id := _pin_at(v, event.position)
		if id == "" or id != _press_pin:
			return
		_press_pin = ""
		accept_event()
		if id == _map_id(Router.current_room_id):
			Hud.toggle_map()
		elif id == Flow.story_scene_room():     # obowiązkowa scena czeka: bez skrótu
			Hud.toast("Everyone's waiting there. I should walk over myself.")
		elif Router.room_exists(id):
			Hud.toggle_map()
			var lock := GameState.room_lock(id)
			if lock != "":                  # fabuła: tam jeszcze nie wolno
				Flow.play(lock)
			else:
				Router.go_to(id)


var _press_pin := ""

func _set_pin_hover(v: Dictionary, id: String) -> void:
	if id == _pin_hover:
		return
	_pin_hover = id
	v.labels.queue_redraw()


## Lista numerów części planu dla shadera (stała długość 16, reszta -1).
func _id_list(a: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(16)
	out.fill(-1)
	for i in mini(a.size(), 16):
		out[i] = int(a[i])
	return out


func _set_hover(v: Dictionary, idx: int) -> void:
	_hover = idx
	var r: Dictionary = v.rooms.get(idx, {})
	var id := String(r.get("id", ""))
	_hover_ok = idx >= 0 and not Hud.ICOFFIN.prologue() and (id.begins_with("@") or Router.room_exists(id))
	v.mat.set_shader_parameter("hovered", _id_list(_indices_of(v, id) if idx >= 0 else []))
	v.mat.set_shader_parameter("hover_ok", true)
	v.tex.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _pin_hover != "" else Control.CURSOR_ARROW
	if idx < 0:
		_room_name.text = ""
		_room_info.text = ""
		var cur := _current_name()
		if cur != "":
			_room_name.text = cur
			_room_info.text = "You are here."
			var who: Array = _here.get(_map_id(Router.current_room_id), []).filter(func(n): return n != PLAYER)
			if not who.is_empty():
				_room_info.text += "\n\nHere: " + ", ".join(who) + "."
		return
	var name := String(r.label)
	if id.begins_with("@"):
		var target: Dictionary = DATA.FLOORS[int(id.substr(1))]
		_room_name.text = "Stairs"
		_room_info.text = ""
		return
	_room_name.text = "Hallways" if _is_hall(id) else _title(name)
	if String(r.sub) != "" and not _is_hall(id):
		_room_name.text += "\n(" + String(r.sub) + ")"
	if _indices_of(v, id).has(_indices_of(v, _map_id(Router.current_room_id)).front() if not _indices_of(v, _map_id(Router.current_room_id)).is_empty() else -2):
		_room_info.text = "You are here."
	elif _pin_hover != "" and _pin_hover == Flow.story_scene_room():
		_room_info.text = "No fast travel here right now. Walk there yourself."
	elif _pin_hover != "":
		_room_info.text = "Click GO to go there."
	else:
		_room_info.text = ""
	var who: Array = _here.get(id, []).filter(func(n): return n != PLAYER)
	if not who.is_empty():
		_room_info.text += "\n\nHere: " + ", ".join(who) + "."


## Wszystkie części planu należące do miejsca id (np. pokoje i korytarz akademika).
## Korytarze piętra (hall_*) liczą się jako jedno miejsce.
func _indices_of(v: Dictionary, id: String) -> Array:
	var out := []
	if id == "":
		return out
	for idx in v.rooms:
		var rid := String(v.rooms[idx].id)
		if rid == id or (_is_hall(id) and _is_hall(rid)):
			out.append(idx)
	return out


static func _is_hall(id: String) -> bool:
	return id.begins_with("hall_")


func _current_name() -> String:
	for v in _views:
		for idx in v.rooms:
			var r: Dictionary = v.rooms[idx]
			if r.id != "" and r.id == _map_id(Router.current_room_id):
				return "Hallways" if _is_hall(String(r.id)) else _title(String(r.label))
	return ""


func _title(s: String) -> String:
	var w := s.split(" ")
	for i in w.size():
		if w[i] != "":
			w[i] = w[i].left(1).to_upper() + w[i].substr(1)
	return " ".join(w)


## Dla pada: czy celownik jest nad klikalnym pokojem (zwalnia celownik).
func pad_on_target() -> bool:
	return visible and _pin_hover != ""


# ---------- mapa na żywo (korytarze) ----------

## on = true: półprzezroczysta, bez przyciemnienia, klikanie przechodzi do gry.
func set_live(on: bool) -> void:
	live = on
	_dim.color.a = 0.0 if on else 1.0
	modulate.a = 0.45 if on else 1.0      # półprzezroczysta: można chodzić z otwartą mapą
	var filt := Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	# na żywo żaden element mapy nie łapie myszy: ruch myszą obraca kamerę w korytarzu
	_set_mouse_ignored(self, on)
	_clip.mouse_filter = filt
	for v in _views:
		(v.tex as TextureRect).mouse_filter = filt
	for t in _tabs:
		t.mouse_filter = filt
	_update_marker(0.0)


var _saved_filters := {}

func _set_mouse_ignored(n: Node, on: bool) -> void:
	if n is Control:
		var c := n as Control
		if on:
			if not _saved_filters.has(c):
				_saved_filters[c] = c.mouse_filter
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		elif _saved_filters.has(c):
			c.mouse_filter = _saved_filters[c]
	for ch in n.get_children():
		_set_mouse_ignored(ch, on)
	if not on and n == self:
		_saved_filters.clear()


func _update_marker(delta: float) -> void:
	_blink += delta
	var scene := get_tree().current_scene
	if live and not (scene is Node3D):
		set_live(false)                # wyszliśmy z korytarza - zwykła mapa nie zostaje na ekranie
		hide()
		return
	_marker_at = scene.call("map_position") if scene and scene.has_method("map_position") else {}
	if live and Router.current_room_id != _live_room:
		_live_room = Router.current_room_id     # przeszliśmy do innego korytarza: nowe podświetlenie
		refresh()
	if _marker_at.is_empty():
		if _marker.get_parent():
			_marker.get_parent().remove_child(_marker)
		return
	# piętro, na którym jest ten korytarz (i które ma przeliczenie świat -> mapa)
	var fi := -1
	for i in DATA.FLOORS.size():
		var f: Dictionary = DATA.FLOORS[i]
		if not f.has("world"):
			continue
		for r in f.rooms:
			if r.id == _marker_at.room:
				fi = i
	if fi < 0:
		if _marker.get_parent():
			_marker.get_parent().remove_child(_marker)
		return
	var w: Dictionary = DATA.FLOORS[fi].world
	var at: Vector2 = _marker_at.world
	var look: Vector2 = _marker_at.dir
	if w.has("places") and w.places.has(_marker_at.room):
		# osobna scena (akademik): położona na planie za swoimi drzwiami
		var pl: Dictionary = w.places[_marker_at.room]
		var right := Vector2(-pl.f.y, pl.f.x)
		at = pl.o + pl.f * (-at.y + float(pl.off)) + right * at.x
		look = pl.f * -look.y + right * look.x
	var map_pos: Vector2 = (at - w.origin) * float(w.px_per_m)
	if live and fi != _floor:
		show_floor(fi)
	var view: TextureRect = _views[fi].tex
	if _marker.get_parent() != view:
		if _marker.get_parent():
			_marker.get_parent().remove_child(_marker)
		view.add_child(_marker)
	_marker.position = map_pos
	_marker.set_meta("dir", look)
	_marker.queue_redraw()


func _draw_marker() -> void:
	if _marker_at.is_empty():
		return
	var d: Vector2 = _marker.get_meta("dir", _marker_at.dir)
	if d == Vector2.ZERO:
		d = Vector2.UP
	var r := 9.0 + sin(_blink * 6.0) * 1.5
	_marker.draw_circle(Vector2.ZERO, r + 7.0, Color(PINK, 0.25))
	var side := Vector2(-d.y, d.x)
	var tip := d * 14.0
	var pts := PackedVector2Array([tip, -d * 7.0 + side * 9.0, -d * 2.0, -d * 7.0 - side * 9.0])
	_marker.draw_colored_polygon(pts, PINK)
	pts.append(tip)
	_marker.draw_polyline(pts, INK, 2.5, true)
