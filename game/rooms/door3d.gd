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
const TEX_WALL := preload("res://art/corridor/stone_blocks.png")
const WEB_ASPECT := 300.0 / 512.0     # wysokość / szerokość obrazka witraża
const WEB_BAND := 44.0 / 512.0        # prosty pas pod półkolem (część szerokości)

## Na którym stopniu schodów gra przenosi na inne piętro.
const ZONE_STEP := 4.5

var data := {}
var width := 1.5
var double := false
var leaf_h := 2.35
var arch_top := 0.0
var _hinges: Array[Dictionary] = []          # {"node": Node3D, "angle": kąt otwarcia}
var _glow_mats: Array[StandardMaterial3D] = []
var _armed := false                          # wejście w łuk schodów działa dopiero, gdy gracz był poza nim

## Gracz wszedł w łuk ze schodami (przejście bez klikania).
signal walked_in


func build(d: Dictionary, label_font: Font) -> void:
	data = d
	if d.get("style", "") == "grand":
		_build_grand(d, label_font)
		_header_sign(d)
		return
	if d.get("style", "") == "passage":
		_build_passage(d, label_font)
		return
	if d.get("style", "") == "dorms":
		_build_dorms(d, label_font)
		return
	if d.get("style", "") == "crypt":
		_build_crypt(d)
		return
	if d.get("style", "") == "plain":
		_build_plain(d)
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
	if d.has("face"):
		_face_plate(d.face, Vector3(0, arch_top + 1.05, 0.22))
	# kwadratowa tabliczka z ikoną sali obok drzwi (po prawej, na wysokości oczu)
	if d.has("icon"):
		_icon_plate(d.icon, Vector3(r + 0.75, 1.75, 0.0))


## Proste drzwi (np. toalety): prostokątne skrzydło z płycinami w drewnianej ramie
## z gzymsem, bez łuku i witraża; nad drzwiami mała lampka.
func _build_plain(d: Dictionary) -> void:
	width = d.get("width", 1.3)
	leaf_h = 3.0                  # wyższe niż sale (ich skrzydło 2,35 m + witraż), ale bez łuku i okna
	arch_top = leaf_h + 0.35
	var w := width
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

	var dark := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w, leaf_h)
	dark.mesh = qm
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.01, 0.0, 0.02)
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.material_override = dm
	dark.position = Vector3(0, leaf_h / 2.0, 0.09)
	add_child(dark)
	# rama: dwa słupki, nadproże i gzyms
	for sx in [-1.0, 1.0]:
		_box(self, Vector3(0.14, leaf_h + 0.1, 0.2), Vector3(sx * (w / 2.0 + 0.07), (leaf_h + 0.1) / 2.0, 0.1), frame_mat)
	_box(self, Vector3(w + 0.34, 0.18, 0.22), Vector3(0, leaf_h + 0.12, 0.11), frame_mat)
	_box(self, Vector3(w + 0.5, 0.07, 0.3), Vector3(0, leaf_h + 0.24, 0.13), frame_mat)
	# skrzydło
	var hinge := Node3D.new()
	hinge.position = Vector3(-w / 2.0, 0, 0.13)
	add_child(hinge)
	_hinges.append({"node": hinge, "angle": deg_to_rad(-95.0)})
	_build_leaf(hinge, 1.0, w - 0.01, leaf_mat, panel_mat, groove, metal)
	# piktogram na skrzydle (np. syrena / tryton na toaletach) - obraca się razem z drzwiami
	if d.has("sign"):
		_icon_plate(d.sign, Vector3(w / 2.0, 1.72 + leaf_h / 4.0, 0.046), hinge, 0.42)   # 1/4 drzwi nad wysokością oczu
	# mała lampka nad drzwiami
	var lamp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.12
	lamp.mesh = sm
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(1.0, 0.85, 0.65)
	lm.emission_enabled = true
	lm.emission = Color(1.0, 0.75, 0.5)
	lm.emission_energy_multiplier = 1.2
	lamp.material_override = lm
	lamp.position = Vector3(0, leaf_h + 0.42, 0.2)
	add_child(lamp)
	_box(self, Vector3(0.12, 0.04, 0.2), Vector3(0, leaf_h + 0.3, 0.16), metal)

	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w + 0.3, arch_top + 0.1, 0.3)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0, (arch_top + 0.1) / 2.0, 0.15)
	body.set_meta("door3d", self)
	add_child(body)


