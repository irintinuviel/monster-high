extends Node3D
## Sala rozpraw (3D). Cała sala budowana jest z kodu w _ready().
##
## Krąg mównic w kształcie trumien, za każdą stoi uczeń (sprite = jego portret
## z Dialogic, art/sprites_half/...), a Monstromi siedzi na tronie za kręgiem.
##
## W trakcie dialogu kamera sama obraca się wokół kręgu do osoby, która mówi,
## a sprite tej osoby zmienia minę na portret z kwestii, np.
##     Frankie (objection): That's not true!
## Kwestie narratora (bez postaci) nie ruszają kamery.
## W osiach czasu rozprawy NIE używaj `join` - portrety pokazuje sama sala.
##
## Polecenia (zdarzenie Signal w Dialogic, obsługuje je Flow):
##   trial overview           ujęcie całej sali z góry
##   trial focus <Imię>       kamera na postać bez jej kwestii (np. reakcja)
##   trial pose <Imię> <mina> zmiana miny bez kwestii (np. trial pose Deuce sad)
##   trial dead <Imię>        uczeń nie żyje: zamiast niego na mównicy jego skulette w ramce
##   trial alive <Imię>       cofnięcie powyższego
##   trial shake              wstrząs kamery (np. przy "Objection!")
##   trial cut <Imię>         cięcie (bez przelotu) prosto na postać
##   trial shot <rodzaj>      narzuca ujęcie następnej kwestii: pull (odjazd), push (powolny najazd),
##                            rush (gwałtowny najazd z daleka), slide (przejazd od sąsiada),
##                            rise (zjazd znad głowy), side (z boku, sąsiad na pierwszym planie)
##   trial insight [Imię]     ważne odkrycie (domyślnie Frankie), wstaw tuż przed kwestią: cięcie na
##                            przechylony kadr, szybki najazd z powidokami i błyskiem
##                            na ekranie; kończy się, gdy odezwie się ktoś inny (albo: trial insight off)
##   trial music <nazwa>      zmiana muzyki: dawn sun resurrection heat break hope closing breakthrough
##                            monstromi despair prep stop (game/data/trial_music.gd)
##   trial debate             start dyskusji (Nonstop Debate): szybki obrót kamery po sali
##                            z napisem NONSTOP DEBATE, potem cięcie na pierwszego mówiącego
##   trial wide [Imię]        z czerni wyłania się cała rozmyta sala, łapie ostrość, potem cięcie na
##                            osobę (domyślnie tę, która mówi jako następna); dialog czeka. Po dobrej
##                            odpowiedzi na pytanie, po debacie i po walce dzieje się to samo z siebie
##   trial spin [s] [obroty]  sam obrót bez napisu (dialog czeka), np. trial spin 3.6 2
##   trial mistake            zła odpowiedź gracza (liczy się do wyniku)
##   trial reward [ile]       koniec procesu: Skull Coins za wynik (GameState.trial_reward)
## Każda kwestia dostaje nowe ujęcie (SHOTS): cięcie na mówiącego, czasem szybki ruch, potem
## powolny dryf. Głośne kwestie (wykrzyknik, ostra mina) mają ujęcia gwałtowne, reszta spokojne.
## Po wejściu do sali bez trwającego dialogu odpala się scena pokazowa `intro_timeline`.
## Lista zmarłych jest w GameState.trial_absent i zostaje na kolejne rozprawy.

const NAME_FONT := preload("res://game/ui/dialog/font_name.tres")
const TEX_FLOOR := preload("res://art/corridor/floor_tiles.png")
const TEX_WALL := preload("res://art/corridor/stone_blocks.png")
const TEX_CEIL := preload("res://art/corridor/ceiling.png")
const TEX_WOOD := preload("res://art/corridor/wood_smooth.png")
const TEX_RUG := preload("res://art/corridor/rug_purple.png")
const TEX_BATS := preload("res://art/corridor/bats.png")
const MON_SIT := "res://art/sprites/MON/MON_05_sit.png"
const SKULETTES := "res://art/ui/skulettes/"
const CREST := preload("res://art/trial/mh_crest.png")
const SKULETTE := preload("res://art/ui/present_machine/skulette.png")

## Kolejność miejsc wokół kręgu, zgodnie z ruchem wskazówek zegara,
## zaczynając od miejsca po prawej ręce Monstromi.
const SEATS := ["Frankie", "Clawdeen", "Draculaura", "Lagoona", "Cleo", "Ghoulia", "Abbey", "Spectra",
		"Toralei", "Operetta", "Rochelle", "Scarah", "Heath", "Jackson", "Deuce", "Clawd"]
## Postacie dzielące miejsce z kimś innym (Holt mówi zza mównicy Jacksona).
const SHARED := {"Holt": "Jackson"}

@export var room_id := "trial_hall"
@export var display_name := "Trial Hall"
## jasność sali: lampy, witraże, neony i strop (1.0 = dawna, jasna); postaci nie przyciemnia
@export_range(0.2, 1.2) var brightness := 0.4
## promień kręgu mównic (m)
@export var radius := 3.3
## wysokość postaci na ekranie (m)
@export var figure_height := 1.9
## scena pokazowa po wejściu do sali, gdy nie trwa żaden dialog (puste = brak)
@export var intro_timeline := "trial_intro"

var _seats := {}            # imię -> {pivot, sprite, angle, who}
var _throne_sprite: Sprite3D
var _throne_pos := Vector3.ZERO
var _cam: Camera3D
var _spot: SpotLight3D
var _spot_tween: Tween
var _speaking: Sprite3D
var _t := 0.0
var _shake := 0.0
var talk_bob := false         # true = mówiąca postać podskakuje (wyłączone: postacie stoją nieruchomo)
var close_shot := false       # true w Nonstop Debate: kamera bliżej mówiącego
var debate_shot := false      # true w Nonstop Debate: bliskie, przechylone ujęcia (DEBATE_SHOTS)
var mid_shot := false         # true w pauzie debaty (błąd, koniec okrążenia): trochę dalej
# kamera opisana we współrzędnych walcowych wokół środka sali
var _cam_from := {}
var _cam_to := {}
var _cam_k := 1.0
var _cam_time := 0.6
var _sway := 1.0
var _focus := ""
var _spot_aim := Vector3(0, 0, -2)
# obrót po sali (start dyskusji)
var _spinning := false
var _cut_next := false          # po obrocie pierwsze ujęcie to cięcie, nie przelot
var _spin_from := 0.0
var _spin_k := 0.0
var _spin_turns := 1.5
var _spin_close := -1.0
var _spin_time := 0.0
var _spin_v_far := 0.5         # okrążenia na sekundę
var _spin_v_close := 0.2
signal spin_finished
# ważne odkrycie (trial insight)
const INSIGHT_FX := preload("res://game/ui/insight_fx.gd")
const INSIGHT_TILT := 0.17     # przechył kadru (rad)
const INSIGHT_TIME := 0.75     # czas najazdu (s)
# przejście z widoku całej sali (trial wide)
const WIDE_BLUR := preload("res://game/rooms/wide_blur.gdshader")
const WIDE_TIME := 2.0          # s od czerni do cięcia
const WIDE_RADIUS := 30.0       # rozmycie na początku (px)
var _wide := -1.0               # s od początku przejścia, -1 = nie trwa
var _wide_a := 0.0
# ujęcia mówiących: from -> mid szybko (fast s), potem -> to powoli (slow s)
# d = odległość kamery od postaci (m), side = kąt kamery w bok, look = kąt patrzenia w bok
# (w odstępach między mównicami), up = o ile wyżej patrzy kamera (m)
const SHOTS := {
	"pull": {"from": {"d": 1.3}, "to": {"d": 2.35}, "slow": 4.6},
	"push": {"from": {"d": 2.9}, "to": {"d": 2.45}, "slow": 6.0},
	"rush": {"from": {"d": 3.7}, "mid": {"d": 1.75}, "to": {"d": 1.45}, "fast": 0.55, "slow": 5.0},
	"slide": {"from": {"d": 1.6, "side": 1.0, "look": 1.0}, "mid": {"d": 1.6}, "to": {"d": 1.48}, "fast": 0.45, "slow": 5.0},
	"rise": {"from": {"d": 1.8, "up": 1.5}, "mid": {"d": 1.75}, "to": {"d": 1.6}, "fast": 0.6, "slow": 5.0},
	"side": {"from": {"d": 1.9, "side": 1.15, "look": 0.22}, "to": {"d": 2.15, "side": 0.75, "look": 0.12}, "slow": 5.0},
	# ujęcia pytań (game/ui/trial_question.gd), poza losowaniem; roll = przechył znikający z czasem
	"question": {"from": {"d": 3.7, "side": 0.75, "look": 0.2, "up": -0.45}, "to": {"d": 1.9, "side": 0.1, "up": -0.3}, "slow": 16.0, "roll": 0.12},
	"evidence": {"from": {"d": 1.6, "up": -0.12}, "to": {"d": 1.25, "up": -0.12}, "slow": 14.0, "roll": 0.05},
	# ujęcia Nonstop Debate; roll z hold = przechył zostaje, w stronę zależną od _sway
	"debate_a": {"from": {"d": 1.6, "side": 0.16, "look": 0.04}, "to": {"d": 1.38, "side": 0.12, "look": 0.02}, "slow": 8.0, "roll": 0.13, "hold": true},
	"debate_b": {"from": {"d": 1.35, "side": -0.16, "look": -0.03}, "to": {"d": 1.5, "side": -0.1, "look": -0.02}, "slow": 8.0, "roll": -0.15, "hold": true},
	"debate_c": {"from": {"d": 1.75, "side": 0.24, "look": 0.06}, "to": {"d": 1.5, "side": 0.18, "look": 0.04}, "slow": 8.0, "roll": 0.1, "hold": true},
	"hit": {"from": {"d": 0.95, "side": 0.06, "look": 0.06}, "mid": {"d": 1.2, "side": 0.1, "look": 0.1}, "to": {"d": 1.35, "side": 0.12, "look": 0.12}, "fast": 0.4, "slow": 3.0, "roll": 0.05, "hold": true},
	"after": {"from": {"d": 4.6, "side": -0.9, "look": -0.3, "up": 0.15}, "to": {"d": 4.4, "side": -0.8, "look": -0.25, "up": 0.15}, "slow": 4.0, "roll": -0.3, "hold": true},
	"answer": {"from": {"d": 1.75}, "to": {"d": 1.5}, "slow": 5.0},
}
const DEBATE_SHOTS := ["debate_a", "debate_b", "debate_c"]
const SHOTS_LOUD := ["rush", "rush", "slide", "rise"]
const SHOTS_CALM := ["pull", "pull", "push", "side", "slide"]
const LOUD_POSES := ["objection", "pointing", "angry", "shocked", "defensive", "scary", "furious"]
var _shot := {}                # trwające ujęcie (puste = kamera porusza się jak w _cam_state)
var _shot_kind := ""
var _shot_next := ""           # narzucone przez "trial shot"
var _shot_t := 0.0
var _loud := false             # czy bieżąca kwestia jest głośna
var _insight := ""             # kto ma teraz swoją chwilę
var _insight_k := 0.0
var _insight_fx: Node


