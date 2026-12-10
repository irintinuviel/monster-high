class_name Door3D
extends Node3D
## Drzwi do sali w korytarzu 3D (model wzorowany na drzwiach klas z Monster High):
## gruba drewniana rama z zaokrąglonym profilem i łukiem, drewniana czaszka na łuku,
## zielony witraż z pajęczyną nad poprzeczką, płycinowe skrzydło z gałką.
## `double = true` daje drzwi dwuskrzydłowe (wejście, katakumby).
## `style = "passage"`: otwarte kamienne przejście do innego korytarza (bez skrzydeł).
## `face`: ścieżka obrazka twarzy na tabliczce nad drzwiami (pokoje w akademiku).
##
## Animacja otwierania działa dla każdego modelu drzwi: model dodaje swoje skrzydła
## do `_hinges` (węzeł zawiasu + kąt otwarcia), a open() / close() / rattle()
## obracają po prostu wszystkie zawiasy. Nowy model = inna budowa w build(),
## animacje zostają te same.
##
## Węzeł stoi na powierzchni ściany, front drzwi patrzy w +Z (do korytarza).

const TEX_WOOD := preload("res://art/corridor/wood_smooth.png")
const TEX_WEB := preload("res://art/corridor/transom_web.png")
const TEX_PLANKS := preload("res://art/corridor/door_wood.png")
const TEX_STONE := preload("res://art/corridor/ceiling.png")
const WEB_ASPECT := 300.0 / 512.0     # wysokość / szerokość obrazka witraża
const WEB_BAND := 44.0 / 512.0        # prosty pas pod półkolem (część szerokości)

var data := {}
var width := 1.5
var double := false
var leaf_h := 2.35
var arch_top := 0.0
var _hinges: Array[Dictionary] = []          # {"node": Node3D, "angle": kąt otwarcia}
var _glow_mats: Array[StandardMaterial3D] = []


