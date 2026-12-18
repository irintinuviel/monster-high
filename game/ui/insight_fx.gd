extends Node
## Nakładki przejścia "Frankie odkrywa coś ważnego" (polecenie `trial insight` w sali rozpraw):
## powidoki z prześwietleniem na całym ekranie.
## Kamerę obsługuje trial_hall.gd.

const ECHO := preload("res://game/ui/insight_echo.gdshader")

var _echo_layer: CanvasLayer
var _echo: ColorRect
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
	_box_speed(6.0)                               # okno z tekstem wskakuje od razu, w trakcie błysku
	get_tree().create_timer(0.8).timeout.connect(_box_speed.bind(1.0))
	if _tw:
		_tw.kill()
	_echo.visible = true
	_tw = create_tween()
	_tw.tween_method(_set_power, 0.0, 1.0, 0.13)  # narasta w 4 klatki filmu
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


func _exit_tree() -> void:
	_box_speed(1.0)


func _set_power(v: float) -> void:
	(_echo.material as ShaderMaterial).set_shader_parameter("power", v)