func _ready() -> void:
	Hud.set_room_name(display_name)
	Hud.set_trial_mode(true)
	if Router.next_music != null:
		Router.play_room_music(null)               # muzyka zamówiona przez "room trial_hall <plik>"
	else:
		Hud.trial_music(GameState.trial_mood, 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_environment()
	_build_shell()
	_build_arena()
	_build_throne()
	for i in SEATS.size():
		_build_stand(SEATS[i], _seat_angle(i))
	_finish_booths()
	_build_camera()
	if Dialogic.has_subsystem("Text"):
		Dialogic.Text.about_to_show_text.connect(_on_text)
		Dialogic.Text.text_finished.connect(_on_text_finished)
	Dialogic.timeline_ended.connect(_on_timeline_ended)
	if intro_timeline != "" and Dialogic.current_timeline == null and not SaveGame.loading:
		focus("Frankie", true)                     # scena pokazowa zaczyna się od zbliżenia na Frankie
		get_tree().create_timer(0.5).timeout.connect(func():
			if is_inside_tree() and Dialogic.current_timeline == null:
				Flow.play(intro_timeline))
	else:
		overview(true)


func _exit_tree() -> void:
	Hud.set_trial_mode(false)
	Hud.trial_music("stop", 0.6)               # muzyka rozprawy nie wychodzi z sali
	if Dialogic.has_subsystem("Text") and Dialogic.Text.about_to_show_text.is_connected(_on_text):
		Dialogic.Text.about_to_show_text.disconnect(_on_text)
		Dialogic.Text.text_finished.disconnect(_on_text_finished)
	if Dialogic.timeline_ended.is_connected(_on_timeline_ended):
		Dialogic.timeline_ended.disconnect(_on_timeline_ended)
	if _spinning or _wide >= 0.0:
		Dialogic.paused = false


func _on_timeline_ended() -> void:
	overview()


## kąt miejsca: 0 = tron (północ, -Z), rośnie zgodnie z ruchem wskazówek zegara;
## tron stoi w przerwie między pierwszym a ostatnim miejscem
func _seat_angle(i: int) -> float:
	return TAU * (i + 0.5) / SEATS.size()


func _ring(angle: float, r: float, y := 0.0) -> Vector3:
	return Vector3(sin(angle) * r, y, -cos(angle) * r)


# ---------- polecenia z dialogu ----------

func trial_command(args: PackedStringArray) -> void:
	if args.is_empty():
		return
	var who := args[1] if args.size() > 1 else ""
	match args[0]:
		"overview":
			overview()
		"focus":
			focus(who)
		"pose":
			if args.size() > 2:
				_set_pose(who, args[2])
		"dead", "alive":
			_refresh_absent(SHARED.get(who, who))
		"shake":
			_shake = 1.0
			Sfx.play("trial_shake")
		"cut":
			focus(who, true)
		"shot":
			if SHOTS.has(who):
				_shot_next = who
			else:
				push_warning("trial shot: unknown shot \"%s\"" % who)
		"insight":
			if who == "off":
				_end_insight()
			else:
				insight(who if who != "" else "Frankie")
		"debate":
			if who != "off":                   # "debate off" zostaje dla zgodności, nic nie robi
				Hud.trial_music("heat", 0.3)
				# ok. 1,5 okrążenia z daleka, potem równy przejazd z bliska przy twarzach
				# (0,3 okrążenia, 12 s = tempo na pełne okrążenie), który kończy się
				# dokładnie na osobie mówiącej jako następna
				spin(2.9, 1.75, "NONSTOP DEBATE", 1.5, 12.0, _next_speaker_angle())
		"music":
			Hud.trial_music(who)
		"wide":
			wide(who if who != "" else next_speaker())
		"spin":
			# trial spin [sekundy] [obroty]
			var turns := float(args[2]) if args.size() > 2 and args[2].is_valid_float() else 1.5
			spin(float(who) if who.is_valid_float() else 3.0, turns)


## Widok całej sali zza pleców uczniów: wyłania się z czerni rozmyty, łapie ostrość, kamera
## powoli najeżdża i cięcie na osobę. from_black: ekran jest już czarny (po BREAK!).
func wide(who: String, from_black := false) -> void:
	var seat_name: String = SHARED.get(who, who)
	if _wide >= 0.0 or _spinning or not (_seats.has(seat_name) or who == "Monstromi"):
		return
	var paused_before: bool = Dialogic.paused
	Dialogic.paused = true
	if Dialogic.has_subsystem("Text"):
		Dialogic.Text.hide_textbox(true)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var veil := ColorRect.new()
	veil.size = get_viewport().get_visible_rect().size
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = WIDE_BLUR
	m.set_shader_parameter("light", 0.0 if from_black else 1.0)
	veil.material = m
	layer.add_child(veil)
	if not from_black:
		var out := create_tween()
		out.tween_method(func(v: float): m.set_shader_parameter("light", v), 1.0, 0.0, 0.22)
		await out.finished
	_end_insight()
	var frame_was: bool = Hud._frame.visible
	Hud.set_frame_visible(false)
	_wide_a = _seats[seat_name].angle if _seats.has(seat_name) else 0.0
	_wide = 0.0
	_cam.fov = 58.0
	if _seats.has(seat_name):
		_highlight(_seats[seat_name].sprite, _seats[seat_name].sprite.global_position, true)
	Sfx.play("trial_wide")
	while _wide < WIDE_TIME:
		m.set_shader_parameter("light", smoothstep(0.05, 0.85, _wide))
		m.set_shader_parameter("radius", WIDE_RADIUS * (1.0 - smoothstep(0.65, 1.2, _wide)))
		await get_tree().process_frame
		if _wide > 0.3 and Input.is_action_just_pressed("dialogic_default_action"):
			break                                         # klik albo Enter pomija
	_wide = -1.0
	layer.queue_free()
	Hud.set_frame_visible(frame_was)
	if _shot_next == "":
		_shot_next = "push"
	focus(who, true)
	Dialogic.paused = paused_before


func _wide_camera() -> void:
	var e := 1.0 - pow(1.0 - clampf(_wide / WIDE_TIME, 0.0, 1.0), 1.6)
	_cam.position = _ring(_wide_a + PI + 0.1, radius + lerpf(3.4, 2.2, e), lerpf(3.5, 2.75, e))
	_cam.look_at(_ring(_wide_a, radius * 0.55, 0.95))


## Kto odezwie się zaraz po bieżącym zdarzeniu dialogu; "" = nikt albo wcześniej jest inna scena.
func next_speaker() -> String:
	var events: Array = Dialogic.current_timeline_events
	for i in range(Dialogic.current_event_idx + 1, events.size()):
		var ev = events[i]
		if ev is DialogicTextEvent:
			return String(ev.character.resource_path).get_file().get_basename() if ev.character else ""
		if ev is DialogicSignalEvent:
			var arg := str(ev.argument)
			if not (arg.begins_with("trial music") or arg.begins_with("trial pose") or arg.begins_with("sfx")):
				return ""
		elif not ev is DialogicVoiceEvent:
			return ""
	return ""


## Ważne odkrycie: kamera tnie na szeroki, przechylony kadr i gwałtownie najeżdża na postać.
func insight(who := "Frankie") -> void:
	var seat_name: String = SHARED.get(who, who)
	if not _seats.has(seat_name):
		return
	_end_insight()
	var s: Dictionary = _seats[seat_name]
	var a: float = s.angle
	_focus = seat_name
	_cut_next = false
	_cam.fov = 52.0
	_highlight(s.sprite, s.sprite.global_position, true)
	_insight = seat_name
	_insight_k = 0.0
	_move_cam({"a": a, "r": radius - 1.6, "h": 1.5, "look": _ring(a, radius + SPRITE_BACK, figure_height * 0.68)}, true)
	if _insight_fx == null:
		_insight_fx = INSIGHT_FX.new()
		add_child(_insight_fx)
	_insight_fx.start()
	Sfx.play("trial_insight")
	Hud.trial_music("breakthrough", 0.35)


func _end_insight() -> void:
	if _insight == "":
		return
	_insight = ""
	_insight_fx.stop()


func _insight_camera(delta: float) -> void:
	_insight_k = minf(_insight_k + delta / INSIGHT_TIME, 1.0)
	var e := 1.0 - pow(1.0 - _insight_k, 3.2)         # gwałtowny start, długie hamowanie
	_cam.position = _ring(_cam_to.a, lerpf(-0.2, _cam_to.r, e), lerpf(1.75, _cam_to.h, e))
	_cam.look_at(_cam_to.look + Vector3(0, lerpf(-0.12, 0.0, e), 0))
	_cam.rotate_object_local(Vector3.FORWARD, INSIGHT_TILT)


func overview(instant := false) -> void:
	_end_insight()
	_focus = ""
	_speaking = null
	if _spot:
		create_tween().tween_property(_spot, "light_energy", 0.0, 0.4)
	# z góry, z wnętrza kręgu: widać twarze, nie plecy
	# (pod żyrandolem, który wisi na wysokości ok. 5,4 m)
	_move_cam({"a": PI, "r": radius * 0.42, "h": 4.4, "look": Vector3(0, 0.3, -radius * 0.5)}, instant, 1.1)


func focus(who: String, instant := false) -> void:
	if _insight != "":
		if SHARED.get(who, who) == _insight and not instant:
			return                                    # ta sama osoba mówi dalej: kadr zostaje
		_end_insight()
		instant = true                                # z przechyłu wychodzimy cięciem
	if not close_shot and not mid_shot:                   # poza debatą: ujęcia
		_focus_shot(who)
		return
	if who == "Monstromi":
		_focus = who
		_highlight(_throne_sprite, _throne_pos)
		_move_cam({"a": 0.0, "r": radius - 1.6, "h": 1.9, "look": _throne_pos + Vector3(0, 0.9, 0)},
				_take_cut(instant))
		return
	var seat_name: String = SHARED.get(who, who)
	if not _seats.has(seat_name):
		return
	var s: Dictionary = _seats[seat_name]
	if _focus == seat_name and not instant:
		return
	_focus = seat_name
	instant = _take_cut(instant)
	if not instant:
		Sfx.play("trial_focus", -3.0, 0.06)
	_sway = -_sway
	var a: float = s.angle
	var sp: Sprite3D = s.sprite
	_highlight(sp, sp.global_position)
	if mid_shot:                  # pauza w debacie: trochę dalej niż zbliżenie
		_move_cam({"a": a + _sway * 0.1, "r": radius - 1.55, "h": 1.56,
				"look": _ring(a, radius + SPRITE_BACK, figure_height * 0.72)}, instant)
	elif close_shot:
		_move_cam({"a": a + _sway * 0.08, "r": radius - 1.05, "h": 1.62,
				"look": _ring(a, radius + SPRITE_BACK, figure_height * 0.74)}, instant)
	else:
		_move_cam({"a": a + _sway * 0.13, "r": radius - 2.05, "h": 1.5,
				"look": _ring(a, radius + SPRITE_BACK, figure_height * 0.7)}, instant)


## Nowe ujęcie mówiącego (także gdy ta sama osoba mówi kolejną kwestię).
func _focus_shot(who: String) -> void:
	var seat_name: String = SHARED.get(who, who)
	var throne := who == "Monstromi"
	if not throne and not _seats.has(seat_name):
		return
	# kamera dopiero co tu przeskoczyła (np. "trial cut" tuż przed kwestią): bez drugiego cięcia
	if _focus == seat_name and not _shot.is_empty() and _shot_t < 0.5 and _shot_next == "":
		return
	var kinds: Array = (SHOTS_LOUD if _loud else SHOTS_CALM).filter(func(k): return k != _shot_kind)
	if throne:                                            # tron nie ma sąsiadów obok siebie
		kinds = kinds.filter(func(k): return k != "slide" and k != "side")
	if debate_shot:
		kinds = DEBATE_SHOTS.filter(func(k): return k != _shot_kind)
	var kind: String = _shot_next if _shot_next != "" else String(kinds.pick_random())
	_shot_next = ""
	_cut_next = false
	_cam.fov = 52.0
	_focus = seat_name
	_sway = -_sway
	var step := TAU / SEATS.size() * _sway
	var sh: Dictionary = SHOTS[kind]
	var shot := {"fast": sh.get("fast", 0.0), "slow": sh.slow, "roll": sh.get("roll", 0.0), "hold": 0.0}
	if sh.get("hold", false):
		shot.hold = _sway
	if throne:
		_highlight(_throne_sprite, _throne_pos, true)
		shot.merge({"a": 0.0, "R": -_throne_pos.z, "eye": 1.9, "top": _throne_pos.y + 1.45, "k": 1.25})
	else:
		var s: Dictionary = _seats[seat_name]
		# po tej stronie musi stać sąsiad (między pierwszym a ostatnim miejscem jest tron)
		var i := SEATS.find(seat_name)
		if (i == 0 and step < 0.0) or (i == SEATS.size() - 1 and step > 0.0):
			step = -step
		_highlight(s.sprite, s.sprite.global_position, true)
		shot.merge({"a": s.angle, "R": radius + SPRITE_BACK, "eye": 1.55, "top": figure_height, "k": 1.0})
	var first: Dictionary = sh.from
	for part in ["from", "mid", "to"]:
		var v: Dictionary = sh.get(part, first)
		shot[part] = Vector4(v.d * shot.k, v.get("side", 0.0) * step, v.get("look", 0.0) * step, v.get("up", 0.0))
	_shot = shot
	_shot_kind = kind
	_shot_t = 0.0
	if shot.fast > 0.0:
		Sfx.play("trial_focus", -3.0, 0.06)


## Cięcie na wybrane ujęcie w debacie (trafienie, panel), także gdy ta osoba już jest w kadrze.
func debate_cut(kind: String, who: String) -> void:
	_shot_next = kind
	_focus_shot(who)


## Położenie kamery w trwającym ujęciu, w tym samym opisie co _cam_state.
func _shot_state() -> Dictionary:
	var v: Vector4 = _shot.from
	if _shot.fast > 0.0:
		v = v.lerp(_shot.mid, 1.0 - pow(1.0 - minf(_shot_t / _shot.fast, 1.0), 3.0))
	var e := 1.0 - pow(1.0 - minf(_shot_t / _shot.slow, 1.0), 1.8)
	v += (_shot.to - _shot.mid) * e
	# im bliżej, tym wyżej patrzy kamera: głowa ma zawsze trochę miejsca nad sobą
	var look_y: float = _shot.top - 0.3 * v.x / _shot.k + v.w
	return {"a": _shot.a + v.y, "r": _shot.R - v.x, "h": _shot.eye, "look": _ring(_shot.a + v.z, _shot.R, look_y)}


func _take_cut(instant: bool) -> bool:
	if _cut_next:
		_cut_next = false
		_cam.fov = 52.0
		return true
	return instant


## Pełny obrót kamery ze środka sali po wszystkich mównicach; dialog czeka do końca.
## seconds: czas okrążeń z daleka. close_from: po tylu okrążeniach kamera podjeżdża pod
## mównice i kręci się dalej z bliska, wolniej (close_seconds na okrążenie); -1 = bez zbliżenia.
func spin(seconds := 3.0, turns := 1.5, title := "", close_from := -1.0, close_seconds := 4.6,
		end_angle := NAN) -> void:
	if _spinning:
		return
	_end_insight()
	_shot = {}
	_spinning = true
	Sfx.play("trial_spin")
	_spin_from = atan2(_cam.position.x, -_cam.position.z) + PI
	var lands := not is_nan(end_angle) and close_from > 0.0
	if lands:
		# dobierz liczbę okrążeń tak, żeby przejazd z bliska skończył się na end_angle;
		# zmienia się tylko długość części z daleka (tempo zostaje to samo)
		var close_len := turns - close_from
		var far_v := close_from / seconds
		var t := fposmod((end_angle - _spin_from) / TAU, 1.0) + 1.0
		while t - close_len < close_from - 0.3:
			t += 1.0
		turns = t
		close_from = t - close_len
		seconds = close_from / far_v
	_spin_k = 0.0
	_spin_time = 0.0
	_spin_turns = turns
	_spin_close = close_from
	var far_turns := close_from if close_from > 0.0 else turns
	_spin_v_far = far_turns / seconds
	_spin_v_close = 1.0 / close_seconds
	var paused_before: bool = Dialogic.paused   # np. debata: po obrocie dialog ma dalej stać
	Dialogic.paused = true
	if Dialogic.has_subsystem("Text"):
		Dialogic.Text.hide_textbox(true)
	_speaking = null
	create_tween().tween_property(_spot, "light_energy", 0.0, 0.3)
	if title != "":
		_title_banner(title, seconds)          # napis trwa przez część „z daleka”
	await spin_finished
	_spinning = false
	var a := _spin_from + TAU * turns
	var here := {"a": a + PI, "r": 0.5, "h": 1.6, "look": _ring(a, radius, 1.35)}
	_cam_from = here
	_cam_to = here.duplicate()
	_cam_k = 1.0
	_focus = ""
	_cut_next = not lands          # gdy obrót dojechał do mówiącego, kamera tylko się do niego dosuwa
	Dialogic.paused = paused_before


## Kąt mównicy osoby, która mówi jako następna w dialogu (NAN, jeśli nie ma mównicy).
func _next_speaker_angle() -> float:
	var events: Array = Dialogic.current_timeline_events
	for i in range(Dialogic.current_event_idx + 1, events.size()):
		var ev = events[i]
		if ev is DialogicTextEvent and ev.character:
			var who := String(ev.character.resource_path).get_file().get_basename()
			var seat_name: String = SHARED.get(who, who)
			if _seats.has(seat_name):
				return _seats[seat_name].angle
			return NAN
	return NAN


## Krok obrotu: rozpędzenie, prędkość z daleka, potem zbliżenie ze stałą prędkością aż do cięcia.
func _spin_step(delta: float) -> void:
	_spin_time += delta
	var done := _spin_k * _spin_turns
	var w := smoothstep(_spin_close - 0.08, _spin_close, done) if _spin_close > 0.0 else 0.0
	var v := lerpf(_spin_v_far, _spin_v_close, w)
	v *= maxf(smoothstep(0.0, 0.4, _spin_time), 0.06)
	if _spin_close <= 0.0:                 # sam obrót z daleka hamuje; zbliżenie jedzie równo do cięcia
		v *= clampf(sqrt((_spin_turns - done) / 0.1), 0.12, 1.0)
	done = minf(done + v * delta, _spin_turns)
	_spin_k = done / _spin_turns
	if done >= _spin_turns:
		spin_finished.emit()


## Napis przez ekran w trakcie obrotu (wjeżdża, stoi, wyjeżdża).
func _title_banner(text: String, seconds: float) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var view := get_viewport().get_visible_rect().size
	var band := ColorRect.new()
	band.color = Color(0.05, 0.0, 0.08, 0.78)
	band.size = Vector2(view.x * 1.4, 170)
	band.position = Vector2(-view.x * 0.2, view.y * 0.5 - 85)
	band.scale.y = 0.0
	band.pivot_offset = band.size / 2
	layer.add_child(band)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", Fonts.STAMP)
	lbl.add_theme_font_size_override("font_size", 120)
	lbl.add_theme_color_override("font_color", Color("ff3fa4"))
	lbl.add_theme_color_override("font_outline_color", Color.WHITE)
	lbl.add_theme_constant_override("outline_size", 14)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.size = Vector2(view.x, 170)
	lbl.position = Vector2(view.x, view.y * 0.5 - 85)
	layer.add_child(lbl)
	var tw := create_tween()
	tw.tween_property(band, "scale:y", 1.0, 0.15)
	tw.parallel().tween_property(lbl, "position:x", 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(seconds - 0.65, 0.2))
	tw.tween_property(lbl, "position:x", -view.x, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(band, "scale:y", 0.0, 0.2).set_delay(0.08)
	tw.tween_callback(layer.queue_free)


func _on_text(info: Dictionary) -> void:
	var ch = info.get("character")
	if ch == null:
		return
	var who := String(ch.resource_path).get_file().get_basename()
	var portrait: String = info.get("portrait", "")
	_loud = portrait in LOUD_POSES or "!" in String(info.get("text", ""))
	if info.get("append", false) and _focus == SHARED.get(who, who):
		return                                            # dalszy ciąg tej samej kwestii
	if who == "Monstromi":
		if portrait != "":
			_set_texture(_throne_sprite, _portrait_path(ch, portrait), 1.45)
		focus(who)
		return
	var seat_name: String = SHARED.get(who, who)
	if _seats.has(seat_name):
		var s: Dictionary = _seats[seat_name]
		if portrait != "" or s.who != who:      # zmiana miny albo zmiana osoby (Jackson <-> Holt)
			s.who = who
			_set_texture(s.sprite, _portrait_path(ch, portrait if portrait != "" else ch.default_portrait), figure_height)
	focus(who)


func _on_text_finished(_info: Dictionary) -> void:
	_speaking = null


func _set_pose(who: String, portrait: String) -> void:
	var ch = DialogicResourceUtil.get_character_resource(who)
	if ch == null:
		return
	if who == "Monstromi":
		_set_texture(_throne_sprite, MON_SIT if portrait == "sit" else _portrait_path(ch, portrait), 1.45)
		return
	var seat_name: String = SHARED.get(who, who)
	if _seats.has(seat_name):
		_seats[seat_name].who = who
		_set_texture(_seats[seat_name].sprite, _portrait_path(ch, portrait), figure_height)


func _portrait_path(ch, portrait: String) -> String:
	var p: Dictionary = ch.portraits.get(portrait, ch.portraits.get(ch.default_portrait, {}))
	return String(p.get("export_overrides", {}).get("image", "")).trim_prefix("\"").trim_suffix("\"")


func _set_texture(sp: Sprite3D, path: String, height: float) -> void:
	if path == "" or not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	sp.texture = tex
	sp.pixel_size = height / tex.get_height()
	sp.offset = Vector2(0, tex.get_height() / 2.0)      # stopy w punkcie węzła


func _highlight(sp: Sprite3D, pos: Vector3, instant := false) -> void:
	_speaking = sp
	_spot.light_energy = 6.0 * sqrt(brightness)      # na mówiącym gaśnie mniej niż reszta
	if _spot_tween:
		_spot_tween.kill()
	var at := Vector3(pos.x * 0.94, 6.8, pos.z * 0.94)
	if instant:                                           # cięcie: światło od razu na miejscu
		_spot.position = at
		_spot_aim = pos + Vector3(0, 1.0, 0)
		return
	_spot_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_spot_tween.tween_property(_spot, "position", at, 0.45)
	_spot_tween.parallel().tween_property(self, "_spot_aim", pos + Vector3(0, 1.0, 0), 0.45)


# ---------- kamera ----------

func _move_cam(to: Dictionary, instant := false, time := 0.34) -> void:
	_cam_from = _cam_to.duplicate() if not _cam_to.is_empty() else to.duplicate()
	if _cam_k < 1.0 and not _cam_to.is_empty():          # przerwany ruch: start z miejsca, gdzie jest
		_cam_from = _cam_state(_cam_k)
	if not _shot.is_empty():                             # koniec ujęcia: ruszamy z jego miejsca
		_cam_from = _shot_state()
		_shot = {}
	_cam_to = to
	_cam_k = 1.0 if instant else 0.0
	_cam_time = time


func _cam_state(k: float) -> Dictionary:
	var e := ease(k, -2.2)          # łagodny start i hamowanie
	var a := lerp_angle(_cam_from.a, _cam_to.a, e)
	var swing := absf(angle_difference(_cam_from.a, _cam_to.a)) / PI
	return {
		"a": a,
		# przy dużym obrocie kamera odsuwa się i podnosi w połowie drogi (przelot nad kręgiem)
		"r": lerpf(_cam_from.r, _cam_to.r, e) + sin(e * PI) * swing * 0.9,
		"h": lerpf(_cam_from.h, _cam_to.h, e) + sin(e * PI) * swing * 0.5,
		"look": (_cam_from.look as Vector3).lerp(_cam_to.look, e),
	}


func _process(delta: float) -> void:
	_t += delta
	if Flow.mode == Flow.Mode.FREE and _focus == "" and _cam_k >= 1.0:
		_cam_to.a += delta * 0.06                          # poza dialogiem sala powoli się obraca
		_cam_from = _cam_to
	if _cam_k < 1.0:
		_cam_k = minf(_cam_k + delta / _cam_time, 1.0)
	var drift := Vector3(sin(_t * 0.5) * 0.05, sin(_t * 0.7) * 0.04, 0)
	if _spinning:
		_spin_step(delta)
		# z daleka: kamera blisko środka patrzy na mównice po drugiej stronie;
		# z bliska: kamera tuż przed mównicami, kadr na twarze
		var done := _spin_k * _spin_turns
		var a := _spin_from + done * TAU
		var w := smoothstep(_spin_close - 0.3, _spin_close + 0.05, done) if _spin_close > 0.0 else 0.0
		var far_h := 1.6 + sin(clampf(done / maxf(_spin_close if _spin_close > 0.0 else _spin_turns, 0.01), 0.0, 1.0) * PI) * 0.5
		# promień ze znakiem: -0,5 = po przeciwnej stronie środka, +2,1 = tuż przed mównicą
		_cam.position = _ring(a, lerpf(-0.5, radius - 1.2, w), lerpf(far_h, 1.62, w))
		_cam.look_at(_ring(a, radius, lerpf(1.35, figure_height * 0.78, w)))
		_cam.fov = lerpf(_cam.fov, lerpf(62.0, 46.0, w), 1.0 - exp(-10.0 * delta))
	elif _wide >= 0.0:
		_wide += delta
		_wide_camera()
	elif _insight != "":
		_insight_camera(delta)
	else:
		if not _shot.is_empty():
			_shot_t += delta
		var s := _cam_state(_cam_k) if _shot.is_empty() else _shot_state()
		# lekki dryf tylko w ujęciu całej sali; przy mówiącym kamera stoi
		_cam.position = _ring(s.a, s.r, s.h) + (drift if _focus == "" else Vector3.ZERO)
		_cam.look_at(s.look)
		if not _shot.is_empty() and _shot.roll != 0.0:
			_cam.rotate_object_local(Vector3.FORWARD, _shot.roll * (_shot.hold if _shot.hold != 0.0 else 1.0 - minf(_shot_t / _shot.slow, 1.0)))
	_spot.look_at(_spot_aim, Vector3.FORWARD)
	_animate_lights()
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 2.2, 0.0)
		_cam.rotate_object_local(Vector3.FORWARD, randf_range(-1, 1) * 0.05 * _shake)
		_cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.12 * _shake
	# mówiąca postać lekko podskakuje
	for sp in _all_sprites():
		var talk := absf(sin(_t * 12.0)) * 0.025 if sp == _speaking and talk_bob else 0.0
		sp.scale = Vector3(1.0 + talk * 0.4, 1.0 - talk, 1.0)
	# uczniowie stoją przodem do środka; widziani od tyłu są tylko ciemną sylwetką
	for k in _seats:
		var sp: Sprite3D = _seats[k].sprite
		var inward := Vector3(-sp.position.x, 0, -sp.position.z).normalized()
		var to_cam := _cam.global_position - sp.global_position
		to_cam.y = 0
		sp.modulate = Color(0.16, 0.12, 0.2) if to_cam.dot(inward) < -0.3 else Color.WHITE


func _all_sprites() -> Array:
	var out := [_throne_sprite]
	for k in _seats:
		out.append(_seats[k].sprite)
	return out


func _build_camera() -> void:
	_cam = Camera3D.new()
	_cam.fov = 52.0
	_cam.current = true
	add_child(_cam)


# ---------- budowa sali ----------
# Renderer Compatibility oświetla jeden obiekt najwyżej 8 lampami, dlatego posadzka
# i ściany są pocięte na wycinki (po jednym na przęsło), a strop świeci sam.

const BAYS := 16
var _flames: Array = []          # [sprite płomienia, poświata, lampa albo null, faza]
var _beam: MeshInstance3D
var _tuft_tex: ImageTexture
var _lathe_cache := {}
var _mesh_cache := {}
var _mat_cache := {}
var _beam_mat: StandardMaterial3D
var _room_r := 0.0
var _wall_h := 7.2


func _mat(tex: Texture2D, color := Color.WHITE, uv_scale := 0.5, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = color
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * uv_scale
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _flat(color: Color, glow := 0.0, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [color, glow, rough, metal]
	if _mat_cache.has(key):                           # wspólne materiały = mniej przełączeń przy rysowaniu
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	_mat_cache[key] = m
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow * brightness
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(r_top: float, r_bottom: float, h: float, pos: Vector3, mat: Material, sides := 48, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "cyl|%s|%s|%s|%s" % [r_top, r_bottom, h, sides]
	if not _mesh_cache.has(key):
		var cm := CylinderMesh.new()
		cm.top_radius = r_top
		cm.bottom_radius = r_bottom
		cm.height = h
		cm.radial_segments = sides
		cm.rings = 1
		_mesh_cache[key] = cm
	mi.mesh = _mesh_cache[key]
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _ball(r: float, pos: Vector3, mat: Material, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "ball|%s" % r
	if not _mesh_cache.has(key):
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2
		sm.radial_segments = 24
		sm.rings = 12
		_mesh_cache[key] = sm
	mi.mesh = _mesh_cache[key]
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _ring_mesh(r_in: float, r_out: float, y: float, mat: Material, parent: Node = self, flat := 0.25) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "torus|%s|%s" % [r_in, r_out]
	if not _mesh_cache.has(key):
		var tm := TorusMesh.new()
		tm.inner_radius = r_in
		tm.outer_radius = r_out
		tm.rings = 128 if r_out > 0.5 else 48
		tm.ring_segments = 12
		_mesh_cache[key] = tm
	mi.mesh = _mesh_cache[key]
	mi.material_override = mat
	mi.position.y = y
	mi.scale.y = flat
	parent.add_child(mi)
	return mi


## pręt (walec) od punktu a do b we współrzędnych rodzica
func _rod(a: Vector3, b: Vector3, r: float, mat: Material, parent: Node, sides := 8) -> MeshInstance3D:
	var mi := _cyl(r, r, a.distance_to(b), (a + b) / 2, mat, sides, parent)
	var dir := (b - a).normalized()
	if absf(dir.dot(Vector3.UP)) < 0.9999:
		mi.quaternion = Quaternion(Vector3.UP, dir)
	return mi


## kształt trumny (szeroka w ramionach), wysokość h, w punktach (x, y) od dołu
func _coffin(w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-w * 0.34, 0), Vector2(w * 0.34, 0), Vector2(w * 0.5, h * 0.68),
		Vector2(w * 0.34, h), Vector2(-w * 0.34, h), Vector2(-w * 0.5, h * 0.68)])


func _csg(poly: PackedVector2Array, depth: float, mat: Material, parent: Node) -> CSGPolygon3D:
	var c := CSGPolygon3D.new()
	c.polygon = poly
	c.depth = depth
	c.material = mat
	parent.add_child(c)
	return c


## ostrołuk (pierścień) o rozpiętości span, od y0 do y_top - jak żebra w korytarzach
func _arch_ring(span: float, y0: float, y_top: float, thick: float, steps := 20) -> PackedVector2Array:
	var hgt := y_top - y0
	var r := (hgt * hgt + span * span / 4.0) / span
	var c := r - span / 2.0
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var a_o := acos(c / r)
	var a_i := acos(c / (r - thick))
	for k in steps + 1:
		var a := lerpf(0.0, a_o, float(k) / steps)
		outer.append(Vector2(-c + cos(a) * r, y0 + sin(a) * r))
		var b := lerpf(0.0, a_i, float(k) / steps)
		inner.append(Vector2(-c + cos(b) * (r - thick), y0 + sin(b) * (r - thick)))
	var pts := PackedVector2Array()
	for k in outer.size():
		pts.append(outer[k])
	for k in range(outer.size() - 2, -1, -1):
		pts.append(Vector2(-outer[k].x, outer[k].y))
	for k in inner.size():
		pts.append(Vector2(-inner[k].x, inner[k].y))
	for k in range(inner.size() - 2, -1, -1):
		pts.append(inner[k])
	return pts


## węzeł stojący na okręgu sali pod kątem a, z osią -Z skierowaną do środka
func _anchor(a: float, r: float, y := 0.0) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = _ring(a, r, y)
	n.look_at(Vector3(0, y, 0))
	return n


## zakrzywiony pas ściany (od środka sali) albo wycinek posadzki - gładki, z UV w metrach
func _arc_wall(a0: float, a1: float, r: float, y0: float, y1: float, mat: Material, tile := 2.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	for k in n:
		var aa := lerpf(a0, a1, float(k) / n)
		var ab := lerpf(a0, a1, float(k + 1) / n)
		var pa := _ring(aa, r)
		var pb := _ring(ab, r)
		var ua := aa * r / tile
		var ub := ab * r / tile
		var na := -pa.normalized()
		var nb := -pb.normalized()
		var quad := [[pa + Vector3(0, y0, 0), na, Vector2(ua, -y0 / tile)], [pb + Vector3(0, y0, 0), nb, Vector2(ub, -y0 / tile)],
				[pb + Vector3(0, y1, 0), nb, Vector2(ub, -y1 / tile)], [pa + Vector3(0, y1, 0), na, Vector2(ua, -y1 / tile)]]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(quad[idx][1])
			st.set_uv(quad[idx][2])
			st.add_vertex(quad[idx][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)


func _floor_sector(a0: float, a1: float, r0: float, r1: float, y: float, mat: Material, tile := 2.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	for k in n:
		var aa := lerpf(a0, a1, float(k) / n)
		var ab := lerpf(a0, a1, float(k + 1) / n)
		var pts := [_ring(aa, r0, y), _ring(ab, r0, y), _ring(ab, r1, y), _ring(aa, r1, y)]
		for idx in [0, 1, 2, 0, 2, 3]:
			var p: Vector3 = pts[idx]
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x, p.z) / tile)
			st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)


func _tex_mat(tex: Texture2D, color := Color.WHITE, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = color
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.02, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.4, 0.75)
	env.ambient_light_energy = 0.42 * brightness
	env.fog_enabled = true
	env.fog_light_color = Color(0.16, 0.08, 0.22)
	env.fog_density = 0.016
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.45 * brightness
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


## okrągła sala: posadzka, ściany z kolumnami i ostrołukami, witraże, chorągwie, kinkiety,
## kopuła i żyrandol
func _build_shell() -> void:
	_room_r = 10.6                          # sala ma stały rozmiar, niezależny od kręgu
	var R := _room_r
	var bay := TAU / BAYS
	var floor_mat := _tex_mat(TEX_FLOOR, Color(0.78, 0.74, 0.92), 0.22)
	var wall := _tex_mat(TEX_WALL, Color(0.88, 0.8, 1.0), 0.9)
	var stone := _mat(TEX_CEIL, Color(1.35, 1.2, 1.9), 0.7, 0.7)
	var trim := _flat(Color(0.32, 0.16, 0.42), 0.0, 0.5)
	for i in BAYS:
		var a0 := (i - 0.5) * bay
		var a1 := (i + 0.5) * bay
		_floor_sector(a0, a1, radius - 0.7, R + 0.3, 0.0, floor_mat, 1.6)
		_arc_wall(a0, a1, R, 0.0, _wall_h, wall, 2.4)
		# cokół i gzyms
		_arc_wall(a0, a1, R - 0.12, 0.0, 0.55, _flat(Color(0.18, 0.1, 0.24), 0.0, 0.4))
	_ring_mesh(R - 0.16, R - 0.04, 0.56, trim, self, 0.35)
	_ring_mesh(R - 0.3, R - 0.02, _wall_h - 0.1, stone, self, 0.6)
	# kolumny na granicach przęseł, ostrołuki między nimi
	for i in BAYS:
		var a := (i + 0.5) * bay
		var col := _anchor(a, R - 0.42)
		_cyl(0.3, 0.3, _wall_h, Vector3(0, _wall_h / 2, 0), stone, 32, col)
		_cyl(0.46, 0.5, 0.22, Vector3(0, 0.11, 0), stone, 32, col)
		_cyl(0.38, 0.44, 0.2, Vector3(0, 0.32, 0), stone, 32, col)
		_ring_mesh(0.3, 0.38, 1.2, trim, col, 0.8)
		_cyl(0.46, 0.32, 0.35, Vector3(0, _wall_h - 1.95, 0), stone, 32, col)
		_cyl(0.5, 0.5, 0.12, Vector3(0, _wall_h - 1.72, 0), stone, 32, col)
		if i % 2 == 0:
			_build_sconce(col, i % 4 == 0)
		var b := (i + 1) * bay                                       # następne przęsło
		var chord := 2.0 * (R - 0.42) * sin(bay / 2.0) - 0.7
		var arch := _anchor(b, R - 0.55)
		var rib := _csg(_arch_ring(chord, _wall_h - 1.66, _wall_h - 0.2, 0.28), 0.35, stone, arch)
		rib.position.z = 0.15
	# zawartość przęseł: tron (0), witraże i chorągwie na przemian
	for i in range(1, BAYS):
		var a := i * bay
		if i % 2 == 1:
			_build_window(a)
		else:
			_build_banner(a)
	_build_rose_window()
	_build_dome()
	_build_chandelier()
	# reflektor na tego, kto mówi, i widoczny snop światła
	_spot = SpotLight3D.new()
	_spot.position = Vector3(0, 6.8, 0)
	_spot.light_color = Color(1.0, 0.62, 0.86)
	_spot.light_energy = 0.0                # zapala się przy pierwszej kwestii
	_spot.spot_range = 12.0
	_spot.spot_angle = 13.0
	_spot.spot_angle_attenuation = 0.6
	add_child(_spot)
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.albedo_color = Color(1.0, 0.45, 0.8, 0.0)
	_beam_mat.no_depth_test = false
	_beam = _cyl(0.06, 0.75, 6.8, Vector3(0, 3.4, 0), _beam_mat, 32)
	(_beam.mesh as CylinderMesh).cap_top = false
	(_beam.mesh as CylinderMesh).cap_bottom = false


func _flame_tex(inner: Color, outer: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 0.92, 1), inner, Color(outer, 0.5), Color(outer, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.62)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 128
	return t


func _glow_sprite(tex: Texture2D, size: Vector2, pos: Vector3, parent: Node) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = size.x / tex.get_width()
	s.scale = Vector3(1, size.y / (tex.get_height() * s.pixel_size), 1)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.render_priority = 1
	s.position = pos
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	s.material_override = m
	s.set_meta("base_scale", s.scale)
	parent.add_child(s)
	return s


## świeca z płomieniem (i opcjonalnie lampą), podstawa w pos
func _candle(pos: Vector3, parent: Node, h := 0.16, light := false) -> void:
	_cyl(0.028, 0.032, h, pos + Vector3(0, h / 2, 0), _flat(Color(0.95, 0.9, 0.82), 0.15, 0.5), 16, parent)
	_ball(0.018, pos + Vector3(0.022, h - 0.03, 0.0), _flat(Color(0.95, 0.9, 0.82), 0.15), parent)
	var f := _glow_sprite(_flame_tex(Color(1, 0.85, 0.4), Color(1, 0.45, 0.1)), Vector2(0.075, 0.16), pos + Vector3(0, h + 0.07, 0), parent)
	var halo := _glow_sprite(_flame_tex(Color(1, 0.6, 0.3, 0.35), Color(0.9, 0.35, 0.5)), Vector2(0.55, 0.55), pos + Vector3(0, h + 0.07, 0), parent)
	halo.modulate = Color(1, 1, 1, 0.35)
	var l: OmniLight3D = null
	if light:
		l = OmniLight3D.new()
		l.position = pos + Vector3(0, h + 0.2, -0.25)
		l.light_color = Color(1.0, 0.66, 0.4)
		l.light_energy = 1.7 * brightness
		l.omni_range = 6.0
		l.omni_attenuation = 1.4
		parent.add_child(l)
	_flames.append([f, halo, l, randf() * TAU])


## kinkiet na kolumnie: tarcza, wygięte ramię, czasza i trzy świece
func _build_sconce(col: Node3D, lit: bool) -> void:
	var iron := _flat(Color(0.14, 0.11, 0.16), 0.0, 0.35, 0.6)
	var gold := _flat(Color(0.78, 0.58, 0.28), 0.0, 0.3, 0.8)
	var s := Node3D.new()
	s.position = Vector3(0, 2.55, -0.3)
	col.add_child(s)
	var plate := _csg(PackedVector2Array([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.16, 0.3),
			Vector2(0.0, 0.48), Vector2(-0.16, 0.3)]), 0.04, iron, s)
	plate.position = Vector3(0, -0.1, 0.02)
	_ball(0.045, Vector3(0, 0.22, -0.03), gold, s)
	# ramię: łuk z kilku odcinków
	var prev := Vector3(0, 0.02, -0.02)
	for k in range(1, 7):
		var t := float(k) / 6.0
		var p := Vector3(0, 0.02 - sin(t * PI) * 0.08 + t * 0.06, -0.02 - t * 0.3)
		_rod(prev, p, 0.014, iron, s)
		prev = p
	var cup := prev + Vector3(0, 0.02, 0)
	_cyl(0.1, 0.035, 0.07, cup + Vector3(0, 0.035, 0), gold, 24, s)
	_ring_mesh(0.09, 0.11, cup.y + 0.07, gold, s, 0.6).position = cup + Vector3(0, 0.07, 0)
	_candle(cup + Vector3(0, 0.07, 0), s, 0.2, lit)
	for x in [-0.055, 0.055]:
		_candle(cup + Vector3(x, 0.07, 0.02), s, 0.12)


func _build_window(a: float) -> void:
	var n := _anchor(a, _room_r - 0.06)
	var stone := _mat(TEX_CEIL, Color(1.3, 1.15, 1.8), 0.7, 0.7)
	var w := 1.25
	var y0 := 1.7
	var spring := 3.9
	var top := 4.75
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w, top - y0)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = _window_tex(w, top - y0, spring - y0)
	m.albedo_color = Color(brightness, brightness, brightness)      # szkło świeci samo
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	q.material_override = m
	q.position = Vector3(0, (y0 + top) / 2, -0.02)
	q.rotation.y = PI
	n.add_child(q)
	var fr := _csg(_arch_ring(w + 0.24, spring, top + 0.14, 0.16), 0.16, stone, n)
	fr.position.z = -0.0
	for x in [-1.0, 1.0]:
		var j := _box(Vector3(0.14, spring - y0 + 0.02, 0.16), Vector3(x * (w / 2 + 0.05), (y0 + spring) / 2, -0.08), stone, n)
		j.name = "Jamb"
	_box(Vector3(w + 0.4, 0.1, 0.3), Vector3(0, y0 - 0.05, -0.12), stone, n)
	_box(Vector3(w + 0.25, 0.08, 0.2), Vector3(0, y0 - 0.14, -0.08), stone, n)


## witraż: ołowiane romby w fioletach, różach i turkusie, z poświatą księżyca u góry
func _window_tex(w: float, h: float, spring: float) -> ImageTexture:
	var px := 96
	var W := px
	var H := int(px * h / w)
	var img := Image.create(W, H, true, Image.FORMAT_RGBA8)
	var span := w
	var ah := h - spring
	var r := (ah * ah + span * span / 4.0) / span
	var c := r - span / 2.0
	var cols := [Color(0.42, 0.2, 0.7), Color(0.75, 0.25, 0.6), Color(0.2, 0.55, 0.65), Color(0.3, 0.15, 0.5), Color(0.55, 0.3, 0.85)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var cell := {}
	for y in H:
		for x in W:
			var mx := (x + 0.5) / W * w - w / 2.0
			var my := h - (y + 0.5) / H * h                  # wysokość od dołu okna
			var inside := my <= spring or pow(absf(mx) + c, 2) + pow(my - spring, 2) <= r * r
			if not inside:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			# romby
			var u := (mx + my * 0.62) / 0.24
			var v := (-mx + my * 0.62) / 0.24
			var fu := u - floorf(u)
			var fv := v - floorf(v)
			var lead := fu < 0.08 or fv < 0.08
			var edge := absf(absf(mx) - w / 2) < 0.04 or my < 0.04
			if not edge and my > spring:
				edge = absf(sqrt(pow(absf(mx) + c, 2) + pow(my - spring, 2)) - r) < 0.04
			if lead or edge:
				img.set_pixel(x, y, Color(0.06, 0.04, 0.08, 1))
				continue
			var key := Vector2i(int(floorf(u)), int(floorf(v)))
			if not cell.has(key):
				cell[key] = cols[rng.randi() % cols.size()]
			var col: Color = cell[key]
			var moon := clampf(1.0 - Vector2(mx, my - (h - 0.55)).length() / 0.6, 0.0, 1.0)
			col = col.lerp(Color(0.85, 0.9, 1.0), moon * 0.6)
			col = col * (0.75 + 0.35 * my / h)
			col.a = 1.0
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## chorągiew z czaszką w kolorach szkoły
func _build_banner(a: float) -> void:
	var n := _anchor(a, _room_r - 0.1)
	var gold := _flat(Color(0.78, 0.58, 0.28), 0.0, 0.3, 0.8)
	var top := 5.1
	_cyl(0.025, 0.025, 1.25, Vector3(0, top + 0.05, -0.12), gold, 12, n).rotation.z = PI / 2
	for x in [-0.64, 0.64]:
		_ball(0.05, Vector3(x, top + 0.05, -0.12), gold, n)
	var shape := func(w: float, h: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-w / 2, 0), Vector2(0, 0.38), Vector2(w / 2, 0),
				Vector2(w / 2, h), Vector2(-w / 2, h)])
	var back := _csg(shape.call(1.0, 2.6), 0.02, _flat(Color(1.0, 0.32, 0.68), 0.25), n)
	back.position = Vector3(0, top - 2.6, -0.1)
	var cloth := _csg(shape.call(0.86, 2.5), 0.02, _flat(Color(0.2, 0.08, 0.28), 0.0, 0.9), n)
	cloth.position = Vector3(0, top - 2.55, -0.125)
	# skulette z obrazka (jak w logo), naszyta na chorągiew
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	var sw := 0.62
	qm.size = Vector2(sw, sw * SKULETTE.get_height() / SKULETTE.get_width())
	q.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = SKULETTE
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sm.alpha_scissor_threshold = 0.4
	sm.roughness = 0.8
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	q.material_override = sm
	q.position = Vector3(0, top - 1.0, -0.16)
	q.rotation.y = PI
	n.add_child(q)


