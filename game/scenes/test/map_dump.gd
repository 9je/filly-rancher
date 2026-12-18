extends SceneTree
## MAP DUMP (headless, docs/MAP_AUDIT.md): rasterises the RnL valley's ground into a 1 m class
## grid (water, path, grass, building floor) and writes it, with the game's own buildings, to
## --out=<abs json>. tools/valley_dress.py reads it to place the scenery dressing.
const BootIntentScript := preload("res://world/boot_intent.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 3000:
		await process_frame
		ranch = current_scene
		if ranch != null and bool(ranch.get("boot_done")):
			break
	var rnl: Node3D = ranch.get("rnl_world")
	var cells := {}
	var blends: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/converted/rnl/blends.json"))
	for mi: MeshInstance3D in rnl.get_node(^"Ground").find_children("*", "MeshInstance3D", true, false):
		var xf := mi.global_transform
		for si in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(si)
			var src := mi.get_active_material(si)
			var name := m.resource_name if m != null else (src.resource_name if src != null else "")
			if name == "":
				# Surfaces were rebuilt by the pads: read the name off the original if kept in meta.
				name = "?"
			var cls := "g"
			if name.contains("water"):
				cls = "w"
			elif name.contains("dirt") or name.contains("concrete") or name.contains("stonefloor"):
				cls = "p"
			elif name.contains("grass"):
				cls = "g"
			else:
				cls = "o"
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var col: Variant = arr[Mesh.ARRAY_COLOR]
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			var order := PackedInt32Array()
			if idx != null and (idx as PackedInt32Array).size() > 0:
				order = idx
			else:
				for i in v.size():
					order.append(i)
			var blended := blends.has(name) and col != null and (col as PackedColorArray).size() > 0 \
				and (String(blends[name].b).contains("dirt") or String(blends[name].b).contains("concrete"))
			for t in range(0, order.size(), 3):
				var a := xf * v[order[t]]
				var b := xf * v[order[t + 1]]
				var c := xf * v[order[t + 2]]
				var k := cls
				if blended and cls == "g":
					var cc := col as PackedColorArray
					var w := 0.0
					for q in 3:
						var cq: Color = cc[order[t + q]]
						w += (cq.r + cq.g + cq.b) / 3.0
					if w / 3.0 > 0.5:
						k = "p"
				# Rasterise the triangle on a 1 m grid by barycentric sampling.
				var n := int(ceil(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))))) + 1
				for i in n + 1:
					for j in n + 1 - i:
						var u := float(i) / n
						var vv := float(j) / n
						var p := a + (b - a) * u + (c - a) * vv
						var key := Vector2i(int(floor(p.x)), int(floor(p.z)))
						var prev: Array = cells.get(key, ["", -INF])
						# The top surface wins (a path brush laid over grass).
						if p.y > float(prev[1]) - 0.02:
							cells[key] = [k, p.y]
	var rows := {}
	for key: Vector2i in cells:
		rows["%d,%d" % [key.x, key.y]] = cells[key][0]
	var b := []
	for n: Node in ranch.get_node(^"Buildings").get_children():
		if n is Node3D:
			b.append([n.name, (n as Node3D).global_position.x, (n as Node3D).global_position.z])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"cells": rows, "buildings": b}))
	f.close()
	print("MAP_DUMP_OK %d" % rows.size())
	quit(0)