## Szyld z nazwą sali nad drzwiami (np. ten sam, co wisi w środku sali): "header": ścieżka do PNG,
## "header_width": szerokość w metrach (domyślnie 2/3 szerokości drzwi). Wisi przed szczytem łuku.
func _header_sign(d: Dictionary) -> void:
	if not d.has("header"):
		return
	var tex: Texture2D = load(d.header)
	if tex == null:
		return
	var sw: float = d.get("header_width", width * 0.72)
	var sh := sw * tex.get_height() / tex.get_width()
	var q := QuadMesh.new()
	q.size = Vector2(sw, sh)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_color = Color(0.62, 0.58, 0.68)        # ciemniejszy, jak stary metal w półmroku korytarza
	m.roughness = 0.8
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = Vector3(0, arch_top - sh * 0.2, 0.44)
	add_child(mi)
	# dwa łańcuszki, na których wisi
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.14, 0.13, 0.16)
	iron.metallic = 0.7
	for sx in [-1.0, 1.0]:
		_box(self, Vector3(0.03, 0.5, 0.03), Vector3(sx * sw * 0.38, arch_top - sh * 0.2 + sh / 2.0 + 0.22, 0.44), iron)


## Kwadratowa tabliczka z dwukolorową ikoną sali (art/ui/room_icons/) w srebrnej ramce.
## parent: węzeł, do którego przyczepić (skrzydło drzwi, żeby obracało się razem z nim).
func _icon_plate(path: String, pos: Vector3, parent: Node3D = null, side := 0.5) -> void:
	if parent == null:
		parent = self
	var tex: Texture2D = load(path)
	if tex == null:
		return
	var SIDE := side                                   # bok ikony (m)
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color(0.78, 0.74, 0.84)
	silver.metallic = 0.85
	silver.roughness = 0.3
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.04, 0.16)
	_box(parent, Vector3(SIDE + 0.14, SIDE + 0.14, 0.05), pos + Vector3(0, 0, 0.025), silver)
	_box(parent, Vector3(SIDE + 0.04, SIDE + 0.04, 0.02), pos + Vector3(0, 0, 0.055), dark)
	for k in 4:                                        # nity w rogach ramki
		var rv := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.018
		sm.height = 0.024
		rv.mesh = sm
		rv.material_override = silver
		var sx := 1.0 if k % 2 == 0 else -1.0
		var sy := 1.0 if k < 2 else -1.0
		rv.position = pos + Vector3(sx * (SIDE / 2.0 + 0.035), sy * (SIDE / 2.0 + 0.035), 0.055)
		parent.add_child(rv)
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(SIDE, SIDE)
	face.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.9
	m.roughness = 0.6
	face.material_override = m
	face.position = pos + Vector3(0, 0, 0.067)
	parent.add_child(face)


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
	if d.has("stairs"):
		_build_stairs(d, hs, r * 1.25, stone)
	# mrok przejścia (ostrołuk)
	var dark := MeshInstance3D.new()
	var shape := _pointed(width, hs, r * 1.25)
	if d.has("stairs"):
		dark.visible = false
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
		# stoją o włos przed ścianą (z od 0.01): wspólne powierzchnie ze ścianą migotały
		_box(self, Vector3(0.39, hs, 0.5), Vector3(sx * (r + 0.2), hs / 2.0, 0.26), stone)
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
			seg.position = Vector3(mid.x, mid.y, 0.26)
			seg.rotation.z = (p1 - p0).angle()
			add_child(seg)
	# zwornik: zakrywa szczelinę między blokami obu połówek łuku
	_box(self, Vector3(0.46, 0.62, 0.52), Vector3(0, arch_top + 0.16, 0.26), stone)
	# bryła do celowania
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, arch_top, 0.3)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0, arch_top / 2.0, 0.15)
	body.set_meta("door3d", self)
	if d.has("stairs"):
		# łuk ze schodami: tylko do celowania, gracz przez niego przechodzi (warstwa 2)
		body.collision_layer = 2
	add_child(body)


