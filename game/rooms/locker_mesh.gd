class_name LockerMesh
## Siatka szafki-trumny w stylu korytarza Monster High: trumienny korpus,
## srebrzysta ramka, drzwiczki szlifowane jak kamień (pionowa krawędź przez środek),
## kratka u góry, wąskie okienka z ciemnego szkła na bokach, klamka przy prawej
## krawędzi i kłódka-czaszka. books() daje stosik książek do położenia na szafce.
##
## Siatka powstaje raz dla każdego koloru i jest współdzielona przez wszystkie
## szafki tego koloru (kilka powierzchni = kilka wywołań rysowania na szafkę).
## Front patrzy w +Z, spód na y = 0, tył na z = -DEPTH.

const HEIGHT := 2.25
const DEPTH := 0.5
const OUTLINE := [Vector2(-0.28, 0.0), Vector2(0.28, 0.0), Vector2(0.40, 1.55),
		Vector2(0.27, 2.25), Vector2(-0.27, 2.25), Vector2(-0.40, 1.55)]

static var _cache := {}


static func get_mesh(color: Color) -> ArrayMesh:
	var key := color.to_html()
	if _cache.has(key):
		return _cache[key]
	var mats := {
		"body": _mat(color.darkened(0.12), 0.45),
		"door": _mat(color, 0.35),
		"trim": _mat(Color(0.66, 0.64, 0.8), 0.3, 0.45),
		"dark": _mat(Color(0.07, 0.04, 0.1), 0.8),
		"glass": _mat(Color(0.16, 0.2, 0.36), 0.12),
		"metal": _mat(Color(0.5, 0.48, 0.56), 0.3, 0.75),
		"skull": _mat(Color(0.93, 0.9, 0.96), 0.5),
	}
	var st := {}
	for k in mats:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		st[k] = s

	var outline := PackedVector2Array(OUTLINE)
	var n := outline.size()
	# korpus: boki (z górą i dołem) od tyłu do frontu + tylna ściana
	for i in n:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % n]
		var mid := (a + b) / 2.0
		var out_dir := Vector3(mid.x, mid.y - HEIGHT / 2.0, 0).normalized()
		_quad(st.body, Vector3(a.x, a.y, -DEPTH), Vector3(b.x, b.y, -DEPTH), Vector3(b.x, b.y, 0), Vector3(a.x, a.y, 0), out_dir)
	_cap(st.body, outline, -DEPTH, Vector3(0, 0, -1))
	# srebrzysta fazowana ramka wokół drzwiczek, potem ciemna szczelina
	var trim_in := _inset(outline, 0.065)
	var door_out := _inset(outline, 0.08)
	_ring(st.trim, outline, 0.0, trim_in, 0.04)
	_ring(st.dark, trim_in, 0.04, door_out, 0.012)
	# drzwiczki szlifowane jak kamień: pionowa krawędź przez środek, skośne płaszczyzny
	# outline: 0 dół-lewo, 1 dół-prawo, 2 bark-prawo, 3 góra-prawo, 4 góra-lewo, 5 bark-lewo
	var d := door_out
	var zf := 0.012
	var zr := 0.085
	var r_top := Vector3(0, d[3].y - 0.2, zr)
	var r_bot := Vector3(0, d[0].y + 0.28, zr)
	var v := func(i: int) -> Vector3: return Vector3(d[i].x, d[i].y, zf)
	var fwd := Vector3(0, 0, 1)
	_tri(st.door, v.call(0), v.call(1), r_bot, fwd + Vector3(0, -0.5, 0))
	_quad(st.door, v.call(1), v.call(2), r_top, r_bot, fwd + Vector3(0.5, 0, 0))
	_tri(st.door, v.call(2), v.call(3), r_top, fwd + Vector3(0.5, 0.3, 0))
	_tri(st.door, v.call(3), v.call(4), r_top, fwd + Vector3(0, 0.5, 0))
	_tri(st.door, v.call(4), v.call(5), r_top, fwd + Vector3(-0.5, 0.3, 0))
	_quad(st.door, v.call(5), v.call(0), r_bot, r_top, fwd + Vector3(-0.5, 0, 0))

	# kratka: trzy szczeliny u góry pośrodku, coraz krótsze
	for k in 3:
		var w := 0.17 - k * 0.025
		_box(st.dark, Vector3(w, 0.024, 0.02), Vector3(0, 1.98 - k * 0.055, 0.075), 0.0)
	# okienka z ciemnego szkła na bokach korpusu (dolne długie boki: góra i dół)
	for side in [1.0, -1.0]:
		var a: Vector2 = outline[1] if side > 0 else outline[0]
		var b: Vector2 = outline[2] if side > 0 else outline[5]
		for t in [0.78, 0.2]:
			_side_window(st.glass, st.trim, a, b, t, side)
	# klamka przy prawej krawędzi drzwiczek: pionowy uchwyt na wspornikach
	var hx := 0.26
	var z := 0.07
	_box(st.metal, Vector3(0.04, 0.3, 0.035), Vector3(hx, 1.2, z + 0.055), 0.08)
	_box(st.metal, Vector3(0.03, 0.03, 0.06), Vector3(hx - 0.01, 1.07, z + 0.03), 0.0)
	_box(st.metal, Vector3(0.03, 0.03, 0.06), Vector3(hx + 0.012, 1.33, z + 0.03), 0.0)
	# kłódka-czaszka zawieszona na dolnym wsporniku klamki
	_ring_xy(st.metal, Vector3(hx - 0.01, 1.035, z + 0.045), 0.026, 0.009)
	var lz := z + 0.055
	var sx := hx - 0.01
	_sphere(st.skull, Vector3(sx, 0.965, lz), Vector3(0.052, 0.05, 0.032))
	_box(st.skull, Vector3(0.05, 0.032, 0.04), Vector3(sx, 0.915, lz), 0.0)
	_sphere(st.dark, Vector3(sx - 0.018, 0.968, lz + 0.026), Vector3(0.014, 0.017, 0.008))
	_sphere(st.dark, Vector3(sx + 0.018, 0.968, lz + 0.026), Vector3(0.014, 0.017, 0.008))
	_sphere(st.dark, Vector3(sx, 0.94, lz + 0.029), Vector3(0.006, 0.008, 0.005))
	for tx in [-0.012, 0.0, 0.012]:               # zęby
		_box(st.dark, Vector3(0.003, 0.016, 0.004), Vector3(sx + tx, 0.913, lz + 0.021), 0.0)

	var mesh := ArrayMesh.new()
	for k in mats:
		var arr: Array = st[k].commit_to_arrays()
		if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null or arr[Mesh.ARRAY_VERTEX].is_empty():
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mats[k])
	_cache[key] = mesh
	return mesh


