class_name CorridorProps
## Dekoracje korytarza budowane z kodu: fontanna do picia w kamiennej niszy
## i gablota z trofeami. Każda funkcja zwraca Node3D stojący przy ścianie:
## początek układu = podstawa przy ścianie, przód patrzy w +Z.

const TEX_STONE := preload("res://art/corridor/ceiling.png")
const TEX_BRICK := preload("res://art/corridor/stone_blocks.png")
const TEX_WOOD := preload("res://art/corridor/door_wood.png")

## połowa szerokości (do odsuwania szafek)
const HALF_WIDTH := {"fountain": 0.62, "trophies": 0.68}

## materiały wody do animacji (corridor.gd przesuwa ich UV)
static var water_materials: Array[StandardMaterial3D] = []


static func make(kind: String) -> Node3D:
	match kind:
		"fountain":
			return fountain()
		"trophies":
			return trophy_case()
	return Node3D.new()


static func _stone(tint := Color(1.7, 1.5, 2.3)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = TEX_STONE
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.9
	m.roughness = 0.75
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 20
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _collider(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.position = pos
	parent.add_child(body)


# ---------- fontanna do picia ----------

static func fountain() -> Node3D:
	var root := Node3D.new()
	var stone := _stone()
	var dark := StandardMaterial3D.new()
	dark.albedo_texture = TEX_BRICK
	dark.albedo_color = Color(0.85, 0.8, 1.0)
	dark.uv1_triplanar = true
	dark.uv1_scale = Vector3.ONE * 0.9
	var w := 1.0          # szerokość niszy
	var spring := 1.75    # gdzie zaczyna się łuk
	var r := w / 2.0
	var t := 0.12         # grubość kamiennej ramy
	# tło niszy: ciemniejszy mur w kształcie łuku
	var back := CSGPolygon3D.new()
	var poly := PackedVector2Array([Vector2(-r, 0), Vector2(r, 0)])
	for k in 17:
		var a := PI * k / 16.0
		poly.append(Vector2(cos(a) * r, spring + sin(a) * r))
	back.polygon = poly
	back.depth = 0.04
	back.material = dark
	back.position.z = 0.1
	root.add_child(back)
	# kamienna rama: dwa słupki + łuk z połowy torusa
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(t * 1.8, spring, 0.42), Vector3(sx * (r + t * 0.6), spring / 2.0, 0.2), stone)
	var arch := CSGCombiner3D.new()
	arch.position = Vector3(0, spring, 0.2)
	root.add_child(arch)
	var torus := CSGTorus3D.new()
	torus.inner_radius = r - 0.02
	torus.outer_radius = r + t * 1.6
	torus.sides = 32
	torus.ring_sides = 6
	torus.rotation_degrees = Vector3(90, 0, 0)
	torus.material = stone
	arch.add_child(torus)
	var cut := CSGBox3D.new()
	cut.operation = CSGShape3D.OPERATION_SUBTRACTION
	cut.size = Vector3(w * 2, w, 1)
	cut.position = Vector3(0, -w / 2.0, 0)
	arch.add_child(cut)
	arch.scale = Vector3(1, 1, 2.0)
	# trapezowe zwieńczenie nad łukiem
	var cap := CSGPolygon3D.new()
	cap.polygon = PackedVector2Array([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.2, 0.32), Vector2(-0.2, 0.32)])
	cap.depth = 0.3
	cap.material = stone
	cap.position = Vector3(0, spring + r + t * 1.2, 0.35)
	root.add_child(cap)
	# cokół z cegieł pod misą
	_box(root, Vector3(w * 0.78, 0.95, 0.3), Vector3(0, 0.475, 0.26), dark)
	# misa: odwrócona półkula + woda + kolumienka
	var bowl := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.46
	sm.height = 0.46
	sm.is_hemisphere = true
	sm.radial_segments = 28
	bowl.mesh = sm
	bowl.material_override = stone
	bowl.rotation_degrees = Vector3(180, 0, 0)
	bowl.scale = Vector3(1, 0.75, 0.75)
	bowl.position = Vector3(0, 1.12, 0.36)
	root.add_child(bowl)
	# brzeg misy: cienki kamienny pierścień (nie zakrywa wody)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.48
	rim.mesh = tm
	rim.material_override = stone
	rim.scale = Vector3(1, 0.6, 0.75)
	rim.position = Vector3(0, 1.12, 0.36)
	root.add_child(rim)
	var water := StandardMaterial3D.new()
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.width = 128
	noise.height = 128
	var fn := FastNoiseLite.new()
	fn.frequency = 0.05
	noise.noise = fn
	var grad := Gradient.new()
	grad.set_color(0, Color(0.05, 0.25, 0.75))
	grad.set_color(1, Color(0.35, 0.75, 1.0))
	noise.color_ramp = grad
	water.albedo_texture = noise
	water.emission_enabled = true
	water.emission_texture = noise
	water.emission_energy_multiplier = 1.1
	water.roughness = 0.05
	water.metallic_specular = 1.0
	water_materials.append(water)
	var surf := _cyl(root, 0.43, 0.43, 0.01, Vector3(0, 1.127, 0.36), water)   # nad płaskim denkiem półkuli
	surf.scale = Vector3(1, 1, 0.75)
	_cyl(root, 0.075, 0.085, 0.16, Vector3(0, 1.2, 0.36), stone)
	# mała kamienna listwa pod misą
	_box(root, Vector3(0.08, 0.22, 0.06), Vector3(0, 0.88, 0.62), stone)
	_collider(root, Vector3(w + 0.5, spring + r, 0.75), Vector3(0, (spring + r) / 2.0, 0.37))
	return root