func build(d: Dictionary, label_font: Font) -> void:
	data = d
	if d.get("style", "") == "grand":
		_build_grand(d, label_font)
		return
	if d.get("style", "") == "passage":
		_build_passage(d, label_font)
		return
	double = d.get("double", false)
	width = d.get("width", 2.3 if double else 1.5)
	var r := width / 2.0
	var spring := leaf_h + 0.1 + WEB_BAND * width     # gdzie zaczyna się łuk
	arch_top = spring + r
	var t := 0.11                                      # promień profilu ramy
	var big_r := r + t * 0.7

	var frame_mat := _wood(Color(1.2, 1.0, 0.85), 0.55)
	var leaf_mat := _wood(Color(0.85, 0.7, 0.6), 0.7)
	var panel_mat := _wood(Color(0.95, 0.8, 0.68), 0.6)
	var groove := StandardMaterial3D.new()
	groove.albedo_color = Color(0.22, 0.13, 0.08)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.35, 0.27, 0.15)
	metal.metallic = 0.8
	metal.roughness = 0.35
	_glow_mats = [leaf_mat, panel_mat]

	# ciemność za drzwiami (widać ją po otwarciu)
	var dark := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(width, leaf_h)
	dark.mesh = qm
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.01, 0.0, 0.02)
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.material_override = dm
	dark.position = Vector3(0, leaf_h / 2.0, 0.09)   # przed boazerią ściany (0.08)
	add_child(dark)

	# witraż z pajęczyną nad poprzeczką
	var glass := MeshInstance3D.new()
	var gq := QuadMesh.new()
	gq.size = Vector2(width, width * WEB_ASPECT)
	glass.mesh = gq
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = TEX_WEB
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	gm.emission_enabled = true
	gm.emission_texture = TEX_WEB
	gm.emission_energy_multiplier = 0.45
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.material_override = gm
	glass.position = Vector3(0, leaf_h + 0.1 + gq.size.y / 2.0, 0.06)
	add_child(glass)

	# poprzeczka nad skrzydłem
	_box(self, Vector3(width + 0.04, 0.1, 0.14), Vector3(0, leaf_h + 0.05, 0.08), frame_mat)

	# rama: łuk (połowa torusa) + dwa słupki o okrągłym profilu
	var frame := CSGCombiner3D.new()
	add_child(frame)
	var torus := CSGTorus3D.new()
	torus.inner_radius = big_r - t
	torus.outer_radius = big_r + t
	torus.sides = 40
	torus.ring_sides = 10
	torus.rotation_degrees = Vector3(90, 0, 0)
	torus.position = Vector3(0, spring, 0.1)
	torus.material = frame_mat
	frame.add_child(torus)
	var cut := CSGBox3D.new()
	cut.operation = CSGShape3D.OPERATION_SUBTRACTION
	cut.size = Vector3(big_r * 2 + 1, big_r + t + 0.1, 1)
	cut.position = Vector3(0, spring - (big_r + t + 0.1) / 2.0, 0.1)
	frame.add_child(cut)
	for sx in [-1.0, 1.0]:
		var post := CSGCylinder3D.new()
		post.radius = t
		post.height = spring
		post.sides = 10
		post.position = Vector3(sx * big_r, spring / 2.0, 0.1)
		post.material = frame_mat
		frame.add_child(post)
	frame.scale = Vector3(1, 1, 0.8)

	# drewniana czaszka na łuku (po prawej, jak na wzorze)
	var a := deg_to_rad(52.0)
	var skull := CSGCombiner3D.new()
	skull.position = Vector3(cos(a) * big_r, spring + sin(a) * big_r, 0.17)
	skull.rotation.z = -0.35
	skull.scale = Vector3.ONE * 1.6
	add_child(skull)
	var skull_mat := _wood(Color(1.1, 0.9, 0.78), 0.5)
	var head := CSGSphere3D.new()
	head.radius = 0.15
	head.radial_segments = 16
	head.rings = 10
	head.material = skull_mat
	skull.add_child(head)
	var jaw := CSGBox3D.new()
	jaw.size = Vector3(0.17, 0.1, 0.14)
	jaw.position = Vector3(0, -0.12, 0.02)
	jaw.material = skull_mat
	skull.add_child(jaw)
	for ex in [-0.055, 0.055]:
		var eye := CSGSphere3D.new()
		eye.operation = CSGShape3D.OPERATION_SUBTRACTION
		eye.radius = 0.045
		eye.position = Vector3(ex, -0.02, 0.13)
		eye.material = groove   # wnętrze oczodołów ciemne
		skull.add_child(eye)
	var nose := CSGSphere3D.new()
	nose.operation = CSGShape3D.OPERATION_SUBTRACTION
	nose.radius = 0.022
	nose.position = Vector3(0, -0.085, 0.14)
	nose.material = groove
	skull.add_child(nose)

	# skrzydła na zawiasach
	var leaves := [[-r, 1.0, width]] if not double else [[-r, 1.0, width / 2.0], [r, -1.0, width / 2.0]]
	for lf in leaves:
		var hinge := Node3D.new()
		hinge.position = Vector3(lf[0], 0, 0.13)
		add_child(hinge)
		_hinges.append({"node": hinge, "angle": deg_to_rad(-95.0) * lf[1]})
		_build_leaf(hinge, lf[1], lf[2] - 0.01, leaf_mat, panel_mat, groove, metal)

	# bryła do celowania (nie obraca się razem ze skrzydłem)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width + 0.3, arch_top + 0.1, 0.3)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0, (arch_top + 0.1) / 2.0, 0.15)
	body.set_meta("door3d", self)
	add_child(body)

	# tabliczka z nazwą sali
	var plate := Label3D.new()
	plate.text = d.get("label", "")
	plate.font = label_font
	plate.font_size = 96
	plate.pixel_size = 0.0035
	plate.modulate = Color(1, 0.75, 0.9)
	plate.outline_modulate = Color(0.08, 0.02, 0.08)
	plate.outline_size = 18
	plate.position = Vector3(0, arch_top + 0.42, 0.25)
	add_child(plate)
	if d.has("face"):
		_face_plate(d.face, Vector3(0, arch_top + 1.05, 0.22))


