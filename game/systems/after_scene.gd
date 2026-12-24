extends RefCounted
## THEY GO ON FROM WHERE THE FILM LEFT THEM (owner 2026-12-24: "make like where ponies are before they and after they enter
## the cutscene make sense"). A story puts its cast back on their marks when a scene is over, and the pony you were just
## talking to was standing three meters off, facing the other way. Whoever was in the last shot is where it
## showed her, and walks to her mark.
const CAST := &"scene_cast"
## Further than this is another place altogether; nearer than NEAR she only turns.
const FAR := 9.0
const NEAR := 0.35
const PACE := 1.25


## Who is in the picture now: {id: [where, turned how]}.
static func seen(tree: SceneTree, cam: Camera3D) -> Dictionary:
	var out := {}
	if cam == null:
		return out
	for n: Node in tree.get_nodes_in_group(CAST):
		var a := n as StageActor
		if a == null or not a.is_visible_in_tree() or a.body == null or a.flight != null and a.flight.amount > 0.05:
			continue
		var p := a.global_position + Vector3(0, 0.8, 0)
		if p.distance_to(cam.global_position) < 16.0 and not cam.is_position_behind(p) and cam.is_position_in_frustum(p):
			out[a.id] = [a.global_position, a.global_rotation.y]
	return out


static func go_on(tree: SceneTree, was: Dictionary) -> void:
	if OS.has_environment("FILLY_STAGE_WATCH"):
		print("AFTER_SCENE ", was.keys(), " ", tree.get_nodes_in_group(CAST).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).map(func(n: Node) -> String: return "%s %s" % [n.get("id"), (n as Node3D).global_position]))
	if tree == null or was.is_empty() or Cinematic.is_playing():
		return
	for n: Node in tree.get_nodes_in_group(CAST):
		var a := n as StageActor
		if a == null or not was.has(a.id) or a.is_queued_for_deletion() or not a.is_visible_in_tree() or a.body == null or a.life == null:
			continue
		if OS.has_environment("FILLY_STAGE_WATCH"):
			print("AFTER_SCENE one ", a.id, " ", was[a.id], " to ", a.global_position, " fly ", a.flight.amount if a.flight != null else -1.0, " mv ", a._move != null and a._move.is_valid())
		if a.flight != null and a.flight.amount > 0.05 or a._move != null and a._move.is_valid():
			continue
		var at: Vector3 = was[a.id][0]
		var yaw: float = was[a.id][1]
		was.erase(a.id)
		_walk(a, at, yaw)


static func _walk(a: StageActor, at: Vector3, yaw: float) -> void:
	var to := a.global_position
	var end_yaw := a.global_rotation.y
	var way := (to - at) * Vector3(1, 0, 1)
	var d := way.length()
	var up := to.y - at.y
	if absf(up) > 0.4 and absf(up) < 5.0 and d < FAR and a.flight != null and not _walled(a, at, to):
		# Up on her cloud: she flies.
		a.global_position = at
		a.global_rotation.y = end_yaw
		a.life.call(&"turned", angle_difference(yaw, end_yaw))
		a.flight.take_off(0.25)
		a.glide([to], clampf(at.distance_to(to) / 2.4, 0.7, 2.4), Tween.TRANS_SINE).tween_callback(func() -> void:
			if is_instance_valid(a):
				a.flight.land(0.3))
		return
	if d < NEAR:
		if absf(angle_difference(yaw, end_yaw)) > 0.1 and absf(to.y - at.y) < 0.1:
			a.life.call(&"turned", angle_difference(yaw, end_yaw))
		return
	# On the same floor, be it grass or boards.
	if d > FAR or absf((to.y - _ground(to)) - (at.y - _ground(at))) > 0.3 or _walled(a, at, to):
		if OS.has_environment("FILLY_STAGE_WATCH"):
			print("AFTER_SCENE stays ", a.id, " ", at, " ", to, " ", _walled(a, at, to))
		return
	var then := StringName(a.anim.current_animation) if a.anim != null else &"idle"
	a.global_position = at
	a.global_rotation.y = atan2(-way.x, -way.z)
	a.life.call(&"turned", angle_difference(yaw, a.global_rotation.y))
	a.clip(&"walk")
	var stops: Array = []
	var steps := maxi(1, ceili(d / 0.6))
	for i in range(1, steps + 1):
		var p := at.lerp(to, float(i) / steps)
		if i < steps and Pony.ground_height.is_valid():
			p.y = float(Pony.ground_height.call(p.x, p.z)) + lerpf(at.y - _ground(at), to.y - _ground(to), float(i) / steps)
		stops.append(p)
	a.glide(stops, d / PACE).tween_callback(func() -> void:
		if not is_instance_valid(a) or Cinematic.is_playing():
			return
		a.clip(then if then != &"" else &"idle", 0.3)
		var now := a.global_rotation.y
		a.global_rotation.y = end_yaw
		a.life.call(&"turned", angle_difference(now, end_yaw)))


static func _ground(p: Vector3) -> float:
	return float(Pony.ground_height.call(p.x, p.z)) if Pony.ground_height.is_valid() else p.y


## Something she would walk through.
static func _walled(a: StageActor, from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.45, 0), to + Vector3(0, 0.45, 0))
	q.collide_with_areas = false
	return not a.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