# ---------- gablota z trofeami ----------

static func trophy_case() -> Node3D:
	var root := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = TEX_WOOD
	wood.albedo_color = Color(0.62, 0.32, 0.22)
	wood.uv1_triplanar = true
	wood.uv1_scale = Vector3.ONE * 0.7
	wood.roughness = 0.45
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.82, 0.45)
	gold.metallic = 0.6
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color(0.95, 0.68, 0.28)
	gold.emission_energy_multiplier = 0.45
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.85, 0.85, 1.0, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 1.0
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var W := 1.2
	var H := 2.0
	var D := 0.42
	# skrzynia
	_box(root, Vector3(W, H, 0.04), Vector3(0, H / 2.0 + 0.12, 0.02), wood)                     # plecy
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(0.07, H + 0.1, D), Vector3(sx * (W / 2.0 - 0.035), (H + 0.1) / 2.0 + 0.08, D / 2.0), wood)
	_box(root, Vector3(W + 0.12, 0.1, D + 0.08), Vector3(0, H + 0.2, D / 2.0 + 0.01), wood)     # wieniec
	_box(root, Vector3(W + 0.06, 0.2, D + 0.05), Vector3(0, 0.1, D / 2.0 + 0.01), wood)         # cokół
	# rzeźbione listwy: faliste wałki u góry i u dołu frontu
	for y in [H + 0.08, 0.24]:
		for k in 5:
			var orn := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.12
			sp.height = 0.14
			orn.mesh = sp
			orn.material_override = wood
			orn.scale = Vector3(1.0, 0.6, 0.45)
			orn.position = Vector3(-W / 2.0 + 0.14 + k * (W - 0.28) / 4.0, y, D + 0.01)
			root.add_child(orn)
	# szklane półki i szyba z przodu
	var shelves := [0.2, 0.85, 1.45]
	for y in shelves:
		_box(root, Vector3(W - 0.14, 0.02, D - 0.06), Vector3(0, y + 0.01, D / 2.0), glass)
	var front := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(W - 0.12, H - 0.1)
	front.mesh = q
	front.material_override = glass
	front.position = Vector3(0, H / 2.0 + 0.12, D - 0.01)
	root.add_child(front)
	# odblask na szybie
	var shine := StandardMaterial3D.new()
	shine.albedo_color = Color(1, 1, 1, 0.12)
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in 2:
		var s := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(0.12 - k * 0.05, H * 1.1)
		s.mesh = sq
		s.material_override = shine
		s.rotation.z = 0.5
		s.position = Vector3(-0.15 + k * 0.18, H / 2.0 + 0.2, D - 0.005)
		root.add_child(s)
	# trofea
	var z := D / 2.0 - 0.02
	_goblet(root, gold, Vector3(-0.38, shelves[2] + 0.02, z), 1.0)
	_goblet(root, gold, Vector3(-0.18, shelves[2] + 0.02, z), 0.75)
	_flute(root, gold, Vector3(-0.02, shelves[2] + 0.02, z))
	_vase(root, gold, Vector3(0.3, shelves[2] + 0.02, z))
	_vase(root, gold, Vector3(-0.35, shelves[1] + 0.02, z))
	_bat_bowl(root, gold, Vector3(0.0, shelves[1] + 0.02, z))
	_goblet(root, gold, Vector3(0.38, shelves[1] + 0.02, z), 0.9)
	_bat_goblet(root, gold, Vector3(-0.22, shelves[0] + 0.02, z))
	_flute(root, gold, Vector3(0.08, shelves[0] + 0.02, z))
	_vase(root, gold, Vector3(0.33, shelves[0] + 0.02, z))
	_collider(root, Vector3(W + 0.12, H + 0.25, D + 0.08), Vector3(0, (H + 0.25) / 2.0, D / 2.0))
	return root


