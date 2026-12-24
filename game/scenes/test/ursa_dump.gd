extends SceneTree
## THE URSA WITHOUT A PICTURE: how each bone has moved in each pose and through a walk, as numbers, for a look at her
## on a PC whose GPU is not ours (docs/helpers/RULES.md).   -- --out=<abs file>   URSA_DUMP_DONE
const Bear := preload("res://world/ursa_bear.gd")


func _initialize() -> void:
	_run.call_deferred()


func _xf(t: Transform3D) -> Array:
	var b := t.basis
	return [b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z]


func _of(b: Node3D, what: String) -> Dictionary:
	var out := {"what": what, "at": _xf(b.global_transform), "bones": {}}
	var d: Dictionary = b.call("moves")
	for k: String in d:
		out.bones[k] = _xf(d[k])
	return out


func _run() -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			path = a.substr(6)
	var all := []
	var b: Node3D = Bear.make()
	b.set("picky", false)
	root.add_child(b)
	for p: StringName in Bear.POSES:
		b.set("lids", 1.0 if p in [&"sleep", &"hang"] else 0.0)
		b.set("jaw", 1.0 if p == &"rear" else 0.0)
		b.call("stand_at", Vector3.ZERO, 0.0, p)
		all.append(_of(b, String(p)))
	b.set("lids", 0.5)
	b.set("roll", 0.28)
	b.call("stand_at", Vector3.ZERO, 0.0, &"bottle")
	all.append(_of(b, "rocked"))
	b.set("lids", 0.0)
	b.set("roll", 0.0)
	b.call("stand_at", Vector3.ZERO, 0.0, &"low")
	var t0 := 0
	for i in 240:
		b.global_position += Vector3(0, 0, 5.4 / 60.0)
		if i == 170:
			b.call("slam", 0, b.global_position + Vector3(1.0, 0, 9.5), 1.0)
		var c := Time.get_ticks_usec()
		b.call("act", 1.0 / 60.0)
		t0 += Time.get_ticks_usec() - c
		if i >= 120 and i % 8 == 0:
			all.append(_of(b, "walk %d" % i))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(all))
	f.close()
	print("URSA_DUMP_DONE %d, %d us a frame" % [all.size(), t0 / 240])
	quit()
