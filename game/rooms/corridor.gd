extends Node3D
## Korytarz 3D (widok z oczu postaci, jak w Danganronpie).
##
## Cała geometria budowana jest z kodu w _ready(): posadzka, ceglane ściany,
## kolumny, szafki-trumny, świeczniki i drzwi z tabliczkami. Zmieniasz ją
## parametrami w inspektorze (długość, szerokość, rozstaw) i listą `doors`.
##
## Sterowanie: WASD = chodzenie (Shift = szybciej), mysz = rozglądanie się,
## klik = interakcja z drzwiami, na które celuje środek ekranu, Esc = uwolnij kursor.
##
## Drzwi: {"label": nazwa na tabliczce, "side": "left"/"right"/"back"/"end",
##         "z": pozycja wzdłuż korytarza (m, ujemna = w głąb), "target": room_id,
##         opcjonalnie "style": "passage" (otwarte przejście do innego korytarza),
##         przy przejściu "stairs": "up" / "down" - w ścianie jest otwór i widać schody,
##         "face": obrazek twarzy na tabliczce}.
## Strony liczą się patrząc od drzwi "back" w stronę "end" - tak jak na mapie pikselowej
## (game/ui/map_data.gd), kierunek marszu opisuje komentarz w scenie korytarza.
## Gracz pojawia się przed drzwiami pokoju, z którego przyszedł (Router.previous_room_id).
## Jeśli pokój `target` istnieje (game/rooms/<id>.tscn), drzwi do niego prowadzą,
## w przeciwnym razie są zamknięte i odpala się oś czasu `locked_timeline`.
##
## Kilka korytarzy w jednej przestrzeni (parter): corridor_network.gd buduje je jako
## fragmenty (`segment_mode`). Fragment ma wtedy otwarty początek/koniec (`open_back`,
## `open_end`) i otwory w bocznych ścianach: {"style": "opening", "side", "z", "width"}
## - tam dochodzi inny korytarz, więc nie ma ściany, kolumny, szafek ani obrazów.

const RETICLE := preload("res://art/ui/crosshair.png")
const RETICLE_LOCK := preload("res://art/ui/crosshair_lock.png")
const NAME_FONT := Fonts.GOTHIC
const TEX_FLOOR := preload("res://art/corridor/floor_tiles.png")
const TEX_WALL := preload("res://art/corridor/stone_blocks.png")
const TEX_WAINSCOT := preload("res://art/corridor/wainscot.png")
const TEX_BATS := preload("res://art/corridor/bats.png")
const PAINTINGS := [
	[preload("res://art/corridor/painting_castle.png"), Vector2(1.05, 1.4)],
	[preload("res://art/corridor/painting_lake.png"), Vector2(1.6, 1.2)],
	[preload("res://art/corridor/painting_moon.png"), Vector2(1.05, 1.4)],
]
const TEX_WOOD := preload("res://art/corridor/door_wood.png")
const TEX_CEIL := preload("res://art/corridor/ceiling.png")
const TEX_RUNNER := preload("res://art/corridor/rug_runner.png")
const TEX_WALL_GREY := preload("res://art/corridor/stone_blocks_grey.png")
const TEX_CEIL_GREY := preload("res://art/corridor/ceiling_grey.png")
const TEX_FLAGSTONE := preload("res://art/corridor/floor_flagstone.png")   # kamienne płyty (tools/flagstone_tex.py)
const TEX_WEB := preload("res://art/corridor/cobweb.png")            # pajęczyna w rogu (tools/cobweb_tex.py)

@export var room_id := "corridor"
@export var display_name := "Main Hallway"
@export var music: AudioStream

@export_group("Wymiary")
@export var length := 40.0
@export var width := 7.0
## wysokość szczytu sklepienia
@export var height := 8.6
## wysokość ścian do miejsca, gdzie zaczyna się sklepienie
@export var wall_height := 5.4
@export var pillar_every := 5.5
@export var locker_width := 0.84

@export_group("Drzwi")
@export var doors: Array[Dictionary] = [
	{"label": "Entrance Hall", "side": "back", "z": 0.0, "target": "entrance"},
	{"label": "Biteology", "side": "left", "z": -11.0, "target": "biteology"},
	{"label": "Auditorium", "side": "right", "z": -11.0, "target": "aula"},
	{"label": "Dead Languages", "side": "left", "z": -22.0, "target": "dead_languages"},
	{"label": "Creepateria", "side": "right", "z": -22.0, "target": "creepateria"},
	{"label": "Library", "side": "left", "z": -33.0, "target": "library"},
	{"label": "Home Ick", "side": "right", "z": -33.0, "target": "home_ick"},
	{"label": "Catacombs", "side": "end", "z": 0.0, "target": "old_crypt"},
]
@export var locked_timeline := "door_locked"
## Postacie stojące w korytarzu (game/data/story_cast.gd: who, z, x, timeline, again, show_if).
@export var npcs: Array[Dictionary] = []

@export_group("Połączenia")
## tylko geometria (bez gracza, UI i muzyki) - fragment corridor_network.gd
@export var segment_mode := false
## brak ściany na początku / na końcu (tam dochodzi inny korytarz)
@export var open_back := false
@export var open_end := false

@export_group("Dekoracje")
## Dekoracje przy ścianach: {"type": "fountain" / "trophies", "side": "left"/"right", "z": pozycja}.
## Szafki same robią im miejsce.
@export var decorations: Array[Dictionary] = [
	{"type": "trophies", "side": "right", "z": -5.5},
	{"type": "fountain", "side": "left", "z": -16.5},
	{"type": "trophies", "side": "right", "z": -27.5},
]

@export_group("Wygląd")
## własna tekstura podłogi (np. dywan w akademiku); puste = płytki
@export var floor_texture: Texture2D
## Własna posadzka ma połysk jak domyślna (np. różowa na 2. piętrze).
@export var floor_shiny := false
## szafki-trumny między kolumnami
@export var lockers := true
## Ławki na pustych kawałkach ściany (tam, gdzie nie ma szafek, drzwi ani dekoracji).
@export var benches := false
## wystrój akademika: szary kamień, ciepłe światło i chodnik przez środek
@export var cozy := false
## Katakumby: kamienne płyty na posadzce, ciemniejszy fioletowy kamień, gęstsza mgła,
## fioletowe pochodnie zamiast kinkietów, pajęczyny i gruz; bez szafek, boazerii, obrazów,
## ławek, latarni i chorągiewek.
@export var crypt := false

@export_group("Gracz")
@export var walk_speed := 4.0
@export var run_speed := 7.0
@export var mouse_sensitivity := 0.0022
@export var pad_look_speed := 2.6     ## rad/s przy pełnym wychyleniu prawej gałki
@export var eye_height := 1.6
@export var reach := 7.0

var _player: CharacterBody3D
var _wall_used := {-1.0: [], 1.0: []}   # zajęte odcinki ścian [z_od, z_do] (szafki), dla ławek
var _wall_mat: Material          # materiał ścian (dla przejść ze schodami)
var _head: Node3D
var _cam: Camera3D
var _reticle: TextureRect
var _hint: Label
var _aimed: Node3D
var _released := false   # gracz uwolnił kursor klawiszem Esc
var _busy := false
var _bob := 0.0
var _skip_motion := 0
var _torches: Array = []          # katakumby: [światło, płomień, faza] - migotanie


func _ready() -> void:
	_snap_to_bays()
	if segment_mode:
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		_build_geometry()
		return
	Hud.set_room_name(display_name)
	Router.play_room_music(music, true)
	_build_environment()
	CorridorProps.water_materials.clear()
	_build_geometry()
	_build_player()
	_build_ui()
	_bake_static()


## Po zbudowaniu korytarza nieruchome elementy łączą się w kilkadziesiąt siatek (MeshBaker).
## Ruchome zostają osobno: skrzydła drzwi (zawiasy), postacie, gracz.
func _bake_static() -> void:
	await get_tree().process_frame      # bryły CSG liczą się dopiero w następnej klatce
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var skip: Array = [_player]
	var hinges: Array = []
	for d in find_children("*", "Door3D", true, false):
		for h in d._hinges:
			skip.append(h.node)
			hinges.append(h.node)
	for n in find_children("*", "", true, false):
		if n.has_meta("npc_who"):
			skip.append(n)
	MeshBaker.bake(self, skip)
	for h in hinges:              # skrzydło drzwi scalone osobno - dalej obraca się na zawiasie
		MeshBaker.bake(h)


func _build_geometry() -> void:
	_build_shell()
	_build_pillars_and_lights()
	_build_vault_details()
	if not crypt:
		_build_wainscot_and_paintings()
	_build_doors()
	_build_decorations()
	if not crypt:
		_build_lockers()
		_build_benches()
	if cozy:
		_build_cozy()
	if crypt:
		_build_crypt_details()
	_build_npcs()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# ---------- kamera rozmowy (jak w DRV3) ----------
# Gdy mówi postać stojąca w korytarzu: Frankie odwraca się do niej, widok się przybliża,
# tło rozmywa, a jej figurka chowa się pod portretem. Przy zmianie mówiącego kamera
# obraca się do nowej osoby.

const TALK_FOV := 50.0             # kąt widzenia w rozmowie (zwykły: 70)
const TALK_DIST := 1.6             # z jakiej odległości (m) Frankie stoi naprzeciw rozmówcy
var _tc_ask := 1.0                 # 0 = pytanie z wyborem na ekranie: bez rozmycia
const TALK_BLUR := 7.0             # promień rozmycia tła w px (ekran 1080p)
const TALK_CHEST := 1.25           # na jakiej wysokości (m) kamera celuje w postać
const WIDE_BLUR := preload("res://game/rooms/wide_blur.gdshader")
var _tc_on := false
var _tc_leavers: Array[Node3D] = []  # kto mówił w rozmowie z postacią: po jej końcu odchodzi
var _tc_target: Node3D             # postać, na którą patrzy kamera
var _tc_hidden: Node3D             # (już nieużywane: mówiący zostaje w korytarzu)
var _tc_empty := false
var _tc_blur: ShaderMaterial
var _tc_rect: ColorRect


func _build_talk_cam() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1                   # nad korytarzem 3D, pod portretami i oknem dialogu
	add_child(layer)
	_tc_rect = ColorRect.new()
	_tc_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tc_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tc_blur = ShaderMaterial.new()
	_tc_blur.shader = WIDE_BLUR
	_tc_blur.set_shader_parameter("radius", 0.0)
	_tc_blur.set_shader_parameter("light", 1.0)
	_tc_rect.material = _tc_blur
	_tc_rect.visible = false
	layer.add_child(_tc_rect)
	Dialogic.event_handled.connect(_on_talk_event)
	Dialogic.timeline_started.connect(func(): _preset_poses.call_deferred())
	Dialogic.timeline_ended.connect(_end_talk_cam)


## Postać o tym imieniu stojąca teraz w korytarzu (także w odcinkach sieci korytarzy).
func _npc_node(who: String) -> Node3D:
	if is_instance_valid(_companion) and str(_companion.get_meta("npc_who")) == who:
		return _companion
	# po grupie i meta, nie po nazwie: drugi wpis tej samej postaci dostaje od Godota nazwę
	# "@Node3D@…"; grupa zamiast przeszukiwania całego korytarza (szybko przy każdej kwestii)
	for n in get_tree().get_nodes_in_group("story_npc"):
		if is_ancestor_of(n) and n.has_meta("npc_who") and str(n.get_meta("npc_who")) == who and n.is_visible_in_tree():
			return n
	if _tc_hidden and str(_tc_hidden.get_meta("npc_who")) == who:
		return _tc_hidden
	return null


