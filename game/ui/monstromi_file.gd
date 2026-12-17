extends CanvasLayer
## Monstromi File: plik o ofierze w iCoffinie (jak Monokuma File w Danganronpie).
##
## W osi czasu:  [signal arg="file 1 Lagoona"]   - numer pliku i imię ofiary (klucz z report_cards.gd)
##               [signal arg="file off"]          - chowa plik (chowa się też sam na końcu osi czasu)
## Przebieg: iCoffin w okienku przedmiotu -> ściemnienie -> zbliżenie na przechylony iCoffin,
## ekran rozmazany z napisem MONSTROMI FILE, przesunięcie "odblokowania" -> karta ofiary.
## Dialog leci dalej nad plikiem (plik jest pod oknem dialogu).

const DIR := "res://art/ui/icoffin/v2/"          # ten sam iCoffin co w grze (icoffin.gd)
const SCREEN := Rect2(63, 62, 474, 636)          # ekran w frame.png (jak w icoffin.gd)
const PINK := Color("#ff2e9a")
const INK := Color("#141018")
const CARDS := preload("res://game/data/report_cards.gd")
const SPRITES := {
	"Abbey": "ABB", "Clawd": "CWD", "Clawdeen": "CLD", "Cleo": "CLE", "Deuce": "DEU", "Draculaura": "DRA",
	"Frankie": "FRA", "Ghoulia": "GHO", "Heath": "HEA", "Jackson": "JAC", "Lagoona": "LAG", "Operetta": "OPE",
	"Rochelle": "ROC", "Scarah": "SCA", "Spectra": "SPE", "Toralei": "TOR",
}
const GRAY_SHADER := """shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(vec3(l * 1.05), c.a);
}"""

var _device: Control
var _cover: Control
var _sweep: ColorRect
var _bg: ColorRect
var _pages: Control          # strona Victim i strona Situation obok siebie (przewijane w bok)
var _tab1: Label
var _tab2: Label
var _tab_line: ColorRect
var _situation := ""


## Przewinięcie na stronę Situation (sygnał "file situation").
func show_situation() -> void:
	if _pages == null:
		return
	Dialogic.paused = true
	Sfx.play("file_page")
	var w := SCREEN.size.x
	var tw := create_tween().set_parallel()
	tw.tween_property(_pages, "position:x", -w, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_tab_line, "position:x", _tab2.position.x - 6, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_tab_line, "size:x", _tab2.get_minimum_size().x + 12, 0.5)
	tw.tween_property(_tab1, "modulate", Color(1, 1, 1, 0.45), 0.3)
	tw.tween_property(_tab2, "modulate", Color.WHITE, 0.3)
	_tab2.add_theme_color_override("font_color", PINK)
	_tab1.add_theme_color_override("font_color", Color.WHITE)
	await tw.finished
	Dialogic.paused = false


## Cały przebieg otwarcia. Dialog stoi, dopóki plik się nie otworzy.
func open(num: int, victim: String, evidence_id := "") -> void:
	if evidence_id != "":
		var path := "res://game/data/kule/%s.tres" % evidence_id
		if ResourceLoader.exists(path):
			_situation = load(path).description
	Dialogic.paused = true
	Sfx.play("file_get")
	Hud.show_item(_item_picture())
	await get_tree().create_timer(1.3).timeout
	await Hud.fade_out(0.4)
	Hud.hide_item()
	_build(num, victim)
	await Hud.fade_in(0.4)
	await _unlock()
	Dialogic.paused = false


## iCoffin w całości na jasnym tle 16:9 (do okienka z przedmiotem).
func _item_picture() -> Texture2D:
	var img := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	img.fill(Color("#f3e6f0"))
	var dev: Image = (load(DIR + "frame.png") as Texture2D).get_image()
	if dev.is_compressed():
		dev.decompress()
	dev.convert(Image.FORMAT_RGBA8)
	var h := 640
	dev.resize(int(dev.get_width() * h / float(dev.get_height())), h, Image.INTERPOLATE_LANCZOS)
	img.blend_rect(dev, Rect2i(Vector2i.ZERO, dev.get_size()), Vector2i((1280 - dev.get_width()) / 2, 40))
	return ImageTexture.create_from_image(img)


func close() -> void:
	await Hud.fade_out(0.3)
	queue_free()
	await Hud.fade_in(0.3)