## Schody za przejściem ("stairs": "up" / "down"): ściana wokół ostrołuku zasłania otwór
## w ścianie korytarza, za nią kamienna klatka - stopnie z kamiennych bloków,
## na podeście świecznik i kolejny mroczny ostrołuk (schody skręcają).
func _build_stairs(d: Dictionary, hs: float, arc_r: float, stone: StandardMaterial3D) -> void:
	var up: bool = d.get("stairs", "up") != "down"
	var wall_h: float = d.get("wall_height", 5.4)
	var wall: Material = d.get("wall_mat", null)
	if wall == null:
		var wm := StandardMaterial3D.new()
		wm.albedo_texture = TEX_WALL
		wm.uv1_triplanar = true
		wm.uv1_world_triplanar = true
		wm.uv1_scale = Vector3.ONE * 0.33
		wall = wm
	var hole := width + 0.8
	# ściana z wyciętym ostrołukiem (wypełnia otwór w ścianie korytarza)
	var csg := CSGCombiner3D.new()
	var wb := CSGBox3D.new()
	wb.size = Vector3(hole, wall_h, 0.4)
	wb.position = Vector3(0, wall_h / 2.0, -0.2)
	wb.material = wall
	csg.add_child(wb)
	var cut := CSGPolygon3D.new()
	cut.polygon = _pointed(width, hs, arc_r)
	cut.depth = 0.8
	cut.position.z = 0.2
	cut.operation = CSGShape3D.OPERATION_SUBTRACTION
	csg.add_child(cut)
	add_child(csg)

	var dim := StandardMaterial3D.new()          # ciemniejszy kamień klatki schodowej
	dim.albedo_texture = TEX_WALL
	dim.albedo_color = Color(0.55, 0.5, 0.68)
	dim.uv1_triplanar = true
	dim.uv1_scale = Vector3.ONE * 0.33
	dim.roughness = 0.9
	var step_mat := StandardMaterial3D.new()     # stopnie z kamiennych bloków jak ściany
	step_mat.albedo_texture = TEX_WALL
	step_mat.albedo_color = Color(0.85, 0.8, 0.95)
	step_mat.uv1_triplanar = true
	step_mat.uv1_world_triplanar = true
	step_mat.uv1_scale = Vector3.ONE * 0.33
	step_mat.roughness = 0.85
	var edge := StandardMaterial3D.new()          # ciemniejsza krawędź stopnia
	edge.albedo_texture = TEX_WALL
	edge.albedo_color = Color(0.5, 0.45, 0.62)
	edge.uv1_triplanar = true
	edge.uv1_scale = Vector3.ONE * 0.33
	edge.roughness = 0.9
	var inner := width / 2.0
	var steps := 15
	var rise := 0.19 * (1.0 if up else -1.0)
	var run := 0.34
	var z0 := -0.55                              # pierwszy stopień tuż za ścianą
	var land_y := rise * steps
	var deep := z0 - run * steps - 2.4           # tylna ściana podestu
	var low := minf(0.0, land_y) - 0.4
	var ceil_y := maxf(hs + arc_r, land_y + 3.6) + 0.6
	# boczne ściany, sufit, tylna ściana
	var back := -0.4                             # tylna powierzchnia ściany z łukiem
	for sx in [-1.0, 1.0]:
		_box(self, Vector3(0.4, ceil_y - low, back - deep), Vector3(sx * (inner + 0.2), (ceil_y + low) / 2.0, (back + deep) / 2.0), dim)
	_box(self, Vector3(width + 0.8, 0.4, back - deep), Vector3(0, ceil_y + 0.2, (back + deep) / 2.0), dim)
	_box(self, Vector3(width + 0.8, ceil_y - low, 0.4), Vector3(0, (ceil_y + low) / 2.0, deep - 0.2), dim)
	# posadzka przy wejściu i stopnie - osobne bryły, które się nie nakładają
	# (nakładające się ściany migotały), o włos węższe niż klatka
	var sw := width - 0.04
	_box(self, Vector3(sw, 0.2, -z0 + 0.1), Vector3(0, -0.12, z0 / 2.0), step_mat)
	for k in steps:
		var top := rise * (k + 1)
		var zf := z0 - run * k                   # przednia krawędź stopnia
		var y_bottom := (rise * k - 0.2) if not up else 0.0
		var hgt := top - y_bottom if up else 0.2
		var cy := (top + y_bottom) / 2.0 if up else top - 0.1
		_box(self, Vector3(sw, hgt, run), Vector3(0, cy, zf - run / 2.0), step_mat)
		# krawędź stopnia: lekko wystaje ponad stopień i przed niego
		_box(self, Vector3(sw + 0.01, 0.05, 0.06), Vector3(0, top - 0.022, zf - 0.025), edge)
	var land_len := -(deep - (z0 - run * steps))
	if not up:                                   # podest na dole
		_box(self, Vector3(sw, 0.2, land_len), Vector3(0, land_y - 0.1, (z0 - run * steps + deep) / 2.0), step_mat)
	else:
		_box(self, Vector3(sw, land_y, land_len), Vector3(0, land_y / 2.0, (z0 - run * steps + deep) / 2.0), step_mat)
	# kolizje: posadzka, pochylnia po stopniach, podest i ściany - da się wejść na schody
	_col(Vector3(width, 0.2, -z0 + 0.3), Transform3D(Basis(), Vector3(0, -0.1, z0 / 2.0 + 0.1)))
	var zs := z0 + run * 0.5
	var ze := zs - run * steps
	var ramp_len := Vector2(zs - ze, land_y).length()
	var ang := atan2(land_y, zs - ze)
	var rb := Basis(Vector3.RIGHT, ang)
	_col(Vector3(width, 0.2, ramp_len), Transform3D(rb, Vector3(0, land_y / 2.0, (zs + ze) / 2.0) - rb * Vector3(0, 0.1, 0)))
	_col(Vector3(width, 0.2, -(deep - ze)), Transform3D(Basis(), Vector3(0, land_y - 0.1, (ze + deep) / 2.0)))
	for sx in [-1.0, 1.0]:
		_col(Vector3(0.4, 8.0, back - deep), Transform3D(Basis(), Vector3(sx * (inner + 0.2), land_y / 2.0 + 2.0, (back + deep) / 2.0)))
	_col(Vector3(width + 0.8, 8.0, 0.4), Transform3D(Basis(), Vector3(0, land_y / 2.0 + 2.0, deep - 0.2)))
	var z_end := z0 - run * steps
	# na podeście: mroczny ostrołuk w lewej ścianie (schody skręcają) i świecznik
	var turn := MeshInstance3D.new()
	var tp := _pointed(1.6, 2.0, 1.0)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	for k in Geometry2D.triangulate_polygon(tp):
		verts.append(Vector3(tp[k].x, tp[k].y, 0.0))
	arr[Mesh.ARRAY_VERTEX] = verts
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	turn.mesh = am
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.03, 0.01, 0.06)
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	turn.material_override = dm
	turn.position = Vector3(-inner + 0.03, land_y, (z_end + deep) / 2.0)
	turn.rotation.y = PI / 2.0
	add_child(turn)
	var sconce_z := deep + 0.02
	var sc := Sconce3D.new()                   # kinkiet jak na sali rozpraw
	sc.position = Vector3(0, land_y + 1.9, sconce_z)
	sc.rotation.y = PI
	sc.scale = Vector3.ONE * 1.5
	add_child(sc)
	# strefa wejścia: wejście w łuk = przejście na inne piętro
	var zone := Area3D.new()
	var zcs := CollisionShape3D.new()
	var zb := BoxShape3D.new()
	zb.size = Vector3(width - 0.2, 4.0, 0.6)
	zcs.shape = zb
	zone.add_child(zcs)
	# kilka stopni w górę / w dół, zanim gra przeniesie na inne piętro
	zone.position = Vector3(0, rise * ZONE_STEP + 1.4, z0 - run * ZONE_STEP)
	zone.body_entered.connect(_on_zone_entered)
	zone.body_exited.connect(func(b: Node3D) -> void:
		if b is CharacterBody3D:
			_armed = true)
	add_child(zone)
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		if is_instance_valid(zone) and not zone.get_overlapping_bodies().any(func(b): return b is CharacterBody3D):
			_armed = true)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.55)
	lamp.light_energy = 2.2
	lamp.omni_range = 7.0
	lamp.position = Vector3(0, land_y + 2.2, sconce_z + 0.8)
	add_child(lamp)
	var fill := OmniLight3D.new()              # różowawe światło nad stopniami
	fill.light_color = Color(0.95, 0.6, 1.0)
	fill.light_energy = 0.9
	fill.omni_range = 5.0
	fill.position = Vector3(0, land_y / 2.0 + 2.6, (z0 + z_end) / 2.0)
	add_child(fill)


