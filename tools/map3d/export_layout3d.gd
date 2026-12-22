extends Node
## Zapisuje układ korytarzy 3D (parter, 2. piętro, akademik i katakumby: położenie, długość, drzwi po wyrównaniu
## do przęseł) do art/maps/layout3d.json - z tego tools/map3d/bake_map3d.py rysuje mapę.
## Uruchom po zmianie korytarzy (corridor_network.gd, hall_2f.tscn):
##   Godot_console.exe --headless --path . res://tools/map3d/export_layout3d.tscn

const OUT := "res://art/maps/layout3d.json"
const FLOORS := {"1f": "res://game/rooms/hall_west.tscn", "2f": "res://game/rooms/hall_2f.tscn", "dorms": "res://game/rooms/dorms.tscn", "b": "res://game/rooms/catacombs.tscn"}


func _ready() -> void:
	var out := {}
	for key in FLOORS:
		var scene: Node = load(FLOORS[key]).instantiate()
		add_child(scene)
		await get_tree().process_frame
		var segs := []
		var list: Array = scene.get("_segs") if scene.get("_segs") != null else [scene]
		for c in list:
			segs.append(_dump(c))
		out[key] = segs
		scene.queue_free()
		await get_tree().process_frame
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	print("layout3d.json saved")
	get_tree().quit()


func _dump(c: Node3D) -> Dictionary:
	var doors := []
	for d in c.get("doors"):
		var dd := {}
		for k in ["label", "side", "z", "target", "style", "width", "double"]:
			if d.has(k):
				dd[k] = d[k]
		var xf: Transform3D = c.global_transform * c.call("_door_transform", d)
		dd["world"] = [xf.origin.x, xf.origin.z]
		dd["normal"] = [xf.basis.z.x, xf.basis.z.z]       # front drzwi = w stronę korytarza
		doors.append(dd)
	var o := c.global_position
	var fw := -c.global_transform.basis.z
	return {"id": c.get("room_id"), "name": c.get("display_name"), "origin": [o.x, o.z],
		"fwd": [fw.x, fw.z], "length": c.get("length"), "width": c.get("width"), "doors": doors}
