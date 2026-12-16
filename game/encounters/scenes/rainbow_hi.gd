extends RefCounted
## RAINBOW DASH, THE DARE (docs/encounter_roster.json, "Twenty Percent Cooler Race", the find).
## Built from ENCOUNTER BLOCKS (encounters/staging.gd). A cloud over the square with a rainbow
## tail hanging off it. The cloud bumps; she lifts her head, annoyed; she is gone in a streak,
## loops once for no reason at all, and stops dead in front of you, hovering. One line, the
## dare. Then she is off toward the castle and the trail fades.
## Show reference: Rainbow Dash napping on clouds (S1 "Winter Wrap Up", "Sonic Rainboom").

const TrailScript := preload("res://encounters/rainbow_trail.gd")
const WingScript := preload("res://encounters/wing_open.gd")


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
	# Her loop: up off the cloud, out wide on the far side, round and down to the hover.
	var away := -st.cam_side
	# Kept inside the wide shot's frame (r5: the big loop ran out of the top of it).
	var loop := [cloud_at + Vector3(0, 1.2, 0) + away * 0.8,
		cloud_at + Vector3(0, 1.6, 0) + away * 3.0 - st.to_you * 1.2,
		st.at + Vector3(0, 2.6, 0) + away * 4.0 + st.to_you * 1.0,
		st.at + Vector3(0, 1.3, 0) + away * 2.0 + st.to_you * 0.4,
		hover]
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
		{"from": st.at.lerp(st.talk, 0.55) + st.cam_side * 4.2 + Vector3(0, 0.9, 0),
			"look": st.at.lerp(st.talk, 0.3) + away * 2.0 + Vector3(0, 2.2, 0), "time": 2.6, "fov": 70.0},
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
		rd.clip(&"idle", 0.1)
		rd.express(&"grin", 0.1)
		trail.set("on", true)
		rd.glide(loop, 2.1, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
		var tw := rd.create_tween()
		for p: Vector3 in loop:
			tw.tween_callback(func() -> void: rd.face(p))
			tw.tween_interval(2.1 / loop.size())
		tw.tween_callback(func() -> void:
			trail.set("on", false)
			rd.face(st.talk))
	shots[3]["call"] = Staging.both(shots[3]["call"], func() -> void:
		trail.set("on", false)
		rd.global_position = hover
		rd.face(st.talk)
		rd.express(&"smug", 0.2))
	shots[4]["call"] = func() -> void:
		rd.global_position = hover
		rd.express(&"determined", 0.1)
		var tw := rd.create_tween()
		tw.tween_interval(0.7)
		tw.tween_callback(func() -> void:
			rd.face(exit_to)
			trail.set("on", true)
			rd.glide([exit_to], 1.3, Tween.TRANS_QUAD, Tween.EASE_IN))
	await st.play(shots, [cloud, trail])
	cloud.queue_free()
	trail.queue_free()
	st.done()
