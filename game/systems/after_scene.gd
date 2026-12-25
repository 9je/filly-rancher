extends RefCounted
## THEY GO ON FROM WHERE THE FILM LEFT THEM (owner 2026-12-24: "make like where ponies are before they and after they enter
## the cutscene make sense"). A story puts its cast back on their marks when a scene is over, and the pony you were just
## talking to was standing three meters off, facing the other way. Whoever was in the last shot is where it
## showed her, and walks to her mark. One whose story is over has no mark: her whole set is freed in the same frame, and
## she was gone from in front of you. She is taken out of it first, and goes home on her own legs (Homeward).
const CAST := &"scene_cast"
const HomewardScript := preload("res://systems/homeward.gd")
## Further than this is another place altogether; nearer than NEAR she only turns.
const FAR := 9.0
const NEAR := 0.35
const PACE := 1.25
const BESIDE := 9.0
## She steps down this far as she walks: Maud's stage is 0.32 high.
const STEP := 0.36


## Who is in the picture now: {_who: [where, turned how]}.
static func seen(tree: SceneTree, cam: Camera3D) -> Dictionary:
	var out := {}
	if cam == null:
		return out
	for n: Node in tree.get_nodes_in_group(CAST):
		var a := n as StageActor
		if a == null or not a.is_visible_in_tree() or a.body == null or not a.body.visible or a.flight != null and a.flight.amount > 0.05:
			continue
		# (Those beside the lens too: Fluttershy was gone from Dash's side in the shot of Dash.)
		var p := a.global_position + Vector3(0, 0.8, 0)
		var d := p.distance_to(cam.global_position)
		if d < 7.0 or d < 16.0 and not cam.is_position_behind(p) and cam.is_position_in_frustum(p):
			out[_who(a)] = [a.global_position, a.global_rotation.y]
	return out


static func go_on(tree: SceneTree, was: Dictionary) -> void:
	if OS.has_environment("FILLY_STAGE_WATCH"):
		print("AFTER_SCENE ", was.keys(), " ", tree.get_nodes_in_group(CAST).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).map(func(n: Node) -> String: return "%s %s" % [n.get("id"), (n as Node3D).global_position]))
	if tree == null or was.is_empty() or Cinematic.is_playing():
		return
	for n: Node in tree.get_nodes_in_group(CAST):
		var a := n as StageActor
		if a == null or not was.has(_who(a)) or not a.is_visible_in_tree() or a.body == null or a.life == null:
			continue
		if OS.has_environment("FILLY_STAGE_WATCH"):
			print("AFTER_SCENE one ", a.id, " ", was[_who(a)], " to ", a.global_position, " fly ", a.flight.amount if a.flight != null else -1.0, " mv ", a._move != null and a._move.is_valid())
		if a.flight != null and a.flight.amount > 0.05 or a._move != null and a._move.is_valid():
			continue
		var at: Vector3 = was[_who(a)][0]
		var yaw: float = was[_who(a)][1]
		was.erase(_who(a))
		if a.has_node(^"Homeward"):
			continue
		if _dying(a):
			_goes_home(tree, a)
		else:
			_walk(a, at, yaw)


## A body's name is not hers when it is lent (a painted one, a reflection).
static func _who(a: StageActor) -> StringName:
	return StringName(str(a.get_instance_id())) if a.twin else a.id


static func _dying(n: Node) -> bool:
	while n != null:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return false


## Out of a set that is being struck, and off.
static func _goes_home(tree: SceneTree, a: StageActor) -> void:
	var cam := tree.root.get_camera_3d()
	if cam == null or absf(a.global_position.y - _ground(a.global_position)) > 1.2 or a.global_position.distance_to(cam.global_position) > 18.0:
		return
	# (There is another of her right here: that is the one who stays. Farther off, StageActor.one_each has that one wait.)
	for n: Node in tree.get_nodes_in_group(CAST):
		var o := n as StageActor
		if o != null and o != a and _who(o) == _who(a) and not _dying(o) and o.global_position.distance_to(a.global_position) < BESIDE:
			return
	for n: Node in tree.get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p != null and p.is_visible_in_tree() and p.get_data() != null and StringName(p.get_data().id) == a.id and not a.twin and p.global_position.distance_to(a.global_position) < BESIDE:
			return
	var b := a.step_out((tree.current_scene if tree.current_scene != null else tree.root) as Node)
	var h := HomewardScript.new()
	h.name = "Homeward"
	b.add_child(h)
	if OS.has_environment("FILLY_STAGE_WATCH"):
		print("AFTER_SCENE goes home ", b.id, " ", b.global_position)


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
	if d > FAR or absf((to.y - _ground(to)) - (at.y - _ground(at))) > STEP or _walled(a, at, to):
		if OS.has_environment("FILLY_STAGE_WATCH"):
			print("AFTER_SCENE slips off ", a.id, " ", at, " ", to, " ", _walled(a, at, to))
		_slips_off(a, at, yaw)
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


## No walking there from here: she goes off, and is on her mark when you are not looking.
static func _slips_off(a: StageActor, at: Vector3, yaw: float) -> void:
	var cam := a.get_viewport().get_camera_3d()
	if cam == null or at.distance_to(cam.global_position) > 18.0 or absf(at.y - _ground(at)) > STEP or a.is_in_group(StageActor.THE_ONE):
		return
	var h := HomewardScript.new()
	h.name = "Homeward"
	h.sent_back(a.global_transform, StringName(a.anim.current_animation) if a.anim != null and a.anim.current_animation != &"" else &"idle")
	a.global_position = at
	a.global_rotation.y = yaw
	a.add_child(h)


static func _ground(p: Vector3) -> float:
	return float(Pony.ground_height.call(p.x, p.z)) if Pony.ground_height.is_valid() else p.y


## Something she would walk through.
static func _walled(a: StageActor, from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.45, 0), to + Vector3(0, 0.45, 0))
	q.collide_with_areas = false
	return not a.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
