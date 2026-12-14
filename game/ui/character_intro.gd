extends CanvasLayer
## Plansza przedstawienia postaci (jak w Danganronpie): postać w aktualnej pozie
## na swoim tle, za nią kręcąca się kaseta w jej kolorze, imię na czarnym pasie
## i tytuł pod spodem.
##
## Wywołanie z osi czasu Dialogic:  [signal arg="intro Clawdeen"]
## (Flow wstrzymuje dialog, pokazuje planszę i wznawia po jej zamknięciu.)
## Plansza znika razem z końcem swojej muzyki (bez muzyki: po DEFAULT_TIME sekundach)
## albo po kliknięciu / Enter / Spacji.
##
## Dane postaci (pełne imię, tytuł, kolor kasety) są w INTROS poniżej.
## Tło = wzór postaci z paska bocznego, z którego wygenerowano duży, ostry obraz
## bez powtarzających się krawędzi: art/ui/intro/bg_<Postać>.png.

const NAME_FONT := Fonts.NAME
const TITLE_FONT := Fonts.GOTHIC
const DIR := "res://art/ui/intro/"
const DEFAULT_TIME := 4.4   # cały czas planszy, gdy postać nie ma muzyki
const FADE_OUT := 0.3
## Tła bg_<Postać>.png mają 4x rozdzielczość wzoru; 2.6 / 4 = ta sama wielkość wzoru
## co wcześniej, ale ostra (na ekranie 1440p to ~1:1). Generator:
## _backup_placeholdery/intro_backgrounds_hq.py
const BG_SCALE := 0.65

## postać -> [pełne imię (\n = nowa linia), tytuł, kolor kasety]
const INTROS := {
	"Abbey": ["ABBEY\nBOMINABLE", "Daughter of The Yeti", Color("#9fd8f5")],
	"Clawd": ["CLAWD\nWOLF", "Son of The Werewolf", Color("#3aa88e")],
	"Clawdeen": ["CLAWDEEN\nWOLF", "Daughter of The Werewolf", Color("#9c8dc3")],
	"Cleo": ["CLEO\nDE NILE", "Daughter of The Mummy", Color("#e8b93c")],
	"Deuce": ["DEUCE\nGORGON", "Son of Medusa", Color("#5cc25c")],
	"Draculaura": ["DRACULAURA", "Daughter of Dracula", Color("#ff6fb0")],
	"Frankie": ["FRANKIE\nSTEIN", "Daughter of Frankenstein", Color("#4aa3e8")],
	"Ghoulia": ["GHOULIA\nYELPS", "Daughter of The Zombies", Color("#D11242")],
	"Heath": ["HEATH\nBURNS", "Son of The Fire Elemental", Color("f56c33ff")],
	"Holt": ["HOLT\nHYDE", "", Color("#e8402e")],
	"Jackson": ["JACKSON\nJEKYLL", "???", Color("c3d448ff")],
	"Lagoona": ["LAGOONA\nBLUE", "Daughter of the Sea Monster", Color("#7ECDC3")],
	"Operetta": ["OPERETTA", "Daughter of The Phantom of the Opera", Color("#d4405a")],
	"Rochelle": ["ROCHELLE\nGOYLE", "Daughter of The Gargoyles", Color("#f4a6c8")],
	"Scarah": ["SCARAH\nSCREAMS", "Daughter of The Banshee", Color("#a8c860")],
	"Spectra": ["SPECTRA\nVONDERGEIST", "Daughter of The Ghosts", Color("bc68beff")],
	"Toralei": ["TORALEI\nSTRIPE", "Daughter of The Werecat", Color("e07856ff")],
}

const REEL_L := Vector2(435, 465)   # środki szpul w obrazku kasety (1263x1128)
const REEL_R := Vector2(807, 492)

signal started    # plansza gotowa, zaczyna się animacja wejścia: moment na start muzyki
signal finished

var _skip := false
var _ready_for_skip := false
var _reels: Array[Node2D] = []
var _cassette: Node2D
var _bg: TextureRect
var _t := 0.0