## Okrągła tabliczka ze skulette ucznia (drzwi w akademiku, art/ui/skulettes/).
## Koło ikony zajmuje 70 % obrazka, uszy i skrzydła mogą wystawać poza nie.
func _face_plate(path: String, pos: Vector3) -> void:
	var tex: Texture2D = load(path)
	if tex == null:
		return
	const ICON := 0.78                                 # bok obrazka (m)
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.95, 0.35, 0.7)
	frame.emission_enabled = true
	frame.emission = Color(0.6, 0.15, 0.45)
	frame.emission_energy_multiplier = 0.4
	var ring := MeshInstance3D.new()                    # różowy rant wokół koła
	var cyl := CylinderMesh.new()
	cyl.top_radius = ICON * 0.35 + 0.035
	cyl.bottom_radius = cyl.top_radius
	cyl.height = 0.04
	cyl.radial_segments = 48
	ring.mesh = cyl
	ring.material_override = frame
	ring.rotation.x = PI / 2
	ring.position = pos - Vector3(0, 0, 0.03)
	add_child(ring)
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(ICON, ICON)
	face.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.35
	face.material_override = m
	face.position = pos
	add_child(face)


## Otwarte przejście do kolejnego korytarza: kamienny ostrołuk, w środku mrok.
func _build_passage(d: Dictionary, label_font: Font) -> void:
	width = d.get("width", 2.6)
	var hs := 3.0                                    # wysokość do początku łuku
	var r := width / 2.0
	arch_top = hs + r * 1.25
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = TEX_STONE
	stone.albedo_color = Color(1.5, 1.3, 2.2)
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.6
	stone.roughness = 0.75
	_glow_mats = [stone]
	# mrok przejścia (ostrołuk)
	var dark := MeshInstance3D.new()
	var shape := _pointed(width, hs, r * 1.25)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	var idx := Geometry2D.triangulate_polygon(shape)
	for k in idx:
		verts.append(Vector3(shape[k].x, shape[k].y, 0.09))
	arr[Mesh.ARRAY_VERTEX] = verts
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	dark.mesh = am
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.03, 0.01, 0.06)
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.material_override = dm
	add_child(dark)
	# słupy i łuk z kamiennych bloków
	for sx in [-1.0, 1.0]:
		_box(self, Vector3(0.4, hs, 0.5), Vector3(sx * (r + 0.2), hs / 2.0, 0.2), stone)
	var steps := 10
	for side in [-1.0, 1.0]:
		for k in steps:
			var t0 := float(k) / steps
			var t1 := float(k + 1) / steps
			var p0 := _arc_point(side, t0, width, hs, r * 1.25)
			var p1 := _arc_point(side, t1, width, hs, r * 1.25)
			var seg := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(p0.distance_to(p1) + 0.06, 0.4, 0.5)
			seg.mesh = bm
			seg.material_override = stone
			var mid := (p0 + p1) / 2.0
			var centre := Vector2(-side * (r * 1.25 - width / 2.0), hs)
			mid += (mid - centre).normalized() * 0.2      # blok leży na zewnątrz otworu
			seg.position = Vector3(mid.x, mid.y, 0.2)
			seg.rotation.z = (p1 - p0).angle()
			add_child(seg)
	# bryła do celowania
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, arch_top, 0.3)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0, arch_top / 2.0, 0.15)
	body.set_meta("door3d", self)
	add_child(body)
	var plate := Label3D.new()
	plate.text = d.get("label", "")
	plate.font = label_font
	plate.font_size = 110
	plate.pixel_size = 0.0035
	plate.modulate = Color(0.85, 0.95, 1.0)
	plate.outline_modulate = Color(0.08, 0.02, 0.08)
	plate.outline_size = 18
	plate.position = Vector3(0, arch_top + 0.45, 0.3)
	add_child(plate)


