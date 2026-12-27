extends SceneTree
## HOW OFTEN IS THERE ROOM for each thing of world/passing.gd, on a road somebody might take? 3000 places and ways in the
## valley with 1.2 m of room and 12 m clear ahead. ROOM <kind> <share>; ROOM_DONE
const P := preload("res://world/passing.gd")
const Ground := preload("res://world/open_ground.gd")


class You extends CharacterBody3D:
	pass


func _initialize() -> void:
	RnlLayout.active = true
	await process_frame
	var p: Node3D = P.new()
	root.add_child(p)
	var you := You.new()
	root.add_child(you)
	p.set("player", you)
	p.set("ground_fn", func(_x: float, _z: float) -> float: return 0.0)
	p.set_process(false)
	var got := {}
	var n := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	while n < 3000:
		var a := Vector3(rng.randf_range(-115, 100), 0, rng.randf_range(-110, 95))
		var d := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
		if Ground.room(a.x, a.z) < 1.2 or not Ground.clear(a, a + d * 12.0, 0.5):
			continue
		n += 1
		you.global_position = a
		you.velocity = d * 7.0
		for k: StringName in P.ALL:
			if bool(p.call("_room_for", k)):
				got[k] = int(got.get(k, 0)) + 1
		if (p.call("_lay_line", a + d.rotated(Vector3.UP, rng.randf_range(-1.5, 1.5)) * 60.0) as Array).size() >= 5:
			got[&"gems"] = int(got.get(&"gems", 0)) + 1
	for k: StringName in got:
		print("ROOM %s %.0f%%" % [k, 100.0 * got[k] / n])
	print("ROOM_DONE")
	quit()
