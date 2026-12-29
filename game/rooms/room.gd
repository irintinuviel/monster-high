class_name Room
extends Node2D
## Bazowy skrypt pokoju. Budowa sceny pokoju (zobacz _room_template.tscn):
##
##   Room (Node2D, ten skrypt)
##   ├─ Background (Sprite2D)   całe namalowane tło, meble są częścią obrazka
##   ├─ Props (Node2D)          rzeczy, które się pojawiają lub znikają (Prop)
##   └─ Hotspots (Node2D)       klikalne obszary (Hotspot) i wyjścia
##
## Gdy zmienna Dialogic zmieni się w trakcie dialogu (np. `set {ch1.zbrodnia} = true`),
## propsy i hotspoty od razu się przeliczają, więc ciało może „wskoczyć” na scenę
## na oczach gracza.
##
## Przewijanie (jak w Danganronpie): gdy tło jest większe niż ekran 1920x1080,
## pokój sam dostaje kamerę. Widok przesuwa się, gdy kursor dojdzie do krawędzi
## ekranu, przy przeciąganiu prawym przyciskiem myszy oraz klawiszami WASD/strzałkami.
## Działa tylko w swobodnym zwiedzaniu; w dialogu widok stoi.

@export var room_id := ""
@export var display_name := ""
## Przy wejściu propsy pojawiają się po kolei z animacją.
@export var assemble_on_enter := true
@export var assemble_step := 0.07
@export var music: AudioStream
## Oś czasu odtwarzana przy pierwszym wejściu do pokoju (tylko w swobodnym zwiedzaniu).
@export var first_visit_timeline := ""
## R (pad: B) pyta "Leave the room?" i przenosi do tego pokoju. Pusty = drzwi na korytarz
## (hall_*); gdy pokój ich nie ma: drzwi, którymi się przyszło, albo pierwsze drzwi pokoju.
## Pokój bez żadnych drzwi i bez exit_room nie ma wyjścia przez Esc.
@export var exit_room := ""
## Drugie tło (np. pusty słoik po żabkach) - używane, gdy spełniony jest warunek
## background_alt_if (jak show_if hotspotów, np. "ch1.zabki_zniknely"). Musi mieć ten sam rozmiar.
@export var background_alt: Texture2D
@export var background_alt_if := ""
@export_group("Przewijanie")
## Gdzie ustawić widok przy wejściu (środek ekranu, w pikselach tła). (-1, -1) = środek tła.
@export var camera_start := Vector2(-1, -1)
## Prędkość przewijania krawędzią ekranu i klawiszami (px/s).
@export var scroll_speed := 1100.0
## Szerokość pasa przy krawędzi ekranu, który przewija widok (px).
@export var edge_margin := 70.0

var _cam: Camera2D
var _area := Vector2.ZERO   # rozmiar tła
var _target := Vector2.ZERO # docelowy środek widoku

static var _visited := {}
var _bg_main: Texture2D


func _ready() -> void:
	Hud.set_room_name(display_name)
	Router.play_room_music(music, true)     # pokoje grają to samo co korytarze (ten sam utwór gra dalej)
	Dialogic.VAR.variable_changed.connect(_on_variable_changed)
	_setup_camera()
	if exit_room == "":
		exit_room = _default_exit()
	_refresh_all(false)
	if assemble_on_enter:
		_assemble()
	if first_visit_timeline != "" and not _visited.has(room_id) and Flow.mode == Flow.Mode.FREE:
		_visited[room_id] = true
		Flow.play.call_deferred(first_visit_timeline)


func _default_exit() -> String:
	var targets: Array[String] = []
	for node in find_children("*", "", true, false):
		var t = node.get("target_room")
		if t is String and t != "" and t != room_id:
			targets.append(t)
	# pokój z drzwiami na korytarz: Esc zawsze wychodzi na korytarz, nigdy w głąb
	# (np. audytorium po powrocie z backstage'u)
	var halls := targets.filter(func(t: String): return t.begins_with("hall_"))
	if not halls.is_empty():
		targets.assign(halls)
	if targets.has(Router.previous_room_id):
		return Router.previous_room_id
	return targets[0] if not targets.is_empty() else ""


