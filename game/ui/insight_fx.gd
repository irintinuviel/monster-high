extends Node
## Nakładki przejścia "Frankie odkrywa coś ważnego" (polecenie `trial insight` w sali rozpraw):
## powidoki z prześwietleniem na całym ekranie i kolczasta krawędź za oknem dialogu.
## Kamerę obsługuje trial_hall.gd.

const ECHO := preload("res://game/ui/insight_echo.gdshader")
const PINK := Color("ff3fb4")
const VIOLET := Color("a24bff")

var _echo_layer: CanvasLayer
var _echo: ColorRect
var _spike_layer: CanvasLayer
var _spikes: Control
var _grow := 0.0
var _t := 0.0
var _tw: Tween


func _ready() -> void:
	_echo_layer = CanvasLayer.new()
	_echo_layer.layer = 95                        # nad dialogiem: smuży się też tekst
	add_child(_echo_layer)
	_echo = ColorRect.new()
	_echo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_echo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = ECHO
	_echo.material = m
	_echo_layer.add_child(_echo)
	_echo.visible = false


func start() -> void:
	_make_spikes()
	_box_speed(6.0)                               # okno z tekstem wskakuje od razu, w trakcie błysku
	get_tree().create_timer(0.8).timeout.connect(_box_speed.bind(1.0))
	if _tw:
		_tw.kill()
	_echo.visible = true
	_tw = create_tween()
	_tw.tween_method(_set_power, 0.0, 1.0, 0.13)  # narasta w 4 klatki filmu
	_tw.parallel().tween_property(self, "_grow", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_interval(0.3)
	_tw.tween_method(_set_power, 1.0, 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(_echo.hide)


func _box_speed(v: float) -> void:
	var layout = get_tree().get_meta("dialogic_layout_node", null) if is_inside_tree() else null
	if is_instance_valid(layout):
		for a in layout.find_children("*", "AnimationPlayer", true, false):
			a.speed_scale = v


func stop() -> void:
	_box_speed(1.0)
	if _tw:
		_tw.kill()
	_echo.visible = false
	_tw = create_tween()
	_tw.tween_property(self, "_grow", 0.0, 0.12)
	_tw.tween_callback(func():
		if is_instance_valid(_spike_layer):
			_spike_layer.queue_free())


func _exit_tree() -> void:
	_box_speed(1.0)
	if is_instance_valid(_spike_layer):
		_spike_layer.queue_free()


func _set_power(v: float) -> void:
	(_echo.material as ShaderMaterial).set_shader_parameter("power", v)


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_spikes):
		_spikes.queue_redraw()


func _make_spikes() -> void:
	if is_instance_valid(_spike_layer):
		_spike_layer.queue_free()
	_grow = 0.0
	_spike_layer = CanvasLayer.new()
	get_tree().root.add_child(_spike_layer)
	# ta sama warstwa co okno dialogu, ale wcześniej w drzewie = za oknem
	var layout = get_tree().get_meta("dialogic_layout_node", null)
	if is_instance_valid(layout) and layout.get_parent() == _spike_layer.get_parent():
		_spike_layer.layer = layout.get("layer") if layout.get("layer") != null else 1
		_spike_layer.get_parent().move_child(_spike_layer, layout.get_index())
	_spikes = Control.new()
	_spikes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spike_layer.add_child(_spikes)
	_spikes.draw.connect(_draw_spikes)


func _row(seed_v: int, tall: float, step: float) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var pts := PackedVector2Array([Vector2(110, 870)])
	var x := 130.0
	while x < 1920.0:
		var mid := 1.0 - 0.5 * absf(x - 1000.0) / 900.0           # najwyższe pod postacią
		var h := rng.randf_range(0.55, 1.0) * tall * mid * _grow * (1.0 + 0.05 * sin(_t * 7.0 + x))
		pts.append(Vector2(x + rng.randf_range(0.3, 0.7) * step, 825.0 - h))
		pts.append(Vector2(x + step, 832.0 - rng.randf_range(0.0, 0.2) * tall * _grow))
		x += step
	pts.append(Vector2(1960, 870))
	return pts


func _draw_spikes() -> void:
	if _grow <= 0.02:
		return
	for r in [[5, 150.0, 118.0, Color(0.2, 0.02, 0.3, 0.75), VIOLET], [11, 105.0, 92.0, Color(0.5, 0.02, 0.32, 0.9), PINK]]:
		var pts := _row(r[0], r[1], r[2])
		var line := pts.slice(1, pts.size() - 1)
		for i in range(0, line.size() - 1):                       # wypełnienie trapezami (bez triangulacji)
			_spikes.draw_colored_polygon(PackedVector2Array([line[i], line[i + 1], Vector2(line[i + 1].x, 872), Vector2(line[i].x, 872)]), r[3])
		_spikes.draw_polyline(line, Color(r[4], 0.35), 16.0)
		_spikes.draw_polyline(line, Color(r[4], 0.9), 6.0)
		_spikes.draw_polyline(line, Color(1, 0.88, 1.0), 2.0)
