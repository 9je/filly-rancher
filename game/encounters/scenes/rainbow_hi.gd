extends RefCounted
## RAINBOW DASH, THE DARE (docs/encounter_roster.json, "Twenty Percent Cooler Race", the find).
## Built from ENCOUNTER BLOCKS (encounters/staging.gd). A cloud over the square with a rainbow
## tail hanging off it. The cloud bumps; she lifts her head, annoyed; she is gone in a streak,
## loops once for no reason at all, and stops dead in front of you, hovering. One line, the
## dare. Then she is off toward the castle and the trail fades.
## Show reference: Rainbow Dash napping on clouds (S1 "Winter Wrap Up", "Sonic Rainboom").

const TrailScript := preload("res://encounters/rainbow_trail.gd")
const WingScript := preload("res://encounters/wing_open.gd")
const FlyPath := preload("res://encounters/flight_path.gd")
const FlyPoseScript := preload("res://encounters/fly_pose.gd")


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	var st := Staging.make(ranch, player, &"rainbowdash", spot, you_dir, 3.6)
	var rd := st.actor
	var world := st.world
	# The cloud: a little behind where she will hover, 3 m up. Show clouds: white soft clumps.
	var cloud_at := st.at - st.to_you * 0.6 + Vector3(0, 3.0, 0)
	var cloud := Node3D.new()
	cloud.name = "NapCloud"
	world.add_child(cloud)
	cloud.global_position = cloud_at
	cloud.rotation.y = atan2(-st.to_you.x, -st.to_you.z)
	var fluff := StandardMaterial3D.new()
	# Lit from inside a little: the toon shading alone turned it storm grey (r1).
	fluff.albedo_color = Color(0.97, 0.98, 1.0)
	fluff.roughness = 1.0
	fluff.emission_enabled = true
	fluff.emission = Color(0.8, 0.84, 0.92)
	fluff.emission_energy_multiplier = 0.55
	for c: Array in [[-0.7, 0.0, 0.0, 0.6], [0.0, 0.12, 0.0, 0.75], [0.75, 0.0, 0.05, 0.6],
			[-0.3, 0.05, 0.45, 0.5], [0.35, 0.05, -0.4, 0.5], [1.25, -0.1, 0.0, 0.4], [-1.25, -0.1, 0.0, 0.42]]:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = float(c[3])
		sm.height = float(c[3]) * 1.25
		mi.mesh = sm
		mi.material_override = fluff
		cloud.add_child(mi)
		mi.position = Vector3(float(c[0]), float(c[1]), float(c[2]))
	ToonStyler.style(cloud, &"prop", {})
	# Asleep on top: lying along the cloud, side-on to you, sunk a little into the fluff.
	var nap := cloud_at + Vector3(0, 0.42, 0)
	rd.global_position = nap
	rd.face(nap + st.cam_side)
	rd.clip(&"sleep", 0.0)
	var asleep: Dictionary = (PonyActing.FACES[&"neutral"] as Dictionary).duplicate()
	asleep[&"CloseEyes"] = 1.0
	rd.acting.set_weights(asleep, 0.0)
	rd.acting.blink_interval = Vector2(60.0, 90.0)
	# Her rig has no spread-wing mesh: the wing bones open from the rest pose instead.
	var wings: SkeletonModifier3D = WingScript.attach(
		rd.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	# Where she stops: a body length in front of you, hovering at her standing eye height.
	var hover := st.at + Vector3(0, 0.55, 0)
	# Her tail hangs off the back of the cloud (she lies facing the camera side).
	var tail_pt := nap - st.cam_side * 0.75 + Vector3(0, -0.1, 0)
	var trail := TrailScript.new() as Node3D
	trail.set("target", rd)
	trail.set("on", false)
	world.add_child(trail)
	var breathe := cloud.create_tween().set_loops()
	breathe.tween_property(cloud, "scale", Vector3(1.03, 0.97, 1.03), 1.4).set_trans(Tween.TRANS_SINE)
	breathe.tween_property(cloud, "scale", Vector3.ONE, 1.4).set_trans(Tween.TRANS_SINE)
	var bump := func(amount: float) -> void:
		var tw := cloud.create_tween()
		tw.tween_property(cloud, "position:y", cloud_at.y - amount, 0.07)
		tw.tween_property(cloud, "position:y", cloud_at.y, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# The close-up is measured with her at the hover, facing you.
	rd.global_position = hover
	rd.face(st.talk)
	var dare := st.close(3.8, "rainbowdash/1", "Bet you can't beat me to the castle.", 0.7, 38.0, 3.2, 30.0)
	rd.global_position = nap
	rd.face(nap + st.cam_side)
	# Her flight (owner, take 4: "straight lines, no flight like Derpy"): off the cloud, a dive
	# out to the far side, one real vertical loop for no reason at all, then a swoop straight at
	# you that brakes into the hover. One smooth curve, one ease, her body along it.
	var away := -st.cam_side
	var loop_c := st.at - st.to_you * 3.2 + away * 1.6 + Vector3(0, 2.3, 0)
	const LOOP_R := 1.35
	var flight: Array = [nap,
		nap + Vector3(0, 0.7, 0) + away * 0.9,
		loop_c - Vector3(0, LOOP_R * 0.6, 0) - st.to_you * 2.6 + away * 0.3]
	flight.append_array(FlyPath.loop_points(loop_c, LOOP_R, st.to_you, away * 0.35))
	flight.append_array([loop_c - Vector3(0, LOOP_R * 0.85, 0) + st.to_you * 1.8 + away * 0.2,
		hover - st.to_you * 1.1 + Vector3(0, 0.15, 0),
		hover])
	# Where the loop sits in the flight, as a share of its length, roughly: no settling to the
	# sky there, so she goes over the top upside down.
	var loop_from := 0.3
	var loop_to := 0.78
	StageActor.report_path(world, nap, flight, 0.0)
	var fly_pose: SkeletonModifier3D = FlyPoseScript.attach(
		rd.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	var exit_to := st.at - st.to_you * 30.0 + away * 10.0 + Vector3(0, 9.0, 0)
	var shots := [
		# 1. Up from beside you: a cloud over the square, a rainbow tail hanging off it.
		{"from": st.talk + st.to_you * 2.2 + st.cam_side * 1.8 + Vector3(0, 0.9, 0),
			"to": st.talk + st.to_you * 1.9 + st.cam_side * 1.6 + Vector3(0, 0.85, 0),
			"look": cloud_at + Vector3(0, 0.3, 0), "time": 3.6, "fov": 44.0, "ease": "linear"},
		# 2. On the cloud: she sleeps. The cloud bumps (you knocked the cart under it). Her
		# head comes up, one eye open, annoyed.
		# (Her tail, not her face: this rig family has no eyelid flexes, so she can't be shown
		# asleep with her eyes shut yet. The tail hanging over the edge says it.)
		{"from": tail_pt + st.to_you * 2.5 + st.cam_side * 0.4 + Vector3(0, 0.3, 0), "ease": "hold",
			"look": tail_pt + Vector3(0, 0.1, 0), "time": 2.6, "fov": 34.0, "dof": "look"},
		# 3. Wide: she is gone in a streak, a loop for no reason, and stops dead in front of you.
		# (Close in and wide-angle: r1's camera stood 10 m out, behind a house beam.)
		{"from": loop_c.lerp(hover, 0.5) + st.cam_side * 6.5 + Vector3(0, 0.4, 0),
			"look": loop_c.lerp(hover, 0.4) + Vector3(0, 0.2, 0), "time": 3.6, "fov": 62.0},
		# 4. Close: hovering, wings going, the grin. The dare.
		dare,
		# 5. Off toward the castle; the trail fades over the square.
		st.two_shot(3.2, 6.2, 1.4, 46.0),
	]
	# Eyes shut again as each shot starts: set right after the spawn, before her face was
	# ready, it didn't take (r2: asleep with her eyes open).
	var face := rd.body.find_children("Face", "SkeletonModifier3D", true, false)
	var shut := func(on: bool) -> void:
		for f in face:
			f.set("eyes_closed", on)
	shots[0]["call"] = func() -> void:
		rd.acting.set_weights(asleep, 0.0)
		shut.call(true)
	shots[1]["call"] = func() -> void:
		rd.acting.set_weights(asleep, 0.0)
		shut.call(true)
		var tw := rd.create_tween()
		tw.tween_interval(0.9)
		tw.tween_callback(func() -> void: bump.call(0.12))
		tw.tween_interval(0.35)
		tw.tween_callback(func() -> void:
			rd.acting.blink_interval = Vector2(2.0, 4.0)
			shut.call(false)
			rd.express(&"angry", 0.25))
	shots[2]["call"] = func() -> void:
		breathe.kill()
		wings.create_tween().tween_property(wings, "influence", 1.0, 0.15)
		fly_pose.create_tween().tween_property(fly_pose, "influence", 1.0, 0.25)
		rd.clip(&"idle", 0.1)
		rd.express(&"grin", 0.1)
		trail.set("on", true)
		bump.call(0.2)
		var tw := FlyPath.fly(rd, flight, 3.3, Tween.TRANS_SINE, Tween.EASE_IN_OUT, loop_from, loop_to)
		tw.tween_callback(func() -> void:
			trail.set("on", false)
			rd.face(st.talk))
	shots[3]["call"] = Staging.both(shots[3]["call"], func() -> void:
		trail.set("on", false)
		rd.global_position = hover
		rd.rotation = Vector3.ZERO
		rd.face(st.talk)
		wings.influence = 1.0
		# Hovering: legs hang loose, half the flying pose.
		fly_pose.influence = 0.4
		rd.express(&"smug", 0.2))
	shots[4]["call"] = func() -> void:
		rd.global_position = hover
		rd.rotation = Vector3.ZERO
		rd.face(st.talk)
		wings.influence = 1.0
		fly_pose.influence = 0.4
		rd.express(&"determined", 0.1)
		var tw := rd.create_tween()
		tw.tween_interval(0.7)
		tw.tween_callback(func() -> void:
			trail.set("on", true)
			fly_pose.create_tween().tween_property(fly_pose, "influence", 1.0, 0.2)
			var mid := hover + (exit_to - hover).normalized() * 2.0 + Vector3(0, -0.2, 0)
			FlyPath.fly(rd, [hover, mid, hover.lerp(exit_to, 0.4) + Vector3(0, 1.0, 0), exit_to], 1.4, Tween.TRANS_QUAD, Tween.EASE_IN))
	# Nothing of the world's between the wide camera and her loop (r7: a lamp post stood in
	# the foreground of it).
	var hidden := StageActor.clear_view(world, [shots[2]["from"]], loop_c, [rd, player, cloud, trail])
	hidden.append_array(StageActor.clear_view(world, [shots[2]["from"]], hover, [rd, player, cloud, trail]))
	await st.play(shots, [cloud, trail])
	StageActor.restore_set(hidden)
	cloud.queue_free()
	trail.queue_free()
	st.done()