func _on_talk_event(ev: DialogicEvent) -> void:
	if not is_inside_tree() or not (ev is DialogicTextEvent) or ev.character == null or Hud.cg_on():
		return
	var n := _npc_node(ev.character.get_identifier())
	if n == null:
		n = _npc_node(ev.character.get_character_name())
	if n == null:
		return                         # mówi ktoś, kogo tu nie ma (albo Frankie): kamera zostaje
	_tc_target = n
	_bring_companion()
	# postać zostaje w korytarzu i zmienia minę (cała sylwetka), bez portretu Dialogic
	if str(ev.portrait) != "":
		var tex := STORY_CAST.stage_texture(str(n.get_meta("npc_who")), str(ev.portrait))
		if tex:
			_set_npc_texture(n, tex)
	_tc_on = true
	_tc_target = n
	_bring_companion()
	# w rozmowie zaczętej kliknięciem odchodzą potem wszyscy, którzy mówili (poza Draculaurą-towarzyszką)
	if not _tc_leavers.is_empty() and n not in _tc_leavers and str(n.get_meta("npc_who")) != COMPANION:
		_tc_leavers.append(n)


func _apply_pose(who: String, pose: String) -> void:
	var n := _npc_node(who)
	if n == null:
		return
	var tex := STORY_CAST.stage_texture(str(n.get_meta("npc_who")), pose)
	if tex:
		_set_npc_texture(n, tex)


## Na starcie rozmowy od razu ustaw każdej stojącej postaci minę z jej pierwszej kwestii,
## żeby przy najeździe kamery nie mignęła poprzednia mina.
func _preset_poses() -> void:
	# tylko gdy rozmowa zaczyna się od kwestii stojącej postaci (mina zmienia się dopiero, gdy ktoś mówi)
	var t = Dialogic.current_timeline
	if t == null or not is_inside_tree():
		return
	# miny stojących tu postaci liczą się w tle od razu, żeby zmiana miny w rozmowie nie zacinała
	var here := {}
	for n0 in get_tree().get_nodes_in_group("story_npc"):
		if is_ancestor_of(n0):
			here[str(n0.get_meta("npc_who"))] = true
	var want := []
	for p in STORY_CAST.timeline_poses(t):
		if here.has(p[0]):
			want.append(p)
	STORY_CAST.prewarm(want, false)
	var i: int = maxi(Dialogic.current_event_idx, 0)
	var n: int = mini(t.events.size(), i + 40)
	while i < n:
		var ev = t.events[i]
		i += 1
		if ev is DialogicJumpEvent or ev is DialogicEndBranchEvent:
			return
		if ev is DialogicTextEvent:
			if ev.character and str(ev.portrait) != "":
				_apply_pose(ev.character.get_identifier(), str(ev.portrait))
			return


const TALK_BLUR_3D := """shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float radius = 0.0;
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
void fragment() {
	vec2 px = radius / VIEWPORT_SIZE;
	vec3 c = vec3(0.0);
	float n = 0.0;
	for (int i = -3; i <= 3; i++) {
		for (int j = -3; j <= 3; j++) {
			vec2 o = vec2(float(i), float(j)) / 3.0;
			if (dot(o, o) > 1.0) continue;
			c += textureLod(screen_tex, SCREEN_UV + o * px, 0.0).rgb;
			n += 1.0;
		}
	}
	ALBEDO = c / n;
	ALPHA = 1.0;
}"""
var _tc_quad: MeshInstance3D
var _tc_quad_mat: ShaderMaterial
var _sharp: Array = []


func _ensure_talk_blur() -> void:
	if _tc_quad:
		return
	_tc_quad = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	_tc_quad.mesh = q
	_tc_quad.extra_cull_margin = 16384.0
	_tc_quad_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = TALK_BLUR_3D
	_tc_quad_mat.shader = sh
	_tc_quad_mat.render_priority = -10
	_tc_quad.material_override = _tc_quad_mat
	_tc_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tc_quad.position = Vector3(0, 0, -0.5)
	_tc_quad.visible = false
	_cam.add_child(_tc_quad)


## Postacie rysowane ostro na rozmytym tle (przezroczyste, po quadzie rozmycia).
func _set_sharp(a: Node3D, b: Node3D) -> void:
	var want: Array = []
	for n in [a, b]:
		if n and is_instance_valid(n):
			var spr := n.get_node_or_null("Sprite") as Sprite3D
			if spr:
				want.append(spr)
	for spr in _sharp:
		if is_instance_valid(spr) and not want.has(spr):
			spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			spr.render_priority = 0
			spr.no_depth_test = false
	for spr: Sprite3D in want:
		if spr.render_priority != 10:
			spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			spr.render_priority = 10
			spr.no_depth_test = true
	_sharp = want


## Prolog: Draculaura chodzi z Frankie, więc w rozmowie na korytarzu staje obok rozmówcy.
const COMPANION := "Draculaura"
const COMPANION_IF := "ch0.w_prologu&ch0.wyjscie_z_klasy&!ch0.zebranie"
var _companion: Node3D

func _bring_companion() -> void:
	if not is_instance_valid(_tc_target):
		return
	if str(_tc_target.get_meta("npc_who")) == COMPANION or not GameState.check(COMPANION_IF):
		return
	if is_instance_valid(_companion) and _companion.get_meta("anchor", null) == _tc_target:
		return                          # już stoi przy tej osobie
	if not is_instance_valid(_companion):
		var n := _make_npc({"who": COMPANION, "scale": 1.12})   # jak inni w korytarzach (Toralei, Jackson)
		if n == null:
			return
		n.name = "npc_companion"
		n.set_meta("npc_timeline", "res://dialogs/prolog/meet/pro_dra_corridor.dtl")
		n.set_meta("npc_again", "")
		n.set_meta("npc_if", COMPANION_IF)        # inna nazwa niż schowane wpisy Draculaury w tym korytarzu
		_companion = n
	var parent := _tc_target.get_parent()
	if _companion.get_parent() != parent:
		if _companion.get_parent():
			_companion.get_parent().remove_child(_companion)
		parent.add_child(_companion)
	# tuż obok rozmówcy, od strony środka korytarza (oś korytarza: x lokalne = 0), trochę bliżej Frankie
	var tp := _tc_target.position
	var me: Vector3 = parent.to_local(_head.global_position) if parent is Node3D else _head.global_position
	var dir := -signf(tp.x) if absf(tp.x) > 0.1 else 1.0
	_companion.position = tp + Vector3(dir * 1.0, 0.0, -signf(me.z - tp.z) * 0.15)   # w jednej linii z rozmówcą, nie przed nim
	_companion.set_meta("anchor", _tc_target)


## Czy ta postać stoi teraz w korytarzu (wtedy mówi z miejsca, bez portretu Dialogic).
func stages(who: String) -> bool:
	if who == COMPANION and _tc_on and GameState.check(COMPANION_IF):
		_bring_companion()
	return _npc_node(who) != null


static var _fig_cache := {}

## Podmienia sprite postaci; wzrost i stopy zostają na miejscu.
func _set_npc_texture(n: Node3D, tex: Texture2D) -> void:
	var spr := n.get_node_or_null("Sprite") as Sprite3D
	if spr == null:
		return
	if not _fig_cache.has(tex):
		_fig_cache[tex] = STORY_CAST.figure_rect(tex)
	var fig: Rect2i = _fig_cache[tex]
	var ps := float(n.get_meta("npc_h", 1.75)) / maxf(fig.size.y, 1.0)
	spr.texture = tex
	spr.pixel_size = ps
	spr.offset = Vector2(tex.get_width() / 2.0 - (fig.position.x + fig.size.x / 2.0), 0.0)
	spr.position.y = (tex.get_height() / 2.0 - float(fig.end.y)) * -ps


func _show_npc_sprite(n: Node3D, on: bool) -> void:
	if n and is_instance_valid(n):
		for c in n.get_children():
			if c is Sprite3D or c is MeshInstance3D:
				c.visible = on


## Po rozmowie uczeń odchodzi jak w DRV3: kartka obraca się bokiem, na chwilę widać jej
## czarny tył, i znika; słychać kroki.
func _walk_off(n: Node3D) -> void:
	var spr := n.get_node_or_null("Sprite") as Sprite3D
	if spr == null:
		return
	GameState.examined[_walk_key(n)] = true      # w zapisie gry: już nie wraca na ten korytarz
	for b in n.get_children():
		if b is StaticBody3D:
			b.collision_layer = 0          # już nie da się jej wycelować ani kliknąć
	Sfx.play("npc_walk_off")
	var sx := spr.scale.x
	var tw := create_tween()
	tw.tween_property(spr, "scale:x", 0.0, 0.07).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): spr.modulate = Color.BLACK)
	tw.tween_property(spr, "scale:x", sx, 0.07).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.06)
	tw.tween_callback(func():
		n.visible = false
		spr.scale.x = sx
		spr.modulate = NPC_TINT)


## Klucz odejścia: korytarz, postać i warunek jej wpisu (ta sama postać w innej części
## fabuły to inny wpis i znowu stoi).
func _walk_key(n: Node3D) -> String:
	return GameState.walk_off_key(str(n.get_meta("npc_who")), str(n.get_meta("npc_if")))


func _walked_off(n: Node3D) -> bool:
	return GameState.examined.has(_walk_key(n))


func _end_talk_cam() -> void:
	if not _tc_on:
		return
	# rozmowa często od razu ciągnie się w następnej osi czasu (free time: powitanie ->
	# "Should I give X a present?"): kamera zostaje na postaci, jeśli zaraz coś rusza
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree() or Dialogic.current_timeline != null:
		return
	_tc_on = false
	for n in _tc_leavers:
		if is_instance_valid(n) and n.visible:
			_walk_off(n)
	_tc_leavers.clear()
	# Draculaura zostaje na korytarzu obok poznanej osoby (znika, gdy Frankie wyjdzie z korytarza)
	_show_npc_sprite(_tc_hidden, true)
	_tc_hidden = null
	_tc_target = null


## Ile miejsca jest za kamerą (do ściany), do cofania kadru, gdy Frankie stoi za blisko.
func _room_behind() -> float:
	var from := _head.global_position
	var back := _head.global_transform.basis.z.normalized()
	var q := PhysicsRayQueryParameters3D.create(from, from + back * 2.5)
	q.exclude = [_player.get_rid()] if _player is CollisionObject3D else []
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return 2.5 if hit.is_empty() else from.distance_to(hit.position)