## Punkt na ostrołuku (side -1 lewa, +1 prawa połowa; t 0 = dół, 1 = szczyt).
func _arc_point(side: float, t: float, w: float, hs: float, r: float) -> Vector2:
	var c := r - w / 2.0                     # środek okręgu przesunięty na drugą stronę
	var a_max := acos(c / r)
	var a := lerpf(0.0, a_max, t)
	return Vector2(side * (-c + cos(a) * r), hs + sin(a) * r)


## Wielkie drzwi do holu (jak na tle holu): ostrołuk, dwa skrzydła z desek,
## żelazne okucia z nitami i kołatki, kamienna rama z klińców i zwornika.
func _build_grand(d: Dictionary, label_font: Font) -> void:
	width = d.get("width", 2.6)
	var w := width
	var hs := 2.9                     # wysokość, na której zaczyna się łuk
	var big_r := w * 0.75             # promień łuków ostrołuku
	var c_off := big_r - w / 2.0      # środki łuków są przesunięte o tyle od osi
	var apex := hs + sqrt(big_r * big_r - c_off * c_off)
	arch_top = apex
	leaf_h = hs

	var plank := StandardMaterial3D.new()
	plank.albedo_texture = TEX_PLANKS
	plank.albedo_color = Color(0.78, 0.66, 0.62)
	plank.uv1_triplanar = true
	plank.uv1_scale = Vector3.ONE * 0.45
	plank.roughness = 0.8
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.14, 0.13, 0.16)
	iron.metallic = 0.7
	iron.roughness = 0.45
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = TEX_STONE
	stone.albedo_color = Color(2.0, 1.7, 2.6)
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.8
	stone.roughness = 0.75
	_glow_mats = [plank]

	var full := _pointed(w, hs, big_r)
	var dark := CSGPolygon3D.new()
	dark.polygon = full
	dark.depth = 0.02
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.01, 0.0, 0.02)
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.material = dm
	dark.position.z = 0.03
	add_child(dark)

	# dwa skrzydła w kształcie połówek ostrołuku, na zawiasach przy ościeżach
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * w / 2.0, 0, 0.1)
		add_child(hinge)
		_hinges.append({"node": hinge, "angle": deg_to_rad(95.0) * side})
		var half := PackedVector2Array()
		for p in full:
			if side < 0 and p.x <= 0.001:
				half.append(Vector2(minf(p.x, -0.005) + w / 2.0, p.y))
			elif side > 0 and p.x >= -0.001:
				half.append(Vector2(maxf(p.x, 0.005) - w / 2.0, p.y))
		# domknij połówkę wzdłuż osi drzwi
		half = _close_half(half, side, w)
		var leaf := CSGPolygon3D.new()
		leaf.polygon = half
		leaf.depth = 0.1
		leaf.material = plank
		leaf.position.z = 0.05
		hinge.add_child(leaf)
		var lw := w / 2.0
		var inward: float = -side      # od zawiasu w stronę osi drzwi
		# żelazne okucia: poziome pasy z rombową końcówką i nitami
		for y in [0.5, 1.6, 2.6]:
			var length := lw * 0.82
			_box(hinge, Vector3(length, 0.09, 0.03), Vector3(inward * length / 2.0, y, 0.07), iron)
			var tip := MeshInstance3D.new()
			var tb := BoxMesh.new()
			tb.size = Vector3(0.13, 0.13, 0.03)
			tip.mesh = tb
			tip.material_override = iron
			tip.rotation.z = PI / 4
			tip.position = Vector3(inward * length, y, 0.07)
			hinge.add_child(tip)
			var rx := 0.12
			while rx < length - 0.1:
				var rivet := MeshInstance3D.new()
				var rs := SphereMesh.new()
				rs.radius = 0.022
				rs.height = 0.03
				rivet.mesh = rs
				rivet.material_override = iron
				rivet.position = Vector3(inward * rx, y, 0.09)
				hinge.add_child(rivet)
				rx += 0.24
		# kołatka: okrągła płytka i pierścień przy osi drzwi
		var plate := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.08
		cm.bottom_radius = 0.08
		cm.height = 0.02
		plate.mesh = cm
		plate.material_override = iron
		plate.rotation.x = PI / 2
		plate.position = Vector3(inward * (lw - 0.22), 1.25, 0.065)
		hinge.add_child(plate)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.085
		tm.outer_radius = 0.115
		ring.mesh = tm
		ring.material_override = iron
		ring.rotation.x = PI / 2
		ring.position = Vector3(inward * (lw - 0.22), 1.12, 0.09)
		hinge.add_child(ring)

	# kamienna rama: ościeża z bloków + łuk z klińców i zwornik
	for side in [-1.0, 1.0]:
		var y := 0.0
		var k := 0
		while y < hs - 0.05:
			var bh := minf(0.55, hs - y)
			var bw := 0.42 if k % 2 == 0 else 0.32
			_box(self, Vector3(bw, bh - 0.03, 0.42), Vector3(side * (w / 2.0 + bw / 2.0), y + bh / 2.0, 0.12), stone)
			y += bh
			k += 1
	var a_apex := acos(c_off / big_r)
	for side in [-1.0, 1.0]:
		var centre := Vector2(-side * c_off, hs)
		var steps := 6
		for i in steps:
			var t0 := float(i) / steps
			var t1 := float(i + 1) / steps
			var ang := lerpf(0.0, a_apex, (t0 + t1) / 2.0)
			var dir := Vector2(cos(ang) * side, sin(ang))
			var pos := centre + dir * (big_r + 0.2)
			var vous := MeshInstance3D.new()
			var vb := BoxMesh.new()
			vb.size = Vector3(0.4, big_r * a_apex / steps - 0.03, 0.42)
			vous.mesh = vb
			vous.material_override = stone
			vous.position = Vector3(pos.x, pos.y, 0.12)
			vous.rotation.z = atan2(dir.y, dir.x) if side > 0 else atan2(dir.y, dir.x) - PI
			add_child(vous)
	_box(self, Vector3(0.38, 0.55, 0.5), Vector3(0, apex + 0.12, 0.14), stone)

	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w + 0.8, apex + 0.3, 0.4)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0, (apex + 0.3) / 2.0, 0.2)
	body.set_meta("door3d", self)
	add_child(body)

	var plate_label := Label3D.new()
	plate_label.text = d.get("label", "")
	plate_label.font = label_font
	plate_label.font_size = 110
	plate_label.pixel_size = 0.0035
	plate_label.modulate = Color(1, 0.75, 0.9)
	plate_label.outline_modulate = Color(0.08, 0.02, 0.08)
	plate_label.outline_size = 18
	plate_label.position = Vector3(0, apex + 0.75, 0.3)
	add_child(plate_label)


