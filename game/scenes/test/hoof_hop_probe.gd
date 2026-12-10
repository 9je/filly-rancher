extends SceneTree
## Hoof Hop evidence (2026-12-09): a real strafed hop chain across the ranch, frames on the GPU,
## the speed at each hop; then a dash at HOP_MAX into the Farmhouse's back wall and into a pen's
## fence, which must stop her.
##   -s res://scenes/test/hoof_hop_probe.gd -- --out=<dir> --save=<slot_0.json>
const Boot := preload("res://scenes/test/laneb_boot.gd")
## Mouse turn while strafing, radians a second (about 140 degrees: a brisk CS strafe).
const TURN := 2.5
const DT := 1.0 / 60.0

var out := ""
var save := Boot.FIXTURE
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var strafing := false
var side := 1.0
var last_hops := 0
var dash_dir := Vector3.ZERO
var dashing := false
var track: Array[Vector3] = []
var _prev_vy := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--save="):
			save = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _tick() -> void:
	if strafing:
		rig.call("add_look_delta", side * TURN * DT, 0.0)
		var hc := int(player.get("hop_count"))
		if hc != last_hops:
			last_hops = hc
			print("HOP %d speed %.2f at %s" % [hc, float(player.call("get_ground_speed")),
				player.global_position])
		# Turn the other way at each hop's apex: the camera swings evenly either side of the
		# lane, so the zigzag's mean heading stays on it.
		if _prev_vy > 0.0 and player.velocity.y <= 0.0 and not player.is_on_floor():
			Input.action_release(&"move_right" if side > 0.0 else &"move_left")
			side = -side
			Input.action_press(&"move_right" if side > 0.0 else &"move_left")
		_prev_vy = player.velocity.y
	if dashing:
		track.append(player.global_position)


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT %s speed %.2f y %.2f floor %s" % [path.get_file(), float(player.call("get_ground_speed")),
		player.global_position.y, player.is_on_floor()])


func _release_all() -> void:
	for a in [&"move_forward", &"move_back", &"move_left", &"move_right", &"jump", &"sneak"]:
		Input.action_release(a)


## The heading from `from` with the longest clear run at hoof height (16 tried).
func _clearest(from: Vector3) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.FORWARD
	var best_d := 0.0
	for i in 16:
		var yaw := TAU * i / 16.0
		var d := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.0, from + Vector3.UP * 1.0 + d * 120.0)
		q.exclude = [player.get_rid()]
		var hit := space.intersect_ray(q)
		var dist := 120.0 if hit.is_empty() else from.distance_to(hit.position)
		if dist > best_d:
			best_d = dist
			best = d
	print("LANE %s clear %.0f m" % [best, best_d])
	return best


func _ground(p: Vector3) -> Vector3:
	var terrain: Node = ranch.get("terrain")
	return Vector3(p.x, float(terrain.call("height_at", p.x, p.z)) + 0.15, p.z)


## Dash at HOP_MAX from `start` along `dir`, hopping with W held, for `secs`; returns the track.
func _dash(start: Vector3, dir: Vector3, secs: float, speed := Player.HOP_MAX, hop := true) -> Array[Vector3]:
	_release_all()
	Boot.stand(ranch, _ground(start), _ground(start) + dir * 10.0)
	for i in 20:
		await physics_frame
	track = []
	Input.action_press(&"move_forward")
	if hop:
		Input.action_press(&"jump")
	await physics_frame
	await physics_frame
	player.velocity.x = dir.x * speed
	player.velocity.z = dir.z * speed
	dashing = true
	for i in int(secs * 60.0):
		await physics_frame
	dashing = false
	_release_all()
	var line := ""
	for i in range(0, track.size(), 10):
		line += " %.1f" % (track[i] - start).dot(dir)
	print("DASH speed %.1f hop %s: metres along the approach every 10 ticks:%s" % [speed, hop, line])
	return track


