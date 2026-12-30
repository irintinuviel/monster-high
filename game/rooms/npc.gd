class_name RoomNpc
extends Sprite2D
## Postać stojąca w pokoju, w którą można „strzelić” celownikiem, żeby z nią
## porozmawiać. Trafienie liczy się tylko na nieprzezroczystych pikselach sprite'a,
## więc klikasz w samą postać, a nie w prostokąt wokół niej.
##
## Pozycja węzła = punkt między stopami (offset sprite'a jest tak ustawiony).
## Węzeł musi być dzieckiem węzła ze skryptem cast.gd, który ustawia światło,
## cienie i paralaksę (setup_look).

const LIGHT_SHADER := preload("res://game/rooms/character_light.gdshader")
const SHADOW_SHADER := preload("res://game/rooms/character_shadow.gdshader")

## Imię postaci (do skryptów; nie jest pokazywane po najechaniu celownikiem).
@export var label := ""
## Oś czasu rozmowy, np. "talk_cleo".
@export var timeline := ""
## Etykieta w tej samej osi czasu dla kolejnych rozmów (pusta = cała rozmowa od nowa).
## Pierwsza rozmowa powinna kończyć się [end_timeline] przed tą etykietą.
@export var repeat_label := "again"
## Warunek widoczności, np. "!ch1.zbrodnia" (składnia jak w Prop/Hotspot).
@export var show_if := ""

## Głębia: 0 = najdalej od kamery, 1 = najbliżej (ustawia cast.gd z pozycji stóp).
var depth := 1.0
## Pozycja bez przesunięcia paralaksy.
var base_position := Vector2.ZERO

var _hover := false
var _tween: Tween


func _ready() -> void:
	base_position = position
	refresh_state(false)


func refresh_state(_animated: bool) -> void:
	visible = GameState.check(show_if)
	if not visible:
		set_hover(false)


## Światło pokoju i cienie na podłodze. Wywołuje cast.gd.
func setup_look(cast: Node, light_x: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = LIGHT_SHADER
	mat.set_shader_parameter("tint", cast.light_tint)
	mat.set_shader_parameter("floor_shade", cast.floor_shade)
	mat.set_shader_parameter("haze_color", cast.haze_color)
	mat.set_shader_parameter("haze", cast.haze)
	mat.set_shader_parameter("depth", depth)
	material = mat
	var feet := _feet_width()
	# miękki cień kontaktowy pod stopami
	var contact := Sprite2D.new()
	contact.texture = _contact_texture(cast.contact_shadow)
	contact.scale = Vector2(feet * 1.5, feet * 0.32) / 128.0
	contact.position = Vector2(0, -feet * 0.02)
	contact.show_behind_parent = true
	add_child(contact)
	# rzucony cień sylwetki: spłaszczony, odwrócony, odchylony od źródła światła
	if cast.cast_shadow > 0.0:
		var sh := Sprite2D.new()
		sh.texture = texture
		sh.centered = centered
		sh.offset = offset
		sh.scale = Vector2(1.0, -cast.shadow_length)
		var away := clampf((global_position.x - light_x) / 1400.0, -1.0, 1.0)
		sh.skew = away * 0.9
		var smat := ShaderMaterial.new()
		smat.shader = SHADOW_SHADER
		smat.set_shader_parameter("opacity", cast.cast_shadow * lerpf(0.7, 1.0, depth))
		sh.material = smat
		sh.show_behind_parent = true
		add_child(sh)


## Miękka elipsa cienia (GradientTexture2D tworzony w kodzie nie rysuje się
## w rendererze Compatibility, więc obrazek liczymy sami; wspólny dla wszystkich).
static var _contact_cache := {}

static func _contact_texture(strength: float) -> Texture2D:
	if _contact_cache.has(strength):
		return _contact_cache[strength]
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(0.05, 0.02, 0.08, a * a * (3.0 - 2.0 * a) * strength))
	var tex := ImageTexture.create_from_image(img)
	_contact_cache[strength] = tex
	return tex


## Szerokość stóp w pikselach tekstury (do cienia kontaktowego).
func _feet_width() -> float:
	if texture.has_meta("feet"):          # policzone już przy budowaniu sprite'a (story_cast.gd)
		return texture.get_meta("feet")
	var img := texture.get_image()
	if img == null:
		return texture.get_width() * 0.4
	if img.is_compressed():
		img.decompress()
	var bottom := int(-offset.y) - 1
	var x0 := img.get_width()
	var x1 := 0
	for y in range(maxi(bottom - int(img.get_height() * 0.05), 0), mini(bottom + 1, img.get_height()), 2):
		for x in range(0, img.get_width(), 3):
			if img.get_pixel(x, y).a > 0.5:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
	return float(x1 - x0) if x1 > x0 else texture.get_width() * 0.4


## Czy punkt ekranu trafia w nieprzezroczysty piksel postaci.
func hit(global_point: Vector2) -> bool:
	return visible and is_pixel_opaque(to_local(global_point))


func set_hover(on: bool) -> void:
	if on == _hover:
		return
	_hover = on
	self_modulate = Color(1.25, 1.2, 1.3) if on else Color.WHITE


## Efekt trafienia: błysk postaci. Zwraca czas trwania efektu.
func flash() -> float:
	if _tween:
		_tween.kill()
	self_modulate = Color(2.2, 1.6, 2.0)
	_tween = create_tween()
	_tween.tween_property(self, "self_modulate", Color.WHITE, 0.3)
	return 0.3


func talk() -> void:
	if Flow.is_hangout_target(label):
		Flow.hang_out(label)
		return
	var key := "%s/%s" % [Router.current_room_id, name]
	var again := GameState.examined.has(key) and repeat_label != ""
	GameState.examined[key] = true
	if timeline != "":
		Flow.play(timeline, repeat_label if again else "")