## Ostrołuk szerokości w: prostokąt do wysokości hs i dwa łuki o promieniu r.
func _pointed(w: float, hs: float, r: float, steps := 14) -> PackedVector2Array:
	var c_off := r - w / 2.0
	var a_apex := acos(c_off / r)
	var pts := PackedVector2Array([Vector2(-w / 2.0, 0), Vector2(w / 2.0, 0)])
	for i in steps + 1:                         # prawy łuk (środek po lewej)
		var a := lerpf(0.0, a_apex, float(i) / steps)
		pts.append(Vector2(-c_off + cos(a) * r, hs + sin(a) * r))
	for i in range(1, steps + 1):               # lewy łuk (środek po prawej)
		var a := lerpf(PI - a_apex, PI, float(i) / steps)
		pts.append(Vector2(c_off + cos(a) * r, hs + sin(a) * r))
	return pts


## Połówka ostrołuku jako zamknięty wielokąt w układzie zawiasu.
func _close_half(pts: PackedVector2Array, side: float, w: float) -> PackedVector2Array:
	# punkty z _pointed odfiltrowane do jednej strony; dokładamy krawędź wzdłuż osi
	var axis_x := (0.0 + w / 2.0) if side < 0 else (0.0 - w / 2.0)
	var top := 0.0
	for p in pts:
		top = maxf(top, p.y)
	var out := PackedVector2Array()
	for p in pts + PackedVector2Array([Vector2(axis_x, top), Vector2(axis_x, 0)]):
		var dup := false
		for q in out:
			if q.distance_to(p) < 0.01:
				dup = true
				break
		if not dup:
			out.append(p)
	# uporządkuj wierzchołki wokół środka, żeby wielokąt był prosty
	var c := Vector2.ZERO
	for p in out:
		c += p
	c /= out.size()
	var arr := Array(out)
	arr.sort_custom(func(a, b): return atan2(a.y - c.y, a.x - c.x) < atan2(b.y - c.y, b.x - c.x))
	return PackedVector2Array(arr)


