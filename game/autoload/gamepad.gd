extends Node
## Obsługa pada (autoload "Pad").
##
## Pad emuluje mysz i klawiaturę, więc wszystko, co działa myszą, działa też padem:
##   lewa gałka      celownik (zwalnia nad postaciami, drzwiami i przyciskami)
##                   w korytarzu 3D: chodzenie
##   prawa gałka     przewijanie pokoju / rozglądanie się w korytarzu / przewijanie list /
##                   na mapie: przesuwanie planu
##   LT / RT         na mapie: oddal / przybliż
##   A (Cross)       klik: strzał, rozmowa, dalej w dialogu, wybór
##   B (Circle)      Esc: wstecz / zamknij
##   Start/Options   Tab: iCoffin
##   Back/Share      M: mapa
##   Y (Triangle)    E: dowody
##   krzyżak         strzałki (menu iCoffina, listy, przewijanie, zakładki karty ucznia)
##   LB / RB         PageUp / PageDown (poprzedni / następny uczeń na karcie)
##   RT / L3         bieg w korytarzu
## Gra sama przełącza się między padem a myszą (zmienna active).

const DEADZONE := 0.18
const CURSOR_SPEED := 1500.0       # px/s przy pełnym wychyleniu (w pikselach ekranu gry)
const AIM_SLOWDOWN := 0.4          # mnożnik prędkości nad celem
const WHEEL_INTERVAL := 0.07
const DEVICE_EMU := 77             # znacznik emulowanych kliknięć myszy
const DEVICE_KEYBOARD := 16        # domyślne akcje ui_* Godota przyjmują tylko klawisze z tego urządzenia

## true, gdy ostatnio używano pada (do podpowiedzi i blokad zależnych od urządzenia)
var active := false

var _cursor := Vector2(-1, -1)
var _warp_pos := Vector2(-1000, -1000)
var _warp_time := 0
var _wheel_t := 0.0
var _pending_keys: Array = []      # emulowane klawisze, których _input nie ma brać za klawiaturę

const KEYS := {
	JOY_BUTTON_B: KEY_ESCAPE,
	JOY_BUTTON_START: KEY_TAB,
	JOY_BUTTON_BACK: KEY_M,
	JOY_BUTTON_Y: KEY_E,
	JOY_BUTTON_RIGHT_STICK: KEY_H,     # chowanie interfejsu w dialogu
	JOY_BUTTON_X: KEY_Q,               # tryb skanowania w pokoju
	JOY_BUTTON_LEFT_SHOULDER: KEY_PAGEUP,
	JOY_BUTTON_RIGHT_SHOULDER: KEY_PAGEDOWN,
	JOY_BUTTON_DPAD_UP: KEY_UP,
	JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
	JOY_BUTTON_DPAD_LEFT: KEY_LEFT,
	JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Domyślne akcje ui_* Godota mają własne przypisania pada; usuwamy je, żeby
	# przycisk nie działał podwójnie (raz sam, raz przez emulowany klawisz/klik).
	for action in InputMap.get_actions():
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
				InputMap.action_erase_event(action, ev)


func _input(event: InputEvent) -> void:
	if event.device == DEVICE_EMU:
		return
	if event is InputEventKey:
		var id := [event.physical_keycode, event.pressed]
		if _pending_keys.has(id):
			_pending_keys.erase(id)
			return
	if event is InputEventJoypadButton:
		active = true
		_on_button(event)
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) > 0.5:
			active = true
	elif event is InputEventMouseMotion:
		# ruch wywołany naszym przesunięciem kursora nie przełącza na mysz
		if event.position.distance_to(_warp_pos) < 4.0 or Time.get_ticks_msec() - _warp_time < 40:
			return
		if event.relative.length() > 2.0:
			active = false
			_cursor = Vector2(-1, -1)
	elif event is InputEventKey or event is InputEventMouseButton:
		active = false


func _on_button(ev: InputEventJoypadButton) -> void:
	match ev.button_index:
		JOY_BUTTON_A:
			# w iCoffinie A zatwierdza zaznaczony kafelek (nawigacja krzyżakiem), gdzie indziej klika
			# (na pełnoekranowej karcie ucznia A znów klika)
			if (Hud._icoffin != null and Hud._icoffin.is_open() and not Hud._icoffin.is_report_open()) 					or Hud.is_confirm_open() or Hud.menu_open():
				_key(KEY_ENTER, ev.pressed)
			else:
				_click(ev.pressed)
		_:
			if KEYS.has(ev.button_index):
				_key(KEYS[ev.button_index], ev.pressed)


