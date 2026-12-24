extends RefCounted
## Somepony at the keys of ursa_play.gd, as a person has them: a third of a second late, never dead straight, now and
## then not looking. Used by ursa_probe.gd (the real game) and ursa_bench.gd (the three games alone).
const LATE := 0.32
var tree: SceneTree
var player: CharacterBody3D
var p: Node3D
var clumsy := false
var _was := []


func _tap(a: StringName) -> void:
	Input.action_press(a)
	await tree.process_frame
	await tree.process_frame
	Input.action_release(a)


func _axis(neg: StringName, pos: StringName, v: float) -> void:
	for a: StringName in [neg, pos]:
		Input.action_release(a)
	if absf(v) > 0.15:
		Input.action_press(pos if v > 0.0 else neg, minf(absf(v), 1.0))


func let_go() -> void:
	for a: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back", &"jump", &"interact"]:
		Input.action_release(a)


## What a person sees now is what was there a moment ago.
func _late(x: Variant) -> Variant:
	_was.append(x)
	if _was.size() > int(LATE * 60.0):
		return _was.pop_front()
	return _was[0]


func street(t: float) -> void:
	if clumsy:
		return
	var here := player.global_position
	var mark: Variant = null
	for d: Dictionary in p.get("_paws"):
		if float(d.t) > 0.0 and is_instance_valid(d.mark):
			mark = (d.mark as Node3D).global_position
	mark = _late(mark)
	var cam := tree.root.get_viewport().get_camera_3d()
	var right := cam.global_basis.x
	var go := 0.35 * sin(t * 1.3)
	if mark != null:
		var side := ((mark as Vector3) - here).dot(right)
		var w: Vector2 = p.call("wide_at", p.get("_s"))
		var off := float(p.get("_off"))
		var north := 1.0 if int(p.get("_leg")) == 0 else -1.0
		# Away from it, or to the other side when there is a wall.
		go = -signf(side) if absf(side) > 0.25 else (1.0 if (w.x + w.y - 2.0 * off) * north > 0.0 else -1.0)
		var room := (w.y - off if go * north > 0.0 else off - w.x)
		if room < 0.5:
			go = -go
	_axis(&"move_left", &"move_right", go)
	var dir := float(p.get("_dir"))
	for r: Dictionary in p.get("_rails"):
		var gap := (float(r.s) - float(p.get("_s"))) * dir
		if int(r.leg) == int(p.get("_leg")) and not bool(r.done) and gap > 0.0 and gap < 1.5 + 0.35 * sin(t * 7.0) and float(p.get("_y")) <= 0.0:
			_tap(&"jump")


func _steer(to: Vector2, t: float) -> void:
	var here := Vector2(player.global_position.x, player.global_position.z)
	var cam := tree.root.get_viewport().get_camera_3d()
	var fwd := -cam.global_basis.z
	var f := Vector2(fwd.x, fwd.z).normalized()
	var d := (to - here).normalized().rotated(0.16 * sin(t * 1.7))
	_axis(&"move_left", &"move_right", d.dot(Vector2(-f.y, f.x)))
	_axis(&"move_back", &"move_forward", d.dot(f))


func milk(t: float) -> void:
	var here := Vector2(player.global_position.x, player.global_position.z)
	var mark: Variant = null
	for d: Dictionary in p.get("_paws"):
		if float(d.t) > 0.0 and is_instance_valid(d.mark):
			var q := (d.mark as Node3D).global_position
			if Vector2(q.x, q.z).distance_to(here) < 2.6:
				mark = Vector2(q.x, q.z)
	mark = _late(mark)
	if mark != null:
		_steer(here + (here - (mark as Vector2)).normalized().rotated(0.3) * 4.0, t)
		return
	if int(p.get("loaded")) >= (p.get("BARRELS") as Array).size():
		var valve: Vector2 = p.get("VALVE")
		_steer(valve, t)
		if here.distance_to(valve) < 1.8:
			let_go()
			_tap(&"interact")
		return
	var lift: Vector2 = p.get("LIFT")
	var best := {}
	for m: Dictionary in p.get("_milk"):
		if not bool(m.in) and (best.is_empty() or (m.p as Vector2).distance_to(here) < (best.p as Vector2).distance_to(here)):
			best = m
	if best.is_empty():
		let_go()
		return
	var b: Vector2 = best.p
	var behind := b + (b - lift).normalized() * 1.3
	if here.distance_to(b) < 1.8 and (b - here).normalized().dot((lift - b).normalized()) > 0.45:
		_steer(lift, t)
	elif here.distance_to(behind) < 0.8:
		_steer(b, t)
	else:
		# Round it, not through it.
		var to := behind
		if (b - here).normalized().dot((behind - here).normalized()) > 0.8 and here.distance_to(b) < here.distance_to(behind):
			to = b + (b - here).normalized().rotated(PI * 0.5) * 2.0
		_steer(to, t)


var _miss := 0


func rock() -> void:
	var beat := float(p.get("_beat"))
	if beat < 0.12 and beat > -0.1 and not bool(p.get("_pushed")) and _miss <= 0:
		_miss = 40
		# Now and then a person is not looking.
		if int(p.get("tried")) != 3:
			_tap(&"interact")
	_miss -= 1
