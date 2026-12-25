extends "res://scenes/test/motion_book.gd"
## MODELS TURNED UNDER THE LENS, one at a time, high over the valley: round each at a stop every 0.7 m, half a pixel at a
## stop, near and far, from her own height and from over it. tools/flicker_find.py says what took turns.
##   -- --out=/abs/dir --models=ga_front,spectra_palace [--spread=1] (the palette's places in line as they were till
##      2026-12-25) [--how=hold] [--file=/abs/old.glb] (an older make of one, from outside)     MOTION / HIT, MOTION_BOOK_DONE
const GameProps := preload("res://world/game_props.gd")
const HIGH := 300.0
var _eye_y := 0.0


func _high(_p: Vector2) -> float:
	return _eye_y


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	await _open()
	(ranch.get("player") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.far = 2000.0
	ranch.add_child(cam)
	(ranch.get("_world") as Object).call("order", [24, 0, false])
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 24 + 420.0)
	await _settle(2.0)
	_origin = Vector3(0, HIGH, 0)
	for id: String in arg("models").split(",", false):
		var n := _stand(id)
		await process_frame
		var box := AABB()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var b := m.global_transform * m.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		var mid := box.get_center()
		var wide := maxf(box.size.x, box.size.z) * 0.5
		var c := Vector2(mid.x, mid.z)
		for near: float in [0.5, 2.2]:
			for up: float in [0.35, 0.75]:
				_eye_y = box.position.y + maxf(box.size.y * up, 0.3) + (wide * 0.6 if up > 0.5 else 0.0)
				_down = _eye_y - (box.position.y + box.size.y * (0.35 if up < 0.5 else 0.5))
				# (A thing smaller than she is gets as many stops as a house: the ring's own step grows with its arm.)
				_arm = wide + maxf(near * minf(wide, 6.0), 0.8)
				await _film_it("%s_%s_%s" % [id, "near" if near < 1.0 else "far", "low" if up < 0.5 else "over"], "day", ["ring", c + Vector2(0, _arm), c], arg("how", "hold"))
		n.queue_free()
	FileAccess.open(out.path_join("done.l8"), FileAccess.WRITE).store_8(1)
	print("MOTION_BOOK_DONE broken=%d" % _broken)
	quit(0)


var _arm := 5.0
func _pose(path: Array, k: int) -> Array:
	# Eighteen stops, all the way round.
	var a := TAU * k / (24.0 * 18.0)
	return [] if a >= TAU - 0.001 else [(path[2] as Vector2) + Vector2(0, _arm).rotated(a), path[2]]


func _stand(id: String) -> Node3D:
	var n: Node3D
	if arg("file") != "":
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		doc.append_from_file(arg("file"), st)
		n = doc.generate_scene(st) as Node3D
		GameProps.dress(n)
	elif ResourceLoader.exists("res://assets/models/games/%s.glb" % id):
		n = GameProps.make(StringName(id))
	else:
		n = (load("res://assets/models/%s.glb" % id) as PackedScene).instantiate() as Node3D
		GameProps.dress(n)
	ranch.add_child(n)
	n.global_position = Vector3(0, HIGH, 0)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.name.begins_with("Hit"):
			m.visible = false
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i) as ShaderMaterial
			if mat != null and arg("spread") != "":
				mat.set_shader_parameter(&"ahead_spread", float(arg("spread")))
	return n