func _update_talk_cam(delta: float) -> void:
	if _cam == null or _tc_rect == null:
		return
	var k := 1.0 - exp(-6.0 * delta)
	var want_fov := TALK_FOV if _tc_on else 70.0
	if _tc_on and is_instance_valid(_tc_target):
		# kadr jak w pokojach 3D: od bioder w górę (60% wzrostu), środek na 70% wzrostu
		var th := float(_tc_target.get_meta("npc_h", 1.6))
		# kadr 0.68 wzrostu, środek na 69%: nad głową trochę miejsca, okienko dialogu zakrywa nogi
		var aim := _tc_target.global_position + Vector3(0, th * 0.69, 0)
		var talk_dist := th * 0.68 / (2.0 * tan(deg_to_rad(TALK_FOV) / 2.0))
		# kamera na wysokości kadru, naprzeciw rozmówcy, w odległości kadru (bez patrzenia z góry);
		# za blisko albo za daleko: przesuwa się na to miejsce, najwyżej do ściany
		var flat := _head.global_position - _tc_target.global_position
		flat.y = 0.0
		flat = flat.normalized() if flat.length() > 0.01 else _player.global_transform.basis.z
		var want := aim + flat * talk_dist
		var q := PhysicsRayQueryParameters3D.create(aim, want)
		var ex: Array[RID] = []
		for n in [_tc_target, _companion]:
			if is_instance_valid(n):
				for b in n.get_children():
					if b is CollisionObject3D:
						ex.append(b.get_rid())
		if _player is CollisionObject3D:
			ex.append(_player.get_rid())
		q.exclude = ex
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			want = aim + flat * maxf(aim.distance_to(hit.position) - 0.25, 0.3)
		var eff := aim.distance_to(want)
		if eff < talk_dist - 0.01:
			want_fov = minf(rad_to_deg(2.0 * atan(th * 0.68 / (2.0 * eff))), 100.0)
		var d := aim - want
		_player.rotation.y = lerp_angle(_player.rotation.y, atan2(-d.x, -d.z), k)
		_head.rotation.x = lerpf(_head.rotation.x, 0.0, k)
		_cam.global_position = _cam.global_position.lerp(want, k)
	else:
		_cam.position = _cam.position.lerp(Vector3.ZERO, k)
	_cam.fov = lerpf(_cam.fov, want_fov, k)
	# portret Frankie na ekranie: korytarz za nią pusty
	var empty := Dialogic.current_timeline != null and Flow.frankie_on_screen()
	if empty != _tc_empty:
		_tc_empty = empty
		for n in get_tree().get_nodes_in_group("story_npc"):
			if is_ancestor_of(n):
				_show_npc_sprite(n, not empty)
	# rozmycie korytarza za rozmówcą: pełnoekranowy quad w 3D czyta obraz i go rozmywa,
	# a rozmówca (i Draculaura obok) rysują się po nim ostro
	var amount := clampf((70.0 - _cam.fov) / (70.0 - TALK_FOV), 0.0, 1.0)
	_ensure_talk_blur()
	var on := amount > 0.01 and _tc_on and is_instance_valid(_tc_target)
	_tc_ask = 1.0   # tło za postacią zostaje rozmyte także przy pytaniu z wyborem
	_tc_quad.visible = amount * _tc_ask > 0.01
	_tc_quad_mat.set_shader_parameter("radius", amount * _tc_ask * TALK_BLUR)
	_set_sharp(_tc_target if on else null, _companion if on else null)
	_tc_rect.visible = false


# ---------- sterowanie ----------

func _can_move() -> bool:
	return Flow.can_interact() and not _busy


func _process(delta: float) -> void:
	_update_talk_cam(delta)
	for m in CorridorProps.water_materials:            # woda w fontannach powoli faluje
		m.uv1_offset += Vector3(delta * 0.04, delta * 0.025, 0)
	if not _torches.is_empty():                        # pochodnie w katakumbach migoczą
		var tt := Time.get_ticks_msec() / 1000.0
		for tr in _torches:
			var f: float = 0.82 + 0.12 * sin(tt * 9.0 + tr[2]) + 0.06 * sin(tt * 23.0 + tr[2] * 3.0)
			tr[0].light_energy = 2.4 * f
			tr[1].scale = Vector3(1.0, f, 1.0)
	var want := _can_move() and not _released and get_window().has_focus()
	var mode := Input.MOUSE_MODE_CAPTURED if want else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode
		_skip_motion = 3          # pierwsze ruchy po przechwyceniu kursora to skok, nie ruch gracza
	elif _skip_motion > 0:
		_skip_motion -= 1
	_reticle.visible = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _busy
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _can_move():
		var look := Pad.right_stick()              # prawa gałka pada: rozglądanie się
		if look != Vector2.ZERO:
			_player.rotate_y(-look.x * pad_look_speed * delta)
			_head.rotation.x = clampf(_head.rotation.x - look.y * pad_look_speed * 0.7 * delta, -1.3, 1.3)
	_move(minf(delta, 0.05))         # przy przycięciu (np. ładowanie) bez skoku przez ścianę
	_update_aim()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if _skip_motion > 0:
			return
		_player.rotate_y(-event.relative.x * mouse_sensitivity)
		_head.rotation.x = clampf(_head.rotation.x - event.relative.y * mouse_sensitivity, -1.3, 1.3)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not _can_move():
			return
		if _released:
			_released = false   # klik wraca do sterowania myszą
		elif _aimed and _aimed.has_meta("npc_who"):
			_talk(_aimed)
		elif _aimed:
			_shoot(_aimed)
		get_viewport().set_input_as_handled()