## Wąskie okienko na skośnym boku korpusu (krawędź a->b obrysu), t = miejsce wzdłuż krawędzi.
## Osie okienka: X = w głąb korpusu (Z świata), Y = wzdłuż krawędzi, Z = na zewnątrz boku.
static func _side_window(glass: SurfaceTool, trim: SurfaceTool, a: Vector2, b: Vector2, t: float, side: float) -> void:
	var p := a.lerp(b, t)
	var up := Vector3(b.x - a.x, b.y - a.y, 0).normalized()
	var out := Vector3(0, 0, 1).cross(up)
	if out.x * side < 0:
		out = -out
	var basis := Basis(Vector3(0, 0, 1), up, out)
	var centre := Vector3(p.x, p.y, -DEPTH * 0.5) + out * 0.004
	var frame := BoxMesh.new()
	frame.size = Vector3(0.11, 0.3, 0.01)
	_append(trim, frame, Transform3D(basis, centre))
	var g := BoxMesh.new()
	g.size = Vector3(0.075, 0.26, 0.012)
	_append(glass, g, Transform3D(basis, centre + out * 0.003))


## Stosik 2-3 książek do położenia na szafce (węzeł do podpięcia pod szafkę).
static func books(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var covers := [Color(0.45, 0.2, 0.15), Color(0.35, 0.12, 0.2), Color(0.25, 0.18, 0.12), Color(0.5, 0.32, 0.18)]
	var pages := StandardMaterial3D.new()
	pages.albedo_color = Color(0.93, 0.88, 0.75)
	pages.roughness = 0.9
	var y := HEIGHT
	for i in rng.randi_range(2, 3):
		var w := rng.randf_range(0.3, 0.38)
		var h := rng.randf_range(0.06, 0.09)
		var dpt := rng.randf_range(0.22, 0.28)
		var book := Node3D.new()
		book.position = Vector3(rng.randf_range(-0.03, 0.03), y + h / 2.0, -DEPTH / 2.0 + rng.randf_range(-0.03, 0.03))
		book.rotation.y = rng.randf_range(-0.25, 0.25)
		root.add_child(book)
		var cover := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(w, h, dpt)
		cover.mesh = cb
		var cm := StandardMaterial3D.new()
		cm.albedo_color = covers[rng.randi() % covers.size()]
		cm.roughness = 0.6
		cover.material_override = cm
		book.add_child(cover)
		var pg := MeshInstance3D.new()                 # kartki widoczne z przodu i z boku
		var pb := BoxMesh.new()
		pb.size = Vector3(w - 0.015, h * 0.72, dpt - 0.012)
		pg.mesh = pb
		pg.material_override = pages
		pg.position = Vector3(0.01, 0, 0.008)
		book.add_child(pg)
		y += h
	return root


## Dołącza bryłę (BoxMesh, SphereMesh...) jako zwykłe trójkąty BEZ indeksów.
## (SurfaceTool.append_from dodałby tablicę indeksów obejmującą tylko tę bryłę,
## a wtedy ręcznie dodane trójkąty tej samej powierzchni przestają się rysować.)
static func _append(st: SurfaceTool, mesh: Mesh, xf: Transform3D) -> void:
	var arr := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx = arr[Mesh.ARRAY_INDEX]
	var nb := xf.basis.inverse().transposed()
	var order: Array = range(verts.size()) if idx == null or idx.is_empty() else Array(idx)
	for i in order:
		st.set_normal((nb * norms[i]).normalized())
		st.add_vertex(xf * verts[i])


static func _mat(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Wielokąt odsunięty do środka o d (krawędzie przesunięte równolegle).
static func _inset(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := poly.size()
	for i in n:
		var p0: Vector2 = poly[(i - 1 + n) % n]
		var p1: Vector2 = poly[i]
		var p2: Vector2 = poly[(i + 1) % n]
		var e1 := (p1 - p0).normalized()
		var e2 := (p2 - p1).normalized()
		var n1 := Vector2(-e1.y, e1.x)          # wielokąt przeciwnie do wskazówek: lewa strona = środek
		var n2 := Vector2(-e2.y, e2.x)
		out.append(p1 + (n1 + n2) * d / (1.0 + n1.dot(n2)))
	return out


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, hint: Vector3) -> void:
	var nrm := (b - a).cross(c - a).normalized()
	if nrm.dot(hint) < 0.0:
		nrm = -nrm
		var t := b
		b = c
		c = t
	# Godot: przód = wierzchołki zgodnie z ruchem wskazówek zegara patrząc od strony normalnej
	for v in [a, c, b]:
		st.set_normal(nrm)
		st.add_vertex(v)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hint: Vector3) -> void:
	_tri(st, a, b, c, hint)
	_tri(st, a, c, d, hint)


static func _cap(st: SurfaceTool, poly: PackedVector2Array, z: float, hint: Vector3) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in range(0, idx.size(), 3):
		var a: Vector2 = poly[idx[i]]
		var b: Vector2 = poly[idx[i + 1]]
		var c: Vector2 = poly[idx[i + 2]]
		_tri(st, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), hint)


