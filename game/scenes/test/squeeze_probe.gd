extends "res://scenes/test/wander_film.gd"
## HOW OFTEN IS THE LENS SQUEEZED INTO HER, AND BY WHAT? The wandering legs with no pictures (runs headless).
##   -- --legs=home,town        SQUEEZE lines, WANDER_DONE
var ticks := 0
var short := 0
var by := {}
var q := PhysicsShapeQueryParameters3D.new()


func _initialize() -> void:
	physics_frame.connect(_look)
	super()


func _look() -> void:
	if player == null or rig == null or not (bool(_down.get(&"move_forward", false)) or bool(_down.get(&"move_left", false)) or bool(_down.get(&"move_right", false))):
		return
	ticks += 1
	if float(rig.call("get_arm_distance")) > 1.38:
		return
	short += 1
	if q.shape == null:
		var ball := SphereShape3D.new()
		ball.radius = 0.4
		q.shape = ball
		q.collision_mask = rig.get("probe_mask")
		q.exclude = [player.get_rid()]
	var arm: Node3D = rig.get("_spring_arm")
	var at := arm.global_position + arm.global_basis.z * (float(rig.call("get_arm_distance")) + 0.15)
	q.transform = Transform3D(Basis(), at)
	var what := "?"
	for h: Dictionary in ranch.get_world_3d().direct_space_state.intersect_shape(q, 4):
		what = String((h.collider as Node).get_path()).trim_prefix("/root/Ranch/")
	if short % 40 == 1:
		print("AT %.1f,%.1f arm=%.2f lift=%.0f pitch=%.0f her=%s" % [player.global_position.x, player.global_position.z, float(rig.call("get_arm_distance")), float(rig.get("_lift")), float(rig.call("get_look_pitch_degrees")), rig.call("_sweep_from") - player.global_position])
	var key := "%s near %d,%d" % [what, snappedi(int(at.x), 4), snappedi(int(at.z), 4)]
	by[key] = int(by.get(key, 0)) + 1


func _finalize() -> void:
	var keys := by.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return by[a] > by[b])
	print("SQUEEZE %d of %d ticks (%.1f %%)" % [short, ticks, 100.0 * short / maxi(ticks, 1)])
	for k: String in keys.slice(0, 14):
		print("SQUEEZE %4d %s" % [by[k], k])