## Ruch liczy się co klatkę obrazu (z _process), razem z obrotem myszą. Wcześniej szedł w krokach
## fizyki (60/s), a obrót co klatkę - na monitorach > 60 Hz obraz szarpał przy chodzeniu z myszą.
## move_and_slide sam bierze wtedy czas klatki zamiast kroku fizyki.
func _move(delta: float) -> void:
	var input := Vector2.ZERO
	if _can_move():
		input = Vector2(
			float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var speed := run_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed
	var stick := Pad.left_stick() if _can_move() else Vector2.ZERO      # lewa gałka pada
	if stick != Vector2.ZERO and input == Vector2.ZERO:
		input = stick
		speed = run_speed if Pad.run_held() else walk_speed     # wychylenie gałki = tempo
	var dir := _player.transform.basis * Vector3(input.x, 0, input.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	_player.velocity.x = move_toward(_player.velocity.x, dir.x * speed, 30.0 * delta)
	_player.velocity.z = move_toward(_player.velocity.z, dir.z * speed, 30.0 * delta)
	_player.velocity.y -= 20.0 * delta
	_player.move_and_slide()
	# delikatne kołysanie kamery przy chodzeniu
	var flat := Vector2(_player.velocity.x, _player.velocity.z).length()
	_bob += delta * flat * 2.2
	if not _tc_on and _cam.position.length() < 0.05:
		_cam.position.y = sin(_bob) * 0.035 * clampf(flat / walk_speed, 0, 1)


## Drzwi na środku ekranu (promień z kamery), albo null.
func ray_door() -> Door3D:
	var from := _cam.global_position
	var to := from - _cam.global_transform.basis.z * reach
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2)     # warstwa 2: łuki schodów
	q.exclude = [_player.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r and r.collider is Node and (r.collider as Node).has_meta("door3d"):
		return r.collider.get_meta("door3d")
	return null

func _update_aim() -> void:
	var hit: Node3D = null
	if _can_move() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		hit = ray_door()
		if hit == null:
			hit = ray_npc()
	if hit == _aimed:
		return
	if _aimed:
		_set_door_glow(_aimed, false)
	_aimed = hit
	if _aimed:
		_set_door_glow(_aimed, true)
	_reticle.texture = RETICLE_LOCK if _aimed else RETICLE


func _set_door_glow(door: Node3D, on: bool) -> void:
	if door.has_meta("npc_who"):              # postać: rozjaśnienie i imię pod celownikiem
		var spr := door.get_node_or_null("Sprite") as Sprite3D
		if spr:
			spr.modulate = NPC_TINT.lightened(0.25) if on else NPC_TINT
		if on:
			Hud.show_tooltip(Hud.student_name(str(door.get_meta("npc_who"))), true)
		else:
			Hud.hide_tooltip()
		return
	door.set_glow(on)

func _shoot(door: Door3D) -> void:
	_busy = true
	var tw := create_tween()
	_reticle.pivot_offset = _reticle.size / 2
	tw.tween_property(_reticle, "scale", Vector2(0.6, 0.6), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_reticle, "rotation", PI / 2, 0.12)
	tw.tween_property(_reticle, "scale", Vector2.ONE, 0.1)
	tw.parallel().tween_property(_reticle, "rotation", 0.0, 0.0)
	await tw.finished
	var target: String = door.data.get("target", "")
	var inside := _npc_behind(target)
	if inside:
		await _knock(door, inside)
		return
	var story_lock := GameState.room_lock(target)
	var note := GameState.door_note(target)
	if not note.is_empty() and (story_lock != "" or not Router.room_exists(target)):
		Sfx.play("door_locked")
		await door.rattle()
		_busy = false
		Flow.play(note[0], note[1])
		return
	if target != "" and Router.room_exists(target) and story_lock == "":
		# drzwi się otwierają, a kamera robi krok w stronę ciemnego przejścia
		door.set_glow(false)
		_aimed = null
		await door.open()
		var front := door.global_position + door.global_transform.basis.z * 1.0
		front.y = _player.global_position.y
		var walk := create_tween()
		walk.tween_property(_player, "global_position", _player.global_position.lerp(front, 0.7), 0.45) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		await walk.finished
		Router.go_to(target, false, true)
	else:
		Sfx.play("door_locked")
		await door.rattle()
		_busy = false
		var lt: String = door.data.get("locked_timeline", locked_timeline)   # drzwi mogą mieć własny tekst
		if story_lock != "" and Router.room_exists(target):
			lt = story_lock                  # zamknięte przez fabułę (game/data/story_locks.gd)
		if lt != "":
			Flow.play(lt)

## Uczeń, który siedzi za tymi drzwiami w czasie wolnym (jeszcze nie wyszedł), albo null.
func _npc_behind(target: String) -> Node3D:
	if target == "" or GameState.free_time_left <= 0:
		return null
	for n in get_children():
		if n.has_meta("npc_who") and str(n.get_meta("behind_door", "")) == target \
				and GameState.cast_visible(str(n.get_meta("npc_if"))) and not _walked_off(n) \
				and not GameState.examined.has(_knock_key(n)):
			return n
	return null


## Frankie odsuwa się od drzwi na drugą stronę korytarza, żeby wychodząca postać
## nie wyskoczyła jej przed samą twarz.
func _step_back_for(n: Node3D) -> void:
	var parent := n.get_parent() as Node3D
	var side := -signf(n.position.x) if n.position.x != 0.0 else -1.0
	var spot := parent.to_global(Vector3(side * 0.9, 0.0, n.position.z + 1.6))
	spot.y = _player.global_position.y
	var aim := n.global_position
	aim.y = spot.y
	var yaw := Transform3D(Basis.looking_at(aim - spot, Vector3.UP), spot).basis.get_euler().y
	var tw := create_tween().set_parallel()
	tw.tween_property(_player, "global_position", spot, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_player, "rotation:y", _player.rotation.y + wrapf(yaw - _player.rotation.y, -PI, PI), 0.45)
	tw.tween_property(_head, "rotation:x", 0.0, 0.45)
	await tw.finished


func _knock_key(n: Node3D) -> String:
	return "knock/%s/%s" % [n.get_meta("npc_who"), n.get_meta("npc_if")]


## Drzwi ucznia w czasie wolnym: pytanie, pukanie, drzwi się uchylają i uczeń staje obok nich.
func _knock(door: Door3D, n: Node3D) -> void:
	var who := str(n.get_meta("npc_who"))
	if not await Flow.ask_knock(who):
		_busy = false
		return
	door.set_glow(false)
	_aimed = null
	await _step_back_for(n)
	Sfx.play("door_bell")
	await get_tree().create_timer(0.9).timeout
	Sfx.play("door")
	await door.open_ajar()
	GameState.examined[_knock_key(n)] = true
	_refresh_npcs()
	# wychodzi zza drzwi: krótki ruch od strony drzwi na swoje miejsce
	var spot := n.position
	n.position = n.position + Vector3(0, 0, -0.6)
	var tw := create_tween()
	tw.tween_property(n, "position", spot, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	await get_tree().create_timer(0.2).timeout
	_busy = false
	_tc_on = true                       # kamera od razu na rozmówcę, jak po kliknięciu postaci
	_tc_target = n
	_tc_leavers.clear()
	_bring_companion()
	await Flow.knock_hang_out(who)
	if is_inside_tree():
		door.close(0.4)


## Postać pod celownikiem (albo null).
func ray_npc() -> Node3D:
	var from := _cam.global_position
	var to := from - _cam.global_transform.basis.z * reach
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2)
	q.exclude = [_player.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r and r.collider is Node and (r.collider as Node).has_meta("npc3d"):
		var n: Node3D = r.collider.get_meta("npc3d")
		return n if n.visible else null
	return null


## Rozmowa z postacią w korytarzu (pierwsza cała, potem od etykiety "again").
func _talk(npc: Node3D) -> void:
	_set_door_glow(npc, false)
	_aimed = null
	Sfx.play("talk")
	var who := str(npc.get_meta("npc_who"))
	if Flow.is_hangout_target(who):
		Flow.hang_out(who)              # wolny czas: spędzanie czasu i prezent (jak w pokojach)
		return
	var key := "%s/%s" % [str(npc.get_meta("npc_room")), who]
	var again_label := str(npc.get_meta("npc_again"))
	var again := GameState.examined.has(key) and again_label != ""
	GameState.examined[key] = true
	var tl := str(npc.get_meta("npc_timeline"))
	if tl != "":
		_tc_on = true                   # kamera od razu na rozmówcę (Draculaura staje obok)
		_tc_target = npc
		_tc_leavers.clear()
		if who != COMPANION and not GameState.is_true("ch0.w_prologu"):   # w prologu nikt nie odchodzi
			_tc_leavers.append(npc)
		_bring_companion()
		Flow.play(tl, again_label if again else "")


## Schody zamknięte przez fabułę: gracz cofa się spod łuku.
func _step_back_from(door: Node3D) -> void:
	var away := _player.global_position - door.global_position
	away.y = 0.0
	if away.length() < 0.01:
		away = door.global_transform.basis.z
	_player.global_position += away.normalized() * 1.4
	_player.velocity = Vector3.ZERO


## Wejście w łuk ze schodami przenosi od razu (bez celowania i klikania).
## Fragment korytarza (segment_mode) przekazuje to scenie, która steruje graczem.
func _on_walked_in(door: Door3D) -> void:
	# wejście na schody: od razu na inne piętro (bez otwierania drzwi i cofania kamery)
	var root := get_tree().current_scene
	if root == null or not root.has_method("_can_move") or not root.call("_can_move"):
		return
	var target: String = door.data.get("target", "")
	var lock := GameState.room_lock(target)
	if target != "" and lock != "":
		# schody zamknięte przez fabułę: krok w tył i kwestia Frankie
		root.call("_step_back_from", door)
		Flow.play(lock)
		return
	if target != "" and Router.room_exists(target):
		root.set("_busy", true)
		root.set("_aimed", null)
		Router.go_to(target)


# ---------- budowa korytarza ----------

const STORY_CAST := preload("res://game/data/story_cast.gd")
const NPC_TINT := Color(0.86, 0.82, 0.94)

## Postacie jako płaskie figury zwrócone do gracza; kliknięcie = rozmowa (_talk).
func _build_npcs() -> void:
	# samodzielny korytarz (np. akademik) bierze postacie z story_cast.gd po swoim room_id
	if npcs.is_empty() and not segment_mode:
		npcs.assign(STORY_CAST.for_room(room_id))
	var pairs := []
	for e in npcs:
		pairs.append([str(e.get("who", "")), str(e.get("pose", ""))])
	STORY_CAST.prewarm(pairs)              # wszystkie naraz, na wszystkich rdzeniach
	for e in npcs:
		var n := _make_npc(e)
		if n:
			add_child(n)
	_refresh_npcs()
	if not npcs.is_empty() and not Dialogic.VAR.variable_changed.is_connected(_on_npc_vars):
		Dialogic.VAR.variable_changed.connect(_on_npc_vars)


## Jedna postać stojąca w korytarzu (wpis z story_cast.gd).
func _make_npc(e: Dictionary) -> Node3D:
	var who: String = e.get("who", "")
	var tex := STORY_CAST.stage_texture(who, str(e.get("pose", "")))
	if tex == null:
		return null
	var h: float = float(STORY_CAST.HEIGHTS.get(who, 1.75)) * float(e.get("scale", 1.0))
	var root := Node3D.new()
	root.name = "npc_" + who
	root.position = Vector3(float(e.get("x", 0.0)), 0.0, float(e.get("z", -5.0)))
	root.set_meta("npc_who", who)
	root.add_to_group("story_npc")
	root.set_meta("npc_room", room_id)
	root.set_meta("npc_timeline", e.get("timeline", ""))
	root.set_meta("behind_door", str(e.get("behind_door", "")))
	root.set_meta("npc_again", e.get("again", "again"))
	root.set_meta("npc_if", e.get("show_if", ""))
	root.set_meta("npc_h", h)
	var spr := Sprite3D.new()
	spr.name = "Sprite"
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spr.modulate = NPC_TINT
	root.add_child(spr)
	_set_npc_texture(root, tex)
	# miękki cień pod stopami
	var sh := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(0.9, 0.45)
	sh.mesh = q
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = RoomNpc._contact_texture(0.8)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = sm
	sh.position.y = 0.012
	root.add_child(sh)
	var body := StaticBody3D.new()
	body.set_meta("npc3d", root)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, h, 0.5)
	cs.shape = box
	cs.position.y = h / 2.0
	body.add_child(cs)
	root.add_child(body)
	return root


func _on_npc_vars(_info: Dictionary) -> void:
	_refresh_npcs()


func _refresh_npcs() -> void:
	for n in get_children():
		if n.has_meta("npc_who"):
			# odeszła po rozmowie: już nie wraca (zapisane w GameState.examined)
			var on := GameState.cast_visible(str(n.get_meta("npc_if"))) and not _walked_off(n)
			if on and str(n.get_meta("behind_door", "")) != "" and not GameState.examined.has(_knock_key(n)):
				on = false                # siedzi u siebie, dopóki Frankie nie zapuka
			n.visible = on
			for b in n.get_children():
				if b is StaticBody3D:
					b.collision_layer = 1 if on else 0


func _mat(tex: Texture2D, color := Color.WHITE, uv_scale := 0.5, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = color
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true      # wzór ciągnie się przez sąsiednie kawałki ścian i korytarze
	m.uv1_scale = Vector3.ONE * uv_scale
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, collide := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
		body.position = pos
		add_child(body)
	return mi


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.05, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.56, 0.6) if cozy else Color(0.55, 0.45, 0.8)
	env.ambient_light_energy = 0.6 if cozy else 0.3
	env.fog_enabled = true
	env.fog_light_color = Color(0.26, 0.19, 0.22) if cozy else Color(0.25, 0.16, 0.38)
	env.fog_density = 0.018 if cozy else 0.025
	if crypt:
		env.background_color = Color(0.03, 0.02, 0.05)
		env.ambient_light_color = Color(0.5, 0.4, 0.7)
		env.ambient_light_energy = 0.38
		env.fog_light_color = Color(0.16, 0.09, 0.24)
		env.fog_density = 0.032
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# chłodne światło z góry, jakby z wysokich okien
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 20, 0)
	sun.light_color = Color(0.7, 0.75, 1.0)
	sun.light_energy = 0.35 if cozy else (0.07 if crypt else 0.18)
	add_child(sun)


## Posadzka, ściany z dużych bloków i ostrołukowe sklepienie. Wszystko w odcinkach
## długości jednego przęsła: renderer Compatibility oświetla obiekt najwyżej
## kilkoma lampami, więc długie ściany w jednym kawałku traciłyby światło.
func _build_shell() -> void:
	var w := width
	var floor_mat := _mat(floor_texture if floor_texture else TEX_FLOOR, Color.WHITE, 0.5, 0.95 if floor_texture and not floor_shiny else 0.18)
	# płytki tylko lekko satynowe: przy gładkiej posadzce odblaski lamp wyglądały jak światło spod podłogi
	floor_mat.roughness = maxf(floor_mat.roughness, 0.62)
	floor_mat.metallic_specular = 0.25
	var wall := _mat(TEX_WALL_GREY if cozy else TEX_WALL, Color(0.95, 0.95, 0.97) if cozy else Color(1.0, 0.97, 1.05), 0.33)
	var vault := _mat(TEX_WALL_GREY if cozy else TEX_WALL, Color(0.6, 0.6, 0.62) if cozy else Color(0.6, 0.55, 0.7), 0.33)
	if crypt:
		floor_mat = _mat(TEX_FLAGSTONE, Color(0.88, 0.84, 0.95), 0.3, 0.75)
		wall = _mat(TEX_WALL_GREY, Color(1.05, 0.88, 1.3), 0.33, 0.95)
		vault = _mat(TEX_WALL_GREY, Color(0.5, 0.42, 0.64), 0.33, 0.95)
	_wall_mat = wall
	# sklepienie: bryła, której spód ma kształt ostrołuku (żebra wystają z niego)
	var arch := _arch_ring(w + 0.02, wall_height, height, 0.01)
	var vault_poly := PackedVector2Array()
	for k in arch.size() / 2:                   # zewnętrzna krawędź pierścienia = linia sklepienia
		vault_poly.append(arch[k])
	vault_poly.append(Vector2(-w / 2 - 0.6, height + 0.8))
	vault_poly.append(Vector2(w / 2 + 0.6, height + 0.8))
	var n := int(ceil(length / pillar_every))
	for k in n:
		var seg := minf(pillar_every, length - k * pillar_every)
		var zc := -k * pillar_every - seg / 2.0
		# we fragmencie posadzka tylko w środku, żeby nie nachodziła na posadzkę sąsiedniego korytarza
		_box(Vector3(w if segment_mode else w + 2, 0.2, seg), Vector3(0, -0.1, zc), floor_mat)
		for side in [-1.0, 1.0]:
			for p in _wall_pieces(zc + seg / 2.0, zc - seg / 2.0, side):
				_box(Vector3(0.4, wall_height, p[0] - p[1]), Vector3(side * (w / 2 + 0.2), wall_height / 2, (p[0] + p[1]) / 2.0), wall)
		var vs := CSGPolygon3D.new()
		vs.polygon = vault_poly
		vs.depth = seg
		vs.material = vault
		vs.position.z = zc + seg / 2.0
		add_child(vs)
	if not open_back:
		_end_wall("back", 0.2, wall)
	if not open_end:
		_end_wall("end", -length - 0.2, wall)


## Ściana na początku / końcu korytarza; przy schodach z otworem (resztę zasłania przejście).
func _end_wall(side: String, z: float, wall: Material) -> void:
	var w := width
	var full := height + 0.6
	var hole := -1.0
	for d in doors:
		if d.get("side", "") == side and d.has("stairs"):
			hole = _stairs_hole(d) / 2.0
	if hole < 0.0:
		_box(Vector3(w + 2, full, 0.4), Vector3(0, full / 2, z), wall)
		return
	var side_w := (w + 2) / 2.0 - hole
	for sx in [-1.0, 1.0]:
		_box(Vector3(side_w, full, 0.4), Vector3(sx * (hole + side_w / 2.0), full / 2, z), wall)
	_box(Vector3(hole * 2, full - wall_height, 0.4), Vector3(0, wall_height + (full - wall_height) / 2, z), wall)


## Szerokość otworu w ścianie pod przejście ze schodami (z kamiennymi słupami).
func _stairs_hole(d: Dictionary) -> float:
	return float(d.get("width", 2.6)) + 0.8


## Otwory w bocznych ścianach (tam dochodzi inny korytarz).
func _openings(side: float) -> Array:
	var out := []
	for d in doors:
		if d.get("style", "") == "opening" and _on_side(d, side):
			out.append(d)
		elif d.has("stairs") and _on_side(d, side):     # za przejściem widać schody
			var o: Dictionary = d.duplicate()
			o["width"] = _stairs_hole(d)
			out.append(o)
	return out


func _on_side(d: Dictionary, side: float) -> bool:
	var s: String = d.get("side", "")
	return (s == "left" and side < 0) or (s == "right" and side > 0)


func _in_opening(z: float, side: float, margin := 0.0) -> bool:
	for d in _openings(side):
		if absf(z - float(d.get("z", 0.0))) < float(d.get("width", width)) / 2.0 + margin:
			return true
	return false


## Kawałki ściany [z_od, z_do] (z_od > z_do) w przedziale, z wyciętymi otworami.
## shrink: o ile węższy otwór (boazeria zachodzi na czoło ściany dochodzącego korytarza).
func _wall_pieces(z_a: float, z_b: float, side: float, shrink := 0.0) -> Array:
	var pieces := [[z_a, z_b]]
	for d in _openings(side):
		var sh := minf(shrink, 0.4) if d.has("stairs") else shrink
		var hw := (float(d.get("width", width)) - sh) / 2.0
		var o_a := float(d.get("z", 0.0)) + hw
		var o_b := float(d.get("z", 0.0)) - hw
		var out := []
		for p in pieces:
			if o_b >= p[0] or o_a <= p[1]:
				out.append(p)
				continue
			if p[0] > o_a:
				out.append([p[0], o_a])
			if o_b > p[1]:
				out.append([o_b, p[1]])
		pieces = out
	return pieces.filter(func(p): return p[0] - p[1] > 0.01)


## Kolumny z bazami i kapitelami, żebra sklepienia (ostrołuki w poprzek korytarza),
## nietoperze na kolumnach i świeczniki.
func _build_pillars_and_lights() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = TEX_CEIL_GREY if cozy or crypt else TEX_CEIL
	stone.albedo_color = Color(1.35, 1.35, 1.38) if cozy else Color(1.7, 1.45, 2.5)
	if crypt:
		stone.albedo_color = Color(1.0, 0.82, 1.3)
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.6
	stone.roughness = 0.7
	var bats := StandardMaterial3D.new()
	bats.albedo_texture = TEX_BATS
	bats.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var span := width - 1.4                      # między wewnętrznymi ścianami kolumn
	var z := -pillar_every / 2.0
	var i := 0
	while z > -length + 0.5:
		var open_here := _in_opening(z, -1.0, 0.35) or _in_opening(z, 1.0, 0.35)
		for side in [-1.0, 1.0]:
			if _in_opening(z, side, 0.35):
				continue                         # w otworze nie ma kolumny
			var x: float = side * (width / 2 - 0.35)
			_box(Vector3(0.7, wall_height, 0.7), Vector3(x, wall_height / 2, z), stone)
			_box(Vector3(1.05, 0.12, 1.05), Vector3(x, 0.06, z), stone, false)
			_box(Vector3(0.92, 0.4, 0.92), Vector3(x, 0.32, z), stone, false)
			_box(Vector3(0.92, 0.22, 0.92), Vector3(x, wall_height - 0.38, z), stone, false)
			_box(Vector3(1.05, 0.16, 1.05), Vector3(x, wall_height - 0.19, z), stone, false)
			if false and (i + int(side > 0)) % 2 == 0:   # nietoperze na kolumnach wyłączone
				var b := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2(0.62, 0.62)
				b.mesh = q
				b.material_override = bats
				b.position = Vector3(x - side * 0.36, rng.randf_range(2.6, 4.2), z)
				b.rotation.y = -side * PI / 2
				add_child(b)
		# żebro sklepienia: ostrołuk w poprzek korytarza (nie nad otworem - nie miałoby kolumny)
		if not open_here:
			var rib := CSGPolygon3D.new()
			rib.polygon = _arch_ring(span, wall_height, height - 0.35, 0.38)
			rib.depth = 0.5
			rib.material = stone
			rib.position.z = z + 0.25
			add_child(rib)
		# świeczniki na co drugiej parze kolumn, fioletowe światło pod sklepieniem na pozostałych
		if i % 2 == 0:
			for side in [-1.0, 1.0]:
				var x: float = side * (width / 2 - 0.75)
				if crypt:
					if not _in_opening(z, side, 0.35):
						_torch(Vector3(x, 2.5, z), side)
					continue
				if not _in_opening(z, side, 0.35):
					var sc := Sconce3D.new()         # kinkiet jak na sali rozpraw
					sc.position = Vector3(x, 2.6, z)
					sc.rotation.y = side * PI / 2.0   # ramię do środka korytarza
					sc.scale = Vector3.ONE * 1.5
					add_child(sc)
				var light := OmniLight3D.new()
				light.position = Vector3(x - side * 0.4, 3.1, z)
				light.light_color = Color(1.0, 0.72, 0.48)
				light.light_energy = 1.5
				light.omni_range = 8.0
				add_child(light)
		elif open_here:
			# nad otworem nie ma żebra ani latarni: fioletowe światło pod sklepieniem
			var up := OmniLight3D.new()
			up.position = Vector3(0, wall_height + 1.2, z)
			up.light_color = Color(1.0, 0.72, 0.5) if cozy else Color(0.55, 0.4, 1.0)
			up.light_energy = 1.2
			up.omni_range = 7.5
			add_child(up)
		z -= pillar_every
		i += 1


## Wysokość sklepienia (od spodu) nad punktem x w poprzek korytarza.
func _vault_y(x: float) -> float:
	var span := width + 0.02
	var hgt := height - wall_height
	var r := (hgt * hgt + span * span / 4.0) / span
	var c := r - span / 2.0
	var ax := clampf(absf(x), 0.0, span / 2.0)
	return wall_height + sqrt(maxf(r * r - (ax + c) * (ax + c), 0.0))


## Kawałek belki (prostopadłościan) z punktu a do b; up: w którą stronę "góra" belki.
func _beam_xf(a: Vector3, b: Vector3, up: Vector3) -> Transform3D:
	var f := (b - a).normalized()
	var x := up.cross(f).normalized()
	var y := f.cross(x).normalized()
	return Transform3D(Basis(x, y, f), (a + b) / 2.0)


## Wiele brył w jednej siatce (mniej obiektów = szybciej, a każde przęsło osobno,
## bo renderer Compatibility oświetla obiekt najwyżej kilkoma lampami).
func _merged(parts: Array, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pr in parts:
		st.append_from(pr[0], 0, pr[1])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	return mi


## Szczegóły sklepienia: żebra krzyżowe w każdym przęśle, żebro kalenicowe,
## zworniki z kamienną rozetą, wiszące latarnie i girlandy z chorągiewek.
func _build_vault_details() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = TEX_CEIL_GREY if cozy or crypt else TEX_CEIL
	stone.albedo_color = Color(1.2, 1.2, 1.24) if cozy else Color(1.45, 1.2, 2.15)
	if crypt:
		stone.albedo_color = Color(0.9, 0.74, 1.18)
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.6
	stone.roughness = 0.7
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.85, 0.62, 0.3)
	gold.metallic = 0.7
	gold.roughness = 0.35
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.13, 0.1, 0.16)
	iron.metallic = 0.5
	iron.roughness = 0.5
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.2, 0.5)
	glass.emission_enabled = true
	glass.emission = Color(0.95, 0.35, 0.8)
	glass.emission_energy_multiplier = 1.1
	var flags := StandardMaterial3D.new()
	flags.vertex_color_use_as_albedo = true
	flags.cull_mode = BaseMaterial3D.CULL_DISABLED
	flags.roughness = 0.9

	# pozycje żeber poprzecznych (jak w _build_pillars_and_lights)
	var ribs: Array = []                          # [z, czy jest żebro]
	var z := -pillar_every / 2.0
	while z > -length + 0.5:
		ribs.append([z, not (_in_opening(z, -1.0, 0.35) or _in_opening(z, 1.0, 0.35))])
		z -= pillar_every
	var xs := width / 2.0 - 0.35                  # środek kolumny w poprzek
	var box := BoxMesh.new()
	box.size = Vector3(0.3, 0.3, 1.0)

	for k in ribs.size():
		var zr: float = ribs[k][0]
		var has_rib: bool = ribs[k][1]
		# --- przęsło między tym żebrem a następnym: żebra krzyżowe + kalenica + zwornik
		if k + 1 < ribs.size() and has_rib and ribs[k + 1][1]:
			var za := zr - 0.25
			var zb: float = ribs[k + 1][0] + 0.25
			var parts: Array = []
			var steps := 14
			for diag in [-1.0, 1.0]:
				var prev := Vector3.ZERO
				for j in steps + 1:
					var t := float(j) / steps
					var x: float = lerpf(-xs, xs, t) * diag
					var p := Vector3(x, _vault_y(x) - 0.16, lerpf(za, zb, t))
					if j > 0:
						var len := prev.distance_to(p) + 0.05
						var up := Vector3(-(_vault_y(x + 0.05) - _vault_y(x - 0.05)) / 0.1, 1.0, 0.0).normalized()
						var xf := _beam_xf(prev, p, up)
						xf.basis = xf.basis.scaled_local(Vector3(1, 1, len))
						parts.append([box, xf])
					prev = p
			# kalenica: żebro wzdłuż szczytu
			var ridge := BoxMesh.new()
			ridge.size = Vector3(0.26, 0.22, absf(za - zb))
			parts.append([ridge, Transform3D(Basis(), Vector3(0, height - 0.1, (za + zb) / 2.0))])
			_merged(parts, stone)
			# zwornik w skrzyżowaniu: rzeźbiona kamienna rozeta
			var zm := (za + zb) / 2.0
			var rp: Array = []
			var disc := CylinderMesh.new()
			disc.top_radius = 0.68
			disc.bottom_radius = 0.6
			disc.height = 0.24
			disc.radial_segments = 24
			rp.append([disc, Transform3D(Basis(), Vector3(0, height - 0.3, zm))])
			var rim := TorusMesh.new()
			rim.inner_radius = 0.52
			rim.outer_radius = 0.66
			rim.rings = 24
			rim.ring_segments = 8
			rp.append([rim, Transform3D(Basis(), Vector3(0, height - 0.43, zm))])
			for pk in 8:                           # płatki rozety
				var ang := TAU * pk / 8.0 + PI / 8.0
				var petal := SphereMesh.new()
				petal.radius = 0.12
				petal.height = 0.16
				petal.radial_segments = 12
				petal.rings = 6
				var pb := Basis(Vector3.UP, -ang).scaled(Vector3(2.1, 1.0, 1.0))
				rp.append([petal, Transform3D(pb, Vector3(cos(ang) * 0.27, height - 0.45, zm + sin(ang) * 0.27))])
			var bud := SphereMesh.new()                # środek
			bud.radius = 0.13
			bud.height = 0.2
			rp.append([bud, Transform3D(Basis(), Vector3(0, height - 0.5, zm))])
			for pk in 4:                           # liście tam, gdzie dochodzą żebra
				var ang := TAU * pk / 4.0 + PI / 4.0
				var leaf := SphereMesh.new()
				leaf.radius = 0.11
				leaf.height = 0.1
				var lb := Basis(Vector3.UP, -ang).scaled(Vector3(2.2, 1.0, 1.0))
				rp.append([leaf, Transform3D(lb, Vector3(cos(ang) * 0.72, height - 0.32, zm + sin(ang) * 0.72))])
			_merged(rp, stone)
			# ciemne tło między płatkami (wgłębienie)
			var hollow := MeshInstance3D.new()
			var hc := CylinderMesh.new()
			hc.top_radius = 0.5
			hc.bottom_radius = 0.5
			hc.height = 0.02
			hc.radial_segments = 24
			hollow.mesh = hc
			hollow.material_override = iron
			hollow.position = Vector3(0, height - 0.43, zm)
			add_child(hollow)
		if not has_rib:
			continue
		if crypt:
			continue                                   # w katakumbach bez latarni i chorągiewek
		if k % 2 == 1:
			# --- latarnia na łańcuchu, zawieszona na szczycie żebra poprzecznego
			var top := height - 0.73
			var bottom := wall_height + 0.65
			var lp: Array = []
			var link := BoxMesh.new()
			link.size = Vector3(0.05, 0.16, 0.05)
			var y := top
			var turn := false
			while y > bottom + 0.1:
				var xf := Transform3D(Basis(Vector3.UP, PI / 4.0 if turn else 0.0), Vector3(0, y - 0.08, zr))
				lp.append([link, xf])
				y -= 0.15
				turn = not turn
			var cap := CylinderMesh.new()
			cap.top_radius = 0.06
			cap.bottom_radius = 0.34
			cap.height = 0.2
			cap.radial_segments = 6
			lp.append([cap, Transform3D(Basis(), Vector3(0, bottom - 0.1, zr))])
			var foot := CylinderMesh.new()
			foot.top_radius = 0.26
			foot.bottom_radius = 0.05
			foot.height = 0.18
			foot.radial_segments = 6
			lp.append([foot, Transform3D(Basis(), Vector3(0, bottom - 0.84, zr))])
			for a6 in 6:                              # pionowe pręty ramy
				var ang := TAU * (a6 + 0.5) / 6.0
				var bar := BoxMesh.new()
				bar.size = Vector3(0.04, 0.58, 0.04)
				lp.append([bar, Transform3D(Basis(), Vector3(cos(ang) * 0.27, bottom - 0.47, zr + sin(ang) * 0.27))])
			_merged(lp, iron)
			var gl := MeshInstance3D.new()
			var gc := CylinderMesh.new()
			gc.top_radius = 0.3
			gc.bottom_radius = 0.24
			gc.height = 0.56
			gc.radial_segments = 6
			gl.mesh = gc
			gl.material_override = glass
			gl.position = Vector3(0, bottom - 0.47, zr)
			add_child(gl)
			var lamp := OmniLight3D.new()          # latarnia świeci na różowo
			lamp.position = Vector3(0, bottom - 0.6, zr)
			lamp.light_color = Color(1.0, 0.42, 0.78)
			lamp.light_energy = 1.7
			lamp.omni_range = 7.5
			lamp.omni_attenuation = 1.4
			add_child(lamp)
		elif k % 4 == 2:
			# --- girlanda z chorągiewek między kapitelami (przed kolumnami)
			var zf := zr + 0.5
			var x0 := -xs
			var x1 := xs
			var y0 := wall_height - 0.05
			var sag := 0.75
			var rope: Array = []
			var cols := [Color(0.98, 0.36, 0.72), Color(0.55, 0.88, 0.3), Color(0.98, 0.82, 0.3), Color(0.3, 0.85, 0.85), Color(0.68, 0.42, 0.95)]
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var nflag := 11
			var prev := Vector3(x0, y0, zf)
			var rope_steps := 22
			for j in rope_steps + 1:
				var t := float(j) / rope_steps
				var x := lerpf(x0, x1, t)
				var p := Vector3(x, y0 - sag * (1.0 - pow(2.0 * t - 1.0, 2.0)), zf)
				if j > 0:
					var cyl2 := BoxMesh.new()
					cyl2.size = Vector3(0.025, 0.025, prev.distance_to(p) + 0.01)
					rope.append([cyl2, _beam_xf(prev, p, Vector3.FORWARD)])
				prev = p
			for j in nflag:
				var t := (j + 0.5) / nflag
				var x := lerpf(x0, x1, t)
				var yc := y0 - sag * (1.0 - pow(2.0 * t - 1.0, 2.0))
				var hw := (x1 - x0) / nflag * 0.42
				var c: Color = cols[j % cols.size()]
				st.set_color(c)
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(x - hw, yc, zf))
				st.set_color(c)
				st.add_vertex(Vector3(x + hw, yc, zf))
				st.set_color(c.darkened(0.2))
				st.add_vertex(Vector3(x, yc - 0.48, zf))
			var fl := MeshInstance3D.new()
			fl.mesh = st.commit()
			fl.material_override = flags
			add_child(fl)
			_merged(rope, iron)