func _build(num: int, victim: String) -> void:
	_bg = ColorRect.new()                        # stół, na którym leży iCoffin
	_bg.color = Color("#2a1830")
	_bg.size = Vector2(1920, 1080)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	var vign := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.32, 0.5, 0.55))
	g.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.55, 0.35)
	gt.fill_to = Vector2(1.1, 1.0)
	vign.texture = gt
	vign.size = Vector2(1920, 1080)
	vign.stretch_mode = TextureRect.STRETCH_SCALE
	vign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vign)

	var frame_tex: Texture2D = load(DIR + "frame.png")
	_device = Control.new()
	_device.size = frame_tex.get_size()
	_device.pivot_offset = _device.size / 2
	_device.scale = Vector2.ONE * 1.3
	_device.rotation_degrees = -9.0
	_device.position = Vector2(985, 448) - _device.size / 2
	_device.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_device)
	var shadow := TextureRect.new()
	shadow.texture = frame_tex
	shadow.modulate = Color(0, 0, 0, 0.45)
	shadow.position = Vector2(22, 26)
	_device.add_child(shadow)
	var frame := TextureRect.new()                # obudowa pod ekranem (jej niebieska szyba jest zasłaniana)
	frame.texture = frame_tex
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_device.add_child(frame)
	var mask := TextureRect.new()
	mask.texture = load(DIR + "screen_mask.png")
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_device.add_child(mask)
	var screen := Control.new()
	screen.position = SCREEN.position
	screen.size = SCREEN.size
	mask.add_child(screen)
	_page(screen, num, victim)
	# zasłona przed odblokowaniem: rozmyty ekran z tytułem
	_cover = Control.new()
	_cover.size = SCREEN.size
	screen.add_child(_cover)
	var haze := ColorRect.new()
	haze.color = Color(1, 1, 1, 0.82)
	haze.size = SCREEN.size
	_cover.add_child(haze)
	var block := ColorRect.new()
	block.color = Color(1.0, 0.18, 0.6, 0.75)
	block.position = Vector2(0, 300)
	block.size = Vector2(SCREEN.size.x, 200)
	_cover.add_child(block)
	var title := _label(_cover, "MONSTROMI\nFILE %02d" % num, Fonts.HEADER, 58, INK)
	title.position = Vector2(30, 140)
	title.size = Vector2(SCREEN.size.x - 60, 150)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sweep = ColorRect.new()                     # pasek "odblokowania" przesuwany palcem
	_sweep.color = Color(1, 1, 1, 0.95)
	_sweep.size = Vector2(16, 120)
	_sweep.position = Vector2(SCREEN.size.x - 40, 60)
	_cover.add_child(_sweep)


