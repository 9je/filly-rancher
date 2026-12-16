class_name MaudBoulder
extends RefCounted
## MAUD'S VISIT, "WHERE IS BOULDER" (docs/encounter_roster.json; cinema proof 2026-12-15).
## The joke is the stillness (docs/research/cinema_refs.md): she barely moves, the camera holds
## on her face and lets the silence play; emotion is one slow blink, an eye slide, the smallest
## mouth curve. Three beats for the proof: the find, one wrong rock, Boulder. One side of
## the line throughout; every cut has a reason (owner, 2026-12-15: "cuts around").
## Show reference: playtest/refs/maud_deadpan, maud_boulder.

const ROCKS := ["rock_smallA", "rock_smallC"]


## `bank` is where she stands, `water` a point out on the river she looks over.
static func run(ranch: Node, player: Node3D, bank: Vector3, water: Vector3) -> void:
	var world := ranch.get_tree().current_scene as Node3D
	var terrain: Object = ranch.get("terrain")
	var ground := func(x: float, z: float) -> float:
		return float(terrain.call("height_at", x, z)) if terrain != null else bank.y
	var out := (water - bank)
	out.y = 0.0
	out = out.normalized()
	var side := out.cross(Vector3.UP).normalized()
	var at := Vector3(bank.x, ground.call(bank.x, bank.z), bank.z)
	# Where you stand to talk: up the bank from her, on the land side, far enough back that
	# your muzzle stays out of her close-up (take 2: it sat in the frame's edge).
	var talk := at - (out * 2.2 + side * 1.6).normalized() * 3.3
	talk.y = float(ground.call(talk.x, talk.z))
	var to_you := talk - at
	to_you.y = 0.0
	to_you = to_you.normalized()
	var yaw_you := atan2(-to_you.x, -to_you.z)
	# THE LINE is her and you; every camera stays on one side of it, the land side (`cam_side`,
	# square to the line, not to the river: take 1's cameras were measured off the river and
	# came out behind her). The cuts never jump the axis, so the edit reads as one look.
	var cam_side := Vector3(-to_you.z, 0.0, to_you.x)
	if cam_side.dot(out) > 0.0:
		cam_side = -cam_side
	# Where the rocks are set down: in front of her, a touch toward the cameras so her legs
	# never hide them.
	var rp := at + to_you * 0.9 + cam_side * 0.4
	rp.y = float(ground.call(rp.x, rp.z))
	# THE INSERT: low by the rock, looking at it, her forehooves standing behind it (take 3:
	# looking past it at her legs left the rock small in a corner and out of focus).
	var insert_from := rp + to_you * 1.35 + cam_side * 0.9 + Vector3(0, 0.5, 0)
	var insert_look := rp - to_you * 0.1 + Vector3(0, 0.3, 0)
	var maud := StageActor.spawn(world, &"maudpie", at)
	# She starts looking out over the water with her back to you, turned a little toward the
	# camera so the opening sees her profile; the turn to you then swings her face past it.
	maud.face(at - to_you * 0.95 + cam_side * 0.3)
	maud.express(&"deadpan", 0.0)
	maud.acting.talk_size = 0.4
	# One deliberate blink a beat, not the idle blinker's every few seconds.
	maud.acting.blink_interval = Vector2(40.0, 60.0)
	# Rocks all along the bank: dozens, all grey, none of them Boulder.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# Clear ground round her, you, and most of all round where Boulder goes, so the last
	# frame reads Boulder and not one rock among several.
	var keep_clear := [[at, 1.3], [talk, 1.3], [rp, 2.2], [insert_from, 1.3], [at.lerp(talk, 0.5), 1.3]]
	for i in 34:
		var p := at + side * rng.randf_range(-7.0, 7.0) + out * rng.randf_range(-4.0, 0.2)
		var near := false
		for c: Array in keep_clear:
			var cp: Vector3 = c[0]
			if Vector2(p.x - cp.x, p.z - cp.z).length() < float(c[1]):
				near = true
		if near:
			continue
		# Lower than her bank is the riverbed: no rocks in the water.
		if float(ground.call(p.x, p.z)) < at.y - 0.12:
			continue
		_rock(world, Vector3(p.x, ground.call(p.x, p.z), p.z), rng.randf_range(1.1, 2.0), rng.randi() % ROCKS.size(), rng.randf() * TAU)
	player.global_position = Vector3(talk.x, talk.y + 0.05, talk.z)
	var pd := at - talk
	player.rotation.y = atan2(-pd.x, -pd.z)
	var cin := Cinematic.shared(ranch.get_tree())
	# Things one beat makes and a later beat clears (lambdas capture values, so share a dict).
	var fx := {}
	# Her face after the turn: turn her for a moment to measure, then back.
	var yaw0 := maud.rotation.y
	maud.rotation.y = yaw_you
	var fp := maud.face_point()
	maud.rotation.y = yaw0
	# THE CLOSE-UP: a three-quarter on her, 40 degrees off her eye-line on the camera side, a
	# hair below her eyes; she sits on the far third so she looks into the open frame.
	var toward := (to_you * cos(deg_to_rad(40.0)) + cam_side * sin(deg_to_rad(40.0))).normalized()
	var close_from := fp + toward * 2.4 + Vector3(0, -0.05, 0)
	var close_fwd := (fp - close_from).normalized()
	var close_right := close_fwd.cross(Vector3.UP).normalized()
	var into := signf(to_you.dot(close_right))
	var close_look := fp + close_right * into * 0.24 + Vector3(0, -0.08, 0)
	# A slow blink: the lid comes down and goes back up in about a third of a second each way.
	var slow_blink := func(face: StringName) -> void:
		var w: Dictionary = (PonyActing.FACES[face] as Dictionary).duplicate()
		w[&"CloseEyes"] = 1.0
		maud.acting.set_weights(w, 0.28)
		var tb := maud.create_tween()
		tb.tween_interval(0.42)
		tb.tween_callback(func() -> void: maud.express(face, 0.34))
	var drop := func(size: float, kind: int, yaw: float) -> void:
		if fx.has("rock"):
			(fx["rock"] as Node).queue_free()
		var r := _rock(world, rp + Vector3(0, 0.3, 0), size, kind, yaw)
		fx["rock"] = r
		var tw := r.create_tween()
		tw.tween_property(r, "global_position", rp, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void: SceneSound.play(world, &"boulder_plonk" if size > 1.2 else &"rock_plonk"))
		tw.tween_property(r, "global_position", rp + Vector3(0, 0.03, 0), 0.06).set_ease(Tween.EASE_OUT)
		tw.tween_property(r, "global_position", rp, 0.06).set_ease(Tween.EASE_IN)
	# Her turn to you, the long way round through the camera so her face sweeps past it.
	var turn_by := wrapf(yaw_you - yaw0, -PI, PI)
	var mid := yaw0 + turn_by * 0.5
	if Vector3(-sin(mid), 0, -cos(mid)).dot(cam_side) < 0.0:
		turn_by -= signf(turn_by) * TAU
	var two := at.lerp(talk, 0.45)
	var shots := [
		# 1. The riverbank. A slow push in on a grey pony among grey rocks, looking out at the
		# water, you at the edge of frame. Then, without a cut, she turns her whole body to you
		# (never just the head), slowly.
		{"from": at + cam_side * 6.4 + to_you * 0.4 + Vector3(0, 1.5, 0), "to": at + cam_side * 4.9 + to_you * 0.2 + Vector3(0, 1.3, 0),
			"look": at + to_you * 1.3 + Vector3(0, 0.75, 0), "look_to": at + to_you * 1.1 + Vector3(0, 0.85, 0),
			"time": 6.4, "fov": 42.0, "ease": "linear",
			"call": func() -> void:
				SceneSound.music(world, &"maud_open")
				var tw := maud.create_tween()
				tw.tween_interval(2.6)
				tw.tween_property(maud, "rotation:y", yaw0 + turn_by, 2.6) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)},
		# 2. Her face. A long hold. One slow blink. "I have lost Boulder." Then nothing.
		{"from": close_from, "ease": "hold", "look": close_look, "time": 6.4, "fov": 30.0, "dof": "look",
			"call": func() -> void:
				var tw := maud.create_tween()
				tw.tween_interval(1.1)
				SceneSound.fade(fx["river"], -7.0, 1.2)
				SceneSound.fade(fx["breeze"], -10.0, 1.2)
				tw.tween_callback(func() -> void: slow_blink.call(&"deadpan"))
				tw.tween_interval(1.1)
				tw.tween_callback(func() -> void: maud.speak("maudpie/1_a", "I have lost Boulder.", cin))},
		# 3. You set a rock down in front of her: low, her hooves behind it.
		{"from": insert_from, "ease": "hold", "look": insert_look, "time": 2.2, "fov": 40.0, "dof": "look",
			"call": func() -> void:
				var tw := maud.create_tween()
				tw.tween_interval(0.5)
				tw.tween_callback(func() -> void: drop.call(1.0, 1, 0.4))},
		# 4. Her face again, same frame: her eyes go down to it, stay, come back up. The review.
		{"from": close_from, "ease": "hold", "look": close_look, "time": 6.0, "fov": 30.0, "dof": "look",
			"call": func() -> void:
				var tw := maud.create_tween()
				tw.tween_interval(0.5)
				tw.tween_callback(func() -> void: maud.acting.gaze(Vector2(0.0, -0.06)))
				tw.tween_interval(1.6)
				tw.tween_callback(func() -> void: maud.acting.gaze(Vector2.ZERO))
				tw.tween_interval(0.6)
				tw.tween_callback(func() -> void: maud.speak("maudpie/2_a", "That's a rock. It's not Boulder.", cin))},
		# 5. Later: a different rock goes down. Boulder.
		{"from": insert_from, "ease": "hold", "look": insert_look, "time": 2.2, "fov": 40.0, "dof": "look",
			"call": func() -> void:
				var tw := maud.create_tween()
				tw.tween_interval(0.5)
				tw.tween_callback(func() -> void: drop.call(1.3, 0, 1.1))},
		# 6. A touch tighter on the same line. She looks at Boulder. Nothing moves. Nothing. Then
		# the smallest curve of her mouth, one slow blink, and the line.
		{"from": close_from.lerp(fp, 0.08), "ease": "hold", "look": close_look, "time": 8.0, "fov": 29.0, "dof": "look",
			"call": func() -> void:
				maud.acting.gaze(Vector2(0.0, -0.06))
				SceneSound.fade(fx["river"], -10.0, 1.5)
				SceneSound.fade(fx["breeze"], -14.0, 1.5)
				var tw := maud.create_tween()
				tw.tween_interval(2.2)
				tw.tween_callback(func() -> void: maud.acting.gaze(Vector2.ZERO))
				tw.tween_interval(0.8)
				tw.tween_callback(func() -> void:
					maud.express(&"deadpan_warm", 0.9))
				tw.tween_interval(1.0)
				tw.tween_callback(func() -> void: slow_blink.call(&"deadpan_warm"))
				tw.tween_interval(0.9)
				tw.tween_callback(func() -> void: maud.speak("maudpie/4_a", "This is the happiest I have ever been.", cin))},
		# 7. The two of you and Boulder by the river, square to the line, low enough that
		# Boulder sits in the foreground between you. Hold.
		{"from": two + cam_side * 4.3 + Vector3(0, 0.8, 0), "to": two + cam_side * 4.6 + Vector3(0, 0.88, 0),
			"look": two + Vector3(0, 0.55, 0), "time": 4.2, "fov": 40.0,
			"call": func() -> void:
				SceneSound.music(world, &"maud_end")
				SceneSound.fade(fx["river"], 0.0, 2.0)
				SceneSound.fade(fx["breeze"], 0.0, 2.0)},
	]
	var hidden := StageActor.clear_set(world, at, 30.0)
	fx["river"] = SceneSound.bed(world, &"river", 0.0, 1.5)
	fx["breeze"] = SceneSound.bed(world, &"breeze", 0.0, 2.0)
	await cin.play(shots, {"freeze": [player], "skippable": false, "host": world})
	SceneSound.stop(fx["river"], 1.5)
	SceneSound.stop(fx["breeze"], 1.5)
	StageActor.restore_set(hidden)
	maud.queue_free()


static func _rock(world: Node3D, at: Vector3, size: float, kind: int, yaw: float) -> Node3D:
	var scn: PackedScene = load("res://assets/models/nature/%s.glb" % ROCKS[kind])
	var r := scn.instantiate() as Node3D
	world.add_child(r)
	r.global_position = at
	r.rotation.y = yaw
	r.scale = Vector3.ONE * size
	# Maud's rocks are grey (Boulder is): the pack's are clay with teal tops.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.58, 0.58, 0.62)
	mat.roughness = 1.0
	for m in r.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = mat
	return r