## Pierścień ostrołuku (żebro): rozpiętość span, początek łuku na y0, szczyt na y_top.
func _arch_ring(span: float, y0: float, y_top: float, thick: float, steps := 16) -> PackedVector2Array:
	var hgt := y_top - y0
	var r := (hgt * hgt + span * span / 4.0) / span
	var c := r - span / 2.0
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var a_o := acos(c / r)
	var a_i := acos(c / (r - thick))
	for k in steps + 1:                          # prawa połowa (środek po lewej), od dołu do szczytu
		var a := lerpf(0.0, a_o, float(k) / steps)
		outer.append(Vector2(-c + cos(a) * r, y0 + sin(a) * r))
		var b := lerpf(0.0, a_i, float(k) / steps)
		inner.append(Vector2(-c + cos(b) * (r - thick), y0 + sin(b) * (r - thick)))
	var pts := PackedVector2Array()
	for k in outer.size():                       # zewnętrzny łuk: prawy dół -> szczyt
		pts.append(outer[k])
	for k in range(outer.size() - 2, -1, -1):    # ... -> lewy dół
		pts.append(Vector2(-outer[k].x, outer[k].y))
	for k in inner.size():                       # wewnętrzny łuk z powrotem: lewy dół -> szczyt
		pts.append(Vector2(-inner[k].x, inner[k].y))
	for k in range(inner.size() - 2, -1, -1):    # ... -> prawy dół
		pts.append(inner[k])
	return pts


