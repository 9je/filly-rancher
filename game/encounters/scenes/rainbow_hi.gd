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
	# Asleep on top: lying along the cloud, side-on to you, sunk a little into the fluff.
	# Take 8 ("asleep, her legs have no cel shading: one mush"): her folded legs are her coat's
	# blue against her coat's blue with no line between. Sunk 6 cm more and tucked in: a roll
	# of fluff along her belly on your side hides the folded legs, like a blanket.
	var nap := cloud_at + Vector3(0, 0.36, 0)
	for k in 4:
		var tuft := MeshInstance3D.new()
		var tm := SphereMesh.new()
		tm.radius = 0.24 if k % 2 == 0 else 0.2
		tm.height = tm.radius * 1.5
		tuft.mesh = tm
		tuft.material_override = fluff
		cloud.add_child(tuft)
		tuft.global_position = nap + st.to_you * 0.3 + st.cam_side * (-0.45 + 0.27 * k) + Vector3(0, 0.08, 0)
	ToonStyler.style(cloud, &"prop", {})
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
	# She rides the bump with the cloud (take 5: "why does the cloud move but not her").
	var riding := {"on": true}
	var bump := func(amount: float) -> void:
		cloud.create_tween().tween_method(func(k: float) -> void:
			var dy := -amount * sin(PI * minf(k / 0.25, 1.0)) if k < 0.25 else -amount * 0.35 * sin(PI * (k - 0.25) / 0.75)
			cloud.global_position.y = cloud_at.y + dy
			if riding["on"]:
				rd.global_position.y = nap.y + dy, 0.0, 1.0, 0.6)
	# The close-up is measured with her at the hover, facing you.
	rd.global_position = hover
	rd.face(st.talk)
	var dare := st.close(3.2, "rainbowdash/dare", "Bet you can't beat me!", 0.7, 38.0, 3.2, 30.0)
	rd.global_position = nap
	rd.face(nap + st.cam_side)
	# Her flight (owner, take 4: "straight lines, no flight like Derpy"): off the cloud, a dive
	# out to the far side, one real vertical loop for no reason at all, then a swoop straight at
	# you that brakes into the hover. One smooth curve, one ease, her body along it.
	var away := -st.cam_side
	# Big and up against the sky (take 5: "could be better for such a hype character"; the
	# 1.35 m loop sat small against the hills).
	var loop_c := st.at - st.to_you * 3.4 + away * 1.6 + Vector3(0, 3.3, 0)
	const LOOP_R := 2.1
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
		# Her, not her tail (take 5): side-on along the cloud, so the jolt and her head coming
		# up both read.
		# A little above her eye line: from below, her mane hung over her waking eye (take 6).
		{"from": nap + st.to_you * 2.9 + st.cam_side * 0.5 + Vector3(0, 0.5, 0), "ease": "hold",
			"look": nap + st.cam_side * 0.25 + Vector3(0, 0.15, 0), "time": 2.8, "fov": 36.0, "dof": "look"},
		# 3. Wide: she is gone in a streak, a loop for no reason, and stops dead in front of you.
		# (Close in and wide-angle: r1's camera stood 10 m out, behind a house beam.)
		# Low on your side, looking up, the camera on her the whole way (take 5: a fixed wide
		# lost her small behind a chimney).
		# Out to the side, past you, so your head stays out of it (rainbow_v6).
		{"from": st.at + st.cam_side * 3.2 + st.to_you * 1.4 + Vector3(0, 0.45, 0),
			"look_node": rd, "look_height": 0.35, "time": 3.6, "fov": 58.0},
		# 4. Close: hovering, wings going, the grin. The dare.
		dare,
		# 5. "Come on, keep up!" and she is off; the trail fades over the square.
		# (Owner, playtest 2026-12-20 C1: her scene did not relate to what she does. The dare
		# was a race "to the castle" that never happened; now it is the race her game IS, the
		# finish arch she points you at when you talk to her.)
		st.two_shot(3.8, 6.2, 1.4, 46.0),
	]

	# Eyes shut again as each shot starts: set right after the spawn, before her face was
	# ready, it didn't take (r2: asleep with her eyes open).
	var face := rd.body.find_children("Face", "SkeletonModifier3D", true, false)
	# This rig has no lids: shut eyes are the whites in her coat color, irises hidden, the
	# lash line left (take 5 review: "asleep" with her eyes wide open).
	var coat: Material = null
	# [mesh, surface] of her irises and eye whites, by material name (the node names are not
	# the glTF mesh names).
	var eye_surfs := []
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color(0, 0, 0, 0)
	clear.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mi: MeshInstance3D in rd.body.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var nm := String(src.resource_name) if src != null else ""
			if nm.begins_with("Base_Iris") or nm.begins_with("Base_Eyes"):
				eye_surfs.append([mi, i, null, null])
			# Her eyes' glass: its shine stayed on the shut lid as a white oval (take 6: "you can
			# see pupils or reflection").
			elif nm.begins_with("Base_Transparent") or nm == "Material.002":
				eye_surfs.append([mi, i, null, clear])
			elif nm == "Base_Body" and coat == null:
				coat = mi.get_active_material(i)
	print("RD_EYE_SURFS %d coat=%s" % [eye_surfs.size(), str(coat)])
	# Flat coat color: her coat material on the eye mesh sampled the wrong part of her texture
	# (cinema rainbow_v6: white blanks, not shut eyes).
	if coat is ShaderMaterial:
		# Her coat, sky blue (her texture's commonest color is not her coat: the lids came out
		# pale, rainbow_v7).
		# A shade under her coat: the eyeball bulges out under the shut lid and catches more
		# light than her face, so her own coat color showed as a pale disc there (take 7).
		var col := Color(0.47, 0.76, 0.95).darkened(0.12)
		var flat := (coat as ShaderMaterial).duplicate() as ShaderMaterial
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.fill(Color(col.r, col.g, col.b, 1.0))
		flat.set_shader_parameter(&"albedo_texture", ImageTexture.create_from_image(img))
		coat = flat
	# The face-key export (cinema take 6) gave her real lids: they shut with the acting
	# layer's CloseEyes; the flat-eye stand-in below only hides what shows past them.
	rd.acting.coat_override = Color(0.47, 0.76, 0.95)
	rd.acting.painted_lid = false
	var shut := func(on: bool) -> void:
		for f in face:
			f.set("eyes_closed", on)
		# Kept with the real lids too: shut, a white sliver showed under her lid and her far
		# eye's iris poked out past her nose bridge (take-6 face test).
		# Back to what was there, not null: her eyes' toon shader is itself an override, and
		# null left the raw import's gray whites from waking on (rainbow_v8, take-6 test).
		for e: Array in eye_surfs:
			var mi := e[0] as MeshInstance3D
			var cur := mi.get_surface_override_material(e[1])
			var hide: Material = e[3] if e[3] != null else coat
			if on and cur != hide:
				e[2] = cur
			mi.set_surface_override_material(e[1], hide if on else e[2])
	var flap_snd := {}
	shots[0]["call"] = func() -> void:
		rd.acting.set_weights(asleep, 0.0)
		shut.call(true)
		PonyWings.set_spread(rd.body, false)
	shots[1]["call"] = func() -> void:
		rd.acting.set_weights(asleep, 0.0)
		shut.call(true)
		# A third of the way round to the lens across the cut: dead side-on, her waking eye
		# was a white disc with the iris on its far rim (take-6 face test).
		var cam_at: Vector3 = shots[1]["from"]
		var fwd := Vector3(-sin(rd.rotation.y), 0, -cos(rd.rotation.y))
		var to_cam := cam_at - rd.global_position
		to_cam.y = 0.0
		rd.face(rd.global_position + fwd * 0.67 + to_cam.normalized() * 0.33)
		var tw := rd.create_tween()
		tw.tween_interval(0.9)
		tw.tween_callback(func() -> void: bump.call(0.12))
		tw.tween_interval(0.35)
		tw.tween_callback(func() -> void:
			# Take 7 ("pupils on head"): from this three-quarters-behind angle an open eye shows
			# its iris past her nose bridge whatever she looks at (t8b, t8c), and turned to the
			# lens her forelock covers her face (t8d). So she grumbles awake with her eyes still
			# shut, brows down and a scowl; they open as she launches in the next shot.
			var grump: Dictionary = (PonyActing.FACES[&"angry"] as Dictionary).duplicate()
			grump[&"CloseEyes"] = 1.0
			rd.acting.set_weights(grump, 0.2)
			shut.call(true))
	shots[2]["call"] = func() -> void:
		breathe.kill()
		rd.acting.blink_interval = Vector2(2.0, 4.0)
		shut.call(false)
		for f in face:
			f.set("gaze_at", Vector3.INF)
		# The spread pair out for flight (take 6: "wings are stagnant", the folded pair flapped
		# against her side, unseen).
		PonyWings.set_spread(rd.body, true)
		wings.create_tween().tween_property(wings, "influence", 1.0, 0.15)
		fly_pose.create_tween().tween_property(fly_pose, "influence", 1.0, 0.25)
		rd.clip(&"idle", 0.1)
		rd.express(&"grin", 0.1)
		trail.set("on", true)
		bump.call(0.2)
		riding["on"] = false
		SceneSound.play(world, &"whoosh_by")
		var tws := rd.create_tween()
		tws.tween_interval(2.4)
		tws.tween_callback(func() -> void: SceneSound.play(world, &"whoosh_by"))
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
		PonyWings.set_spread(rd.body, true)
		# Hovering: legs hang loose, half the flying pose.
		fly_pose.influence = 0.4
		rd.express(&"smug", 0.2)
		# Quiet, under her line, and gone when she is (take 6: "the flap noise is loud").
		flap_snd["p"] = SceneSound.bed(world, &"wing_flaps", -14.0, 0.3)
		# Hovering, never still: a slow bob on the wingbeat (take 5: "her movement still a bit
		# weird", parked in the air).
		var y0 := hover.y
		rd.create_tween().tween_method(func(k: float) -> void:
			rd.global_position.y = y0 + 0.05 * sin(TAU * 1.4 * k), 0.0, 3.8, 3.8))
	shots[4]["call"] = func() -> void:
		rd.global_position = hover
		rd.rotation = Vector3.ZERO
		rd.face(st.talk)
		wings.influence = 1.0
		PonyWings.set_spread(rd.body, true)
		fly_pose.influence = 0.4
		rd.express(&"determined", 0.1)
		rd.speak("rainbowdash/keepup", "Come on, keep up!", st.cin)
		var tw := rd.create_tween()
		tw.tween_interval(1.15)
		tw.tween_callback(func() -> void:
			trail.set("on", true)
			fly_pose.create_tween().tween_property(fly_pose, "influence", 1.0, 0.2)
			SceneSound.play(world, &"whoosh_by")
			SceneSound.stop(flap_snd.get("p"), 0.5)
			var mid := hover + (exit_to - hover).normalized() * 2.0 + Vector3(0, -0.2, 0)
			FlyPath.fly(rd, [hover, mid, hover.lerp(exit_to, 0.4) + Vector3(0, 1.0, 0), exit_to], 1.4, Tween.TRANS_QUAD, Tween.EASE_IN))
	# Nothing of the world's between the wide camera and her loop (r7: a lamp post stood in
	# the foreground of it).
	var hidden := []
	for p: Vector3 in flight:
		hidden.append_array(StageActor.clear_view(world, [shots[2]["from"]], p, [rd, player, cloud, trail]))
	await st.play(shots, [cloud, trail])
	StageActor.restore_set(hidden)
	cloud.queue_free()
	trail.queue_free()
	st.done()