## Pas skośnych ścianek od obrysu `outer` (na głębokości z0) do `inner` (z1).
static func _ring(st: SurfaceTool, outer: PackedVector2Array, z0: float, inner: PackedVector2Array, z1: float) -> void:
	var n := outer.size()
	for i in n:
		var a: Vector2 = outer[i]
		var b: Vector2 = outer[(i + 1) % n]
		var c: Vector2 = inner[(i + 1) % n]
		var d: Vector2 = inner[i]
		var mid := (a + b) / 2.0
		var hint := Vector3(mid.x * 0.5, (mid.y - HEIGHT / 2.0) * 0.5, 1.0)
		_quad(st, Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(c.x, c.y, z1), Vector3(d.x, d.y, z1), hint)


static func _box(st: SurfaceTool, size: Vector3, pos: Vector3, rot_z: float) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	_append(st, bm, Transform3D(Basis(Vector3.BACK, rot_z), pos))


## Pierścień (ucho kłódki) w płaszczyźnie XY: promień r, grubość drutu t.
static func _ring_xy(st: SurfaceTool, pos: Vector3, r: float, t: float) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = r - t
	tm.outer_radius = r + t
	tm.rings = 16
	tm.ring_segments = 8
	_append(st, tm, Transform3D(Basis(Vector3.RIGHT, PI / 2), pos))


static func _sphere(st: SurfaceTool, pos: Vector3, radii: Vector3) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 12
	sm.rings = 6
	_append(st, sm, Transform3D(Basis.from_scale(radii), pos))