## czaszka z kokardą (z prostych brył), patrzy w -Z
func _skull(pos: Vector3, s: float, parent: Node) -> void:
	var bone := _flat(Color(0.96, 0.94, 0.98), 0.2, 0.5)
	var dark := _flat(Color(0.08, 0.03, 0.1))
	var head := _ball(s, pos, bone, parent)
	head.scale = Vector3(1, 0.95, 0.55)
	var jaw := _ball(s * 0.62, pos + Vector3(0, -s * 0.75, 0), bone, parent)
	jaw.scale = Vector3(1, 0.7, 0.5)
	for x in [-0.38, 0.38]:
		var eye := _ball(s * 0.27, pos + Vector3(x * s, -s * 0.05, -s * 0.48), dark, parent)
		eye.scale = Vector3(1, 1.1, 0.4)
	var nose := _ball(s * 0.1, pos + Vector3(0, -s * 0.42, -s * 0.5), dark, parent)
	nose.scale = Vector3(1, 1.4, 0.4)
	var pink := _flat(Color(1.0, 0.3, 0.68), 0.35)
	for x in [-1.0, 1.0]:
		var bow := _ball(s * 0.32, pos + Vector3(x * s * 0.38 + s * 0.45, s * 0.85, -s * 0.2), pink, parent)
		bow.scale = Vector3(1.3, 0.8, 0.5)
	_ball(s * 0.13, pos + Vector3(s * 0.45, s * 0.85, -s * 0.32), pink, parent)