static func _goblet(p: Node3D, m: Material, base: Vector3, s: float) -> void:
	_cyl(p, 0.05 * s, 0.05 * s, 0.015, base + Vector3(0, 0.008, 0), m)
	_cyl(p, 0.012 * s, 0.012 * s, 0.12 * s, base + Vector3(0, 0.07 * s, 0), m)
	_cyl(p, 0.075 * s, 0.035 * s, 0.13 * s, base + Vector3(0, 0.19 * s, 0), m)


static func _flute(p: Node3D, m: Material, base: Vector3) -> void:
	_cyl(p, 0.035, 0.035, 0.012, base + Vector3(0, 0.006, 0), m)
	_cyl(p, 0.01, 0.01, 0.08, base + Vector3(0, 0.05, 0), m)
	_cyl(p, 0.035, 0.022, 0.2, base + Vector3(0, 0.19, 0), m)


static func _vase(p: Node3D, m: Material, base: Vector3) -> void:
	_cyl(p, 0.05, 0.06, 0.02, base + Vector3(0, 0.01, 0), m)
	_cyl(p, 0.085, 0.05, 0.18, base + Vector3(0, 0.11, 0), m)
	_cyl(p, 0.065, 0.085, 0.06, base + Vector3(0, 0.23, 0), m)


## Dwa nietoperzowe skrzydła po bokach naczynia: centre = środek naczynia na wysokości skrzydeł.
static func _wings(p: Node3D, m: Material, centre: Vector3, off: float, span: float) -> void:
	for sx in [-1.0, 1.0]:
		var wing := CSGPolygon3D.new()
		wing.polygon = PackedVector2Array([Vector2(0, 0), Vector2(span, 0.06), Vector2(span * 0.8, -0.02),
				Vector2(span * 0.6, 0.02), Vector2(span * 0.4, -0.04), Vector2(span * 0.15, -0.02)])
		wing.depth = 0.015
		wing.material = m
		wing.scale.x = sx
		wing.position = centre + Vector3(sx * off, 0, 0)
		p.add_child(wing)


static func _bat_bowl(p: Node3D, m: Material, base: Vector3) -> void:
	_cyl(p, 0.06, 0.08, 0.04, base + Vector3(0, 0.02, 0), m)
	var bowl := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.16
	sm.is_hemisphere = true
	bowl.mesh = sm
	bowl.material_override = m
	bowl.rotation_degrees = Vector3(180, 0, 0)
	bowl.position = base + Vector3(0, 0.2, 0)
	p.add_child(bowl)
	_wings(p, m, base + Vector3(0, 0.16, 0), 0.14, 0.16)


static func _bat_goblet(p: Node3D, m: Material, base: Vector3) -> void:
	_goblet(p, m, base, 1.2)
	_wings(p, m, base + Vector3(0, 0.22, 0), 0.08, 0.13)
