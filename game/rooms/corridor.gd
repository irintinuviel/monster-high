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
## szafki-trumny między kolumnami
@export var lockers := true
## wystrój akademika: szary kamień, ciepłe światło i chodnik przez środek
@export var cozy := false

@export_group("Gracz")
@export var walk_speed := 4.0
@export var run_speed := 7.0
@export var mouse_sensitivity := 0.0022
@export var pad_look_speed := 2.6     ## rad/s przy pełnym wychyleniu prawej gałki
@export var eye_height := 1.6
@export var reach := 7.0

var _player: CharacterBody3D
var _head: Node3D
var _cam: Camera3D
var _reticle: TextureRect
var _hint: Label
var _aimed: Node3D
var _released := false   # gracz uwolnił kursor klawiszem Esc
var _busy := false
var _bob := 0.0
var _skip_motion := 0


func _ready() -> void:
	_snap_to_bays()
	if segment_mode:
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		_build_geometry()
		return
	Hud.set_room_name(display_name)
	Router.play_room_music(music)
	_build_environment()
	CorridorProps.water_materials.clear()
	_build_geometry()
	_build_player()
	_build_ui()


func _build_geometry() -> void:
	_build_shell()
	_build_pillars_and_lights()
	_build_wainscot_and_paintings()
	_build_doors()
	_build_decorations()
	_build_lockers()
	if cozy:
		_build_cozy()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# ---------- sterowanie ----------

func _can_move() -> bool:
	return Flow.can_interact() and not _busy


func _process(delta: float) -> void:
	for m in CorridorProps.water_materials:            # woda w fontannach powoli faluje
		m.uv1_offset += Vector3(delta * 0.04, delta * 0.025, 0)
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
		elif _aimed:
			_shoot(_aimed)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not Pad.active:
		_released = true
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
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
	_cam.position.y = sin(_bob) * 0.035 * clampf(flat / walk_speed, 0, 1)


## Drzwi na środku ekranu (promień z kamery), albo null.
func ray_door() -> Door3D:
	var from := _cam.global_position
	var to := from - _cam.global_transform.basis.z * reach
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [_player.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r and r.collider is Node and (r.collider as Node).has_meta("door3d"):
		return r.collider.get_meta("door3d")
	return null

func _update_aim() -> void:
	var hit: Node3D = null
	if _can_move() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		hit = ray_door()
	if hit == _aimed:
		return
	if _aimed:
		_set_door_glow(_aimed, false)
	_aimed = hit
	if _aimed:
		_set_door_glow(_aimed, true)
	_reticle.texture = RETICLE_LOCK if _aimed else RETICLE


func _set_door_glow(door: Door3D, on: bool) -> void:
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
	if target != "" and Router.room_exists(target):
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
		Router.go_to(target)
	else:
		Sfx.play("door_locked")
		await door.rattle()
		_busy = false
		if locked_timeline != "":
			Flow.play(locked_timeline)

# ---------- budowa korytarza ----------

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
	env.ambient_light_energy = 0.6 if cozy else 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.26, 0.19, 0.22) if cozy else Color(0.25, 0.16, 0.38)
	env.fog_density = 0.018 if cozy else 0.025
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# chłodne światło z góry, jakby z wysokich okien
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 20, 0)
	sun.light_color = Color(0.7, 0.75, 1.0)
	sun.light_energy = 0.35
	add_child(sun)


## Posadzka, ściany z dużych bloków i ostrołukowe sklepienie. Wszystko w odcinkach
## długości jednego przęsła: renderer Compatibility oświetla obiekt najwyżej
## kilkoma lampami, więc długie ściany w jednym kawałku traciłyby światło.
func _build_shell() -> void:
	var w := width
	var floor_mat := _mat(floor_texture if floor_texture else TEX_FLOOR, Color.WHITE, 0.5, 0.95 if floor_texture else 0.18)
	var wall := _mat(TEX_WALL_GREY if cozy else TEX_WALL, Color(0.95, 0.95, 0.97) if cozy else Color(1.0, 0.97, 1.05), 0.33)
	var vault := _mat(TEX_WALL_GREY if cozy else TEX_WALL, Color(0.6, 0.6, 0.62) if cozy else Color(0.6, 0.55, 0.7), 0.33)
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
		_box(Vector3(w + 2, height + 0.6, 0.4), Vector3(0, (height + 0.6) / 2, 0.2), wall)
	if not open_end:
		_box(Vector3(w + 2, height + 0.6, 0.4), Vector3(0, (height + 0.6) / 2, -length - 0.2), wall)