func _build_leaf(hinge: Node3D, dir: float, lw: float, leaf_mat: Material, panel_mat: Material,
		groove: Material, metal: Material) -> void:
	var cx := dir * lw / 2.0
	_box(hinge, Vector3(lw, leaf_h - 0.02, 0.06), Vector3(cx, leaf_h / 2.0, 0), leaf_mat)
	# płyciny: górne wysokie, dolne niskie (1 lub 2 kolumny)
	var cols := 2 if lw > 1.2 else 1
	var margin := 0.13
	var gap := 0.1
	var pw := (lw - 2 * margin - (cols - 1) * gap) / cols
	# [dół płyciny, wysokość]: górna wysoka, dolna niska
	var rows := [[leaf_h * 0.43, leaf_h * 0.48], [leaf_h * 0.07, leaf_h * 0.3]]
	for face in [1.0, -1.0]:
		for c in cols:
			var px := dir * (margin + pw / 2.0 + c * (pw + gap))
			for row in rows:
				var py: float = row[0] + row[1] / 2.0
				_box(hinge, Vector3(pw + 0.05, row[1] + 0.05, 0.012), Vector3(px, py, face * 0.031), groove)
				_box(hinge, Vector3(pw, row[1], 0.02), Vector3(px, py, face * 0.036), panel_mat)
		# gałka przy wolnej krawędzi
		var knob := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.05
		sm.height = 0.09
		knob.mesh = sm
		knob.material_override = metal
		knob.position = Vector3(dir * (lw - 0.12), 1.05, face * 0.07)
		hinge.add_child(knob)


func _wood(tint: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = TEX_WOOD
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.8
	m.roughness = rough
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


# ---------- podświetlenie i animacje (wspólne dla wszystkich modeli) ----------

func set_glow(on: bool) -> void:
	for m in _glow_mats:
		m.emission_enabled = on
		m.emission = Color(1.0, 0.25, 0.65)
		m.emission_energy_multiplier = 0.3


## Otwórz wszystkie skrzydła (rozpędzenie i wyhamowanie, lekkie odbicie na końcu).
func open(time := 0.75) -> void:
	if _hinges.is_empty():
		return
	var tw := create_tween().set_parallel()
	for h in _hinges:
		tw.tween_property(h.node, "rotation:y", h.angle, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished


func close(time := 0.5) -> void:
	if _hinges.is_empty():
		return
	var tw := create_tween().set_parallel()
	for h in _hinges:
		tw.tween_property(h.node, "rotation:y", 0.0, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw.finished


## Zamknięte drzwi: szarpnięcie za klamkę, skrzydło lekko drga.
func rattle() -> void:
	if _hinges.is_empty():
		return
	var tw := create_tween()
	for k in 4:
		var amp := deg_to_rad(2.5) * (1.0 - k * 0.2)
		for target in [amp, 0.0]:
			for i in _hinges.size():
				var h: Dictionary = _hinges[i]
				# pierwszy zawias otwiera krok, pozostałe ruszają równocześnie z nim
				var tt := tw if i == 0 else tw.parallel()
				tt.tween_property(h.node, "rotation:y", signf(h.angle) * target, 0.05)
	await tw.finished
