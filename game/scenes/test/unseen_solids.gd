extends "res://scenes/test/human_days.gd"
## SOLID, AND NOTHING TO SEE THERE, hour by hour of a day somebody has (owner 2026-12-24: "a lot of things invisible to us that
## we're working around"). A body stays solid when what it belongs to is hidden: visible = false does nothing to it. At dawn, by day,
## at dusk and at night of --day=N (as human_days.gd sets it up): every body of the world's layers that is switched on, and
##   UNSEEN {json}: it, or what it hangs on, is hidden; or it is drawn nowhere within 0.4 m of it (the valley's own many-at-once
##   trees and props are solid_probe.gd's: it has the map of what is drawn).   UNSEEN_DONE <n>
var _told := {}


func _live(_secs: float) -> void:
	h.let_go()
	for hour: float in [60.0, 330.0, 740.0, 900.0]:
		world.call("set_elapsed", day * DAY_S + hour)
		for i in 60 * 12:
			await physics_frame
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
			paused = false
		_scan(hour)
	print("UNSEEN_DONE %d" % _told.size())


func _report() -> void:
	pass


func _scan(hour: float) -> void:
	var seen: Array[AABB] = []
	for m: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if m.is_visible_in_tree() and not m is GPUParticles3D and not m is MultiMeshInstance3D:
			var b := m.global_transform * m.get_aabb()
			if maxf(b.size.x, b.size.z) < 60.0 and b.size.y > 0.05:
				seen.append(b)
	var n := 0
	for body: CollisionObject3D in root.find_children("*", "CollisionObject3D", true, false):
		if body is CharacterBody3D or body is Area3D or body.collision_layer & (CollisionLayers.WORLD | CollisionLayers.PROPS) == 0 \
				or body.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var what := String(body.name)
		if what in ["PropSolids", "BackdropSolids", "TreeTrunks", "Banks", "HillSolid"] or what.begins_with("worldspawn") or what.to_lower().contains("terrain"):
			continue
		var box := _box(body)
		if box.size == Vector3.ZERO or absf(box.get_center().x) > 140.0 or absf(box.get_center().z) > 130.0 or maxf(box.size.x, box.size.z) > 40.0:
			continue
		n += 1
		var c := box.get_center()
		var low := box.position.y - float(ranch.get("terrain").call("height_at", c.x, c.z))
		if low > 1.6 or low + box.size.y < 0.35:
			continue
		var why := ""
		if not body.is_visible_in_tree():
			why = "hidden"
		elif not seen.any(func(s: AABB) -> bool: return s.grow(0.4).intersects(box)):
			why = "nothing drawn"
		if why == "":
			continue
		var k := "%s %s" % [body.get_path(), why]
		if not _told.has(k):
			_told[k] = true
			print("UNSEEN ", JSON.stringify({"day": day + 1, "hour": hour, "why": why + _hid_by(body), "scene": Cinematic.is_playing(), "of": _whose(body), "at": str(c.snapped(Vector3.ONE * 0.1)), "size": str(box.size.snapped(Vector3.ONE * 0.1)), "room": snappedf(OpenGround_room(c), 0.1)}))
	print("UNSEEN_HOUR %d: %d bodies" % [hour, n])


func OpenGround_room(c: Vector3) -> float:
	return (load("res://world/open_ground.gd") as GDScript).call("room", c.x, c.z)


func _box(body: CollisionObject3D) -> AABB:
	var all := AABB()
	for s: Node in body.get_children():
		if s is CollisionShape3D and not (s as CollisionShape3D).disabled and (s as CollisionShape3D).shape != null:
			var b: AABB = (s as CollisionShape3D).global_transform * (s as CollisionShape3D).shape.get_debug_mesh().get_aabb()
			all = b if all.size == Vector3.ZERO else all.merge(b)
	return all


## Which of those above it is the hidden one.
func _hid_by(n: Node) -> String:
	while n != null:
		if n is Node3D and not (n as Node3D).visible:
			return " by " + str(n.get_path())
		n = n.get_parent()
	return ""


func _whose(n: Node) -> String:
	var up := n
	while up != null and up.get_script() == null:
		up = up.get_parent()
	return "%s under %s" % [(up.get_script() as Script).resource_path.get_file() if up != null else "?", ranch.get_path_to(n)]