## Otwory w bocznych ścianach (tam dochodzi inny korytarz).
func _openings(side: float) -> Array:
	var out := []
	for d in doors:
		if d.get("style", "") == "opening" and _on_side(d, side):
			out.append(d)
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
		var hw := (float(d.get("width", width)) - shrink) / 2.0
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
	stone.albedo_texture = TEX_CEIL_GREY if cozy else TEX_CEIL
	stone.albedo_color = Color(1.35, 1.35, 1.38) if cozy else Color(1.7, 1.45, 2.5)
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.6
	stone.roughness = 0.7
	var bats := StandardMaterial3D.new()
	bats.albedo_texture = TEX_BATS
	bats.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color(1, 0.8, 0.45)
	flame.emission_enabled = true
	flame.emission = Color(1, 0.7, 0.35)
	flame.emission_energy_multiplier = 3.0
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.12, 0.1, 0.14)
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
			if (i + int(side > 0)) % 2 == 0:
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
				if not _in_opening(z, side, 0.35):
					_box(Vector3(0.12, 0.35, 0.12), Vector3(x, 2.8, z), iron, false)
					_box(Vector3(0.06, 0.14, 0.06), Vector3(x, 3.03, z), flame, false)
				var light := OmniLight3D.new()
				light.position = Vector3(x - side * 0.4, 3.1, z)
				light.light_color = Color(1.0, 0.72, 0.48)
				light.light_energy = 1.5
				light.omni_range = 8.0
				add_child(light)
		else:
			var up := OmniLight3D.new()
			up.position = Vector3(0, wall_height + 1.2, z)
			up.light_color = Color(1.0, 0.72, 0.5) if cozy else Color(0.55, 0.4, 1.0)
			up.light_energy = 1.2
			up.omni_range = 7.5
			add_child(up)
		z -= pillar_every
		i += 1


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
		match dd.get("side", ""):
			"back":
				if not dd.has("style") and dd.get("target", "") == "entrance":
					dd["style"] = "grand"   # wielkie drzwi do holu, jak na tle holu
			"end":
				if not dd.has("style") and not dd.has("double"):
					dd["double"] = true
		var door := Door3D.new()
		door.transform = _door_transform(dd)
		add_child(door)
		door.build(dd, NAME_FONT)


func _has_door(side: String) -> bool:
	for d in doors:
		if d.get("side", "") == side:
			return true
	return false


func _door_near(z: float, side: float) -> bool:
	for d in doors:
		var s: String = d.get("side", "")
		if (s == "left" and side < 0) or (s == "right" and side > 0):
			var dw: float = d.get("width", 2.6 if d.get("style", "") == "passage" else (2.3 if d.get("double", false) else 1.5))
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
				n += 1
		z = z_next


## Boazeria z gotyckimi płycinami wzdłuż ścian i obrazy w złotych ramach.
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
				m.uv1_scale = Vector3(piece / 2.3, 1, 1)
				q.material_override = m
				q.position = Vector3(side * (width / 2 - 0.01), 0.575, pc)
				q.rotation.y = -side * PI / 2
				add_child(q)
				_box(Vector3(0.1, 0.07, piece), Vector3(side * (width / 2 - 0.05), 1.18, pc), rail, false)
	# boazeria na pustej ścianie końcowej (róg, w którym korytarz skręca)
	for e in [["back", 0.0, open_back], ["end", -length, open_end]]:
		if e[2] or _has_door(e[0]):
			continue
		var face := 1.0 if e[0] == "end" else -1.0         # kierunek do środka korytarza (+z dla końca)
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(width, 1.15)
		q.mesh = qm
		var m: StandardMaterial3D = wain.duplicate()
		m.uv1_scale = Vector3(width / 2.3, 1, 1)
		q.material_override = m
		q.position = Vector3(0, 0.575, float(e[1]) + face * 0.01)
		q.rotation.y = 0.0 if face > 0 else PI
		add_child(q)
		_box(Vector3(width, 0.07, 0.1), Vector3(0, 1.18, float(e[1]) + face * 0.05), rail, false)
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
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_reticle = TextureRect.new()
	_reticle.texture = RETICLE
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle.size = RETICLE.get_size()
	_reticle.position = Vector2(960, 540) - _reticle.size / 2
	layer.add_child(_reticle)
	_hint = Label.new()
	_hint.text = "WASD - walk   Mouse - look   Click - interact   Esc - free the cursor"
	_hint.add_theme_font_size_override("font_size", 26)
	_hint.add_theme_color_override("font_outline_color", Color(0.1, 0.02, 0.1))
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.position = Vector2(560, 1000)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hint)
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(_hint, "modulate:a", 0.0, 1.0)