## okrągły witraż nad tronem
func _build_rose_window() -> void:
	var n := _anchor(0.0, _room_r - 0.06)
	var size := 2.3
	var img := Image.create(160, 160, true, Image.FORMAT_RGBA8)
	var cols := [Color(0.75, 0.22, 0.6), Color(0.45, 0.2, 0.75), Color(0.2, 0.5, 0.7)]
	for y in 160:
		for x in 160:
			var p := Vector2(x - 79.5, y - 79.5) / 80.0
			var d := p.length()
			if d > 1.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var ang := atan2(p.y, p.x)
			var petal := fposmod(ang, TAU / 12.0) / (TAU / 12.0)
			var lead := d > 0.93 or absf(d - 0.62) < 0.03 or absf(d - 0.3) < 0.03 or (d > 0.3 and (petal < 0.05 or petal > 0.95))
			if lead:
				img.set_pixel(x, y, Color(0.06, 0.04, 0.08))
				continue
			var ring := 0 if d < 0.3 else (1 if d < 0.62 else 2)
			var col: Color = cols[(ring + int(floorf(ang / (TAU / 12.0) + 6))) % 3] if ring > 0 else Color(0.95, 0.85, 1.0)
			col = col * (1.05 - d * 0.35)
			col.a = 1
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = Color(brightness, brightness, brightness)      # szkło świeci samo
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material_override = m
	q.position = Vector3(0, 5.6, -0.02)
	q.rotation.y = PI
	n.add_child(q)
	var fr := _ring_mesh(size / 2, size / 2 + 0.16, 0, _mat(TEX_CEIL, Color(1.3, 1.15, 1.8), 0.7, 0.7), n, 1.0)
	fr.position = Vector3(0, 5.6, -0.04)
	fr.rotation.x = PI / 2