## Drzwi boczne i dekoracje stają na środku przęsła między kolumnami (z = -k * pillar_every),
## żeby kolumna nigdy ich nie zasłaniała. Gdy przęsło po tej stronie jest już zajęte,
## rzecz przechodzi do najbliższego wolnego (kolejność od wejścia).
func _snap_to_bays() -> void:
	var max_k := int(floor((length - 1.5) / pillar_every))
	var new_doors: Array[Dictionary] = []
	for d in doors:
		new_doors.append(d.duplicate())
	var new_decos: Array[Dictionary] = []
	for d in decorations:
		new_decos.append(d.duplicate())
	var items: Array = []
	var taken := {}
	for d in new_doors + new_decos:
		if d.get("style", "") == "opening":
			# otwór stoi tam, gdzie go wpisano, a przęsła, które zasłania, są zajęte
			for k in range(1, max_k + 1):
				if absf(-k * pillar_every - float(d.get("z", 0.0))) < float(d.get("width", width)) / 2.0 + 1.3:
					taken["%s%d" % [d.side, k]] = true
		elif d.get("side", "") in ["left", "right"]:
			items.append(d)
	items.sort_custom(func(a, b): return float(a.get("z", 0.0)) > float(b.get("z", 0.0)))
	for d in items:
		var want := clampi(roundi(-float(d.get("z", 0.0)) / pillar_every), 1, max_k)
		var best := -1
		for off in max_k + 1:
			for k in [want + off, want - off]:
				if best < 0 and k >= 1 and k <= max_k and not taken.has("%s%d" % [d.side, k]):
					best = k
			if best >= 0:
				break
		if best < 0:
			push_warning("%s: za mało miejsca na %s" % [room_id, d.get("label", d.get("type", "?"))])
			continue
		taken["%s%d" % [d.side, best]] = true
		d["z"] = -best * pillar_every
	doors = new_doors
	decorations = new_decos


func _door_transform(d: Dictionary) -> Transform3D:
	var side: String = d.get("side", "left")
	var z: float = d.get("z", 0.0)
	match side:
		"left":
			return Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-width / 2, 0, z))
		"right":
			return Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(width / 2, 0, z))
		"back":
			return Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0))
		_:
			return Transform3D(Basis.IDENTITY, Vector3(0, 0, -length))


func _build_doors() -> void:
	for d in doors:
		if d.get("style", "") == "opening":
			continue
		var dd: Dictionary = d.duplicate()
		dd["wall_mat"] = _wall_mat
		dd["wall_height"] = wall_height
		match dd.get("side", ""):
			"back":
				pass
			"end":
				if not dd.has("style") and not dd.has("double"):
					dd["double"] = true
		# ikona sali na tabliczce obok drzwi (tylko sale, które mają ikonę)
		var icon_path := "res://art/ui/room_icons/%s.png" % dd.get("target", "")
		if not dd.has("style") and not dd.has("face") and ResourceLoader.exists(icon_path):
			dd["icon"] = icon_path
		if not dd.has("style") and dd.get("target", "") == "entrance":
			dd["style"] = "grand"           # wielkie drzwi do holu, jak na tle holu
			dd["width"] = dd.get("width", 3.6)
		var door := Door3D.new()
		door.transform = _door_transform(dd)
		add_child(door)
		door.build(dd, NAME_FONT)
		door.walked_in.connect(_on_walked_in.bind(door))


func _has_door(side: String) -> bool:
	for d in doors:
		if d.get("side", "") == side:
			return true
	return false


func _door_near(z: float, side: float) -> bool:
	for d in doors:
		var s: String = d.get("side", "")
		if (s == "left" and side < 0) or (s == "right" and side > 0):
			var dw: float = d.get("width", 3.6 if d.get("target", "") == "entrance" else (2.6 if d.get("style", "") == "passage" else (2.3 if d.get("double", false) else 1.5)))
			if absf(float(d.get("z", 0.0)) - z) < dw / 2.0 + 1.2:
				return true
	for d in decorations:                     # dekoracje też zajmują miejsce przy ścianie
		var s: String = d.get("side", "")
		if (s == "left" and side < 0) or (s == "right" and side > 0):
			var half: float = CorridorProps.HALF_WIDTH.get(d.get("type", ""), 0.6)
			if absf(float(d.get("z", 0.0)) - z) < half + 0.45:
				return true
	return false


## Fontanny, gabloty z trofeami itp. (CorridorProps) przy ścianach.
func _build_decorations() -> void:
	for d in decorations:
		var node := CorridorProps.make(d.get("type", ""))
		var xf := _door_transform(d)
		node.transform = xf.translated_local(Vector3(0, 0, 0.08))   # przed boazerią
		add_child(node)


