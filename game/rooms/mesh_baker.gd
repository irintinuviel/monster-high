class_name MeshBaker
## Łączy nieruchomą geometrię korytarza (tysiące małych MeshInstance3D) w kilkaset
## siatek: jedna na (materiał, kratka CELL x CELL m). Zamiast ~2000 wywołań rysowania na klatkę
## zostaje kilkaset - korytarz nie szarpie na słabszych kartach.
##
## Kratki zamiast jednej wielkiej siatki: renderer Compatibility oświetla obiekt najwyżej kilkoma
## najbliższymi lampami, więc siatka na cały korytarz gubiłaby światła.
##
## Oryginały zostają w drzewie (kolizje, meta, skrypty), tylko przestają być rysowane
## (RenderingServer.instance_set_visible - nie chowa dzieci, np. lamp i duszków).
## Pomijane: poddrzewa z listy `skip` (skrzydła drzwi, postacie, gracz), węzły z meta "no_bake",
## materiały billboard i ShaderMaterial. Lustrzane odbicia (ujemna skala) dostają odwróconą
## kolejność wierzchołków trójkątów, żeby ściany nie znikały.

const CELL := 8.0
static var enabled := true        # do porównań (testy)


static func bake(root: Node3D, skip: Array = []) -> int:
	if not enabled:
		return 0
	var skip_ids := {}
	for n in skip:
		if is_instance_valid(n):
			skip_ids[n.get_instance_id()] = true
	var inv := root.global_transform.affine_inverse()
	var groups := {}          # klucz -> {"mat": Material, "st": SurfaceTool, "n": int}
	var mat_keys := {}        # id materiału -> klucz (te same ustawienia = jedna grupa)
	var hidden: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node != root and (skip_ids.has(node.get_instance_id()) or node.has_meta("no_bake")):
			continue
		if node is Node3D and not (node as Node3D).visible:
			continue
		if node is CSGShape3D:
			continue            # bryły CSG zostają jak są (po scaleniu wychodziły przestawione)
		if node is MeshInstance3D:
			if _add_mesh(node as MeshInstance3D, inv, groups, mat_keys):
				hidden.append(node)
		for c in node.get_children():
			stack.append(c)
	if groups.is_empty():
		return 0
	var holder := Node3D.new()
	holder.name = "BakedGeometry"
	root.add_child(holder)
	for key in groups:
		var g: Dictionary = groups[key]
		var st: SurfaceTool = g.st
		st.set_material(g.mat)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	for n in hidden:
		RenderingServer.instance_set_visible((n as VisualInstance3D).get_instance(), false)
		n.set_meta("baked", true)
	return groups.size()


static func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


static func _mat_key(mat: Material, mat_keys: Dictionary) -> String:
	var id := mat.get_instance_id()
	if mat_keys.has(id):
		return mat_keys[id]
	var k := ""
	if mat is StandardMaterial3D and not CorridorProps.water_materials.has(mat):
		var parts: PackedStringArray = []
		for p in mat.get_property_list():
			if p.usage & PROPERTY_USAGE_STORAGE and not str(p.name).begins_with("resource_"):
				var v = mat.get(p.name)
				parts.append(str(v.get_instance_id()) if v is Object else var_to_str(v))
		k = "S" + str(hash("|".join(parts)))
	else:
		k = "I" + str(id)    # woda (przesuwane UV) i inne: każdy materiał osobno
	mat_keys[id] = k
	return k


static func _bakeable_mat(mat: Material) -> bool:
	if mat == null or mat is ShaderMaterial:
		return false
	if mat is BaseMaterial3D and (mat as BaseMaterial3D).billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
		return false
	return true


static func _add_mesh(mi: MeshInstance3D, inv: Transform3D, groups: Dictionary, mat_keys: Dictionary) -> bool:
	var mesh := mi.mesh
	if mesh == null or mi.get_script() != null:
		return false
	var xf := inv * mi.global_transform
	if is_zero_approx(xf.basis.determinant()):
		return false
	for s in mesh.get_surface_count():
		if not _bakeable_mat(mi.get_active_material(s)):
			return false
	_lower_detail(mesh)
	var cell := _cell(xf * mesh.get_aabb().get_center())
	for s in mesh.get_surface_count():
		_append(groups, mat_keys, mi.get_active_material(s), cell, mesh, s, xf)
	return true


static func _append(groups: Dictionary, mat_keys: Dictionary, mat: Material, cell: Vector2i,
		mesh: Mesh, surface: int, xf: Transform3D) -> void:
	var key := "%s@%d,%d" % [_mat_key(mat, mat_keys), cell.x, cell.y]
	if not groups.has(key):
		var st := SurfaceTool.new()
		groups[key] = {"mat": mat, "st": st, "n": 0}
	var g: Dictionary = groups[key]
	if xf.basis.determinant() < 0.0:
		(g.st as SurfaceTool).append_from(_flipped(mesh, surface, xf), 0, Transform3D.IDENTITY)
	else:
		(g.st as SurfaceTool).append_from(mesh, surface, xf)
	g.n += 1


## Powierzchnia po przekształceniu z ujemną skalą: wierzchołki już na miejscu, trójkąty
## w odwrotnej kolejności (inaczej renderer bierze przód za tył i ściana znika).
static func _flipped(mesh: Mesh, surface: int, xf: Transform3D) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(surface)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] = xf * verts[i]
	arr[Mesh.ARRAY_VERTEX] = verts
	var nb := xf.basis.inverse().transposed()
	if arr[Mesh.ARRAY_NORMAL] is PackedVector3Array and not (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).is_empty():
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in nr.size():
			nr[i] = (nb * nr[i]).normalized()
		arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_TANGENT] = null
	var idx: PackedInt32Array
	if arr[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		idx = arr[Mesh.ARRAY_INDEX]
	else:
		idx = PackedInt32Array(range(verts.size()))
	for t in range(0, idx.size() - 2, 3):
		var tmp := idx[t + 1]
		idx[t + 1] = idx[t + 2]
		idx[t + 2] = tmp
	arr[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


## Kule i walce z domyślnym, bardzo gęstym podziałem (64 x 32) - przy małych ozdobach to
## tysiące trójkątów na sztukę, których nie widać. Duże bryły zostają gładsze.
static func _lower_detail(mesh: Mesh) -> void:
	if mesh is SphereMesh:
		var m := mesh as SphereMesh
		if m.radial_segments == 64:
			var big := m.radius > 0.5
			m.radial_segments = 32 if big else 16
			m.rings = 16 if big else 8
	elif mesh is CylinderMesh:
		var c := mesh as CylinderMesh
		if c.radial_segments == 64:
			c.radial_segments = 32 if maxf(c.top_radius, c.bottom_radius) > 0.5 else 16
			c.rings = 0
	elif mesh is TorusMesh:
		var t := mesh as TorusMesh
		if t.rings == 64:
			t.rings = 32
			t.ring_segments = 12
	elif mesh is CapsuleMesh:
		var k := mesh as CapsuleMesh
		if k.radial_segments == 64:
			k.radial_segments = 16
			k.rings = 8