func _run() -> void:
	ranch = await Boot.boot(self, save, Vector2i(1600, 900))
	player = ranch.get("player")
	rig = player.get_node(^"CameraPivot/CameraRig")
	physics_frame.connect(_tick)
	for i in 30:
		await physics_frame
	print("HOP_BLOCKED %s ACTIVE %s" % [player.get("hop_blocked"), player.call("hop_active")])

	# --- the chain -----------------------------------------------------------------------
	var start := player.global_position
	var lane := _clearest(start)
	Boot.stand(ranch, start, start + lane * 10.0)
	for i in 20:
		await physics_frame
	Input.action_press(&"move_forward")
	for i in 60:
		await physics_frame
	print("RUN-UP speed %.2f" % float(player.call("get_ground_speed")))
	Input.action_press(&"jump")
	await physics_frame
	await physics_frame
	Input.action_release(&"move_forward")
	Input.action_press(&"move_right")
	last_hops = int(player.get("hop_count"))
	strafing = true
	var n := 0
	var t := 0
	while int(player.get("hop_count")) < last_hops + 1 or t < 60 * 10:
		await physics_frame
		t += 1
		if t % 24 == 0 and n < 24:
			await _shot(out.path_join("hop_%02d.png" % n))
			n += 1
		if int(player.get("hop_count")) >= 14 or t > 60 * 14:
			break
	strafing = false
	print("CHAIN hops %d final speed %.2f" % [int(player.get("hop_count")), float(player.call("get_ground_speed"))])
	_release_all()
	for i in 60:
		await physics_frame

	# --- the Farmhouse's back wall at the cap ----------------------------------------------
	var ok := true
	var house := ranch.get_node_or_null(^"Buildings/Farmhouse") as Node3D
	if house != null:
		print("HOUSE at %s depth %s width %s" % [house.global_position, house.get("depth"), house.get("width")])
		var back := house.global_basis.z * -1.0
		back.y = 0.0
		back = back.normalized()
		var half_d := float(house.get("depth")) * 0.5
		var from := house.global_position + back * (half_d + 14.0)
		await _dash(from, -back, 2.5, 7.8, false)
		var tr := await _dash(from, -back, 1.4)
		await _shot(out.path_join("wall_farmhouse.png"))
		var deepest := INF
		var rescued := false
		for i in tr.size():
			if i > 0 and tr[i].distance_to(tr[i - 1]) > 2.0:
				rescued = true  # Building.rescue_body set her at the door: stop reading there
				break
			deepest = minf(deepest, house.to_local(tr[i]).z * signf(house.to_local(from).z))
		var stopped := deepest > half_d - 1.6
		print("WALL farmhouse: back face %.2f m from centre, she got to %.2f m (then rescued to the door: %s) -> %s"
			% [half_d, deepest, rescued, "STOPPED" if stopped else "TUNNELLED"])
		ok = ok and stopped

	# --- a pen's fence, on a side without the gate -----------------------------------------
	var pens := Boot.pens(ranch)
	if pens.is_empty():
		print("PEN none built in this save")
	else:
		var pen: Node3D = pens[0]
		var gate: Node3D = pen.call("gate_body")
		var gdir := Vector3.FORWARD
		var gpos: Vector3 = gate.global_position if gate != null else pen.global_position
		if gate != null:
			for c in gate.find_children("*", "CollisionShape3D", true, false):
				gpos = (c as Node3D).global_position
				break
		print("GATE at %s" % gpos)
		if gate != null:
			gdir = gpos - pen.global_position
			gdir.y = 0.0
			gdir = gdir.normalized()
		var side_dir := Vector3.UP.cross(gdir).normalized()
		var from := pen.global_position + side_dir * (Pen.HALF_EXTENT + 14.0)
		print("PEN at %s gate dir %s approach from %s" % [pen.global_position, gdir, from])
		await _dash(from, -side_dir, 2.5, 7.8, false)
		var tr := await _dash(from, -side_dir, 1.3)
		var deepest := INF
		for p in tr:
			var v := p - pen.global_position
			deepest = minf(deepest, v.dot(side_dir))
		await _shot(out.path_join("wall_pen.png"))
		var stopped := deepest > Pen.HALF_EXTENT - 0.6
		print("WALL pen: fence at %.2f, closest %.2f, final speed %.2f -> %s"
			% [Pen.HALF_EXTENT, deepest, float(player.call("get_ground_speed")), "STOPPED" if stopped else "TUNNELLED"])
		ok = ok and stopped
	print("WALLS_%s" % ("OK" if ok else "FAIL"))
	print("SHOT_OK")
	quit()
