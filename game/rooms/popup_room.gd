extends Node3D
## Pokój jak pop-up książka. Namalowane tło jest rzutowane z pozycji kamery na prostą
## bryłę 3D (podłoga, ściany, sufit), a przedmioty i postacie to płaskie wycinki stojące
## na swojej głębokości. Opis pokojów: game/data/popup_rooms.gd (klucz = room_id).
## Działa też z F6.
##
## Postacie: dzieci węzła "Characters" (Sprite2D ze skryptem npc.gd), ustawiane w edytorze
## jak w zwykłym pokoju; w grze zamieniają się w kartki.
##
## Kursor / lewa gałka: rozglądanie i celowanie, klik / A: interakcja, Esc / B: wyjście.
## Podmiana przedmiotu na dokładniejszy: nadpisz jego PNG w art/rooms_3d/<pokój>/ (README).
## Wycinki i tło: _backup_placeholdery/popup_demo_cut.py, popup_entrance_cut.py.

const ROOMS := preload("res://game/data/popup_rooms.gd").ROOMS
const SHOT_TEXTURE := preload("res://art/ui/crosshair_lock.png")
const EYE := 1.6               # wysokość oczu nad podłogą (m)
const ORBIT_Y := 0.1
const LOOK_DEPTH := 5.0        # wokół tej głębokości kamera krąży
const FOLD := 0.5              # czas składania ścian (s)
const POP := 0.3               # czas wstawania jednego przedmiotu (s)
const CAST_STEP := 0.06         # to samo dla postaci
const POP_STEP := 0.14         # odstęp między kolejnymi przedmiotami (s)

const CARD_SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float hover = 0.0;
uniform float outline = 1.0;        // przedmioty: obrys; postacie: rozjasnienie
uniform float flash = 0.0;
uniform vec3 tint = vec3(1.0);      // swiatlo pokoju na postaci
uniform float floor_shade = 0.0;
uniform vec3 haze_color = vec3(0.0);
uniform float haze = 0.0;
uniform vec3 origin;       // zawias kartki
uniform vec4 rect;         // polozenie i rozmiar wycinka w obrazie
uniform vec2 vp;
uniform float focal;
uniform vec4 glint = vec4(0.0);     // blysk na szkle: prostokat w uv kartki (0 = brak)
uniform float scan_d = -1.0;       // skanowanie: odległość czoła fali (m), < 0 = brak
uniform float scan_a = 0.0;
uniform float soft = 0.0;
uniform float fade = 1.0;          // przezroczystość (rozmowa: ktoś stoi przed mówiącym)          // rozmycie w px obrazu pokoju (rozmowa: wszystko poza mówiącym)
varying vec3 pos;
void vertex() {
	pos = VERTEX + origin;
}
void fragment() {
	// miejsce w obrazie liczone z pozycji, zeby ukosne kartki nie mialy zabkow
	vec2 uv = (vec2(vp.x + pos.x / -pos.z * focal, vp.y - pos.y / -pos.z * focal) - rect.xy) / rect.zw;
	vec4 c = texture(tex, uv);
	if (soft > 0.0) {
		vec2 o = soft / rect.zw;
		vec4 s = c;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7854;
			vec2 d = vec2(cos(a), sin(a)) * o;
			s += texture(tex, uv + d) + texture(tex, uv + d * 0.5);
		}
		c = s / 17.0;
	}
	float m = 0.0;
	if (hover > 0.0 && outline > 0.0) {
		vec2 px = 9.0 / vec2(textureSize(tex, 0));
		for (int i = 0; i < 12; i++) {
			float a = float(i) * 0.5236;
			m = max(m, textureLod(tex, uv + vec2(cos(a), sin(a)) * px, 0.0).a);
		}
	}
	float edge = clamp(m - c.a, 0.0, 1.0) * hover;
	vec3 col = c.rgb * tint * (1.0 - smoothstep(0.55, 1.0, uv.y) * floor_shade);
	col = mix(col, haze_color, haze);
	col *= 1.0 + 0.18 * hover + 1.0 * flash;
	if (glint.z > 0.0) {             // jak machine_glint.gdshader
		vec2 g = (uv - glint.xy) / glint.zw;
		vec2 p = g * 2.0 - 1.0;
		float t = mod(TIME, 5.5) / 5.5 * 3.2 - 1.0;
		float dist = abs(g.x * 0.8 + g.y * 0.6 - t);
		float band = smoothstep(0.10, 0.0, dist) + smoothstep(0.35, 0.0, dist) * 0.25;
		col += vec3(1.0, 0.92, 1.0) * band * smoothstep(1.0, 0.82, dot(p, p)) * smoothstep(1.0, 0.9, g.y) * 0.3;
	}
	if (scan_d > 0.0) {              // czoło fali skanowania przechodzi też po przedmiotach
		float front = smoothstep(0.45, 0.0, abs(scan_d + pos.z));
		col += mix(vec3(1.0, 0.18, 0.6), vec3(1.0, 0.85, 0.95), front) * front * 0.7 * scan_a;
	}
	ALBEDO = mix(col, vec3(1.0, 0.03, 0.26), edge);
	ALPHA = max(c.a, edge) * fade;
}"""

## cień sylwetki na podłodze
const SHADOW_SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float opacity = 0.5;
void fragment() {
	float a = 0.0;
	for (int i = -2; i <= 2; i++) {
		for (int j = -2; j <= 2; j++) {
			a += textureLod(tex, UV + vec2(float(i), float(j)) * 0.006, 2.0).a;
		}
	}
	ALBEDO = vec3(0.004, 0.001, 0.01);
	ALPHA = a / 25.0 * opacity * smoothstep(0.15, 1.0, UV.y);
}"""