func _click(pressed: bool) -> void:
	var m := InputEventMouseButton.new()
	m.device = DEVICE_EMU
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = pressed
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	m.position = _window_mouse()
	m.global_position = m.position
	Input.parse_input_event(m)


func _key(code: Key, pressed: bool) -> void:
	var k := InputEventKey.new()
	k.device = DEVICE_KEYBOARD
	_pending_keys.append([code, pressed])
	k.keycode = code
	k.physical_keycode = code
	k.pressed = pressed
	Input.parse_input_event(k)


## Pozycja kursora we współrzędnych okna. Input.parse_input_event oczekuje właśnie ich
## (Godot sam przelicza je na piksele gry 1920x1080); pozycja z get_mouse_position() jest
## już przeliczona, więc przy oknie innym niż 1920x1080 klik trafiałby obok celownika.
func _window_mouse() -> Vector2:
	return get_viewport().get_final_transform() * get_viewport().get_mouse_position()


func _wheel(up: bool) -> void:
	for pressed in [true, false]:
		var m := InputEventMouseButton.new()
		m.device = DEVICE_EMU
		m.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
		m.pressed = pressed
		m.factor = 1.0
		m.position = _window_mouse()
		m.global_position = m.position
		Input.parse_input_event(m)


# ---------- gałki ----------

func _stick(x_axis: JoyAxis, y_axis: JoyAxis) -> Vector2:
	var v := Vector2.ZERO
	for d in _pads():
		var s := Vector2(Input.get_joy_axis(d, x_axis), Input.get_joy_axis(d, y_axis))
		if s.length() > v.length():
			v = s
	var l := v.length()
	if l < DEADZONE:
		return Vector2.ZERO
	# deadzone odcięty i krzywa kwadratowa: drobne ruchy są precyzyjne
	var t := clampf((l - DEADZONE) / (1.0 - DEADZONE), 0.0, 1.0)
	return v / l * t * t


func _pads() -> Array[int]:
	var p := Input.get_connected_joypads()
	return p if not p.is_empty() else [0] as Array[int]


## Lewa gałka (z deadzone i krzywą), długość 0..1.
func left_stick() -> Vector2:
	return _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)


## Prawa gałka (z deadzone i krzywą), długość 0..1.
func right_stick() -> Vector2:
	return _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)


## Bieg w korytarzu: prawy spust albo wciśnięta lewa gałka.
func run_held() -> bool:
	for d in _pads():
		if Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.5 or Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_STICK):
			return true
	return false


func _process(delta: float) -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return                 # korytarz 3D sam czyta gałki
	var vp := get_viewport()
	# --- celownik ---
	var l := left_stick()
	if l != Vector2.ZERO and get_window().has_focus():
		active = true
		var size := vp.get_visible_rect().size
		if _cursor.x < 0:
			_cursor = vp.get_mouse_position()
		var speed := CURSOR_SPEED * (AIM_SLOWDOWN if _on_target() else 1.0)
		_cursor = (_cursor + l * speed * delta).clamp(Vector2.ZERO, size - Vector2.ONE)
		_warp_pos = _cursor
		_warp_time = Time.get_ticks_msec()
		vp.warp_mouse(_cursor)
	# --- prawa gałka w nakładkach (iCoffin, mapa, dowody): kółko myszy ---
	var r := right_stick()
	_wheel_t -= delta
	var map_open: bool = Hud._map != null and Hud._map.visible      # mapa sama czyta gałkę (przesuwanie)
	if absf(r.y) > 0.3 and Hud.overlay_open() and not map_open and _wheel_t <= 0.0:
		_wheel(r.y < 0)
		_wheel_t = WHEEL_INTERVAL / absf(r.y)


## Czy celownik jest nad czymś, w co można kliknąć (postać, obiekt, drzwi, przycisk).
func _on_target() -> bool:
	if Hud.is_tooltip_visible():
		return true
	if Hud._map != null and Hud._map.call("pad_on_target"):
		return true
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered is BaseButton:
		return true
	var scene := get_tree().current_scene
	if scene:
		var cast := scene.get_node_or_null("Characters")
		if cast and cast.get("_hovered") != null:
			return true
		if scene.get("_hover") is RefCounted:      # pokój-wycinanka
			return true
	return false