## Szafki-trumny (LockerMesh) ciasno między kolumnami, frontem do środka,
## lekko odchylone do tyłu i oparte o ścianę.
func _build_lockers() -> void:
	if not lockers:
		return
	var colors := [Color(0.96, 0.6, 0.95), Color(0.58, 0.49, 0.93), Color(0.82, 0.56, 0.97)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var n := 0
	var z := -pillar_every / 2.0
	while z > -length + 0.5:
		var z_next := z - pillar_every
		var span_start := z - 0.6
		var span_end := z_next + 0.6
		var count := int(floor((span_start - span_end) / locker_width))
		for side in [-1.0, 1.0]:
			for k in count:
				var lz := span_start - (k + 0.5) * ((span_start - span_end) / count)
				if lz < -length + 0.5 or _door_near(lz, side):
					continue
				var mi := MeshInstance3D.new()
				mi.mesh = LockerMesh.get_mesh(colors[n % colors.size()])
				var yaw: float = -side * PI / 2 + side * rng.randf_range(0.04, 0.12)
				var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.05)
				mi.transform = Transform3D(basis, Vector3(side * (width / 2 - 0.58), 0, lz))
				add_child(mi)
				if rng.randf() < 0.2:                   # czasem stosik książek na szafce
					mi.add_child(LockerMesh.books(rng))
				var body := StaticBody3D.new()
				var cs := CollisionShape3D.new()
				var sh := BoxShape3D.new()
				sh.size = Vector3(0.8, LockerMesh.HEIGHT, LockerMesh.DEPTH)
				cs.shape = sh
				cs.position = Vector3(0, LockerMesh.HEIGHT / 2, -LockerMesh.DEPTH / 2)
				body.add_child(cs)
				body.transform = mi.transform
				add_child(body)
				_wall_used[side].append([lz - locker_width / 2.0, lz + locker_width / 2.0])
				n += 1
		z = z_next


## Ławki: na każdym wolnym kawałku ściany między kolumnami (bez szafek, drzwi i dekoracji),
## jeśli ma co najmniej BENCH_MIN m.
const BENCH_MIN := 1.0
const BENCH_MAX := 3.0

func _build_benches() -> void:
	if not benches:
		return
	for side in [-1.0, 1.0]:
		var used: Array = _wall_used[side].duplicate()
		for d in doors:
			if not _on_side(d, side):
				continue
			var dw: float = d.get("width", 3.6 if d.get("target", "") == "entrance" else (2.6 if d.get("style", "") == "passage" else (2.3 if d.get("double", false) else 1.5)))
			# przy drzwiach sal nic (tak jak szafki), przy otwartym przejściu tylko jego brzeg
			var extra := 0.12 if d.get("style", "") == "opening" else 1.2
			var dz := float(d.get("z", 0.0))
			used.append([dz - dw / 2.0 - extra, dz + dw / 2.0 + extra])
		for d in decorations:
			if _on_side(d, side):
				var half: float = CorridorProps.HALF_WIDTH.get(d.get("type", ""), 0.6)
				var dz2 := float(d.get("z", 0.0))
				used.append([dz2 - half - 0.3, dz2 + half + 0.3])
		# przęsła między kolumnami + kawałek ściany przed pierwszą kolumną (od początku korytarza)
		var spans := []
		spans.append([-pillar_every / 2.0 + 0.6, -0.35])
		var z := -pillar_every / 2.0
		while z > -length + 0.5:
			spans.append([maxf(z - pillar_every + 0.6, -length + (0.35 if not open_end else 0.6)), z - 0.6])
			z -= pillar_every
		for sp in spans:
			var lo: float = sp[0]
			var hi: float = sp[1]
			for gap in _free_gaps(lo, hi, used):
				var glen: float = gap[1] - gap[0]
				if glen >= BENCH_MIN:
					_bench(side, (gap[0] + gap[1]) / 2.0, minf(glen - 0.2, BENCH_MAX))


func _free_gaps(lo: float, hi: float, used: Array) -> Array:
	var cuts := used.filter(func(u): return u[1] > lo and u[0] < hi)
	cuts.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	var cur := lo
	for u in cuts:
		if u[0] > cur:
			out.append([cur, minf(u[0], hi)])
		cur = maxf(cur, u[1])
	if cur < hi:
		out.append([cur, hi])
	return out


## Drewniana ławka z wysokim oparciem i fioletową poduszką, oparciem do ściany.
func _bench(side: float, z: float, ln: float) -> void:
	var b := Node3D.new()
	b.name = "Bench"
	b.set_meta("bench", true)
	b.transform = Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(side * (width / 2.0 - 0.12), 0, z))
	add_child(b)
	var wood := _mat(TEX_WOOD, Color(0.8, 0.6, 0.5), 1.2, 0.65)
	var dark := _mat(TEX_WOOD, Color(0.5, 0.34, 0.27), 1.2, 0.7)
	var velvet := StandardMaterial3D.new()
	velvet.albedo_color = Color(0.56, 0.2, 0.62)
	velvet.roughness = 0.95
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.85, 0.65, 0.3)
	gold.metallic = 0.8
	gold.roughness = 0.35
	var part := func(size: Vector3, pos: Vector3, m: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = m
		mi.position = pos
		b.add_child(mi)
	part.call(Vector3(ln, 0.08, 0.52), Vector3(0, 0.44, 0.34), wood)            # siedzisko
	part.call(Vector3(ln - 0.14, 0.08, 0.46), Vector3(0, 0.52, 0.36), velvet)   # poduszka
	part.call(Vector3(ln - 0.1, 0.1, 0.06), Vector3(0, 0.32, 0.58), dark)       # listwa z przodu
	part.call(Vector3(ln, 0.68, 0.06), Vector3(0, 0.86, 0.08), dark)             # oparcie
	var slats := maxi(2, int(ln / 0.3))
	for k in slats:                                                              # pionowe szczebliny
		var x := -ln / 2.0 + (k + 0.5) * ln / slats
		part.call(Vector3(0.07, 0.56, 0.05), Vector3(x, 0.86, 0.12), wood)
	part.call(Vector3(ln + 0.1, 0.08, 0.14), Vector3(0, 1.22, 0.08), wood)      # górna listwa
	for sx in [-1.0, 1.0]:
		var ex: float = sx * (ln / 2.0 + 0.03)
		part.call(Vector3(0.1, 0.44, 0.5), Vector3(ex, 0.22, 0.34), dark)        # boki (nogi)
		part.call(Vector3(0.1, 1.3, 0.12), Vector3(ex, 0.65, 0.08), wood)       # słupki oparcia
		part.call(Vector3(0.1, 0.3, 0.08), Vector3(ex, 0.64, 0.55), wood)        # podpórka podłokietnika
		part.call(Vector3(0.14, 0.06, 0.58), Vector3(ex, 0.8, 0.32), wood)       # podłokietnik
		var ball := MeshInstance3D.new()                                         # złote gałki
		var sm := SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.14
		ball.mesh = sm
		ball.material_override = gold
		ball.position = Vector3(ex, 1.35, 0.08)
		b.add_child(ball)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(ln + 0.2, 1.0, 0.65)
	cs.shape = sh
	cs.position = Vector3(0, 0.5, 0.32)
	body.add_child(cs)
	b.add_child(body)


## Boazeria z gotyckimi płycinami wzdłuż ścian i obrazy w złotych ramach.
func _end_door(side: String) -> Dictionary:
	for d in doors:
		if d.get("side", "") == side:
			return d
	return {}


func _build_wainscot_and_paintings() -> void:
	var wain := StandardMaterial3D.new()
	wain.albedo_texture = TEX_WAINSCOT
	wain.roughness = 0.7
	var rail := StandardMaterial3D.new()
	rail.albedo_color = Color(0.3, 0.08, 0.1)
	rail.roughness = 0.5
	var n := int(ceil(length / pillar_every))
	for k in n:
		var seg := minf(pillar_every, length - k * pillar_every)
		var zc := -k * pillar_every - seg / 2.0
		for side in [-1.0, 1.0]:
			for p in _wall_pieces(zc + seg / 2.0, zc - seg / 2.0, side, 0.8):
				var piece: float = p[0] - p[1]
				var pc: float = (p[0] + p[1]) / 2.0
				var q := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(piece, 1.15)
				q.mesh = qm
				var m: StandardMaterial3D = wain.duplicate()
				m.uv1_scale = Vector3(maxf(1.0, roundf(piece / 0.575)) / 4.0, 1, 1)   # całe łuki (4 na kafel) - bez uciętych
				q.material_override = m
				q.position = Vector3(side * (width / 2 - 0.01), 0.575, pc)
				q.rotation.y = -side * PI / 2
				add_child(q)
				_box(Vector3(0.1, 0.07, piece), Vector3(side * (width / 2 - 0.05), 1.18, pc), rail, false)
	# boazeria na pustej ścianie końcowej (róg, w którym korytarz skręca)
	# (przy drzwiach na ścianie końcowej - tylko po obu stronach drzwi)
	for e in [["back", 0.0, open_back], ["end", -length, open_end]]:
		if e[2]:
			continue
		var face := 1.0 if e[0] == "end" else -1.0         # kierunek do środka korytarza (+z dla końca)
		var spans := [[-width / 2.0, width / 2.0]]
		var ed := _end_door(e[0])
		if not ed.is_empty():
			var free: float = ed.get("width", 1.3) / 2.0 + 0.3     # skrzydło + rama drzwi
			if ed.get("style", "") != "plain":
				continue                                          # duże drzwi zajmują całą ścianę
			spans = [[-width / 2.0, -free], [free, width / 2.0]]
		for sp in spans:
			var w0: float = sp[0]
			var w1: float = sp[1]
			var pw := w1 - w0
			var cx := (w0 + w1) / 2.0
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(pw, 1.15)
			q.mesh = qm
			var m: StandardMaterial3D = wain.duplicate()
			m.uv1_scale = Vector3(maxf(1.0, roundf(pw / 0.575)) / 4.0, 1, 1)
			q.material_override = m
			q.position = Vector3(cx, 0.575, float(e[1]) + face * 0.01)
			q.rotation.y = 0.0 if face > 0 else PI
			add_child(q)
			_box(Vector3(pw, 0.07, 0.1), Vector3(cx, 1.18, float(e[1]) + face * 0.05), rail, false)
	# obrazy: w co drugim przęśle, naprzemiennie po stronach (nie nad drzwiami)
	var z := -pillar_every
	var idx := 0
	while z > -length + 1.0:
		var side := -1.0 if idx % 2 == 0 else 1.0
		if not _door_near(z, side):
			var pic: Array = PAINTINGS[idx % PAINTINGS.size()]
			_painting(pic[0], pic[1], side, z)
		z -= pillar_every
		idx += 1


# ---------- przytulny wystrój (akademik) ----------

## Pochodnia w katakumbach: żelazny uchwyt w ścianie, drewniany trzonek, fioletowy płomień
## i fioletowe światło (jak pochodnie na art/rooms/catacombs.png). side: -1 lewa ściana, 1 prawa.
func _torch(at: Vector3, side: float) -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.12, 0.1, 0.14)
	iron.metallic = 0.6
	iron.roughness = 0.5
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.28, 0.17, 0.12)
	wood.roughness = 0.9
	var inward := -side
	_box(Vector3(0.06, 0.34, 0.22), at + Vector3(side * 0.02, -0.12, 0), iron, false)          # płytka na ścianie
	_box(Vector3(0.3, 0.05, 0.05), at + Vector3(inward * 0.14, -0.2, 0), iron, false)          # ramię
	var stick := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.03
	cm.height = 0.55
	stick.mesh = cm
	stick.material_override = wood
	stick.position = at + Vector3(inward * 0.28, 0.0, 0)
	stick.rotation.z = side * 0.25
	add_child(stick)
	var cup := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.11
	cc.bottom_radius = 0.06
	cc.height = 0.12
	cup.mesh = cc
	cup.material_override = iron
	cup.position = at + Vector3(inward * 0.34, 0.27, 0)
	add_child(cup)
	var flame := Sprite3D.new()
	flame.texture = _crypt_flame_tex()
	flame.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	flame.shaded = false
	flame.pixel_size = 0.0022
	flame.modulate = Color(1, 1, 1, 0.95)
	flame.centered = true
	flame.offset = Vector2(0, 110)
	flame.position = at + Vector3(inward * 0.34, 0.3, 0)
	add_child(flame)
	var light := OmniLight3D.new()
	light.position = at + Vector3(inward * 0.6, 0.6, 0)
	light.light_color = Color(0.78, 0.4, 1.0)
	light.light_energy = 2.4
	light.omni_range = 9.0
	add_child(light)
	_torches.append([light, flame, randf() * TAU])


