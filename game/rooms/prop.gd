class_name Prop
extends Sprite2D
## Obrazek na scenie pokoju, który może się pojawiać i znikać zależnie od fabuły
## (ciało, kałuża, przesunięty mebel, dowód leżący na podłodze).

## Warunek widoczności, np. "ch1.zbrodnia", "!ch1.sprzatniete", "ch1.a & !ch1.b".
@export var show_if := ""
## Animacja „wskoczenia” przy wejściu do pokoju i przy pojawieniu się w trakcie gry.
@export var pop_in := true

var _base_scale := Vector2.ONE
var _base_pos := Vector2.ZERO


func _ready() -> void:
	_base_scale = scale
	_base_pos = position
	visible = GameState.check(show_if)


func refresh_state(animated: bool) -> void:
	var should := GameState.check(show_if)
	if should == visible:
		return
	visible = should
	if should and animated and pop_in:
		appear()


func appear(delay := 0.0) -> void:
	scale = _base_scale * 0.2
	position = _base_pos + Vector2(0, -40)
	modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "scale", _base_scale, 0.35).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", _base_pos, 0.35).set_delay(delay).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.15).set_delay(delay)