## kopuła z żebrami nad salą (świeci sama, bez lamp)
func _build_dome() -> void:
	var R := _room_r + 0.05
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = R
	sm.height = R * 2
	sm.is_hemisphere = true
	sm.radial_segments = 96
	sm.rings = 24
	dome.mesh = sm
	dome.scale = Vector3(1, 0.42, 1)
	dome.position.y = _wall_h - 0.05
	var m := _mat(TEX_CEIL, Color(0.42, 0.33, 0.55) * Color(brightness, brightness, brightness), 0.35, 0.9)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dome.material_override = m
	add_child(dome)
	var rib_mat := _flat(Color(0.2, 0.12, 0.26)).duplicate()
	rib_mat.albedo_color = Color(0.2, 0.12, 0.26) * Color(brightness, brightness, brightness)
	rib_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var h := R * 0.42
	for i in BAYS / 2:
		var a := (i * 2 + 0.5) * TAU / BAYS
		var prev := _ring(a, R - 0.15, _wall_h)
		for k in range(1, 13):
			var t := float(k) / 12.0 * PI / 2
			var p := _ring(a, (R - 0.15) * cos(t), _wall_h + h * sin(t) - 0.12)
			var seg := _box(Vector3(0.22, 0.16, prev.distance_to(p) + 0.05), (prev + p) / 2, rib_mat)
			seg.look_at_from_position(seg.position, p, Vector3.UP if absf((p - prev).normalized().y) < 0.99 else Vector3.RIGHT)
			prev = p
	_ball(0.5, Vector3(0, _wall_h + h - 0.25, 0), rib_mat).scale = Vector3(1, 0.5, 1)


