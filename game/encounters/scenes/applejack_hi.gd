extends RefCounted
## APPLEJACK, THE FIND (docs/encounter_roster.json, "Applebuck Showdown").
## Built from ENCOUNTER BLOCKS. Applejack at an apple tree, bucking it: apples drum into the
## bucket. One more buck, one last apple, and it drops right on top of the pile. She turns to
## you, sure of herself: "Howdy! Ah'm Applejack. Best apples in all of Equestria, right here."
## (Take 8, owner "redo": the hurt-leg beat and the tear read as dumb and are gone; APPLE.MOV
## moves to a later scene: its cue applemov_cant and voice applejack/applemov are kept.)
## Show reference: "Applebuck Season" (S1), her bucking; "The Ticket Master", her howdy.

const GameProps := preload("res://world/game_props.gd")
const BuckPoseScript := preload("res://encounters/buck_pose.gd")
const APPLE := Color(0.86, 0.15, 0.17)
const LEAF := Color(0.36, 0.66, 0.28)


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	# Cameras on the other side of the line from the default: on that side a house stood
	# between the two of you in every wide (take 1).
	var yd := Vector3(you_dir.x, 0, you_dir.z).normalized()
	var st := Staging.make(ranch, player, &"applejack", spot, you_dir, 3.6, -Vector3(-yd.z, 0, yd.x))
	var aj := st.actor
	var world := st.world
	# THE TREE, right behind her rump, and two more further back for the row.
	var set_root := Node3D.new()
	set_root.name = "AppleRow"
	world.add_child(set_root)
	var trees: Array[Node3D] = []
	var apples: Array = []
	# Take 7: at 1.05 m her rump went into the trunk; at 1.55 m (take 8 stage) the kick fell
	# short, and at 1.35 m the hooves stopped 0.52 m off the trunk with her tail 0.24 m off it.
	# 1.15 m with a higher kick (95 degrees), checked by PATH_TRUNK below.
	var tree_spots := [st.at - st.to_you * 1.15,
		st.at - st.to_you * 3.2 + st.cam_side * 2.6,
		st.at - st.to_you * 3.6 - st.cam_side * 2.4]
	for ti in tree_spots.size():
		# (buck_tree in build_game_props.py: 0.15 m of trunk where her hooves land, and a Crown
		# of leaves that shakes.)
		var t := GameProps.make(&"buck_tree")
		set_root.add_child(t)
		t.global_position = st.on_ground(tree_spots[ti])
		t.rotation.y = ti * 2.1
		var crown := t.get_node("Crown") as Node3D
		# Apples in the leaves, on its four low heads.
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + ti
		for k in 9:
			var ap := GameProps.make(&"apple")
			# Three reds, so a basketful still reads as apples.
			GameProps.tint(ap, [APPLE, APPLE.lightened(0.16), APPLE.darkened(0.2)][k % 3])
			crown.add_child(ap)
			ap.scale = Vector3.ONE * 0.6
			var i := k % 4
			var around := i * TAU / 4.0 + 0.4
			var head := Vector3(sin(around) * 0.72, 0.4 + 0.1 * (i % 2), cos(around) * 0.72)
			var a := around + rng.randf_range(-0.9, 0.9)
			var y := rng.randf_range(-0.45, 0.3)
			var q := sqrt(1.0 - y * y)
			ap.position = head + Vector3(sin(a) * q, y * 0.86, cos(a) * q) * 0.68
			if ti == 0:
				apples.append(ap)
		trees.append(t)
	# The bucket, beside the near tree on the camera side, where the apples land.
	var bucket := GameProps.make(&"basket")
	bucket.scale = Vector3.ONE * 0.62
	set_root.add_child(bucket)
	var bucket_at := st.on_ground(tree_spots[0] + st.cam_side * 0.75 + st.to_you * 0.25)
	bucket.global_position = bucket_at
	# Its handle across the insert's frame, over the apples.
	bucket.rotation.y = atan2(st.cam_side.x, st.cam_side.z)

	aj.face(st.talk)
	var sk := aj.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var buck: SkeletonModifier3D = BuckPoseScript.attach(sk)
	# A higher kick, so her hooves reach the trunk before her tail does (take 8).
	buck.set("hind_kick", deg_to_rad(95.0))
	var cin := Cinematic.shared(ranch.get_tree())
	var fallen := [0]
	var drop_apples := func(count: int) -> void:
		for k in count:
			if fallen[0] >= apples.size():
				return
			var ap: Node3D = apples[fallen[0]]
			fallen[0] += 1
			var from := ap.global_position
			ap.top_level = true
			ap.global_position = from
			var n: int = fallen[0]
			var ring := 0.15 if n <= 6 else 0.05
			var to := bucket_at + Vector3(cos(n * 2.4) * ring, 0.33 + (0.12 if n > 6 else 0.0), sin(n * 2.4) * ring)
			var tw := ap.create_tween()
			tw.tween_interval(k * 0.09)
			tw.tween_property(ap, "global_position", to, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func() -> void:
				SceneSound.play(world, &"rock_plonk", -16.0, 1.6))
	var shake_tree := func(t: Node3D, amt: float) -> void:
		var crown := t.get_node("Crown") as Node3D
		var tw := crown.create_tween()
		# 4 Hz, damped: far under the 15 Hz alias line.
		for k in 4:
			var a := amt * pow(0.55, k)
			tw.tween_property(crown, "rotation:z", deg_to_rad(a), 0.06)
			tw.tween_property(crown, "rotation:z", deg_to_rad(-a), 0.06)
		tw.tween_property(crown, "rotation:z", 0.0, 0.06)
	# One buck: tip forward, kick, thump, back. `power` 1 is a full kick.
	var do_buck := func(power: float) -> void:
		var tw := aj.create_tween()
		tw.tween_property(buck, "influence", power, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			SceneSound.play(world, &"rump_thud", -4.0 if power > 0.7 else -12.0)
			shake_tree.call(trees[0], 6.0 * power)
			if power > 0.7:
				cin.kick(0.015))
		tw.tween_interval(0.08)
		tw.tween_property(buck, "influence", 0.0, 0.22).set_trans(Tween.TRANS_SINE)

	# Her first meeting: a confident howdy. No take of hers fits it (her only proof take is
	# the APPLE.MOV line), so it plays as a caption with her mouth moving.
	var close := st.close(4.6, "applejack/howdy", "Howdy! Ah'm Applejack. Best apples in all of Equestria, right here.", 0.45, 36.0, 2.5, 30.0)
	var shots := [
		# 1. The row: her at the near tree, bucking it, easy and sure. Apples drum down.
		{"from": Vector3.ZERO, "to": Vector3.ZERO, "look": Vector3.ZERO, "time": 3.8, "fov": 42.0, "ease": "linear"},
		# 2. The bucket, low: apples thunking in, the pile rising.
		# Higher than take 8's (0.35): it looks down into the bucket at the pile, over her legs.
		st.insert(2.8, bucket_at + Vector3(0, 0.1, 0), 1.5, 0.85, 36.0),
		# 3. Wider: one more big buck; the last apple drops, right on top of the pile. A nod.
		{"from": Vector3.ZERO, "to": Vector3.ZERO, "look": Vector3.ZERO, "time": 3.0, "fov": 42.0},
		# 4. Her, close, to you: the howdy, a grin.
		close,
	]
	# The bucket insert from the bucket's own outer side, looking down into it, so her legs are
	# not between it and the lens (in-game t9: her flank filled half the frame).
	shots[1]["from"] = st._cam(bucket_at + st.cam_side * 1.15 + st.to_you * 0.35 + Vector3(0, 1.0, 0))
	shots[1]["look"] = bucket_at + Vector3(0, 0.12, 0) - st.cam_side * 0.1
	# The wides: the tree, her and you in a row across the frame, from the side.
	var row_mid: Vector3 = (tree_spots[0] as Vector3).lerp(st.talk, 0.42)
	shots[0]["from"] = st._cam(row_mid + st.cam_side * 6.6 + Vector3(0, 1.6, 0))
	shots[0]["to"] = st._cam(row_mid + st.cam_side * 5.6 + Vector3(0, 1.45, 0))
	shots[0]["look"] = row_mid + Vector3(0, 1.0, 0)
	shots[2]["from"] = st._cam(row_mid + st.cam_side * 5.8 + Vector3(0, 1.3, 0))
	shots[2]["to"] = st._cam(row_mid + st.cam_side * 5.3 + Vector3(0, 1.3, 0))
	# Up a little, so the crown the last apple falls from is in the frame (t9b cut it off).
	shots[2]["look"] = row_mid + Vector3(0, 1.3, 0)
	shots[2]["fov"] = 46.0
	# MEASURED over the bucking: the nearest her hind hooves come to the trunk's surface (want
	# about 0: a touch) and the nearest any other bone of hers comes (want well above 0).
	var trunk_at: Vector3 = trees[0].global_position
	var gaps := {"hoof": 99.0, "body": 99.0, "hoof_bone": "", "body_bone": ""}
	var measure := func(_t: float) -> void:
		for bi in sk.get_bone_count():
			var bp := sk.global_transform * sk.get_bone_global_pose(bi).origin
			if bp.y - trunk_at.y > 1.9:
				continue
			var d := Vector2(bp.x - trunk_at.x, bp.z - trunk_at.z).length() - 0.15
			var bn := sk.get_bone_name(bi)
			var key := "hoof" if "Rear" in bn else "body"
			if d < float(gaps[key]):
				gaps[key] = d
				gaps[key + "_bone"] = bn
	shots[0]["call"] = func() -> void:
		var mt := aj.create_tween()
		mt.tween_method(measure, 0.0, 1.0, 3.7)
		mt.tween_callback(func() -> void:
			print("PATH_TRUNK hind hoof gap %.2f m (%s), body gap %.2f m (%s)" % [gaps["hoof"], gaps["hoof_bone"], gaps["body"], gaps["body_bone"]]))
		aj.express(&"determined", 0.0)
		var tw := aj.create_tween()
		tw.tween_interval(0.5)
		tw.tween_callback(func() -> void:
			do_buck.call(1.0)
			drop_apples.call(3))
		tw.tween_interval(0.85)
		tw.tween_callback(func() -> void:
			do_buck.call(1.0)
			drop_apples.call(2))
		tw.tween_interval(0.85)
		tw.tween_callback(func() -> void:
			do_buck.call(1.0)
			drop_apples.call(2))
	shots[1]["call"] = func() -> void:
		aj.express(&"happy", 0.2)
		var tw := aj.create_tween()
		tw.tween_interval(0.4)
		tw.tween_callback(func() -> void:
			do_buck.call(1.0)
			drop_apples.call(1))
	# 3. One more, a big one: the last apple lands square on the pile. She looks: perfect.
	shots[2]["call"] = func() -> void:
		aj.express(&"determined", 0.1)
		var tw := aj.create_tween()
		tw.tween_interval(0.5)
		tw.tween_callback(func() -> void:
			do_buck.call(1.0)
			drop_apples.call(apples.size()))
		tw.tween_interval(0.9)
		tw.tween_callback(func() -> void:
			aj.express(&"smug", 0.2)
			aj.squash(Vector3(0, 1, 0), 0.04, 0.3))
	shots[3]["call"] = Staging.both(shots[3]["call"], func() -> void:
		buck.influence = 0.0
		aj.express(&"grin", 0.15)
		var tw := aj.create_tween()
		tw.tween_interval(3.4)
		tw.tween_callback(func() -> void: aj.express(&"happy", 0.3)))
	await st.play(shots, [set_root])
	set_root.queue_free()
	buck.queue_free()
	st.done()