func _on_variable_changed(_info: Dictionary) -> void:
	_refresh_all(true)


func _refresh_all(animated: bool) -> void:
	var bg := get_node_or_null("Background") as Sprite2D
	if bg and background_alt:
		if _bg_main == null:
			_bg_main = bg.texture
		bg.texture = background_alt if GameState.check(background_alt_if) else _bg_main
	for node in find_children("*", "", true, false):
		if node.has_method("refresh_state"):
			node.refresh_state(animated)


func _assemble() -> void:
	var delay := 0.0
	for node in find_children("*", "", true, false):
		var prop := node as Prop
		if prop and prop.visible and prop.pop_in:
			prop.appear(delay)
			delay += assemble_step


# ---------- przewijanie ----------

func _setup_camera() -> void:
	var bg := get_node_or_null("Background") as Sprite2D
	if bg == null or bg.texture == null:
		return
	_area = bg.texture.get_size() * bg.scale
	var view := get_viewport_rect().size
	if _area.x <= view.x + 1.0 and _area.y <= view.y + 1.0:
		return  # tło mieści się na ekranie: bez kamery
	_cam = Camera2D.new()
	_cam.position_smoothing_enabled = true
	_cam.position_smoothing_speed = 7.0
	add_child(_cam)
	_cam.make_current()
	_target = _clamp_view(camera_start if camera_start.x >= 0.0 else _area / 2.0)
	_cam.position = _target
	_cam.reset_smoothing()


## Środek widoku tak, żeby kamera nie wyjechała poza tło.
func _clamp_view(p: Vector2) -> Vector2:
	var half := get_viewport_rect().size / 2.0
	return Vector2(
		clampf(p.x, half.x, maxf(half.x, _area.x - half.x)),
		clampf(p.y, half.y, maxf(half.y, _area.y - half.y)))


## Płynnie przesuń widok na punkt pokoju (np. na postać, z którą zaczyna się rozmowa).
func focus_on(point: Vector2) -> void:
	if _cam:
		_target = _clamp_view(point)


func _process(delta: float) -> void:
	if _cam == null:
		return
	if Flow.can_interact() and get_window().has_focus():
		var dir := Vector2.ZERO
		var mouse := get_viewport().get_mouse_position()
		var view := get_viewport_rect().size
		var edge_ok := Rect2(Vector2.ZERO, view).has_point(mouse) \
				and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) \
				and not Hud.mouse_over_ui()
		if edge_ok:
			# im bliżej krawędzi, tym szybciej
			dir.x = -clampf((edge_margin - mouse.x) / edge_margin, 0, 1) + clampf((mouse.x - (view.x - edge_margin)) / edge_margin, 0, 1)
			dir.y = -clampf((edge_margin - mouse.y) / edge_margin, 0, 1) + clampf((mouse.y - (view.y - edge_margin)) / edge_margin, 0, 1)
		var keys := Vector2(
			float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		if keys != Vector2.ZERO:
			dir = keys.normalized()
		var stick := Pad.right_stick()          # prawa gałka pada
		if stick != Vector2.ZERO:
			dir = stick
		if dir != Vector2.ZERO:
			_target = _clamp_view(_target + dir * scroll_speed * delta)
	_cam.position = _target


func _unhandled_input(event: InputEvent) -> void:
	# wyjście z pokoju (R / pad: B)
	if exit_room != "" and Flow.is_leave_key(event) and Flow.can_interact():
		get_viewport().set_input_as_handled()
		Hud.hide_tooltip()
		if await Flow.ask_leave():
			Router.go_to(exit_room, false, true)
		return
	# przeciąganie widoku prawym przyciskiem myszy
	if _cam and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT \
			and Flow.can_interact():
		_target = _clamp_view(_target - event.relative)
		_cam.position = _target
		_cam.reset_smoothing()