## żyrandol: dwa żelazne pierścienie na łańcuchach, 20 świec
func _build_chandelier() -> void:
	var iron := _flat(Color(0.14, 0.11, 0.16), 0.0, 0.35, 0.6)
	var gold := _flat(Color(0.78, 0.58, 0.28), 0.0, 0.3, 0.8)
	var ch := Node3D.new()
	ch.position = Vector3(0, 5.4, 0)
	add_child(ch)
	_ring_mesh(1.75, 1.9, 0.0, iron, ch, 0.5)
	_ring_mesh(1.0, 1.1, -0.35, iron, ch, 0.5)
	_ring_mesh(1.82, 1.88, 0.06, gold, ch, 0.4)
	var top := Vector3(0, 3.0, 0)
	for i in 6:
		var a := TAU * i / 6
		var p := _ring(a, 1.82, 0.0)
		_rod(p, top, 0.012, iron, ch, 6)
		_rod(_ring(a, 1.05, -0.35), p, 0.02, iron, ch, 6)
	for i in 14:
		var a := TAU * (i + 0.5) / 14
		var p := _ring(a, 1.82, 0.04)
		_cyl(0.05, 0.03, 0.05, p + Vector3(0, 0.025, 0), gold, 12, ch)
		_candle(p + Vector3(0, 0.05, 0), ch, 0.18)
	for i in 6:
		var a := TAU * i / 6
		_candle(_ring(a, 1.05, -0.31), ch, 0.14)
	var drop := _ball(0.12, Vector3(0, -0.6, 0), gold, ch)
	drop.scale = Vector3(1, 1.6, 1)
	var l := OmniLight3D.new()
	l.position = Vector3(0, -0.4, 0)
	l.light_color = Color(1.0, 0.76, 0.55)
	l.light_energy = 2.4 * brightness
	l.omni_range = 12.0
	l.omni_attenuation = 1.2
	l.shadow_enabled = true
	ch.add_child(l)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 1.4, 0)
	fill.light_color = Color(0.55, 0.35, 1.0)
	fill.light_energy = 0.8 * brightness
	fill.omni_range = radius + 1.5
	add_child(fill)


## środek kręgu: okrągły dywan, świecące pierścienie i trumna w posadzce
func _build_arena() -> void:
	var rug_mat := _mat(TEX_RUG, Color(0.72, 0.58, 0.88), 0.35, 0.95)
	_cyl(radius - 0.7, radius - 0.7, 0.04, Vector3(0, 0.02, 0), rug_mat, 96)
	var pink := _flat(Color(1.0, 0.3, 0.7), 0.55)
	_ring_mesh(radius - 0.8, radius - 0.68, 0.05, pink)
	_ring_mesh(radius - 1.0, radius - 0.94, 0.045, _flat(Color(0.85, 0.65, 0.35), 0.3, 0.3, 0.8))
	_ring_mesh(radius + 0.95, radius + 1.02, 0.02, _flat(Color(0.55, 0.25, 0.85), 0.4))
	# medalion z herbem szkoły (góra herbu w stronę tronu)
	_cyl(1.75, 1.75, 0.012, Vector3(0, 0.046, 0), _flat(Color(0.1, 0.05, 0.14), 0.0, 0.35), 96)
	_ring_mesh(1.72, 1.8, 0.05, pink)
	_ring_mesh(1.62, 1.66, 0.048, _flat(Color(0.85, 0.65, 0.35), 0.3, 0.3, 0.8))
	for i in 24:                                          # złote kropki wokół medalionu
		_cyl(0.025, 0.025, 0.01, _ring(TAU * i / 24, 1.9, 0.046), _flat(Color(0.85, 0.65, 0.35), 0.4, 0.3, 0.8), 12)
	var q := MeshInstance3D.new()
	var qm := PlaneMesh.new()
	qm.size = Vector2(2.9, 2.9)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = CREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.emission_enabled = true
	m.emission_texture = CREST
	m.emission_energy_multiplier = 0.2 * brightness
	m.roughness = 0.45
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	q.material_override = m
	q.position = Vector3(0, 0.06, 0.0)
	add_child(q)


## profil toczony (jak na tokarce): punkty (promień, wysokość) od dołu do góry,
## obrócone wokół osi Y; sz spłaszcza bryłę w osi Z (owal)
func _lathe(profile: PackedVector2Array, mat: Material, parent: Node, pos := Vector3.ZERO, sz := 1.0, sides := 64) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _lathe_mesh(profile, sz, sides)
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _lathe_mesh(profile: PackedVector2Array, sz := 1.0, sides := 64) -> Mesh:
	var key := "%s|%s|%s" % [profile, sz, sides]
	if not _lathe_cache.has(key):                     # te same bryły (np. 16 mównic) liczymy raz
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var ring := []                                  # kąty: szew z tyłu, ostatni = pierwszy
		for k in sides + 1:
			var a := PI + TAU * (k % sides) / sides
			ring.append(Vector2(sin(a), -cos(a)))
		for k in sides:
			var c0: Vector2 = ring[k]
			var c1: Vector2 = ring[k + 1]
			for j in profile.size() - 1:
				var p0 := profile[j]
				var p1 := profile[j + 1]
				var v := [Vector3(c0.x * p0.x, p0.y, c0.y * p0.x * sz), Vector3(c1.x * p0.x, p0.y, c1.y * p0.x * sz),
						Vector3(c1.x * p1.x, p1.y, c1.y * p1.x * sz), Vector3(c0.x * p1.x, p1.y, c0.y * p1.x * sz)]
				for idx in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(v[idx])
		st.index()
		st.generate_normals()
		_lathe_cache[key] = st.commit()
	return _lathe_cache[key]