static var _flame_cache: Texture2D

## Fioletowy płomień: miękka kropla, biały środek, różowo-fioletowe brzegi.
func _crypt_flame_tex() -> Texture2D:
	if _flame_cache:
		return _flame_cache
	var w := 128
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := (x - w / 2.0) / (w / 2.0)
			var v := float(y) / h                       # 0 = czubek, 1 = podstawa
			var wid := pow(v, 0.7) * (1.0 - pow(v, 6.0) * 0.6)
			var d := absf(u) / maxf(wid, 0.001)
			var k := clampf(1.0 - d, 0.0, 1.0) * clampf(v * 4.0, 0.0, 1.0)
			if k <= 0.0:
				continue
			var core := pow(k, 2.5)
			var col := Color(0.62, 0.25, 1.0).lerp(Color(1.0, 0.55, 1.0), k).lerp(Color(1, 0.95, 1), core)
			img.set_pixel(x, y, Color(col, pow(k, 0.8)))
	_flame_cache = ImageTexture.create_from_image(img)
	return _flame_cache


## Katakumby: pajęczyny w górnych rogach przęseł i gruz przy ścianach.
func _build_crypt_details() -> void:
	var web := StandardMaterial3D.new()
	web.albedo_texture = TEX_WEB
	web.albedo_color = Color(0.85, 0.8, 0.95, 0.6)
	web.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	web.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	web.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rubble := StandardMaterial3D.new()
	rubble.albedo_texture = TEX_WALL_GREY
	rubble.albedo_color = Color(0.7, 0.6, 0.85)
	rubble.uv1_triplanar = true
	rubble.roughness = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var z := -pillar_every
	var k := 0
	while z > -length + 1.0:
		for side in [-1.0, 1.0]:
			if _in_opening(z, side, 0.5) or _door_near(z, side):
				continue
			if (k + int(side > 0)) % 2 == 0:            # pajęczyna w rogu przy kolumnie
				var q := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(1.3, 1.3)
				q.mesh = qm
				q.material_override = web
				# róg pajęczyny przy kolumnie, pod sklepieniem; po prawej stronie odbita
				q.position = Vector3(side * (width / 2.0 - 0.02), wall_height - 0.7, z - 0.35 - 0.65)
				q.rotation.y = -side * PI / 2.0
				q.scale = Vector3(-1.0 if side > 0 else 1.0, 1.0, 1.0)
				add_child(q)
			if rng.randf() < 0.55:                          # kilka kamieni przy ścianie
				var zc := z + rng.randf_range(-1.5, 1.5)
				for r in rng.randi_range(2, 4):
					var sz := rng.randf_range(0.12, 0.3)
					var mi := _box(Vector3(sz, sz * 0.7, sz * 1.2),
							Vector3(side * (width / 2.0 - 0.25 - rng.randf() * 0.35), sz * 0.35, zc + rng.randf_range(-0.4, 0.4)), rubble, false)
					mi.rotation = Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)
		z -= pillar_every
		k += 1
	_build_tablets()


## Kamienne tabliczki z zatartymi, nieczytelnymi wyrytymi rzędami na pustych kawałkach ścian
## (środek przęsła, na zmianę po obu stronach, nie przy drzwiach i otworach).
func _build_tablets() -> void:
	var slab := StandardMaterial3D.new()
	slab.albedo_texture = TEX_CEIL_GREY
	slab.albedo_color = Color(1.9, 1.7, 2.2)
	slab.uv1_triplanar = true
	slab.uv1_scale = Vector3.ONE * 1.6
	slab.roughness = 1.0
	var inset := StandardMaterial3D.new()
	inset.albedo_texture = TEX_CEIL_GREY
	inset.albedo_color = Color(1.5, 1.34, 1.75)
	inset.uv1_triplanar = true
	inset.uv1_scale = Vector3.ONE * 1.6
	inset.roughness = 1.0
	var groove := StandardMaterial3D.new()            # wyryte, zatarte litery
	groove.albedo_color = Color(0.1, 0.05, 0.14)
	groove.roughness = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var n := 0
	var k := 1
	while -k * pillar_every > -length + 1.0:
		var z := -k * pillar_every
		var side := -1.0 if k % 2 == 1 else 1.0
		for s2 in [side, -side]:
			if _in_opening(z, s2, 0.8) or _door_near(z, s2):
				continue
			if s2 != side and k % 3 != 0:
				continue                                    # co trzecie przęsło tabliczki po obu stronach
			var x: float = s2 * (width / 2.0)
			var inward: float = -s2
			var tilt := 0.03 * (1.0 if n % 2 == 0 else -1.0)
			var holder := Node3D.new()
			holder.position = Vector3(x + inward * 0.06, 1.65, z)
			holder.rotation = Vector3(0, -s2 * PI / 2.0, tilt)
			add_child(holder)
			# płyta z zaokrąglonym (ostrołukowym) czubkiem, wpuszczony środek
			var w := 1.5
			var h := 1.25
			var top := PackedVector2Array()
			top.append(Vector2(-w / 2, -h / 2))
			top.append(Vector2(w / 2, -h / 2))
			for q in 9:
				var a := float(q) / 8.0 * PI
				top.append(Vector2(cos(a) * w / 2, h / 2 - 0.15 + sin(a) * 0.32))
			var plate := CSGPolygon3D.new()
			plate.polygon = top
			plate.depth = 0.1
			plate.material = slab
			plate.position.z = 0.1
			holder.add_child(plate)
			var inner := PackedVector2Array()
			for p in top:
				inner.append(p * 0.84)
			var hole := CSGPolygon3D.new()
			hole.polygon = inner
			hole.depth = 0.02
			hole.material = inset
			hole.position.z = 0.115
			holder.add_child(hole)
			# rzędy wyrytych znaków: krótkie, nierówne kreski, część wytarta
			var lines := rng.randi_range(3, 5)
			for li in lines:
				var ly := 0.3 - li * 0.17
				var lw := rng.randf_range(0.5, 0.95) * (0.7 if li == 0 else 1.0)
				var gx := -lw / 2.0
				while gx < lw / 2.0:
					var gw := rng.randf_range(0.03, 0.1)
					if rng.randf() > 0.18:
						var g := MeshInstance3D.new()
						var gb := BoxMesh.new()
						gb.size = Vector3(gw, rng.randf_range(0.05, 0.08), 0.012)
						g.mesh = gb
						g.material_override = groove
						g.position = Vector3(gx + gw / 2.0, ly + rng.randf_range(-0.01, 0.01), 0.14)
						holder.add_child(g)
					gx += gw + rng.randf_range(0.015, 0.04)
			n += 1
		k += 1


func _build_cozy() -> void:
	# chodnik przez środek
	var runner := MeshInstance3D.new()
	var rq := PlaneMesh.new()
	rq.size = Vector2(2.4, length - 1.0)
	runner.mesh = rq
	var rm := StandardMaterial3D.new()
	rm.albedo_texture = TEX_RUNNER
	rm.uv1_scale = Vector3(1, (length - 1.0) / 2.4 / 2.0, 1)
	rm.roughness = 0.95
	runner.material_override = rm
	runner.position = Vector3(0, 0.008, -length / 2.0)
	add_child(runner)


func _painting(tex: Texture2D, size: Vector2, side: float, z: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(side * (width / 2 - 0.02), 3.5, z)
	root.rotation.y = -side * PI / 2
	add_child(root)
	var canvas := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	canvas.mesh = qm
	var cm := StandardMaterial3D.new()
	cm.albedo_texture = tex
	cm.roughness = 0.9
	cm.emission_enabled = true
	cm.emission_texture = tex
	cm.emission_energy_multiplier = 0.15
	canvas.material_override = cm
	canvas.position.z = 0.03
	root.add_child(canvas)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.9, 0.62, 0.2)
	gold.metallic = 0.85
	gold.roughness = 0.35
	var t := 0.13
	for spec in [[Vector3(size.x + 2 * t, t, 0.09), Vector3(0, size.y / 2 + t / 2, 0.05)],
			[Vector3(size.x + 2 * t, t, 0.09), Vector3(0, -size.y / 2 - t / 2, 0.05)],
			[Vector3(t, size.y, 0.09), Vector3(-size.x / 2 - t / 2, 0, 0.05)],
			[Vector3(t, size.y, 0.09), Vector3(size.x / 2 + t / 2, 0, 0.05)]]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = spec[0]
		bar.mesh = bm
		bar.material_override = gold
		bar.position = spec[1]
		root.add_child(bar)
	for cx in [-1.0, 1.0]:                       # ozdoby w narożnikach ramy
		for cy in [-1.0, 1.0]:
			var orn := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.11
			sm.height = 0.14
			orn.mesh = sm
			orn.material_override = gold
			orn.position = Vector3(cx * (size.x / 2 + t / 2), cy * (size.y / 2 + t / 2), 0.09)
			root.add_child(orn)


# ---------- zapis gry: gdzie stoi gracz ----------

## Pozycja gracza dla mapy (półprzezroczysta mapa w korytarzu): korytarz, w którym stoi,
## punkt w świecie (x, z) i kierunek patrzenia. Mapa parteru i 2F jest rysowana w tych
## samych współrzędnych (tools/map3d/bake_map3d.py).
func map_position() -> Dictionary:
	return _map_pos_in(self)


func _map_pos_in(c: Node3D) -> Dictionary:
	if _player == null or c == null:
		return {}
	var p := _player.global_position
	var f := -_player.global_transform.basis.z
	return {"room": c.get("room_id"), "world": Vector2(p.x, p.z), "dir": Vector2(f.x, f.z).normalized()}


func get_save_state() -> Dictionary:
	return {"pos": _player.global_position, "yaw": _player.rotation.y, "pitch": _head.rotation.x}


func apply_save_state(d: Dictionary) -> void:
	_player.global_position = d.get("pos", _player.global_position)
	_player.rotation.y = d.get("yaw", _player.rotation.y)
	_head.rotation.x = d.get("pitch", 0.0)


func _build_player() -> void:
	_player = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	_player.add_child(cs)
	_player.position = Vector3(0, 0, -1.8)
	add_child(_player)
	_place_at_previous_door()
	_head = Node3D.new()
	_head.position.y = eye_height
	_player.add_child(_head)
	_cam = Camera3D.new()
	_cam.fov = 70
	_head.add_child(_cam)
	_cam.make_current()


## Gracz staje przed drzwiami pokoju, z którego wyszedł, twarzą w głąb korytarza.
func _place_at_previous_door() -> void:
	var prev := Router.previous_room_id
	if prev == "":
		return
	for d in doors:
		if d.get("target", "") != prev:
			continue
		var xf := _door_transform(d)
		var pos := xf.origin + xf.basis.z * 1.8
		pos.x = clampf(pos.x, -width / 2 + 1.0, width / 2 - 1.0)
		pos.z = clampf(pos.z, -length + 1.2, -1.2)
		pos.y = 0.0
		_player.position = pos
		_player.rotation.y = 0.0 if pos.z > -length / 2.0 else PI
		return


func _build_ui() -> void:
	_build_talk_cam()
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_reticle = TextureRect.new()
	_reticle.texture = RETICLE
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle.size = RETICLE.get_size()
	_reticle.position = Vector2(960, 540) - _reticle.size / 2
	layer.add_child(_reticle)