## Pokaż planszę postaci i poczekaj, aż zniknie. time = ile trwa cała plansza (długość muzyki).
func play(character_id: String, time := DEFAULT_TIME) -> void:
	layer = 30
	var data: Array = INTROS.get(character_id, [character_id.to_upper(), "", Color("#ff6fb0")])
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	# tło: duży obraz wzoru postaci (bez kafli, więc bez szwów), powoli przesuwany
	var pattern_path := DIR + "bg_%s.png" % character_id
	if not ResourceLoader.exists(pattern_path):
		pattern_path = DIR + "bg_default.png"
	_bg = TextureRect.new()
	_bg.texture = load(pattern_path)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bg.size = _bg.texture.get_size()
	_bg.scale = Vector2.ONE * BG_SCALE
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_bg)
	var margin := _bg.size * BG_SCALE - Vector2(1920, 1080)   # ile obrazu wystaje poza ekran
	_bg.position = Vector2.ZERO
	var pan := create_tween()
	pan.tween_property(_bg, "position", -margin, time + 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# czarny ukośny pas z różowymi krawędziami
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([Vector2(-60, 215), Vector2(1980, 345), Vector2(1980, 905), Vector2(-60, 845)])
	band.color = Color(0.03, 0.01, 0.04)
	root.add_child(band)
	for edge in [[Vector2(-60, 215), Vector2(1980, 345)], [Vector2(-60, 845), Vector2(1980, 905)]]:
		var line := Line2D.new()
		line.points = PackedVector2Array(edge)
		line.width = 7
		line.default_color = Color("#ff2e8b")
		root.add_child(line)

	# kaseta za postacią
	_cassette = Node2D.new()
	_cassette.position = Vector2(1090, 450)
	root.add_child(_cassette)
	var col: Color = data[2]
	_add_layer(_cassette, "cassette_color.png", col, Vector2.ZERO)
	_add_layer(_cassette, "cassette_lines.png", Color.WHITE, Vector2.ZERO)
	for side in [["L", REEL_L], ["R", REEL_R]]:
		var reel := Node2D.new()
		reel.position = side[1] - Vector2(1263, 1128) / 2
		_cassette.add_child(reel)
		_add_layer(reel, "reel_%s_color.png" % side[0], col, Vector2.ZERO)
		_add_layer(reel, "reel_%s_lines.png" % side[0], Color.WHITE, Vector2.ZERO)
		_reels.append(reel)

	# postać w aktualnej pozie
	var spr := Sprite2D.new()
	spr.texture = _pose_texture(character_id)
	if spr.texture:
		var used := spr.texture.get_image().get_used_rect()
		var s := 1480.0 / used.size.y                 # postać większa niż ekran, ucięta przy łydkach
		spr.scale = Vector2(s, s)
		spr.centered = false
		spr.offset = -Vector2(used.position.x + used.size.x / 2.0, used.position.y)
		spr.position = Vector2(1440, 40)
	root.add_child(spr)

	# imię i tytuł
	var name_box := Control.new()
	name_box.position = Vector2(110, 330)
	name_box.rotation = deg_to_rad(-2.5)
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(name_box)
	var name_label := Label.new()
	name_label.text = data[0]
	name_label.add_theme_font_override("font", NAME_FONT)
	var size := 118
	while size > 60 and NAME_FONT.get_multiline_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > 820:
		size -= 4
	name_label.add_theme_font_size_override("font_size", size)
	name_label.add_theme_color_override("font_color", Color("#ff2e8b"))
	name_label.add_theme_color_override("font_outline_color", Color.WHITE)
	name_label.add_theme_constant_override("outline_size", 22)
	name_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	name_label.add_theme_constant_override("shadow_offset_x", 6)
	name_label.add_theme_constant_override("shadow_offset_y", 8)
	name_label.add_theme_constant_override("line_spacing", -12)
	name_box.add_child(name_label)
	var title := Label.new()
	title.text = data[1]
	title.add_theme_font_override("font", TITLE_FONT)
	title.add_theme_font_size_override("font_size", 74)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_color_override("font_outline_color", Color("#120a12"))
	title.add_theme_constant_override("outline_size", 12)
	name_box.add_child(title)
	await get_tree().process_frame
	title.position = Vector2(8, name_label.size.y + 6)
	# imię + tytuł wyśrodkowane w pionie na czarnym pasie
	name_box.position.y = 545 - (name_label.size.y + 6 + title.size.y) / 2.0

	var flash := ColorRect.new()
	flash.color = Color.WHITE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)

	# ---- animacja wejścia ----
	started.emit()
	var start := Time.get_ticks_msec()
	var cas_scale := 0.8
	_cassette.scale = Vector2.ONE * 0.4
	_cassette.rotation = deg_to_rad(-30)
	spr.position.x += 700
	name_box.position.x -= 1100
	title.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(flash, "color:a", 0.0, 0.35)
	tw.tween_property(_cassette, "scale", Vector2.ONE * cas_scale, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cassette, "rotation", deg_to_rad(-6), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(spr, "position:x", spr.position.x - 700, 0.45).set_delay(0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(name_box, "position:x", name_box.position.x + 1100, 0.45).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(title, "modulate:a", 1.0, 0.3).set_delay(0.75)
	await get_tree().create_timer(0.6).timeout
	_ready_for_skip = true

	while not _skip and (Time.get_ticks_msec() - start) / 1000.0 < time - FADE_OUT:
		await get_tree().process_frame

	# ---- wyjście ----
	var out := create_tween()
	out.tween_property(root, "modulate:a", 0.0, FADE_OUT)
	await out.finished
	finished.emit()
	queue_free()


func _add_layer(parent: Node2D, file: String, tint: Color, pos: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = load(DIR + file)
	s.modulate = tint
	s.position = pos
	parent.add_child(s)


## Tekstura pełnej postaci w pozie, w której jest teraz w dialogu (albo domyślnej).
func _pose_texture(character_id: String) -> Texture2D:
	var ch: DialogicCharacter = DialogicResourceUtil.get_character_resource(character_id)
	if ch == null:
		return null
	var pose := ""
	var info: Dictionary = Dialogic.Portraits.get_character_info(ch)
	if info.get("joined", false):
		pose = info.get("portrait", "")
	if pose == "" or not ch.portraits.has(pose):
		pose = ch.default_portrait
	var path := str(ch.portraits.get(pose, {}).get("export_overrides", {}).get("image", ""))
	path = path.trim_prefix("\"").trim_suffix("\"").replace("/sprites_half/", "/sprites/")
	return load(path) if ResourceLoader.exists(path) else null


func _process(delta: float) -> void:
	_t += delta
	for r in _reels:
		r.rotation += delta * 3.2
	if _cassette:
		_cassette.position.y = 450 + sin(_t * 2.0) * 10


func _input(event: InputEvent) -> void:
	if not _ready_for_skip:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("dialogic_default_action") or event.is_action_pressed("ui_accept"):
		_skip = true
	if event is InputEventMouseButton or event is InputEventKey:
		get_viewport().set_input_as_handled()