## Niewidoczna kolizja (StaticBody3D) w układzie drzwi.
func _col(size: Vector3, xf: Transform3D) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.transform = xf
	add_child(body)


func _on_zone_entered(b: Node3D) -> void:
	if b is CharacterBody3D and _armed:
		_armed = false
		walked_in.emit()


## Punkt na ostrołuku (side -1 lewa, +1 prawa połowa; t 0 = dół, 1 = szczyt).
func _arc_point(side: float, t: float, w: float, hs: float, r: float) -> Vector2:
	var c := r - w / 2.0                     # środek okręgu przesunięty na drugą stronę
	var a_max := acos(c / r)
	var a := lerpf(0.0, a_max, t)
	return Vector2(side * (-c + cos(a) * r), hs + sin(a) * r)


## Wielkie drzwi do holu (jak na tle holu): ostrołuk, dwa skrzydła z desek,
## żelazne okucia z nitami i kołatki, kamienna rama z klińców i zwornika.
func _build_grand(d: Dictionary, label_font: Font) -> void:
	width = d.get("width", 3.6)
	var w := width
	var hs := 2.8                     # wysokość, na której zaczyna się łuk
	var big_r := w * 0.6              # promień łuków ostrołuku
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
		for y in [0.45, 1.45, 2.45]:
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