## pikowany aksamit (romby z guzikami), szary - kolor nadaje albedo_color materiału
func _tufted(color: Color, scale := 4.0) -> StandardMaterial3D:
	if _tuft_tex == null:
		var S := 128
		var img := Image.create(S, S, true, Image.FORMAT_RGBA8)
		for y in S:
			for x in S:
				var p := Vector2(x, y) / S
				var u := absf(fposmod(p.x + p.y, 0.5) - 0.25) / 0.25          # 0 na szwie
				var w := absf(fposmod(p.x - p.y, 0.5) - 0.25) / 0.25
				var puff := sqrt(clampf(minf(u, w) * 1.6, 0.0, 1.0))
				var b := 0.55 + 0.45 * puff
				for c in [Vector2(0, 0), Vector2(0.5, 0.5), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0), Vector2(0, 0.5), Vector2(1, 0.5), Vector2(0.5, 1)]:
					var d := p.distance_to(c)
					if d < 0.05:
						b = 0.35 + d * 6.0 if d > 0.025 else 0.9 - d * 8.0
				img.set_pixel(x, y, Color(b, b, b))
		img.generate_mipmaps()
		_tuft_tex = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tuft_tex
	m.albedo_color = color
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.roughness = 0.85
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## ostrołukowa nisza / okienko (wypełnione), szerokość w, wysokość h
func _gothic(w: float, h: float, steps := 10) -> PackedVector2Array:
	var spring := h - w * 0.85
	var r := w * 0.95
	var pts := PackedVector2Array([Vector2(-w / 2, 0), Vector2(w / 2, 0), Vector2(w / 2, spring)])
	var top := Vector2(0, h)
	# prawy łuk: środek okręgu po lewej stronie
	var c := Vector2(w / 2 - r, spring)
	var a_end := (top - c).angle()
	for k in range(1, steps + 1):
		var a := lerpf(0.0, a_end, float(k) / steps)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	for k in range(steps - 1, 0, -1):
		var a := lerpf(0.0, a_end, float(k) / steps)
		var q := c + Vector2(cos(a), sin(a)) * r
		pts.append(Vector2(-q.x, q.y))
	pts.append(Vector2(-w / 2, spring))
	return pts


## tron Monstromi na podwyższeniu za kręgiem
func _build_throne() -> void:
	var r := radius + 3.4
	var base := Vector3(0, 0, -r)
	var stone := _mat(TEX_CEIL, Color(1.3, 1.1, 1.9), 0.6, 0.7)
	var pink := _flat(Color(1.0, 0.3, 0.7), 0.55)
	var gold := _flat(Color(0.82, 0.62, 0.3), 0.0, 0.28, 0.85)
	var frame := _flat(Color(0.1, 0.06, 0.12), 0.0, 0.3, 0.3)
	var lacquer := _mat(TEX_WOOD, Color(0.22, 0.1, 0.26), 1.4, 0.3)
	var velvet := _tufted(Color(0.62, 0.16, 0.55), 5.0)
	var plush := _flat(Color(0.5, 0.12, 0.45), 0.0, 0.95)
	# podwyższenie: dwa toczone stopnie z gzymsami
	_lathe(PackedVector2Array([Vector2(0, 0), Vector2(2.0, 0), Vector2(2.0, 0.06), Vector2(1.95, 0.09), Vector2(1.95, 0.3),
			Vector2(2.0, 0.32), Vector2(2.0, 0.36), Vector2(1.6, 0.36), Vector2(1.56, 0.4), Vector2(1.56, 0.62),
			Vector2(1.6, 0.64), Vector2(1.6, 0.7), Vector2(0, 0.7)]), stone, self, base)
	_ring_mesh(1.97, 2.03, 0.0, pink).position = base + Vector3(0, 0.36, 0)
	_ring_mesh(1.57, 1.63, 0.0, gold, self, 0.5).position = base + Vector3(0, 0.7, 0)
	# chodnik z przodu, po stopniach
	var runner := _flat(Color(0.45, 0.08, 0.32), 0.0, 0.95)
	_box(Vector3(0.95, 0.02, 0.5), base + Vector3(0, 0.37, 1.8), runner)
	_box(Vector3(0.95, 0.02, 0.62), base + Vector3(0, 0.71, 1.25), runner)
	for x in [-0.5, 0.5]:
		_box(Vector3(0.04, 0.025, 0.5), base + Vector3(x, 0.375, 1.8), gold)
		_box(Vector3(0.04, 0.025, 0.62), base + Vector3(x, 0.715, 1.25), gold)
	var seat_y := 0.7
	var throne := Node3D.new()
	throne.position = base + Vector3(0, seat_y, 0)
	add_child(throne)
	# toczone nóżki-kule
	for p in [Vector2(-0.55, 0.38), Vector2(0.55, 0.38), Vector2(-0.55, -0.3), Vector2(0.55, -0.3)]:
		_lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0.005), Vector2(0.09, 0.04), Vector2(0.09, 0.07),
				Vector2(0.06, 0.1), Vector2(0.05, 0.12), Vector2(0, 0.12)]), gold, throne, Vector3(p.x, 0, p.y), 1.0, 24)
	# korpus siedziska z gzymsami
	_lathe(PackedVector2Array([Vector2(0, 0.1), Vector2(0.66, 0.1), Vector2(0.7, 0.13), Vector2(0.68, 0.16), Vector2(0.64, 0.2),
			Vector2(0.64, 0.44), Vector2(0.69, 0.47), Vector2(0.72, 0.5), Vector2(0.72, 0.54), Vector2(0, 0.54)]),
			lacquer, throne, Vector3(0, 0, 0.04), 0.72)
	_ring_mesh(0.62, 0.66, 0.0, gold, throne, 0.5).position = Vector3(0, 0.3, 0.04)
	(throne.get_child(throne.get_child_count() - 1) as Node3D).scale = Vector3(1, 0.5, 0.72)
	_ring_mesh(0.68, 0.73, 0.0, gold, throne, 0.5).position = Vector3(0, 0.52, 0.04)
	(throne.get_child(throne.get_child_count() - 1) as Node3D).scale = Vector3(1, 0.5, 0.74)
	# z przodu korpusu: nisze ostrołukowe
	for x in [-0.36, 0.0, 0.36]:
		var n := _csg(_gothic(0.18, 0.22), 0.015, gold, throne)
		n.position = Vector3(x, 0.2, 0.04 + 0.64 * 0.72 * sqrt(maxf(1.0 - pow(x / 0.64, 2), 0.0)) + 0.012)
		n.rotation.y = asin(clampf(-x / 0.64 * 0.6, -1, 1))
		var ni := _csg(_gothic(0.13, 0.17), 0.012, _flat(Color(0.35, 0.08, 0.3), 0.2), n)
		ni.position = Vector3(0, 0.025, 0.01)
	# poduszka (pikowana, zaokrąglona)
	_lathe(PackedVector2Array([Vector2(0, 0.54), Vector2(0.6, 0.54), Vector2(0.65, 0.56), Vector2(0.66, 0.6),
			Vector2(0.63, 0.64), Vector2(0.5, 0.67), Vector2(0, 0.68)]), velvet, throne, Vector3(0, 0, 0.06), 0.7)
	# podłokietniki: toczony słupek z przodu i wałek obity aksamitem
	for x in [-0.72, 0.72]:
		_lathe(PackedVector2Array([Vector2(0, 0.5), Vector2(0.06, 0.5), Vector2(0.06, 0.53), Vector2(0.04, 0.56),
				Vector2(0.035, 0.66), Vector2(0.06, 0.74), Vector2(0.065, 0.8), Vector2(0.04, 0.88), Vector2(0.06, 0.92),
				Vector2(0.06, 0.95), Vector2(0, 0.95)]), gold, throne, Vector3(x, 0, 0.4), 1.0, 24)
		var arm := _cyl(0.075, 0.075, 0.78, Vector3(x, 0.99, 0.02), plush, 24, throne)
		arm.rotation.x = PI / 2
		var arm_top := _cyl(0.05, 0.05, 0.72, Vector3(x, 1.05, 0.02), _tufted(Color(0.62, 0.16, 0.55), 9.0), 24, throne)
		arm_top.rotation.x = PI / 2
		var scroll := _ring_mesh(0.05, 0.1, 0.0, gold, throne, 1.0)
		scroll.position = Vector3(x, 0.99, 0.42)
		scroll.rotation.z = PI / 2
		_ball(0.05, Vector3(x, 0.99, 0.42), gold, throne)
		_ball(0.06, Vector3(x, 1.02, -0.38), gold, throne)
	# oparcie: trumna z ramą, złotym obrzeżem i pikowanym aksamitem
	var back := _csg(_coffin(1.7, 2.9), 0.2, frame, throne)
	back.position = Vector3(0, 0.5, -0.35)
	var edge := _csg(_coffin(1.56, 2.72), 0.03, gold, throne)
	edge.position = Vector3(0, 0.59, -0.32)
	var back_in := _csg(_coffin(1.42, 2.56), 0.04, velvet, throne)
	back_in.position = Vector3(0, 0.67, -0.29)
	# ornament: złota krata w szczycie oparcia
	var crest := _csg(_gothic(0.6, 0.55), 0.02, gold, throne)
	crest.position = Vector3(0, 2.3, -0.24)
	var crest_in := _csg(_gothic(0.48, 0.45), 0.02, _flat(Color(1.0, 0.35, 0.72), 0.45), crest)
	crest_in.position = Vector3(0, 0.04, 0.008)
	# boczne pinakle
	for x in [-0.85, 0.85]:
		_lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.07, 0.05), Vector2(0.05, 0.07), Vector2(0.05, 0.3),
				Vector2(0.08, 0.34), Vector2(0.08, 0.38), Vector2(0.03, 0.4), Vector2(0.06, 0.46), Vector2(0.06, 0.5),
				Vector2(0.03, 0.53), Vector2(0.008, 0.75), Vector2(0, 0.76)]), gold, throne, Vector3(x, 2.4, -0.26), 1.0, 24)
	# nietoperze skrzydła: złota krawędź i ciemna błona z żebrami
	for side in [-1.0, 1.0]:
		var wing_pts := PackedVector2Array([
				Vector2(0, 0.1), Vector2(0.3, 0.5), Vector2(0.75, 0.7), Vector2(1.25, 0.58),
				Vector2(1.02, 0.36), Vector2(0.84, 0.18), Vector2(0.64, 0.3), Vector2(0.46, 0.05),
				Vector2(0.24, 0.14), Vector2(0, -0.12)])
		var rim := _csg(wing_pts, 0.04, gold, throne)
		rim.scale = Vector3(side * 1.06, 1.06, 1)
		rim.position = Vector3(side * 0.7, 2.62, -0.47)
		var wing := _csg(wing_pts, 0.06, frame, throne)
		wing.scale = Vector3(side, 1, 1)
		wing.position = Vector3(side * 0.72, 2.66, -0.44)
		for k in 3:                                      # żebra skrzydła
			var tip: Vector2 = [Vector2(1.25, 0.58), Vector2(0.84, 0.18), Vector2(0.46, 0.05)][k]
			_rod(Vector3(side * 0.74, 2.7, -0.375), Vector3(side * (0.72 + tip.x * 0.98), 2.66 + tip.y * 0.98, -0.375), 0.012, gold, throne)
	var sk := Node3D.new()
	sk.rotation.y = PI
	sk.position = Vector3(0, 3.55, -0.42)
	throne.add_child(sk)
	_skull(Vector3.ZERO, 0.24, sk)
	# kandelabry po bokach tronu
	for x in [-1.25, 1.25]:
		var cb := Node3D.new()
		cb.position = base + Vector3(x, 0.7, 0.55)
		add_child(cb)
		_lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.16, 0), Vector2(0.16, 0.03), Vector2(0.1, 0.06), Vector2(0.05, 0.12),
				Vector2(0.035, 0.4), Vector2(0.06, 0.45), Vector2(0.035, 0.5), Vector2(0.03, 1.05), Vector2(0.07, 1.1),
				Vector2(0.07, 1.13), Vector2(0, 1.13)]), gold, cb, Vector3.ZERO, 1.0, 24)
		for k in 3:
			var off := Vector3((k - 1) * 0.22, 0.0, 0.0)
			if k != 1:
				_rod(Vector3(0, 1.0, 0), off + Vector3(0, 1.12, 0), 0.015, gold, cb)
			_cyl(0.05, 0.025, 0.05, off + Vector3(0, 1.15, 0), gold, 16, cb)
			_candle(off + Vector3(0, 1.17, 0), cb, 0.2 if k == 1 else 0.15)
	# Monstromi
	_throne_sprite = _make_sprite()
	_throne_sprite.position = throne.position + Vector3(0, 0.66, 0.1)
	_throne_pos = _throne_sprite.position
	_set_texture(_throne_sprite, MON_SIT, 1.45)
	var light := SpotLight3D.new()
	light.light_color = Color(0.85, 0.5, 1.0)
	light.light_energy = 1.5 * brightness
	light.spot_range = 10.0
	light.spot_angle = 32.0
	add_child(light)
	light.look_at_from_position(base + Vector3(0, 6.2, 3.0), base + Vector3(0, 1.5, 0))