const SHELL_SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float fold = 1.0;
uniform vec2 vp;
uniform vec2 img;
uniform float focal;
uniform float eye;
uniform float scan_d = -1.0;       // skanowanie: odległość czoła fali (m), < 0 = brak
uniform float scan_a = 0.0;
varying vec3 pos;
void vertex() {
	pos = VERTEX;   // punkt w zlozonym pokoju, z niego liczone jest miejsce w obrazie
	float t = clamp(fold * 1.6 - UV.x * 0.6, 0.0, 1.0);
	float s = t - 1.0;
	t = 1.0 + 2.2 * s * s * s + 1.2 * s * s;
	if (VERTEX.y > -eye + 0.002) {   // podloga lezy, reszta wysuwa sie spod niej
		VERTEX.y = mix(-eye - 0.8, VERTEX.y, max(t, 0.0));
	}
}
void fragment() {
	vec2 p = vec2(vp.x + pos.x / -pos.z * focal, vp.y - pos.y / -pos.z * focal) / img;
	vec3 col = textureGrad(tex, 1.0 - abs(1.0 - abs(p)), dFdx(p), dFdy(p)).rgb;
	if (scan_d > 0.0) {
		// fala skanowania idzie w głąb pokoju: jasne czoło, za nim różowa siatka po ścianach,
		// podłodze i suficie
		float d = -pos.z;
		float behind = scan_d - d;
		float front = smoothstep(0.45, 0.0, abs(behind)) ;
		float trail = behind > 0.0 ? exp(-behind * 0.35) : 0.0;
		vec3 g = abs(fract(pos + 0.5) - 0.5) / max(fwidth(pos), vec3(1e-4));
		float grid = 1.0 - clamp(min(min(g.x, g.y), g.z) - 0.5, 0.0, 1.0);
		vec3 pink = vec3(1.0, 0.18, 0.6);
		col = mix(col, col * 0.75 + pink * 0.25, trail * 0.6 * scan_a);
		col += pink * grid * trail * 0.55 * scan_a;
		col += mix(pink, vec3(1.0, 0.85, 0.95), front) * front * 0.9 * scan_a;
	}
	ALBEDO = col;
}"""


class Card:
	var root: Node3D
	var mat: ShaderMaterial
	var img: Image
	var ghost := false        # całkiem przezroczysty wycinek: klikalny w całym prostokącie
	var tris := PackedVector3Array()   # trójkąty kartki względem zawiasu
	var at: Vector2                    # położenie wycinka w obrazie (px)
	var px: Vector2
	var label := ""
	var kind := "floor"
	var id := ""
	var timeline := ""
	var timeline_repeat := ""
	var action := ""                 # np. "present_machine" (zamiast osi czasu)
	var target := ""
	var show_if := ""
	var decor := false               # sama dekoracja: bez nazwy i klikania
	var still := false               # po kliknięciu tylko błysk, bez kołysania
	var front := false               # zawsze nad innymi kartkami (np. listwa nachodząca na ławki)
	var bg := false                  # pojawia się razem z tłem (np. barierki schodów), nie wstaje
	var group := ""                  # kartki z tą samą grupą wstają jednocześnie
	var passthru := false            # kliknięcia przechodzą na kartkę pod spodem (np. garnki na wyspie)
	var knock := false               # drobiazg do strącenia (jak w DRV3): bez skanera i nazwy, daje monety
	var fixed := false               # stoi w pokoju od początku: bez animacji pojawiania się
	var knocking := false
	var locked_if := ""          # warunek, przy którym drzwi są zamknięte (gra wtedy timeline)
	var repeat_label := ""
	var npc: RoomNpc                   # postać (null = przedmiot)
	var depth := 0.0
	var shadows: Array[Node3D] = []


@export var room_id := ""
@export var display_name := ""
@export var music: AudioStream
## dokąd prowadzi Esc / B; puste = drzwi, którymi się przyszło, albo pierwsze drzwi
@export var exit_room := ""
## oś czasu przy pierwszym wejściu (tylko w swobodnym zwiedzaniu)
@export var first_visit_timeline := ""

static var _visited := {}

const STORY_CAST := preload("res://game/data/story_cast.gd")
var _dir := ""
var _pos := {}
var _img := Vector2.ONE
var _vp := Vector2.ZERO            # punkt zbiegu perspektywy
var _f := 1.0                      # ogniskowa
var _ceiling := 2.5
var _view := 0.8
var _orbit := 0.3
var _orbit_right := -1.0           # osobny zasięg w prawo (gdy < 0: jak _orbit)
var _look_down := 1.0               # jak daleko (0..1) widok może zjechać w dół
var _look_left := 1.0               # jak daleko (0..1) widok może się wychylić w lewo
var _walls := []
var _items := []
var _sizes := {}
var _pop_step := POP_STEP
var _order: Array[Card] = []       # kolejność wstawania
var _cam: Camera3D
var _shell: ShaderMaterial
var _cards: Array[Card] = []
var _hover: Card
var _look := Vector2.ZERO
var _busy := false

# ---------- kamera rozmowy (jak w DRV3) ----------
# Gdy w pokoju mówi postać, która tu stoi: widok przybliża się na nią (od kolan w górę),
# reszta pokoju się rozmywa, a ona sama zmienia minę na miejscu (bez portretu Dialogic).
# Przy zmianie mówiącego kamera przeskakuje na nową osobę (cięcie, jak w DRV3).
const TALK_ZOOM := 0.42            # jaka część zwykłego kadru zostaje (mniej = bliżej)
## Mali mówiący: w rozmowie cała postać z nogami nad okienkiem dialogu, nie od pasa w górę.
const TALK_FULL_BODY := ["Monstromi"]
const TALK_BLUR := 0.0             # rozmycie całego ekranu (wyłączone: mówiący stoi w pokoju)
const TALK_SOFT := 2.5             # rozmycie wszystkiego poza mówiącym, w px obrazu pokoju
const WIDE_BLUR := preload("res://game/rooms/wide_blur.gdshader")
var _zoom := 1.0
var _talk := false                 # trwa rozmowa z postacią z tego pokoju
var _talk_look := Vector2.ZERO
var _talk_hidden: Card             # (już nieużywane: mówiący zostaje w pokoju)
var _talk_card: Card               # do kogo teraz celuje kamera rozmowy
var _soft_on := false
var _ask := 1.0                  # 0 = na ekranie pytanie z wyborem (bez rozmycia)
var _empty := 0.0                  # 1 = postacie w pokoju schowane (na ekranie portret Frankie)
var _empty_on := false
var _talk_zoom := TALK_ZOOM        # przybliżenie dobrane do wzrostu mówiącego
var _blur_mat: ShaderMaterial
var _blur_rect: ColorRect


func _ready() -> void:
	Hud.set_room_name(display_name)
	Router.play_room_music(music, true)     # pokoje grają to samo co korytarze (ten sam utwór gra dalej)
	_load_data()
	_build_shell()
	for it in _items:
		_add_item(it)
	_add_characters()
	_sort_cards()
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.make_current()
	_update_camera(Vector2.ZERO)
	if Flow.mode == Flow.Mode.MENU:        # scena uruchomiona wprost z edytora (F6)
		Flow.mode = Flow.Mode.DIALOG
		Flow._on_timeline_ended()
	_refresh()
	Dialogic.VAR.variable_changed.connect(_on_variable_changed)
	_build_talk_blur()
	Dialogic.event_handled.connect(_on_dialog_event)
	Dialogic.timeline_started.connect(func(): _preset_poses.call_deferred())
	Dialogic.timeline_ended.connect(_end_talk)
	await _assemble()
	if first_visit_timeline != "" and not _visited.has(room_id) and Flow.mode == Flow.Mode.FREE:
		_visited[room_id] = true
		Flow.play(first_visit_timeline)


func _load_data() -> void:
	var d: Dictionary = ROOMS[room_id]
	_dir = d.dir
	_pos = d.pos
	_vp = d.vp
	_f = d.f
	_ceiling = d.ceiling
	_view = d.view
	_orbit = d.orbit
	_look_down = d.get("look_down", 1.0)
	_look_left = d.get("look_left", 1.0)
	_orbit_right = d.get("orbit_right", -1.0)
	_walls = d.walls
	_items = d.items
	_sizes = d.get("size", {})
	_pop_step = d.get("pop_step", POP_STEP)
	_img = d.get("img", (load(_dir + "background.png") as Texture2D).get_size())
	if exit_room == "":
		var targets := []
		for it in _items:
			if it.get("target", "") != "":
				targets.append(it.target)
		if targets.has(Router.previous_room_id):
			exit_room = Router.previous_room_id
		elif not targets.is_empty():
			exit_room = targets[0]


func _on_variable_changed(_info: Dictionary) -> void:
	_refresh()


## Pokazuje i chowa przedmioty zależnie od zmiennych fabularnych (show_if).
func _refresh() -> void:
	for c in _cards:
		c.root.visible = (GameState.cast_visible(c.show_if) if c.npc else GameState.check(c.show_if)) and c != _talk_hidden
		for sh in c.shadows:
			sh.visible = c.root.visible
	# osoba, na którą patrzyła kamera rozmowy, zniknęła z pokoju (odeszła): kamera wraca do pełnego widoku
	if _talk and _talk_card and not _talk_card.root.visible and _talk_card != _talk_hidden:
		_end_talk(true)


# ---------- budowa ----------

## Punkt 3D, który w obrazie leży w pikselu px, na głębokości z.
func _point(px: Vector2, z: float) -> Vector3:
	return Vector3((px.x - _vp.x) / _f * z, (_vp.y - px.y) / _f * z, -z)


func _floor_depth(y: float) -> float:
	return EYE * _f / maxf(y - _vp.y, 1.0)


func _wall_depth(x: float) -> float:
	var i := 0
	while i < _walls.size() - 2 and x > _walls[i + 1][0]:
		i += 1
	# na płaskiej ścianie liniowo zmienia się odwrotność głębokości
	var t := (x - float(_walls[i][0])) / float(_walls[i + 1][0] - _walls[i][0])
	return 1.0 / lerpf(1.0 / float(_walls[i][1]), 1.0 / float(_walls[i + 1][1]), t)


## Bryła pokoju: gęsta siatka, w każdym punkcie najbliższa z powierzchni ściana/podłoga/sufit.
func _build_shell() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.015, 0.05)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var nx := 240
	var ny := 140
	var m := _img * 0.12                    # zapas poza obrazem (tło odbite lustrzanie)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny + 1:
		for i in nx + 1:
			var p := Vector2(lerpf(-m.x, _img.x + m.x, i / float(nx)), lerpf(-m.y, _img.y + m.y, j / float(ny)))
			var z := _wall_depth(p.x)
			if p.y > _vp.y:
				z = minf(z, _floor_depth(p.y))
			else:
				z = minf(z, _ceiling * _f / maxf(_vp.y - p.y, 1.0))
			st.set_uv(Vector2(i / float(nx), j / float(ny)))
			st.add_vertex(_point(p, z))
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			for k in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.extra_cull_margin = 4.0
	_shell = ShaderMaterial.new()
	_shell.shader = Shader.new()
	_shell.shader.code = SHELL_SHADER
	_shell.set_shader_parameter("tex", load(_dir + "background.png"))
	_shell.set_shader_parameter("vp", _vp)
	_shell.set_shader_parameter("img", _img)
	_shell.set_shader_parameter("focal", _f)
	_shell.set_shader_parameter("eye", EYE)
	mi.material_override = _shell
	add_child(mi)


func _add_item(it: Dictionary) -> void:
	var tex: Texture2D = load(_dir + it.file + ".png")
	var at: Vector2 = _pos[it.file]
	var px := tex.get_size()
	if _sizes.has(it.file):                 # podmieniony obrazek: wpasuj w miejsce oryginału
		var box: Vector2 = _sizes[it.file]
		px *= minf(box.x / px.x, box.y / px.y)
		at += (box - px) * _hinge(it.kind)
	var c := _add_card(tex, at, px, it.depth, it.get("label", ""), it.kind, it.get("back", false), it.get("top", []), it.get("edge", []))
	c.decor = it.get("decor", false)
	c.still = it.get("still", false)
	c.front = it.get("front", false)
	c.bg = it.get("bg", false)
	c.passthru = it.get("pass", false)
	c.knock = it.get("knock", false)
	c.fixed = it.get("fixed", false)
	c.group = it.get("group", "")
	c.action = it.get("action", "")
	if it.get("hit_only", false):        # tylko obszar do kliknięcia: obrazek jest już na innym elemencie
		for ch in c.root.get_children():
			if ch is MeshInstance3D:
				(ch as MeshInstance3D).visible = false      # klik działa po trójkątach karty, nie po siatce
	if it.has("glint"):
		var g: Rect2 = it.glint
		var o := (g.position - at) / px
		c.mat.set_shader_parameter("glint", Vector4(o.x, o.y, g.size.x / px.x, g.size.y / px.y))
	c.id = it.get("id", it.file)
	c.timeline = it.get("timeline", "")
	c.timeline_repeat = it.get("timeline_repeat", "")
	c.target = it.get("target", "")
	c.show_if = it.get("show_if", "")
	c.locked_if = it.get("locked_if", "")
	if it.has("shadow"):
		_add_floor_shadow(c, it.shadow, it.get("shadow_alpha", 0.75))


static var _floor_shadow_tex: Texture2D

## Prostokąt z miękkimi brzegami (ciemny środek, zanika ku krawędziom).
static func _floor_shadow_texture() -> Texture2D:
	if _floor_shadow_tex:
		return _floor_shadow_tex
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := absf(x + 0.5 - n / 2.0) / (n / 2.0)
			var v := absf(y + 0.5 - n / 2.0) / (n / 2.0)
			var a := smoothstep(1.0, 0.45, u) * smoothstep(1.0, 0.45, v)
			img.set_pixel(x, y, Color(0.03, 0.01, 0.06, a))
	_floor_shadow_tex = ImageTexture.create_from_image(img)
	return _floor_shadow_tex


## Miękki cień na podłodze pod przedmiotem: 4 punkty podłogi w obrazie (px), np. pod nogami łóżka.
func _add_floor_shadow(c: Card, pts: Array, alpha: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in 4:
		var p := Vector2(pts[i][0], pts[i][1])
		st.set_uv(uvs[i])
		st.add_vertex(_point(p, _floor_depth(p.y)) + Vector3(0, 0.01, 0))
	for i in [0, 1, 2, 0, 2, 3]:
		st.add_index(i)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = _floor_shadow_texture()
	m.albedo_color = Color(1, 1, 1, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.render_priority = 1                   # nad podłogą (ściany/podłoga mają 0), pod przedmiotami
	mi.material_override = m
	add_child(mi)
	c.shadows.append(mi)


## Zawias kartki (ułamek jej rozmiaru): na dole, u wiszących z sufitu na górze,
## a u rzeczy na ścianie w środku.
func _hinge(kind: String) -> Vector2:
	match kind:
		"floor":
			return Vector2(0.5, 1.0)
		"hang":
			return Vector2(0.5, 0.0)
	return Vector2(0.5, 0.5)


## Postacie ze sceny (Characters/*, npc.gd) jako kartki. Ich pozycja i skala odpowiadają
## węzłowi Background, na którym stoją w edytorze.
func _add_characters() -> void:
	var cast := get_node_or_null("Characters") as Node2D
	var bg := get_node_or_null("Background") as Sprite2D
	var k := bg.scale.x if bg else 1.0
	var story: Array = STORY_CAST.for_room(room_id)
	if cast == null and not story.is_empty():
		cast = Node2D.new()
		cast.name = "Characters"
		add_child(cast)
	if cast == null:
		return
	_add_story_cast(cast, story, k)
	cast.visible = false
	if bg:
		bg.visible = false
	var y0 := INF
	var y1 := -INF
	for n in cast.get_children():
		if n is RoomNpc:
			y0 = minf(y0, n.position.y)
			y1 = maxf(y1, n.position.y)
	for n in cast.get_children():
		if not n is RoomNpc:
			continue
		var foot: Vector2 = n.position / k
		var sc: float = n.scale.x / k
		var z := _floor_depth(foot.y)
		var c := _add_card(n.texture, foot + n.offset * sc, n.texture.get_size() * sc, [[foot.x, z]], "")
		c.npc = n
		c.front = bool(n.get_meta("front", false))
		c.id = n.name
		c.timeline = n.timeline
		c.repeat_label = n.repeat_label
		c.show_if = n.show_if
		var near := inverse_lerp(y0, y1, n.position.y) if y1 > y0 else 1.0
		c.mat.set_shader_parameter("outline", 0.0)
		c.mat.set_shader_parameter("tint", Vector3(0.88, 0.85, 0.98) * Vector3(0.88, 0.85, 0.98))
		c.mat.set_shader_parameter("floor_shade", 0.35)
		c.mat.set_shader_parameter("haze_color", Vector3(0.07, 0.055, 0.19))
		c.mat.set_shader_parameter("haze", (1.0 - near) * 0.22)
		_add_shadows(c, n, foot, sc, z, near)


## Postacie z game/data/story_cast.gd: wzrost z perspektywy pokoju (osoba o wzroście h
## stojąca w wierszu y ma h * (y - vp.y) / 1.6 px, bo oko kamery jest na 1,6 m).
func _add_story_cast(cast: Node2D, story: Array, k: float) -> void:
	var pairs := []
	for e in story:
		pairs.append([str(e.who), str(e.get("pose", ""))])
	STORY_CAST.prewarm(pairs)              # wszystkie naraz, na wszystkich rdzeniach
	for e in story:
		var who: String = e.who
		var tex := STORY_CAST.stage_texture(who, str(e.get("pose", "")))
		if tex == null:
			continue
		var fig := STORY_CAST.figure_rect(tex)
		var foot: Vector2 = e.at
		var h_px: float = float(STORY_CAST.HEIGHTS.get(who, 1.75)) * (foot.y - _vp.y) / 1.6 * float(e.get("scale", 1.0))
		var sc: float = h_px / maxf(fig.size.y, 1.0)
		var n := RoomNpc.new()
		n.name = "story_" + who
		n.texture = tex
		n.centered = false
		n.offset = Vector2(-(fig.position.x + fig.size.x / 2.0), -float(fig.end.y))
		n.position = foot * k
		n.scale = Vector2.ONE * sc * k
		n.label = who
		n.timeline = e.get("timeline", "")
		n.repeat_label = e.get("again", "again")
		n.show_if = e.get("show_if", "")
		n.set_meta("front", e.get("front", false))   # rysowana przed całą scenografią (np. Monstromi na scenie)
		cast.add_child(n)


## Jeden skompilowany shader na rodzaj kartki (wcześniej każda kartka i każdy cień kompilowały
## własną kopię: przy 45 postaciach to setki milisekund czarnego ekranu).
static var _shaders := {}


static func _shared_shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]


func _add_shadows(c: Card, n: RoomNpc, foot_px: Vector2, sc: float, z: float, near: float) -> void:
	var foot := _point(foot_px, z) + Vector3(0, 0.01, 0)
	# miękki cień pod stopami
	var w: float = n._feet_width() * sc / _f * z
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(w * 1.5, w * 0.75)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = RoomNpc._contact_texture(0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	mi.material_override = m
	mi.position = foot
	add_child(mi)
	c.shadows.append(mi)
	# sylwetka rzucona na podłogę w stronę widza (światło pada z okna w głębi)
	var size: Vector2 = n.texture.get_size() * sc / _f * z
	var v := -n.offset.y / n.texture.get_height()        # wiersz stóp w teksturze
	var length := size.y * 0.35
	var side := foot.x * 0.12
	var x0: float = foot.x + n.offset.x * sc / _f * z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in [[0.0, v], [1.0, 0.0]]:
		for u in [0.0, 1.0]:
			st.set_uv(Vector2(u, e[1]))
			st.add_vertex(Vector3(x0 + size.x * u + side * e[0], foot.y, foot.z + length * e[0]))
	for i in [0, 1, 2, 1, 3, 2]:
		st.add_index(i)
	var sh := MeshInstance3D.new()
	sh.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = _shared_shader(SHADOW_SHADER)
	sm.set_shader_parameter("tex", n.texture)
	sm.set_shader_parameter("opacity", 0.5 * lerpf(0.7, 1.0, near))
	sh.material_override = sm
	add_child(sh)
	c.shadows.append(sh)


## Dalsze kartki są rysowane pod bliższymi (przedmioty między sobą jak na liście).
func _sort_cards() -> void:
	_order = _cards.duplicate()
	if _cards.any(func(c): return c.npc != null):
		var doors := _order.filter(func(c): return c.kind in ["door", "ground"])
		var rest := _order.filter(func(c): return not c.kind in ["door", "ground"])
		var front := rest.filter(func(c): return c.front)
		rest = rest.filter(func(c): return not c.front)
		# przedmioty zostają w kolejności z listy (garnki na wyspie, rzeczy na blatach),
		# a każda postać wchodzi za wszystkie przedmioty stojące dalej od niej, które
		# na nią nachodzą, i przed pierwszy bliższy, który na nią nachodzi
		var items := rest.filter(func(c): return c.npc == null)
		var npcs := rest.filter(func(c): return c.npc != null)
		npcs.sort_custom(func(a, b): return a.depth > b.depth)
		for n in npcs:
			var after := -1                     # ostatni dalszy przedmiot nachodzący na postać
			var before := items.size()          # pierwszy bliższy przedmiot nachodzący na postać
			for i in items.size():
				var it: Card = items[i]
				if it.npc != null or not _overlap_x(it, n):
					continue
				if it.depth > n.depth:
					after = i
				elif before == items.size():
					before = i
			var at := after + 1 if after + 1 <= before else before
			if after == -1 and before == items.size():   # nic nie nachodzi: jak dawniej
				for i in items.size():
					if items[i].npc == null and items[i].depth < n.depth:
						at = i
						break
			items.insert(at, n)
		# postacie między sobą: bliższa zawsze po dalszej, jeśli na siebie nachodzą. Sortowanie
		# topologiczne: kolejność z listy zostaje, a postać czeka tylko na dalsze nachodzące na nią
		# (dawna pętla z przestawianiem potrafiła kręcić się w kółko: 4,7 s przy 45 postaciach)
		var wait := []                       # dla każdej pozycji: ile dalszych postaci musi być przed nią
		var after_me := []                   # dla każdej pozycji: które bliższe postacie na nią czekają
		for i in items.size():
			wait.append(0)
			after_me.append([])
		for i in items.size():
			var a: Card = items[i]
			if a.npc == null:
				continue
			for j in items.size():
				var b: Card = items[j]
				if j != i and b.npc != null and b.depth > a.depth and _overlap_wide(a, b):
					wait[i] += 1
					after_me[j].append(i)
		var done := []
		done.resize(items.size())
		done.fill(false)
		var sorted_items := []
		for _step in items.size():
			for i in items.size():
				if not done[i] and wait[i] == 0:
					done[i] = true
					sorted_items.append(items[i])
					for k in after_me[i]:
						wait[k] -= 1
					break
		for i in items.size():           # na wszelki wypadek (gdyby kiedyś powstał krąg)
			if not done[i]:
				sorted_items.append(items[i])
		_cards.assign(doors + sorted_items + front)
	for i in _cards.size():
		_cards[i].mat.render_priority = i + 2


## Jak _overlap_x, ale z zapasem po bokach: inne miny (wyciągnięta ręka, skrzyżowane ramiona)
## wychodzą poza obrys zwykłej pozy, więc postacie stojące blisko też muszą mieć dobrą kolejność.
static func _overlap_wide(a: Card, b: Card) -> bool:
	var pa := a.px.x * 0.35
	var pb := b.px.x * 0.35
	return a.at.x - pa < b.at.x + b.px.x + pb and b.at.x - pb < a.at.x + a.px.x + pa


## Czy dwie kartki zachodzą na siebie w poziomie (w pikselach obrazka pokoju).
static func _overlap_x(a: Card, b: Card) -> bool:
	return a.at.x < b.at.x + b.px.x and b.at.x < a.at.x + a.px.x


## Głębokość w kolumnie x z listy punktów [x, metry] (liniowo zmienia się odwrotność).
func _depth_at(pts: Array, x: float) -> float:
	for i in pts.size() - 1:
		if x <= pts[i + 1][0] or i == pts.size() - 2:
			var t := (x - float(pts[i][0])) / float(pts[i + 1][0] - pts[i][0])
			return 1.0 / lerpf(1.0 / float(pts[i][1]), 1.0 / float(pts[i + 1][1]), clampf(t, 0.0, 1.0))
	return pts[0][1]


## Kartka zajmująca w obrazie prostokąt (at, px), na głębokości z punktów pts.
## back = mebel stoi przy ścianie: górna krawędź kartki (tył blatu, góra regału) jest
## odsunięta w głąb aż do ściany, żeby przy ruchu kamery nie odjeżdżała od niej.
## top = [wiersz tylnej, wiersz przedniej krawędzi blatu] (px obrazu): blat leży poziomo
## od przodu (głębokość z pts) do tyłu, a to, co nad tylną krawędzią, stoi na jej głębokości.
## edge = [[x, y], [x, y]] przednia krawędź blatu (px obrazu, linia): z back szafki pod nią stoją
## pionowo, a tylko pas nad nią przechyla się do ściany (blat boczny nie odstaje, front się nie gnie).
func _add_card(tex: Texture2D, at: Vector2, px: Vector2, pts: Array, label: String, kind := "floor", back := false, top := [], edge := []) -> Card:
	var c := Card.new()
	c.label = label
	c.at = at
	c.px = px
	c.kind = kind
	c.depth = _depth_at(pts, at.x + px.x / 2)
	c.img = tex.get_image()
	if c.img.is_compressed():
		c.img.decompress()
	c.ghost = c.img.get_used_rect().size == Vector2i.ZERO
	var pivot_px := at + px * _hinge(kind)
	c.root = Node3D.new()
	var ground := kind == "ground"           # leży na podłodze: głębokość zależy od wiersza
	c.root.position = _point(pivot_px, _floor_depth(pivot_px.y) if ground else _depth_at(pts, pivot_px.x))
	add_child(c.root)
	var mi := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 1 if pts.size() == 1 and edge.is_empty() else 32
	var rows: Array[float] = [at.y]
	for ty in top:
		if ty > at.y and ty < at.y + px.y:
			rows.append(float(ty))
	if edge.size() == 2:                     # gęste wiersze: krawędź blatu biegnie ukośnie
		var ry := at.y + 16.0
		while ry < minf(maxf(edge[0][1], edge[1][1]) + 32.0, at.y + px.y):
			rows.append(ry)
			ry += 16.0
	rows.append(at.y + px.y)
	rows.sort()
	for i in n:
		for r in rows.size() - 1:
			var corner := []
			for k in [i, i + 1]:
				var x: float = at.x + px.x * k / float(n)
				for y in [rows[r], rows[r + 1]]:
					var z := _floor_depth(y) if ground else _depth_at(pts, x)
					if top.size() == 2:          # poziomy blat: głębokość rośnie ku tylnej krawędzi
						z *= (float(top[1]) - _vp.y) / (clampf(y, top[0], top[1]) - _vp.y)
					if back and edge.size() == 2:     # pas nad przednią krawędzią blatu przechyla się do ściany
						var t := clampf((x - float(edge[0][0])) / float(edge[1][0] - edge[0][0]), 0.0, 1.0)
						var ye := lerpf(float(edge[0][1]), float(edge[1][1]), t)
						if y < ye:
							var zw := maxf(z, _wall_depth(x) - 0.05)
							var u := clampf((ye - y) / maxf(ye - at.y, 1.0), 0.0, 1.0)
							z = 1.0 / lerpf(1.0 / z, 1.0 / zw, u)
					elif back and y == at.y:
						z = maxf(z, _wall_depth(x) - 0.05)
					corner.append(_point(Vector2(x, y), z) - c.root.position)
			for k in [0, 2, 1, 1, 2, 3]:
				st.add_vertex(corner[k])
				c.tris.append(corner[k])
	mi.mesh = st.commit()
	c.mat = ShaderMaterial.new()
	c.mat.shader = _shared_shader(CARD_SHADER)
	c.mat.set_shader_parameter("tex", tex)
	c.mat.set_shader_parameter("origin", c.root.position)
	c.mat.set_shader_parameter("rect", Vector4(at.x, at.y, px.x, px.y))
	c.mat.set_shader_parameter("vp", _vp)
	c.mat.set_shader_parameter("focal", _f)
	mi.material_override = c.mat
	c.root.add_child(mi)
	_cards.append(c)
	return c


# ---------- kamera i celowanie ----------

func _active() -> bool:
	return Flow.can_interact() and not _busy


func _process(delta: float) -> void:
	_update_scan(delta)
	var mouse := get_viewport().get_mouse_position()
	_update_talk(delta)
	if _active() and not _talk:
		var view := get_viewport().get_visible_rect().size
		var want := (mouse / view * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
		_look = _look.lerp(want, 1.0 - exp(-4.0 * delta))
		_update_camera(_look)
	var under := _card_at(mouse) if _active() and not Hud.mouse_over_ui() else null
	_set_hover(under if under and not under.knock else null)   # drobiazgi: bez łapki i nazwy
	# tryb skanowania: znaczniki na przedmiotach (postacie nie)
	if _scan_marks == null:
		var layer := CanvasLayer.new()
		layer.layer = 4
		add_child(layer)
		_scan_marks = Control.new()
		_scan_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
		_scan_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_scan_marks.draw.connect(_draw_scan_marks)
		layer.add_child(_scan_marks)
	_scan_marks.visible = Hud.scan_mode and _active()
	if _scan_marks.visible:
		_scan_marks.queue_redraw()


var _scan_marks: Control


## Przedmioty z trybu skanowania, od lewej (postacie nie mają znaczników).
func scan_items() -> Array:
	var out := _cards.filter(func(c): return not c.npc and not c.decor and not c.knock and c.root.visible and not c.tris.is_empty())
	out.sort_custom(func(a, b): return _card_mid(a).x < _card_mid(b).x)
	return out


func _card_mid(c: Card) -> Vector3:
	var mid := Vector3.ZERO
	for p in c.tris:
		mid += p
	return mid / c.tris.size() + c.root.position


## Skanowanie w 3D: fala rusza spod nóg i idzie w głąb pokoju (Hud.scan_pulse).
const SCAN_TIME := 1.5          # tyle fala idzie do najdalszej ściany
const SCAN_OUT := 0.7           # potem gaśnie
const SCAN_FROM := 1.0          # m od kamery
var _scan_t := -1.0


func scan_wave_3d() -> float:
	_scan_t = 0.0
	return SCAN_TIME


func _scan_far() -> float:
	var far := 4.0
	for w in _walls:
		far = maxf(far, float(w[1]))
	return minf(far, 30.0) + 1.0


## Po ilu sekundach fala dochodzi do rzeczy na tej głębokości.
func scan_delay(depth: float) -> float:
	return clampf((depth - SCAN_FROM) / (_scan_far() - SCAN_FROM), 0.0, 1.0) * SCAN_TIME


func _update_scan(delta: float) -> void:
	if _scan_t < 0.0:
		return
	_scan_t += delta
	var d := -1.0
	var a := 0.0
	if _scan_t < SCAN_TIME + SCAN_OUT:
		d = SCAN_FROM + (_scan_far() - SCAN_FROM) * _scan_t / SCAN_TIME
		a = 1.0 - clampf((_scan_t - SCAN_TIME) / SCAN_OUT, 0.0, 1.0)
	else:
		_scan_t = -1.0
	for m in [_shell] + _cards.map(func(c): return c.mat):
		m.set_shader_parameter("scan_d", d)
		m.set_shader_parameter("scan_a", a)


## Znaczniki: miejsce na ekranie i chwila, w której dochodzi do nich fala.
func scan_screen_marks() -> Array:
	var view := get_viewport().get_visible_rect().size
	var out := []
	for c in scan_items():
		var mid := _card_mid(c)
		if mid.z >= _cam.position.z:
			continue
		var s := _cam.unproject_position(mid)
		if Rect2(Vector2.ZERO, view).grow(-20).has_point(s):
			out.append({"at": s, "delay": scan_delay(_cam.position.z - mid.z)})
	return out


## Położenia znaczników na ekranie (dla fali skanowania).
func scan_screen_points() -> Array:
	var view := get_viewport().get_visible_rect().size
	var out := []
	for c in scan_items():
		var mid := _card_mid(c)
		if mid.z >= _cam.position.z:
			continue
		var s := _cam.unproject_position(mid)
		if Rect2(Vector2.ZERO, view).grow(-20).has_point(s):
			out.append(s)
	return out


func _draw_scan_marks() -> void:
	for s in scan_screen_marks():
		Hud.draw_scan_marker(_scan_marks, s.at, s.at.x, s.delay)


## Widok przesuwa się po obrazie, a kamera jednocześnie lekko krąży, co daje głębię.
func _update_camera(look: Vector2) -> void:
	look.y = minf(look.y, _look_down)
	look.x = maxf(look.x, -_look_left)
	var near := 0.1
	var view := _img * _view * _zoom
	var slack := (_img - view) / 2.0 - Vector2(85, 35)      # zapas na ruch kamery przy krawędziach
	var orb := _orbit_right if look.x > 0.0 and _orbit_right >= 0.0 else _orbit
	_cam.position = Vector3(look.x * orb, -look.y * ORBIT_Y, 0)
	var off := Vector2(_img.x / 2 - _vp.x + look.x * slack.x, _vp.y - _img.y / 2 - look.y * slack.y) * near / _f
	off -= Vector2(_cam.position.x, _cam.position.y) / LOOK_DEPTH * near
	_cam.set_frustum(view.y * near / _f, off, near, 40.0)


func _card_at(screen: Vector2) -> Card:
	# project_ray_normal() nie uwzględnia frustum_offset, więc promień liczymy sami
	var view := get_viewport().get_visible_rect().size
	var ndc := (screen / view - Vector2(0.5, 0.5)) * Vector2(view.x / view.y, -1.0) * _cam.size
	var from := _cam.position
	var dir := Vector3(ndc.x + _cam.frustum_offset.x, ndc.y + _cam.frustum_offset.y, -_cam.near)
	for k in range(_cards.size() - 1, -1, -1):          # od najbliższej
		var c := _cards[k]
		if not c.root.visible or (c.passthru and not c.knock):
			continue
		for i in range(0, c.tris.size(), 3):
			var o := c.root.position
			var hit = Geometry3D.ray_intersects_triangle(from, dir, c.tris[i] + o, c.tris[i + 1] + o, c.tris[i + 2] + o)
			if hit == null:
				continue
			var p := Vector2(_vp.x - hit.x / hit.z * _f, _vp.y + hit.y / hit.z * _f)      # piksel obrazu
			var uv := ((p - c.at) / c.px).clamp(Vector2.ZERO, Vector2.ONE * 0.9999)
			if c.ghost or c.img.get_pixelv(Vector2i(uv * Vector2(c.img.get_size()))).a > 0.4:
				return c if c.knock or not c.decor else null
			break
	return null


func _set_hover(c: Card) -> void:
	if c == _hover:
		return
	if _hover:
		Hud.hide_tooltip()
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_hover = c
	if c:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
		if c.npc:                           # postać: ikonka rozmowy i imię (??? dopóki nieznana)
			Hud.show_tooltip(Hud.student_name(c.npc.label), true)
		elif c.label != "":
			Hud.show_tooltip(c.label)


func _exit_tree() -> void:
	Hud.hide_tooltip()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


# ---------- drobiazgi do strącania (jak w Danganronpie V3) ----------

## Uderzenie w punkt ekranu: trafiony drobiazg podskakuje, inaczej dźwięk pudła.
func _slap(pos: Vector2) -> void:
	var c := _card_at(pos)
	if c and c.knock:
		_knock(c, pos)
	else:
		Sfx.play("object_miss")


## E albo Spacja na klawiaturze, RB na padzie (pad wysyła wtedy PageDown).
func _is_slap_key(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo \
		and event.physical_keycode in [KEY_E, KEY_SPACE, KEY_PAGEDOWN]

const KNOCK_PER_COIN := 5               # co tyle różnych strąconych drobiazgów (w rozdziale) jedna moneta

## Przedmiot podskakuje, przechyla się i spada z powrotem na miejsce. Liczy się pierwsze
## strącenie w danym rozdziale; co KNOCK_PER_COIN takich strąceń wypada Skull Coin.
func _knock(c: Card, screen: Vector2) -> void:
	if c.knocking:
		return
	c.knocking = true
	var key := "knock/%s/%s/%s" % [Hud.get_chapter(), room_id, c.id]
	var first := not GameState.examined.has(key)
	GameState.examined[key] = true
	Sfx.play("object_knock")
	var root := c.root
	var base := root.position
	var side := 1.0 if randf() < 0.5 else -1.0
	var tw := create_tween()
	tw.tween_property(root, "position:y", base.y + 0.18, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(root, "rotation:z", 0.35 * side, 0.12)
	tw.tween_property(root, "position:y", base.y, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(root, "rotation:z", -0.18 * side, 0.16)
	tw.tween_property(root, "rotation:z", 0.08 * side, 0.1)
	tw.tween_property(root, "rotation:z", 0.0, 0.12)
	if first:
		var count: int = int(GameState.examined.get("knocks_toward_coin", 0)) + 1
		if count >= KNOCK_PER_COIN:
			count = 0
			GameState.coins += 1
			Hud.coin_found(1, screen)
		GameState.examined["knocks_toward_coin"] = count
	await tw.finished
	root.position = base
	c.knocking = false


# ---------- sterowanie ----------

func _unhandled_input(event: InputEvent) -> void:
	if not _active():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var c := _card_at(event.position)
		if c and not c.knock:                # drobiazgów do strącania nie klika się myszą
			get_viewport().set_input_as_handled()
			if c.npc:
				_shoot(c, event.position)
			else:
				_click(c)
	elif _is_slap_key(event):
		# uderzenie jak w DRV3: E / Spacja (pad: RB) w miejscu kursora
		get_viewport().set_input_as_handled()
		_slap(get_viewport().get_mouse_position())
	elif exit_room != "" and Flow.is_leave_key(event):
		get_viewport().set_input_as_handled()
		_set_hover(null)
		# zamknięte drzwi są zamknięte także dla Esc: wyjście innymi otwartymi drzwiami,
		# a jeśli wszystkie są zamknięte - to samo co kliknięcie drzwi (szarpnięcie i kwestia)
		var way := _open_exit()
		if way == "":
			var door := _exit_door()
			if door:
				_click(door)
			return
		if await Flow.ask_leave():
			Router.go_to(way, false, true)


## Dokąd można wyjść przez R (pad: B): exit_room, jeśli jego drzwi są otwarte, inaczej inne otwarte drzwi.
func _open_exit() -> String:
	var open_targets := []
	var exit_locked := false
	for c in _cards:
		if c.target == "" or c.kind != "door":
			continue
		var locked := _door_locked(c)
		if c.target == exit_room and locked:
			exit_locked = true
		elif not locked:
			open_targets.append(c.target)
	if not exit_locked:
		return exit_room
	return open_targets[0] if not open_targets.is_empty() else ""


func _exit_door() -> Card:
	for c in _cards:
		if c.target == exit_room and c.kind == "door":
			return c
	return null


## Drzwi zamknięte: warunek locked_if przedmiotu albo fabuła (game/data/story_locks.gd).
func _door_locked(c: Card) -> bool:
	if c.target == "":
		return false
	if c.locked_if != "" and not GameState.demo and GameState.check(c.locked_if):
		return true
	return GameState.room_lock(c.target) != ""


func _click(c: Card) -> void:
	if c.target != "" and not (_door_locked(c)):
		_set_hover(null)
		if await Flow.ask_leave():            # drzwi pytają, tak jak R
			Router.go_to(c.target, false, true)
		return
	_busy = true
	var key := "%s/%s" % [room_id, c.id]
	var t := c.timeline
	if GameState.examined.has(key) and c.timeline_repeat != "":
		t = c.timeline_repeat
	var story_lock := GameState.room_lock(c.target) if c.kind == "door" else ""
	if story_lock != "" and not (c.locked_if != "" and GameState.check(c.locked_if)):
		t = story_lock                      # zamknięte przez fabułę: kwestia z story_locks.gd
	# przedmiot bez dialogu: osobny dźwięk (slot "examine_empty"), nie zwykłe "examine"
	var has_talk := t != "" or c.action != ""
	var tw := create_tween()
	if c.kind == "door" and c.target != "": # zamknięte drzwi: szarpnięcie
		Sfx.play("door_locked")
		var x := c.root.position.x
		for a in [0.02, -0.02, 0.015, 0.0]:
			tw.tween_property(c.root, "position:x", x + a, 0.05)
	elif c.kind in ["ground", "door"] or c.still:   # część tła albo "still": tylko błysk
		_item_sound(has_talk)
		tw.tween_method(func(v): c.mat.set_shader_parameter("flash", v), 0.35, 0.0, 0.2)
	else:
		_item_sound(has_talk)
		for a in [0.06, -0.04, 0.0]:
			tw.tween_property(c.root, "rotation:z", a, 0.07).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_busy = false
	if c.action == "present_machine":
		GameState.examined[key] = true
		Hud.open_present_machine()
		return
	GameState.first_look(key, t != "")
	if t != "":
		Flow.play(t)


func _item_sound(has_talk: bool) -> void:
	if has_talk:
		Sfx.play_item_click()
	else:
		Sfx.play("examine_empty")


# ---------- kamera rozmowy ----------

func _build_talk_blur() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1                     # nad pokojem 3D, pod portretami i oknem dialogu
	add_child(layer)
	_blur_rect = ColorRect.new()
	_blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blur_mat = ShaderMaterial.new()
	_blur_mat.shader = WIDE_BLUR
	_blur_mat.set_shader_parameter("radius", 0.0)
	_blur_mat.set_shader_parameter("light", 1.0)
	_blur_rect.material = _blur_mat
	_blur_rect.visible = false
	layer.add_child(_blur_rect)


## Postać w tym pokoju o tym imieniu (null, gdy jej tu nie ma).
func _npc_card(who: String) -> Card:
	for c in _cards:
		if c.npc and c.npc.label == who and GameState.cast_visible(c.show_if):
			return c
	return null


func _on_dialog_event(ev: DialogicEvent) -> void:
	if not is_inside_tree() or not (ev is DialogicTextEvent) or ev.character == null:
		return
	if Hud.cg_on():
		return
	var c := _npc_card(ev.character.get_identifier())
	if c == null:
		c = _npc_card(ev.character.get_character_name())
	if c == null:
		return                           # mówi ktoś, kogo tu nie ma (albo Frankie): kamera zostaje
	# postać zostaje w pokoju i zmienia minę (cała sylwetka z art/sprites), bez portretu Dialogic
	var pose := str(ev.portrait)
	if pose != "":
		var tex := STORY_CAST.stage_texture(c.npc.label, pose)
		if tex:
			c.mat.set_shader_parameter("tex", tex)
	_talk_zoom = clampf(c.px.y * (1.5 if _full_body(c) else 0.6) / (_img.y * _view), 0.16, 0.6)   # od bioder w górę (jak dawny portret)
	var look := _aim_at(c)
	if _talk and _talk_card != c:
		_look = look                     # kolejny mówiący: cięcie, bez przejazdu przez salę
		_zoom = _talk_zoom
	_talk = true
	_talk_card = c
	_talk_look = look


func _apply_pose(who: String, pose: String) -> void:
	var c := _npc_card(who)
	if c == null:
		return
	var tex := STORY_CAST.stage_texture(c.npc.label, pose)
	if tex:
		c.mat.set_shader_parameter("tex", tex)


## Na starcie rozmowy od razu ustaw każdej stojącej postaci minę z jej pierwszej kwestii,
## żeby przy najeździe kamery nie mignęła poprzednia mina.
func _preset_poses() -> void:
	# tylko gdy rozmowa zaczyna się od kwestii stojącej postaci (mina zmienia się dopiero, gdy ktoś mówi)
	var t = Dialogic.current_timeline
	if t == null or not is_inside_tree():
		return
	# miny stojących tu postaci liczą się w tle od razu, żeby zmiana miny w rozmowie nie zacinała
	var here := {}
	for c in _cards:
		if c.npc:
			here[c.npc.label] = true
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


## Czy postać c stoi przed mówiącym t i zasłania go (środkowa część sylwetek się pokrywa).
func _blocks(c: Card, t: Card) -> bool:
	if c.at.y + c.px.y <= t.at.y + t.px.y:          # stopy wyżej w obrazie = dalej od kamery
		return false
	var c0 := c.at.x + c.px.x * 0.3
	var c1 := c.at.x + c.px.x * 0.7
	var t0 := t.at.x + t.px.x * 0.3
	var t1 := t.at.x + t.px.x * 0.7
	return c0 < t1 and t0 < c1


## Postać zeskakuje w dół za mównicę/scenę i znika (jak wyjście Monokumy w DRV3).
func npc_exit(who: String) -> void:
	var c := _npc_card(who)
	if c == null:
		return
	if _talk_card == c:
		_end_talk(true)
	c.root.set_meta("exiting", true)
	var r := Vector4(c.at.x, c.at.y, c.px.x, c.px.y)
	var tw := create_tween()
	# odbicie w górę: cała kartka skacze ponad kadr,
	# najpierw krótkie przykucnięcie; nie zapada się pod podłogę i nie ucina głowy
	var world_h := 0.0
	for ch in c.root.get_children():
		if ch is MeshInstance3D:
			world_h = maxf(world_h, (ch as MeshInstance3D).get_aabb().size.y * (ch as MeshInstance3D).global_basis.get_scale().y)
	var y0 := c.root.position.y
	for sh in c.shadows:
		sh.visible = false
	var hop := func(k: float):          # k = ile wysokości postaci w górę (ujemne = w dół)
		c.root.position.y = y0 + world_h * k      # obraz liczony z "origin" jedzie razem z kartką
	tw.tween_method(hop, 0.0, -0.06, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_method(hop, -0.06, 3.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		c.root.visible = false
		c.root.position.y = y0
		c.mat.set_shader_parameter("rect", r)
		c.root.remove_meta("exiting"))


## Postać odwraca się bokiem jak kartka (czarny tył) i odchodzi, jak uczniowie na korytarzu:
## [signal arg="npc_walk_off Cleo"]
func npc_walk_off(who: String) -> void:
	var c := _npc_card(who)
	if c == null:
		return
	if _talk_card == c:
		_end_talk(true)
	c.root.set_meta("exiting", true)
	Sfx.play("npc_walk_off")
	var r := Vector4(c.at.x, c.at.y, c.px.x, c.px.y)
	var tint0: Vector3 = c.mat.get_shader_parameter("tint")
	var squeeze := func(k: float):
		var w := maxf(r.z * k, 1.0)
		c.mat.set_shader_parameter("rect", Vector4(r.x + (r.z - w) / 2.0, r.y, w, r.w))
	var tw := create_tween()
	tw.tween_method(squeeze, 1.0, 0.0, 0.07).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): c.mat.set_shader_parameter("tint", Vector3.ZERO))
	tw.tween_method(squeeze, 0.0, 1.0, 0.07).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.06)
	tw.tween_callback(func():
		c.root.visible = false
		for sh in c.shadows:
			sh.visible = false
		c.mat.set_shader_parameter("rect", r)
		c.mat.set_shader_parameter("tint", tint0)
		c.root.remove_meta("exiting"))


## Czy ta postać stoi teraz w pokoju (wtedy mówi z miejsca, bez portretu Dialogic).
func stages(who: String) -> bool:
	return _npc_card(who) != null


## Ustawienie kamery (look), przy którym postać stoi na środku przybliżonego kadru.
func _aim_at(c: Card) -> Vector2:
	var view := _img * _view * _talk_zoom
	var slack := (_img - view) / 2.0 - Vector2(85, 35)
	var cx := c.at.x + c.px.x / 2.0
	var cy := c.at.y + c.px.y * (0.78 if _full_body(c) else 0.30)   # pierś: głowa w górnej części kadru (mali: cali nad okienkiem)
	return Vector2((cx - _img.x / 2.0) / maxf(slack.x, 1.0),
		(cy - _img.y / 2.0) / maxf(slack.y, 1.0)).clamp(-Vector2.ONE, Vector2.ONE)


func _full_body(c: Card) -> bool:
	return c.npc != null and TALK_FULL_BODY.has(c.npc.label)


func _end_talk(now := false) -> void:
	if not _talk:
		return
	if not now:
		_end_talk_later()
		return
	_talk = false
	_talk_hidden = null
	_talk_card = null
	_refresh()


func _end_talk_later() -> void:
	# następna oś czasu zaraz rusza (free time: powitanie -> pytanie o prezent): zostań na postaci
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree() or Dialogic.current_timeline != null:
		return
	_talk = false
	_talk_hidden = null
	_talk_card = null
	_refresh()


func _update_talk(delta: float) -> void:
	var want_zoom := _talk_zoom if _talk else 1.0
	var k := 1.0 - exp(-6.0 * delta)
	_zoom = lerpf(_zoom, want_zoom, k)
	if _talk:
		_look = _look.lerp(_talk_look, k)
	if _talk or absf(_zoom - 1.0) > 0.002:
		_update_camera(_look)
	var amount := clampf((1.0 - _zoom) / (1.0 - _talk_zoom), 0.0, 1.0)
	_ask = 1.0   # tło za postacią zostaje rozmyte także przy pytaniu z wyborem
	var soft_k := amount * _ask      # pytanie z wyborem: tło ostre
	# na ekranie jest portret Dialogic (Frankie albo ktoś spoza pokoju): pokój ma być pusty
	var portrait := Dialogic.current_timeline != null and Flow.frankie_on_screen()
	_empty = move_toward(_empty, 1.0 if portrait else 0.0, delta * 4.0)
	if soft_k > 0.001 or amount > 0.001 or _soft_on or _empty > 0.0 or _empty_on:
		_soft_on = amount > 0.001
		_empty_on = _empty > 0.0
		for c in _cards:
			c.mat.set_shader_parameter("soft", 0.0 if c == _talk_card else soft_k * TALK_SOFT)
			var f := 1.0
			if c.npc and _talk_card and c != _talk_card and _blocks(c, _talk_card):
				f = lerpf(1.0, 0.0, amount)        # stoi przed mówiącym: znika zupełnie
			if c.npc:
				f *= 1.0 - _empty
			c.mat.set_shader_parameter("fade", f)
	var blur := soft_k * TALK_BLUR
	_blur_mat.set_shader_parameter("radius", blur)
	_blur_rect.visible = blur > 0.05


## Strzał w postać: celownik zaciska się, widok obraca się ku niej i zaczyna się rozmowa.
func _shoot(c: Card, screen: Vector2) -> void:
	Sfx.play("talk")
	_set_hover(null)
	_busy = true
	var layer := CanvasLayer.new()
	add_child(layer)
	var mark := Sprite2D.new()
	mark.texture = SHOT_TEXTURE
	mark.position = screen
	mark.scale = Vector2(2.2, 2.2)
	layer.add_child(mark)
	var tw := layer.create_tween().set_parallel()
	tw.tween_property(mark, "scale", Vector2(0.9, 0.9), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(mark, "rotation", PI / 2, 0.18)
	tw.chain().tween_property(mark, "modulate:a", 0.0, 0.15)
	tw.chain().tween_callback(layer.queue_free)
	var aim := Vector2((c.at.x + c.px.x / 2 - _img.x / 2) / ((1.0 - _view) * _img.x / 2), _look.y * 0.5)
	var from := _look
	var to := aim.clamp(-Vector2.ONE, Vector2.ONE)
	var t2 := create_tween().set_parallel()
	t2.tween_method(func(v): c.mat.set_shader_parameter("flash", v), 1.0, 0.0, 0.3)
	t2.tween_method(func(v):
		_look = from.lerp(to, v)
		_update_camera(_look), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	await t2.finished
	_busy = false
	var key := "%s/%s" % [room_id, c.id]
	var again := GameState.examined.has(key) and c.repeat_label != ""
	# pełne imię po najechaniu pojawia się dopiero po planszy przedstawienia (Flow: intro / met)
	if c.npc and Flow.is_hangout_target(c.npc.label):
		Flow.hang_out(c.npc.label)          # wolny czas: spędzanie czasu i prezent
		return
	GameState.examined[key] = true
	if c.timeline != "":
		Flow.play(c.timeline, c.repeat_label if again else "")


## Ściany wysuwają się z podłogi, potem przedmioty wstają jak kartki w pop-up książce.
func _assemble() -> void:
	_set_hover(null)
	_busy = true
	for c in _cards:
		if c.fixed:                             # jest w pokoju od początku (np. herb na podłodze)
			continue
		c.root.rotation = Vector3(-PI / 2, 0, 0) if c.kind in ["floor", "hang"] and not c.bg else Vector3.ZERO
		c.root.scale = Vector3.ONE * 0.01
		for sh in c.shadows:
			sh.scale = Vector3.ONE * 0.0001
	_shell.set_shader_parameter("fold", 0.0)
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v): _shell.set_shader_parameter("fold", v), 0.0, 1.0, FOLD).set_delay(0.15)
	var t := 0.15 + FOLD * 0.85                 # przedmioty ruszają, zanim ściany całkiem staną
	var groups := {}                            # grupa -> czas startu pierwszej kartki
	for c in _order:
		if c.fixed:
			continue
		var t_next := -1.0
		if c.group != "":
			if groups.has(c.group):
				t_next = t
				t = groups[c.group]
			else:
				groups[c.group] = t
		for sh in c.shadows:
			tw.tween_property(sh, "scale", Vector3.ONE, 0.01).set_delay(t + POP * 0.7)
		if c.bg:                                # część tła: wysuwa się spod podłogi razem ze ścianami
			var base: Vector3 = c.root.position
			var u := clampf((c.at.x + c.px.x / 2.0) / _img.x, 0.0, 1.0)
			tw.tween_method(func(v: float):
				var k := clampf(v * 1.6 - u * 0.6, 0.0, 1.0) - 1.0
				var h := maxf(1.0 + 2.2 * k * k * k + 1.2 * k * k, 0.001)   # ta sama krzywa co ściany
				c.root.scale = Vector3(1.0, h, 1.0)
				c.root.position.y = -(EYE + 0.8) + (base.y + EYE + 0.8) * h, 0.0, 1.0, FOLD).set_delay(0.15)
			continue
		match c.kind:
			"door", "ground":                   # jest już namalowana w tle
				tw.tween_property(c.root, "scale", Vector3.ONE, 0.01).set_delay(0.15 + FOLD)
			"wall":                             # wyskakuje ze środka
				tw.tween_property(c.root, "scale", Vector3.ONE, POP).set_delay(t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				t += _pop_step
			_:                                  # wstaje z podłogi / opada z sufitu
				tw.tween_property(c.root, "scale", Vector3.ONE, 0.02).set_delay(t)
				tw.tween_property(c.root, "rotation:x", 0.0, POP).set_delay(t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				t += CAST_STEP if c.npc else _pop_step
		if t_next >= 0.0:                       # kolejna z grupy nie przesuwa kolejki
			t = t_next
	await tw.finished
	_busy = false