## Wielkie dwuskrzydłowe drzwi do akademika: brązowe drewno z rzeźbionymi płycinami
## w kształcie trumien, skrzydła wypełniają cały ostrołuk, mosiężne klamki,
## kamienna rama z rzeźbioną czaszką na zworniku.
func _build_dorms(d: Dictionary, label_font: Font) -> void:
	width = d.get("width", 3.2)
	var w := width
	var hs := 2.75                    # wysokość skrzydeł = początek łuku
	var big_r := w * 0.62
	var c_off := big_r - w / 2.0
	var apex := hs + sqrt(big_r * big_r - c_off * c_off)
	arch_top = apex
	leaf_h = hs
	double = true

	# te same odcienie drewna co zwykłe drzwi (build)
	var lacquer := _wood(Color(0.85, 0.7, 0.6), 0.7)       # skrzydła
	var inset := _wood(Color(0.72, 0.58, 0.48), 0.7)       # wgłębienia płycin
	var pink := _wood(Color(1.2, 1.0, 0.85), 0.55)         # rzeźbione listwy (jaśniejsze drewno)
	var groove := StandardMaterial3D.new()
	groove.albedo_color = Color(0.22, 0.13, 0.08)
	var silver := StandardMaterial3D.new()                 # mosiądz
	silver.albedo_color = Color(0.45, 0.34, 0.18)
	silver.metallic = 0.8
	silver.roughness = 0.35
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = TEX_STONE
	stone.albedo_color = Color(2.0, 1.7, 2.6)
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.8
	stone.roughness = 0.75
	_glow_mats = [lacquer, inset, pink]

	# ciemność za skrzydłami (cały ostrołuk)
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

	# dwa skrzydła na zawiasach
	var lw := w / 2.0
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * w / 2.0, 0, 0.1)
		add_child(hinge)
		_hinges.append({"node": hinge, "angle": deg_to_rad(95.0) * side})
		var inward: float = -side
		var cx := inward * lw / 2.0
		# skrzydło w kształcie połówki ostrołuku
		var half := PackedVector2Array()
		for p in full:
			if side < 0 and p.x <= 0.001:
				half.append(Vector2(minf(p.x, -0.005) + w / 2.0, p.y))
			elif side > 0 and p.x >= -0.001:
				half.append(Vector2(maxf(p.x, 0.005) - w / 2.0, p.y))
		half = _close_half(half, side, w)
		var leaf := CSGPolygon3D.new()
		leaf.polygon = half
		leaf.depth = 0.09
		leaf.material = lacquer
		leaf.position.z = 0.045
		hinge.add_child(leaf)
		# rzeźbiona listwa w poprzek skrzydła, tam gdzie zaczyna się łuk
		_box(hinge, Vector3(lw - 0.12, 0.12, 0.03), Vector3(cx, hs + 0.05, 0.055), pink)
		_box(hinge, Vector3(lw - 0.08, 0.03, 0.02), Vector3(cx, hs - 0.03, 0.06), groove)
		# łukowa płycina w górnej części skrzydła
		var top_h := arch_top - hs
		var arc_p := PackedVector2Array()
		for p in half:
			if p.y > hs + 0.25:
				var px := p.x * 0.72 + inward * lw * 0.14
				arc_p.append(Vector2(px, hs + 0.2 + (p.y - hs - 0.2) * 0.7))
		if arc_p.size() >= 3:
			var ap := CSGPolygon3D.new()
			ap.polygon = arc_p
			ap.depth = 0.02
			ap.material = inset
			ap.position.z = 0.06
			hinge.add_child(ap)
		# pionowa listwa przy osi drzwi (spotkanie skrzydeł)
		_box(hinge, Vector3(0.05, hs + top_h * 0.8, 0.02), Vector3(inward * (lw - 0.04), (hs + top_h * 0.8) / 2.0, 0.05), pink)
		# płycina-trumna: rzeźbione obramowanie z ciemnym rowkiem, wgłębiony środek
		var pw := lw * 0.7
		var ph := hs * 0.5
		var py := hs * 0.38
		for layer in [[groove, 1.06, 0.046, 0.02], [pink, 1.0, 0.055, 0.025], [groove, 0.86, 0.066, 0.02], [inset, 0.8, 0.07, 0.02]]:
			var coffin := CSGPolygon3D.new()
			var sc: float = layer[1]
			var cw := pw * sc
			var chh := ph * sc
			var y0 := py + (ph - chh) / 2.0
			coffin.polygon = PackedVector2Array([
				Vector2(-0.3 * cw, y0 + chh), Vector2(0.3 * cw, y0 + chh),
				Vector2(0.5 * cw, y0 + 0.72 * chh), Vector2(0.27 * cw, y0),
				Vector2(-0.27 * cw, y0), Vector2(-0.5 * cw, y0 + 0.72 * chh)])
			coffin.depth = layer[3]
			coffin.material = layer[0]
			coffin.position = Vector3(cx, 0, layer[2])
			hinge.add_child(coffin)
		# dolna płycina w rzeźbionej ramce
		_box(hinge, Vector3(pw, hs * 0.16, 0.02), Vector3(cx, hs * 0.14, 0.05), pink)
		_box(hinge, Vector3(pw - 0.08, hs * 0.16 - 0.08, 0.02), Vector3(cx, hs * 0.14, 0.06), inset)
		# górna mała płycina
		_box(hinge, Vector3(pw, hs * 0.07, 0.02), Vector3(cx, hs * 0.94, 0.05), pink)
		# mosiężna klamka: pionowy drążek z kulkami na końcach
		var hx := inward * (lw - 0.2)
		_box(hinge, Vector3(0.05, 0.62, 0.05), Vector3(hx, 1.25, 0.13), silver)
		_box(hinge, Vector3(0.04, 0.04, 0.09), Vector3(hx, 1.5, 0.08), silver)
		_box(hinge, Vector3(0.04, 0.04, 0.09), Vector3(hx, 1.0, 0.08), silver)
		for ey in [0.94, 1.56]:
			var ball := MeshInstance3D.new()
			var bs := SphereMesh.new()
			bs.radius = 0.045
			bs.height = 0.09
			ball.mesh = bs
			ball.material_override = silver
			ball.position = Vector3(hx, ey, 0.13)
			hinge.add_child(ball)
		# zawiasy po stronie ściany
		for zy in [0.4, hs - 0.4]:
			_box(hinge, Vector3(0.34, 0.08, 0.03), Vector3(inward * 0.17, zy, 0.06), silver)

	# kamienna rama: ościeża z bloków + łuk z klińców, zwornik z rzeźbioną czaszką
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
		var steps := 7
		for i in steps:
			var ang := lerpf(0.0, a_apex, (i + 0.5) / steps)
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
	_box(self, Vector3(0.5, 0.6, 0.5), Vector3(0, apex + 0.12, 0.14), stone)
	var skull := CSGCombiner3D.new()
	skull.position = Vector3(0, apex + 0.14, 0.42)
	skull.scale = Vector3.ONE * 1.25
	add_child(skull)
	var head := CSGSphere3D.new()
	head.radius = 0.15
	head.radial_segments = 16
	head.rings = 10
	head.material = stone
	skull.add_child(head)
	var jaw := CSGBox3D.new()
	jaw.size = Vector3(0.17, 0.1, 0.14)
	jaw.position = Vector3(0, -0.12, 0.02)
	jaw.material = stone
	skull.add_child(jaw)
	for ex in [-0.055, 0.055]:
		var eye := CSGSphere3D.new()
		eye.operation = CSGShape3D.OPERATION_SUBTRACTION
		eye.radius = 0.045
		eye.position = Vector3(ex, -0.02, 0.13)
		eye.material = groove
		skull.add_child(eye)
	var nose := CSGSphere3D.new()
	nose.operation = CSGShape3D.OPERATION_SUBTRACTION
	nose.radius = 0.022
	nose.position = Vector3(0, -0.085, 0.14)
	nose.material = groove
	skull.add_child(nose)
	# ciepła poświata nad drzwiami
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, apex - 0.4, 1.2)
	glow.light_color = Color(1.0, 0.7, 0.5)
	glow.light_energy = 0.8
	glow.omni_range = 4.0
	add_child(glow)

	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w + 0.8, apex + 0.3, 0.4)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0, (apex + 0.3) / 2.0, 0.2)
	body.set_meta("door3d", self)
	add_child(body)



