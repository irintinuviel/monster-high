extends Control
## Zszyte serca Frankie na rozprawie (GameState.trial_hp kawałków, po 2 na serce).
## Pełny kawałek jest różowy, stracony ciemny. Grafika: art/ui/trial/heart_*.png
## (tools/trial_heart.py). Umiejętności z game/data/skills.gd dodają serce albo ratują przed pierwszą stratą.

const OUTLINE := preload("res://art/ui/trial/heart_outline.png")
const PIECE_A := preload("res://art/ui/trial/heart_a.png")
const PIECE_B := preload("res://art/ui/trial/heart_b.png")
const FULL := Color("ff4fae")
const EMPTY := Color(0.24, 0.14, 0.28)
const SIDE := 84.0
const GAP := 10.0

var _lost_anim := -1.0        # 0..1 animacja tracenia kawałka
var _lost_piece := -1
var _drop := Vector2.ZERO
var _count := 0
var _lucky := 0.0             # s, napis LUCKY BOLT!


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count = GameState.TRIAL_HEARTS
	size = Vector2(_count * SIDE + (_count - 1) * GAP, SIDE)


## Traci jeden kawałek z animacją (błysk i odpadający kawałek).
func lose_piece() -> void:
	if GameState.trial_hp <= 0:
		return
	if GameState.has_skill("lucky") and not GameState.lucky_used:
		GameState.lucky_used = true
		_lucky = 2.2
		Sfx.play("lucky_bolt")
		return
	GameState.trial_hp -= 1
	GameState.trial_hits += 1
	_lost_piece = GameState.trial_hp
	_lost_anim = 0.0
	_drop = Vector2.ZERO
	Sfx.play("heart_lose")


func _process(delta: float) -> void:
	_lucky = maxf(_lucky - delta, 0.0)
	var n := GameState.trial_hp_max() / 2
	if n != _count:                               # dodatkowe serce: rząd rośnie w lewo
		position.x -= (n - _count) * (SIDE + GAP) * scale.x
		size.x += (n - _count) * (SIDE + GAP)
		_count = n
	if _lost_anim >= 0.0:
		_lost_anim += delta / 0.9
		if _lost_anim >= 1.0:
			_lost_anim = -1.0
			_lost_piece = -1
	queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if _lucky > 0.0:
		var a := minf(_lucky * 3.0, 1.0)
		var at := Vector2(0, SIDE + 66 - 14.0 * minf((2.2 - _lucky) * 6.0, 1.0))
		draw_string_outline(Fonts.CREEPY, at, "LUCKY BOLT!", HORIZONTAL_ALIGNMENT_RIGHT, size.x, 62, 14, Color(0.08, 0.03, 0.12, a))
		draw_string(Fonts.CREEPY, at, "LUCKY BOLT!", HORIZONTAL_ALIGNMENT_RIGHT, size.x, 62, Color("ffd23c", a))
	for i in _count:
		var pos := Vector2(i * (SIDE + GAP), 0)
		var low := GameState.trial_hp <= 2 and i * 2 < GameState.trial_hp
		if low:                                   # ostatnie kawałki: serce bije
			var k := 1.0 + 0.06 * maxf(sin(t * 7.0), 0.0)
			pos -= Vector2(SIDE, SIDE) * (k - 1.0) / 2.0
			_heart(pos, SIDE * k, i)
		else:
			_heart(pos, SIDE, i)


func _heart(pos: Vector2, side: float, i: int) -> void:
	var r := Rect2(pos, Vector2(side, side))
	# jasna obwódka, żeby serce było widać na ciemnym tle
	for off in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
		draw_texture_rect(OUTLINE, Rect2(pos + off, r.size), false, Color(1, 1, 1, 0.55))
	for part in 2:
		var piece := i * 2 + part
		var tex: Texture2D = PIECE_A if part == 0 else PIECE_B
		var col := FULL if piece < GameState.trial_hp else EMPTY
		draw_texture_rect(tex, r, false, col)
		if piece == _lost_piece and _lost_anim >= 0.0:
			# odpadający różowy kawałek: błysk, potem spada i blednie
			var k := _lost_anim
			var flash := Color(1, 1, 1, 1.0 - k * 2.0) if k < 0.5 else Color(1, 1, 1, 0)
			var fall := Vector2(14.0 * k, 90.0 * k * k)
			var c := FULL.lerp(Color.WHITE, flash.a)
			c.a = 1.0 - k
			draw_texture_rect(tex, Rect2(pos + fall, r.size), false, c)
	draw_texture_rect(OUTLINE, r, false)
