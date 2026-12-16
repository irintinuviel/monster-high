class_name Sconce3D
extends Node3D
## Kinkiet jak na sali rozpraw (trial_hall.gd): żelazna tarcza, wygięte ramię, złota czasza
## i trzy świece z migoczącym płomieniem. Tarcza leży na ścianie po stronie +Z,
## ramię wychodzi w -Z (do pomieszczenia). Światło dodaje ten, kto stawia kinkiet.

static var _mats := {}
static var _meshes := {}
static var _tex_flame: GradientTexture2D
static var _tex_halo: GradientTexture2D

var _flames: Array = []          # [płomień, poświata, faza]
var _t := 0.0


func _init() -> void:
	var iron := _flat(Color(0.14, 0.11, 0.16), 0.0, 0.35, 0.6)
	var gold := _flat(Color(0.78, 0.58, 0.28), 0.0, 0.3, 0.8)
	var plate := CSGPolygon3D.new()
	plate.polygon = PackedVector2Array([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.16, 0.3),
			Vector2(0.0, 0.48), Vector2(-0.16, 0.3)])
	plate.depth = 0.04
	plate.material = iron
	plate.position = Vector3(0, -0.1, 0.02)
	add_child(plate)
	_ball(0.045, Vector3(0, 0.22, -0.03), gold)
	var prev := Vector3(0, 0.02, -0.02)                 # ramię: łuk z kilku odcinków
	for k in range(1, 7):
		var t := float(k) / 6.0
		var p := Vector3(0, 0.02 - sin(t * PI) * 0.08 + t * 0.06, -0.02 - t * 0.3)
		_rod(prev, p, 0.014, iron)
		prev = p
	# trzonek: ramię przechodzi w podstawę czaszy (bez szpary między nimi)
	_ball(0.026, prev, gold)
	_cyl(0.022, 0.03, 0.05, prev + Vector3(0, 0.025, 0), gold, 16)
	var cup := prev + Vector3(0, 0.045, 0)
	_cyl(0.1, 0.035, 0.07, cup + Vector3(0, 0.035, 0), gold, 24)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.09
	tm.outer_radius = 0.11
	tm.rings = 48
	tm.ring_segments = 12
	ring.mesh = tm
	ring.material_override = gold
	ring.position = cup + Vector3(0, 0.07, 0)
	ring.scale.y = 0.6
	add_child(ring)
	_candle(cup + Vector3(0, 0.07, 0), 0.2)
	for x in [-0.055, 0.055]:
		_candle(cup + Vector3(x, 0.07, 0.02), 0.12)


func _process(delta: float) -> void:
	_t += delta
	for f in _flames:
		var n := sin(_t * 9.0 + f[2]) * 0.5 + sin(_t * 23.0 + f[2] * 2.0) * 0.3 + sin(_t * 4.1 + f[2]) * 0.2
		(f[0] as Sprite3D).scale = Vector3(1.0 + n * 0.08, 1.0 + n * 0.14, 1.0) * (f[0] as Sprite3D).get_meta("base_scale", Vector3.ONE)
		(f[1] as Sprite3D).modulate.a = 0.3 + n * 0.06


func _candle(pos: Vector3, h: float) -> void:
	var wax := _flat(Color(0.95, 0.9, 0.82), 0.15, 0.5)
	_cyl(0.028, 0.032, h, pos + Vector3(0, h / 2, 0), wax, 16)
	_ball(0.018, pos + Vector3(0.022, h - 0.03, 0.0), wax)
	if _tex_flame == null:
		_tex_flame = _flame_tex(Color(1, 0.85, 0.4), Color(1, 0.45, 0.1))
		_tex_halo = _flame_tex(Color(1, 0.6, 0.3, 0.35), Color(0.9, 0.35, 0.5))
	var f := _glow_sprite(_tex_flame, Vector2(0.075, 0.16), pos + Vector3(0, h + 0.07, 0))
	var halo := _glow_sprite(_tex_halo, Vector2(0.55, 0.55), pos + Vector3(0, h + 0.07, 0))
	halo.modulate = Color(1, 1, 1, 0.35)
	_flames.append([f, halo, randf() * TAU])


func _flat(color: Color, glow := 0.0, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [color, glow, rough, metal]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


func _cyl(r_top: float, r_bottom: float, h: float, pos: Vector3, mat: Material, sides := 16) -> MeshInstance3D:
	var key := "cyl|%s|%s|%s|%s" % [r_top, r_bottom, h, sides]
	if not _meshes.has(key):
		var cm := CylinderMesh.new()
		cm.top_radius = r_top
		cm.bottom_radius = r_bottom
		cm.height = h
		cm.radial_segments = sides
		cm.rings = 1
		_meshes[key] = cm
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _ball(r: float, pos: Vector3, mat: Material) -> void:
	var key := "ball|%s" % r
	if not _meshes.has(key):
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2
		sm.radial_segments = 16
		sm.rings = 8
		_meshes[key] = sm
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.material_override = mat
	mi.position = pos
	add_child(mi)


func _rod(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var mi := _cyl(r, r, a.distance_to(b), (a + b) / 2, mat, 8)
	var dir := (b - a).normalized()
	if absf(dir.dot(Vector3.UP)) < 0.9999:
		mi.quaternion = Quaternion(Vector3.UP, dir)


func _glow_sprite(tex: Texture2D, size: Vector2, pos: Vector3) -> Sprite3D:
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
	add_child(s)
	return s


static func _flame_tex(inner: Color, outer: Color) -> GradientTexture2D:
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