## Wielkie kamienne drzwi do katakumb: dwie ciężkie płyty w kształcie połówek ostrołuku
## z wyrzeźbionymi lancetami (wąskie gotyckie okienka) i obramowaniem, żelazne kółka,
## masywna rama z bloków, zwornik z rzeźbioną czaszką i kamienny próg.
func _build_crypt(d: Dictionary) -> void:
	width = d.get("width", 3.4)
	var w := width
	var hs := 2.6
	var big_r := w * 0.62
	var c_off := big_r - w / 2.0
	var apex := hs + sqrt(big_r * big_r - c_off * c_off)
	arch_top = apex
	leaf_h = hs
	double = true

	var slab := StandardMaterial3D.new()             # płyty drzwi
	slab.albedo_texture = TEX_STONE
	slab.albedo_color = Color(1.3, 1.2, 1.5)
	slab.uv1_triplanar = true
	slab.uv1_scale = Vector3.ONE * 0.9
	slab.roughness = 0.9
	var carve := StandardMaterial3D.new()            # wnętrze rzeźbień (ciemniejsze)
	carve.albedo_texture = TEX_STONE
	carve.albedo_color = Color(0.5, 0.45, 0.6)
	carve.uv1_triplanar = true
	carve.uv1_scale = Vector3.ONE * 0.9
	carve.roughness = 0.95
	var frame := StandardMaterial3D.new()            # rama (jak kamień korytarza)
	frame.albedo_texture = TEX_STONE
	frame.albedo_color = Color(1.6, 1.4, 2.1)
	frame.uv1_triplanar = true
	frame.uv1_scale = Vector3.ONE * 0.8
	frame.roughness = 0.8
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.12, 0.11, 0.14)
	iron.metallic = 0.7
	iron.roughness = 0.45
	_glow_mats = [slab]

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

	var lw := w / 2.0
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * w / 2.0, 0, 0.12)
		add_child(hinge)
		_hinges.append({"node": hinge, "angle": deg_to_rad(80.0) * side})
		var inward: float = -side
		var half := PackedVector2Array()
		for p in full:
			if side < 0 and p.x <= 0.001:
				half.append(Vector2(minf(p.x, -0.005) + w / 2.0, p.y))
			elif side > 0 and p.x >= -0.001:
				half.append(Vector2(maxf(p.x, 0.005) - w / 2.0, p.y))
		half = _close_half(half, side, w)
		var leaf := CSGPolygon3D.new()
		leaf.polygon = half
		leaf.depth = 0.18
		leaf.material = slab
		leaf.position.z = 0.09
		hinge.add_child(leaf)
		# obramowanie: wyżłobiony rowek wzdłuż krawędzi płyty
		var inner := PackedVector2Array()
		var cx := inward * lw / 2.0
		for p in half:
			inner.append(Vector2(cx + (p.x - cx) * 0.86, 0.12 + p.y * 0.93))
		var groove := CSGPolygon3D.new()
		groove.polygon = inner
		groove.depth = 0.012
		groove.material = carve
		groove.position.z = 0.1
		hinge.add_child(groove)
		var face := PackedVector2Array()
		for p in half:
			face.append(Vector2(cx + (p.x - cx) * 0.8, 0.2 + p.y * 0.89))
		var raised := CSGPolygon3D.new()
		raised.polygon = face
		raised.depth = 0.012
		raised.material = slab
		raised.position.z = 0.112
		hinge.add_child(raised)
		# dwa wyrzeźbione lancety (wąskie ostrołukowe okienka) w górnej części
		for k in 2:
			var lx := inward * lw * (0.3 + 0.38 * k) * 0.95
			var lan := _pointed(0.34, 0.95, 0.3, 8)
			var lp := PackedVector2Array()
			for p in lan:
				lp.append(Vector2(lx + p.x, 1.2 + p.y))
			var cut := CSGPolygon3D.new()
			cut.polygon = lp
			cut.depth = 0.015
			cut.material = carve
			cut.position.z = 0.125
			hinge.add_child(cut)
		# niski prostokątny panel na dole
		_box(hinge, Vector3(lw * 0.62, 0.55, 0.015), Vector3(cx, 0.6, 0.127), carve)
		_box(hinge, Vector3(lw * 0.52, 0.45, 0.015), Vector3(cx, 0.6, 0.135), slab)
		# żelazne kółko przy osi drzwi
		var plate := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.1
		cm.bottom_radius = 0.1
		cm.height = 0.03
		plate.mesh = cm
		plate.material_override = iron
		plate.rotation.x = PI / 2
		plate.position = Vector3(inward * (lw - 0.25), 1.2, 0.14)
		hinge.add_child(plate)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.13
		tm.outer_radius = 0.17
		ring.mesh = tm
		ring.material_override = iron
		ring.rotation.x = PI / 2
		ring.position = Vector3(inward * (lw - 0.25), 1.04, 0.17)
		hinge.add_child(ring)

	# masywna rama: grube ościeża, podwójny łuk z klińców, zwornik z czaszką, próg
	for side in [-1.0, 1.0]:
		var y := 0.0
		var k := 0
		while y < hs - 0.05:
			var bh := minf(0.5, hs - y)
			var bw := 0.55 if k % 2 == 0 else 0.42
			_box(self, Vector3(bw, bh - 0.03, 0.55), Vector3(side * (w / 2.0 + bw / 2.0), y + bh / 2.0, 0.18), frame)
			y += bh
			k += 1
		_box(self, Vector3(0.7, 0.2, 0.65), Vector3(side * (w / 2.0 + 0.3), hs + 0.04, 0.2), frame)  # kapitel
	var a_apex := acos(c_off / big_r)
	for ring_i in 2:
		var rr := big_r + 0.22 + ring_i * 0.42
		var steps := 7 + ring_i * 2
		for side in [-1.0, 1.0]:
			var centre := Vector2(-side * c_off, hs)
			for i in steps:
				var ang := lerpf(0.0, a_apex, (i + 0.5) / steps)
				var dir := Vector2(cos(ang) * side, sin(ang))
				var pos := centre + dir * rr
				var vous := MeshInstance3D.new()
				var vb := BoxMesh.new()
				vb.size = Vector3(0.4, rr * a_apex / steps - 0.035, 0.55 - ring_i * 0.12)
				vous.mesh = vb
				vous.material_override = frame
				vous.position = Vector3(pos.x, pos.y, 0.18 - ring_i * 0.06)
				vous.rotation.z = atan2(dir.y, dir.x) if side > 0 else atan2(dir.y, dir.x) - PI
				add_child(vous)
	_box(self, Vector3(0.6, 0.8, 0.6), Vector3(0, apex + 0.3, 0.2), frame)
	var skull := CSGCombiner3D.new()
	skull.position = Vector3(0, apex + 0.32, 0.52)
	skull.scale = Vector3.ONE * 1.5
	add_child(skull)
	var head := CSGSphere3D.new()
	head.radius = 0.15
	head.radial_segments = 16
	head.rings = 10
	head.material = frame
	skull.add_child(head)
	var jaw := CSGBox3D.new()
	jaw.size = Vector3(0.17, 0.1, 0.14)
	jaw.position = Vector3(0, -0.12, 0.02)
	jaw.material = frame
	skull.add_child(jaw)
	for ex in [-0.055, 0.055]:
		var eye := CSGSphere3D.new()
		eye.operation = CSGShape3D.OPERATION_SUBTRACTION
		eye.radius = 0.045
		eye.position = Vector3(ex, -0.02, 0.13)
		eye.material = carve
		skull.add_child(eye)
	var nose := CSGSphere3D.new()
	nose.operation = CSGShape3D.OPERATION_SUBTRACTION
	nose.radius = 0.022
	nose.position = Vector3(0, -0.085, 0.14)
	nose.material = carve
	skull.add_child(nose)
	_box(self, Vector3(w + 1.4, 0.12, 0.7), Vector3(0, 0.06, 0.35), frame)   # próg
	var glow := OmniLight3D.new()                     # zimna, zielonkawa poświata krypty
	glow.position = Vector3(0, hs, 1.4)
	glow.light_color = Color(0.55, 0.9, 0.75)
	glow.light_energy = 0.6
	glow.omni_range = 4.0
	add_child(glow)

	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w + 1.0, apex + 0.6, 0.5)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0, (apex + 0.6) / 2.0, 0.25)
	body.set_meta("door3d", self)
	add_child(body)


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


## Uchyl skrzydła (ktoś otwiera od środka).
func open_ajar(frac := 0.3, time := 0.5) -> void:
	if _hinges.is_empty():
		return
	var tw := create_tween().set_parallel()
	for h in _hinges:
		tw.tween_property(h.node, "rotation:y", h.angle * frac, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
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