func _make_sprite() -> Sprite3D:
	var sp := Sprite3D.new()
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.shaded = false
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sp)
	return sp


## Mównica: balustrada w kształcie podkowy otwartej do tyłu (uczeń stoi w środku).
## Poręcz z czarnego lakieru ze złotą listwą, toczone żelazne tralki, słupki z czaszkami,
## pod poręczą pasek w kolorze postaci, z przodu tabliczka-trumna z imieniem.
const BOOTH_RX := 0.5          # półszerokość podkowy
const BOOTH_RZ := 0.42         # głębokość podkowy (do przodu)
const BOOTH_ARC := 1.9         # pół-kąt łuku podkowy (rad), > PI/2 = końce zawinięte do tyłu
const RAIL_Y := 0.92
const SPRITE_BACK := 0.02      # uczeń stoi w środku podkowy (m za osią mównicy)
var _spindles: Array[Transform3D] = []
var _finials: Array[Transform3D] = []


func _booth_point(t: float, scale := 1.0, y := 0.0) -> Vector3:
	var a := lerpf(-BOOTH_ARC, BOOTH_ARC, t)
	return Vector3(sin(a) * BOOTH_RX * scale, y, -cos(a) * BOOTH_RZ * scale)


## rura wzdłuż podkowy (poręcz), przekrój: koło o promieniu r, spłaszczone w pionie o flat
func _booth_rail(scale: float, y: float, r: float, mat: Material, parent: Node, flat := 1.0) -> MeshInstance3D:
	var key := "rail|%s|%s|%s|%s" % [scale, y, r, flat]
	if not _mesh_cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 40
		var seg := 10
		var rings := []
		for i in n + 1:
			var t := float(i) / n
			var p := _booth_point(t, scale, y)
			var tan := (_booth_point(minf(t + 0.01, 1.0), scale, y) - _booth_point(maxf(t - 0.01, 0.0), scale, y)).normalized()
			var side := tan.cross(Vector3.UP).normalized()
			var ring := []
			for k in seg + 1:
				var th := TAU * k / seg
				ring.append(p + side * cos(th) * r + Vector3.UP * sin(th) * r * flat)
			rings.append(ring)
		for i in n:
			for k in seg:
				var q := [rings[i][k], rings[i + 1][k], rings[i + 1][k + 1], rings[i][k + 1]]
				for idx in [0, 2, 1, 0, 3, 2]:
					st.add_vertex(q[idx])
		st.index()
		st.generate_normals()
		_mesh_cache[key] = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_cache[key]
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _build_stand(who: String, angle: float) -> void:
	var ch = DialogicResourceUtil.get_character_resource(who)
	var color: Color = ch.color if ch else Color(0.8, 0.5, 0.9)
	var pivot := Node3D.new()
	pivot.position = _ring(angle, radius)
	add_child(pivot)
	pivot.look_at(Vector3(0, 0, 0))                 # -Z = przód mównicy, do środka kręgu
	var lacquer := _mat(TEX_WOOD, Color(0.17, 0.07, 0.2), 1.6, 0.25)
	var dark := _flat(Color(0.07, 0.04, 0.09), 0.0, 0.3)
	var gold := _flat(Color(0.78, 0.58, 0.28), 0.0, 0.28, 0.85)
	# podest pod podkową
	var floor_disc := _cyl(0.62, 0.66, 0.06, Vector3(0, 0.03, -0.06), dark, 48, pivot)
	floor_disc.scale = Vector3(1, 1, 0.92)
	var floor_rim := _ring_mesh(0.6, 0.64, 0.0, gold, pivot, 0.4)
	floor_rim.position = Vector3(0, 0.062, -0.06)
	floor_rim.scale = Vector3(1, 0.4, 0.92)
	# poręcze: górna (lakier + złota listwa + pasek w kolorze postaci) i dolna
	_booth_rail(1.0, RAIL_Y, 0.045, lacquer, pivot, 0.8)
	_booth_rail(1.0, RAIL_Y + 0.035, 0.014, gold, pivot)
	_booth_rail(1.0, RAIL_Y - 0.06, 0.012, _flat(color, 0.35), pivot)
	_booth_rail(1.0, 0.15, 0.03, lacquer, pivot, 0.8)
	_booth_rail(1.0, 0.19, 0.01, gold, pivot)
	# tralki (wspólna MultiMesh dla całej sali, patrz _finish_booths)
	var count := 15
	for i in range(1, count):
		var p := _booth_point(float(i) / count, 1.0, 0.17)
		_spindles.append(pivot.transform * Transform3D(Basis(), p))
	# słupki na końcach podkowy, z czaszką na szczycie
	for t in [0.0, 1.0]:
		var p := _booth_point(t, 1.0, 0.0)
		_lathe(PackedVector2Array([Vector2(0, 0.06), Vector2(0.06, 0.06), Vector2(0.06, 0.12), Vector2(0.045, 0.15),
				Vector2(0.035, 0.3), Vector2(0.05, 0.36), Vector2(0.035, 0.42), Vector2(0.03, 0.7), Vector2(0.045, 0.78),
				Vector2(0.035, 0.84), Vector2(0.055, 0.9), Vector2(0.055, 0.98), Vector2(0.03, 1.0), Vector2(0, 1.0)]),
				lacquer, pivot, p, 1.0, 20)
		var sk := Node3D.new()
		sk.position = p + Vector3(0, 1.06, 0)
		pivot.add_child(sk)
		_skull(Vector3.ZERO, 0.05, sk)
	# złote kule na poręczy co kilka tralek
	for t in [0.25, 0.5, 0.75]:
		_finials.append(pivot.transform * Transform3D(Basis(), _booth_point(t, 1.0, RAIL_Y + 0.05)))
	# tabliczka-trumna z imieniem, zawieszona z przodu pod poręczą
	var plate := Node3D.new()
	plate.position = Vector3(0, RAIL_Y - 0.4, -BOOTH_RZ - 0.04)
	pivot.add_child(plate)
	var cof := _csg(_coffin(0.36, 0.32), 0.02, gold, plate)
	var cof_in := _csg(_coffin(0.32, 0.28), 0.015, _flat(color.darkened(0.45), 0.2, 0.4), plate)
	cof_in.position = Vector3(0, 0.02, -0.012)
	cof.position = Vector3.ZERO
	for x in [-0.08, 0.08]:                          # łańcuszki do poręczy
		_rod(Vector3(x, 0.3, -0.005), Vector3(x * 1.2, 0.38, 0.02), 0.005, gold, plate)
	var label := Label3D.new()
	label.text = who               # gotyk czyta się dobrze tylko małymi literami
	label.font = Fonts.GOTHIC
	label.font_size = 48
	label.pixel_size = 0.0017
	label.outline_size = 12
	label.outline_modulate = Color(0.06, 0.02, 0.08)
	label.modulate = Color(1, 0.96, 1)
	label.position = Vector3(0, 0.15, -0.035)
	label.rotation.y = PI                           # czytelna od środka kręgu
	label.width = 190
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	plate.add_child(label)
	# uczeń
	var sp := _make_sprite()
	sp.position = _ring(angle, radius + SPRITE_BACK)
	sp.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sp.rotation.y = -angle                          # przodem do środka kręgu
	if ch:
		_set_texture(sp, _portrait_path(ch, ch.default_portrait), figure_height)
	# portret ze skulette na tyczce, gdy ucznia już nie ma
	var memo := Node3D.new()
	memo.name = "Memorial"
	memo.position = Vector3(0, 1.05, 0.0)
	pivot.add_child(memo)
	_cyl(0.015, 0.015, 1.05, Vector3(0, -0.5, 0), gold, 8, memo)
	_box(Vector3(0.5, 0.62, 0.04), Vector3(0, 0.33, 0.02), gold, memo)
	_box(Vector3(0.42, 0.54, 0.02), Vector3(0, 0.33, -0.005), dark, memo)
	var icon := Sprite3D.new()
	var tex_path := SKULETTES + who + ".png"
	if ResourceLoader.exists(tex_path):
		icon.texture = load(tex_path)
		icon.pixel_size = 0.36 / icon.texture.get_width()
	icon.modulate = Color(0.6, 0.6, 0.66)
	icon.shaded = false
	icon.position = Vector3(0, 0.33, -0.02)
	icon.rotation.y = PI
	memo.add_child(icon)
	for rz in [0.8, -0.8]:
		var x := _box(Vector3(0.5, 0.045, 0.015), Vector3(0, 0.33, -0.035), _flat(Color(1.0, 0.25, 0.6), 0.7), memo)
		x.rotation.z = rz
	_seats[who] = {"pivot": pivot, "sprite": sp, "angle": angle, "who": who, "memo": memo}
	_refresh_absent(who)


## tralki i kule wszystkich mównic jako dwie MultiMesh (setki brył w dwóch wywołaniach rysowania)
func _finish_booths() -> void:
	var spindle := _lathe_mesh(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.03),
			Vector2(0.022, 0.05), Vector2(0.017, 0.12), Vector2(0.03, 0.16), Vector2(0.017, 0.2), Vector2(0.014, 0.3),
			Vector2(0.027, 0.38), Vector2(0.032, 0.42), Vector2(0.027, 0.46), Vector2(0.014, 0.54), Vector2(0.017, 0.62),
			Vector2(0.03, 0.66), Vector2(0.022, 0.69), Vector2(0.03, 0.71), Vector2(0.03, 0.73), Vector2(0, 0.73)]), 1.0, 12)
	var iron := _flat(Color(0.09, 0.06, 0.11), 0.0, 0.3, 0.7)
	var ball := SphereMesh.new()
	ball.radius = 0.03
	ball.height = 0.06
	ball.radial_segments = 16
	ball.rings = 8
	for spec in [[spindle, iron, _spindles], [ball, _flat(Color(0.78, 0.58, 0.28), 0.0, 0.28, 0.85), _finials]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = spec[0]
		var list: Array[Transform3D] = spec[2]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = spec[1]
		add_child(mmi)


func _refresh_absent(who: String) -> void:
	if not _seats.has(who):
		return
	var gone: bool = GameState.trial_absent.get(who, false)
	_seats[who].sprite.visible = not gone
	_seats[who].memo.visible = gone


func _animate_lights() -> void:
	for f in _flames:
		var n := sin(_t * 9.0 + f[3]) * 0.5 + sin(_t * 23.0 + f[3] * 2.0) * 0.3 + sin(_t * 4.1 + f[3]) * 0.2
		(f[0] as Sprite3D).scale = Vector3(1.0 + n * 0.08, 1.0 + n * 0.14, 1.0) * (f[0] as Sprite3D).get_meta("base_scale", Vector3.ONE)
		(f[1] as Sprite3D).modulate.a = 0.3 + n * 0.06
		if f[2]:
			(f[2] as OmniLight3D).light_energy = (1.7 + n * 0.25) * brightness
	var target := Vector3(_spot.position.x, 3.4, _spot.position.z)
	_beam.position = target
	_beam_mat.albedo_color.a = _spot.light_energy / 6.0 * 0.07
	_beam.visible = _spot.light_energy > 0.05