## Karta ofiary na ekranie iCoffina.
func _page(screen: Control, num: int, victim: String) -> void:
	var w := SCREEN.size.x
	var bg := ColorRect.new()
	bg.color = INK
	bg.size = SCREEN.size
	screen.add_child(bg)
	var head := _label(screen, "MONSTROMI FILE %02d" % num, Fonts.HEADER, 34, Color.WHITE)
	head.position = Vector2(0, 26)
	head.size = Vector2(w, 44)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# strony przewijane w bok, pod nagłówkiem i zakładkami
	var clip := Control.new()
	clip.position = Vector2(0, 116)
	clip.size = Vector2(w, SCREEN.size.y - 116)
	clip.clip_contents = true
	screen.add_child(clip)
	_pages = Control.new()
	_pages.position = Vector2(0, -116)
	_pages.size = Vector2(w * 2, SCREEN.size.y)
	clip.add_child(_pages)
	_situation_page(Vector2(w, 0))
	# zakładki
	_tab1 = _label(screen, "Victim", Fonts.BOLD, 22, PINK)
	_tab1.position = Vector2(110, 78)
	_tab_line = ColorRect.new()
	_tab_line.color = PINK
	_tab_line.position = Vector2(104, 108)
	_tab_line.size = Vector2(_tab1.get_minimum_size().x + 12, 4)
	screen.add_child(_tab_line)
	_tab2 = _label(screen, "Situation", Fonts.BOLD, 22, Color.WHITE)
	_tab2.modulate = Color(1, 1, 1, 0.45)
	_tab2.position = Vector2(270, 78)
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.25)
	sep.position = Vector2(20, 114)
	sep.size = Vector2(w - 40, 2)
	screen.add_child(sep)
	screen = _pages                               # reszta strony Victim przewija się razem z nią
	# postać w szarości
	var code: String = SPRITES.get(victim, "")
	var path := "res://art/sprites/%s/%s_00_neutral.png" % [code, code]
	if code != "" and ResourceLoader.exists(path):
		var spr := TextureRect.new()
		spr.texture = load(path)
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		spr.position = Vector2(w * 0.42, 120)
		spr.size = Vector2(w * 0.58, 360)
		var sm := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = GRAY_SHADER
		sm.shader = sh
		spr.material = sm
		screen.add_child(spr)
	# pieczątka DEAD
	var stamp := Control.new()
	stamp.position = Vector2(40, 140)
	stamp.size = Vector2(170, 130)
	stamp.draw.connect(func():
		var c := Vector2(85, 65)
		var d := PackedVector2Array([c + Vector2(0, -60), c + Vector2(80, 0), c + Vector2(0, 60), c + Vector2(-80, 0), c + Vector2(0, -60)])
		stamp.draw_polyline(d, PINK, 5.0, true)
		stamp.draw_line(c + Vector2(-62, -46), c + Vector2(62, 46), PINK, 7.0, true)
		stamp.draw_line(c + Vector2(62, -46), c + Vector2(-62, 46), PINK, 7.0, true))
	screen.add_child(stamp)
	var dead := _label(stamp, "DEAD", Fonts.HEADER, 46, Color.WHITE)
	dead.add_theme_color_override("font_outline_color", PINK)
	dead.add_theme_constant_override("outline_size", 10)
	dead.size = Vector2(170, 130)
	dead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dead.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dead.rotation_degrees = -12.0
	dead.pivot_offset = dead.size / 2
	# imię i nazwisko
	var full: String = Hud.FULL_NAMES.get(victim, victim)
	var name_l := _label(screen, full.replace(" ", "\n"), Fonts.NAME, 46, Color.WHITE)
	name_l.position = Vector2(30, 262)
	name_l.size = Vector2(w * 0.55, 130)
	# różowa tabelka z podstawowymi danymi
	var card: Dictionary = CARDS.CARDS.get(victim, {})
	var rows := [
		["Height", (str(card.get("height", "")) + " cm") if card.get("height", "") != "" else "???"],
		["Weight", (str(card.get("weight", "")) + " kg") if card.get("weight", "") != "" else "???"],
		["Monster Type", str(card.get("type", "???"))],
		["Age", str(card.get("age", "???"))],
	]
	var top := 396.0
	var title_bar := _label(screen, "Basic Info", Fonts.BOLD, 20, PINK)
	title_bar.position = Vector2(62, top - 30)
	for i in rows.size():
		var y := top + i * 37.0
		var r := ColorRect.new()
		r.color = PINK if i % 2 == 0 else Color("#d81b84")
		r.position = Vector2(56, y)
		r.size = Vector2(w - 112, 35)
		screen.add_child(r)
		var k := _label(screen, rows[i][0], Fonts.BOLD, 20, INK)
		k.position = Vector2(68, y + 4)
		var v := _label(screen, rows[i][1], Fonts.BOLD, 20, Color.WHITE)
		v.position = Vector2(w * 0.48, y + 4)
		v.size = Vector2(w * 0.48, 30)
		v.clip_text = true


## Strona Situation: opis z Kuli Prawdy (czas i przyczyna śmierci).
func _situation_page(at: Vector2) -> void:
	var w := SCREEN.size.x
	var box := Control.new()
	box.position = at
	box.size = SCREEN.size
	_pages.add_child(box)
	var title := _label(box, "Situation", Fonts.NAME, 40, PINK)
	title.position = Vector2(60, 140)
	var bar := ColorRect.new()
	bar.color = PINK
	bar.position = Vector2(56, 196)
	bar.size = Vector2(w - 112, 4)
	box.add_child(bar)
	var txt := _label(box, "", Fonts.BOLD, 23, Color.WHITE)    # tekst dopiero po ustawieniu zawijania
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.position = Vector2(64, 216)
	txt.size = Vector2(w - 128, 360)
	txt.add_theme_constant_override("line_spacing", 6)
	txt.text = _situation if _situation != "" else "???"


## Palec przesuwa pasek w dół, rozmyty ekran znika i pokazuje się karta.
func _unlock() -> void:
	var tw := create_tween()
	tw.tween_property(_sweep, "position:y", SCREEN.size.y - 200, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_sweep, "size:y", 200.0, 0.6)
	await tw.finished
	Sfx.play("file_open")
	var t2 := create_tween()
	t2.tween_property(_cover, "modulate:a", 0.0, 0.35)
	t2.parallel().tween_property(_device, "scale", Vector2.ONE * 1.33, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t2.finished
	_cover.queue_free()


func _label(parent: Node, text: String, font: Font, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
