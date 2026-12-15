class_name MaudBoulder
extends RefCounted
## MAUD'S VISIT, "WHERE IS BOULDER" (docs/encounter_roster.json; cinema proof 2026-12-15).
## The joke is the stillness (docs/research/cinema_refs.md): she barely moves, the camera holds
## on her face and lets the silence play; emotion is one slow blink, an eye slide, the smallest
## mouth curve. Three beats for the proof: the find, one wrong rock, Boulder.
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
	var maud := StageActor.spawn(world, &"maudpie", at)
	maud.face(at + out)
	maud.express(&"deadpan", 0.0)
	maud.acting.talk_size = 0.4
	# Rocks all along the bank: dozens, all grey, none of them Boulder.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 34:
		var p := at + side * rng.randf_range(-7.0, 7.0) + out * rng.randf_range(-4.0, 0.2)
		if p.distance_to(at) < 1.2 or p.distance_to(at - out * 2.2 - side * 1.6) < 1.0:
			continue
		# Lower than her bank is the riverbed: no rocks in the water.
		if float(ground.call(p.x, p.z)) < at.y - 0.12:
			continue
		_rock(world, Vector3(p.x, ground.call(p.x, p.z), p.z), rng.randf_range(1.1, 2.0), rng.randi() % ROCKS.size(), rng.randf() * TAU)
	# Where the player stands to talk: in front of her, a little off her shoulder.
	# Off her left, so the cameras on her right see her clear.
	var talk := at - out * 2.2 - side * 1.6
	player.global_position = Vector3(talk.x, ground.call(talk.x, talk.z) + 0.05, talk.z)
	var pd := at - talk
	player.rotation.y = atan2(-pd.x, -pd.z)
	var to_you := talk - at
	to_you.y = 0.0
	to_you = to_you.normalized()
	var yaw_you := atan2(-to_you.x, -to_you.z)
	var face_pt := func() -> Vector3: return maud.face_point()
	var held: Node3D = null
	var cin := Cinematic.shared(ranch.get_tree())
	var shots := [
		# 1. The riverbank. Maud, a grey shape among grey rocks, looking at the water. Nothing moves.
		{"from": at - out * 7.0 + side * 4.5 + Vector3(0, 2.2, 0), "to": at - out * 6.2 + side * 3.8 + Vector3(0, 1.9, 0),
			"look": at + out * 1.5 + Vector3(0, 0.6, 0), "time": 3.6, "fov": 46.0},
		# 2. She turns (her whole body, slowly; never just the head) to you.
		{"from": at - out * 3.0 + side * 1.4 + Vector3(0, 1.0, 0), "ease": "hold",
			"look": at + Vector3(0, 0.85, 0), "time": 2.6, "fov": 40.0, "dof": "look",
			"call": func() -> void:
				var tw := maud.create_tween()
				tw.tween_interval(0.6)
				tw.tween_property(maud, "rotation:y", maud.rotation.y + wrapf(yaw_you - maud.rotation.y, -PI, PI), 1.6) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)},
		# 3. Close on her face. A long hold. One slow blink. Then: "I have lost Boulder."
		{"from": Vector3.ZERO, "ease": "hold", "time": 4.2, "fov": 30.0, "dof": "look", "_face": 0.0,
			"caption": "",
			"call": func() -> void:
				var tw := maud.create_tween()
				tw.tween_interval(1.1)
				tw.tween_callback(func() -> void: maud.acting.blink())
				tw.tween_interval(0.9)
				tw.tween_callback(func() -> void:
					cin.line("I have lost Boulder.")
					maud.acting.say(1.3))},
		# 4. The bank: rocks. So many rocks.
		{"from": at - out * 1.0 + side * 6.0 + Vector3(0, 0.6, 0), "to": at - out * 1.0 + side * -2.0 + Vector3(0, 0.6, 0),
			"look": at + out * 0.2 + side * 3.0, "look_to": at + out * 0.2 + side * -5.0, "time": 3.4, "fov": 44.0,
			"call": func() -> void: cin.line("")},
		# 5. You hold one up. Her eyes slide down to it. Hold. The review.
		{"from": Vector3.ZERO, "ease": "hold", "time": 4.6, "fov": 34.0, "dof": "look", "_face": 0.15,
			"call": func() -> void:
				var rp := at - out * 0.75 - side * 0.3
				held = _rock(world, Vector3(rp.x, ground.call(rp.x, rp.z), rp.z), 1.2, 1, 0.4)
				maud.acting.gaze(Vector2(0.0, -0.05))
				var tw := maud.create_tween()
				tw.tween_interval(1.6)
				tw.tween_callback(func() -> void: maud.acting.gaze(Vector2.ZERO))
				tw.tween_interval(0.5)
				tw.tween_callback(func() -> void:
					cin.line("That's a rock. It's not Boulder.")
					maud.acting.say(1.6))},
		# 6. Later. You hold up Boulder. Hold on her: nothing moves. Nothing. Then the smallest curve.
		{"from": Vector3.ZERO, "ease": "hold", "time": 6.0, "fov": 28.0, "dof": "look", "_face": 0.0,
			"call": func() -> void:
				cin.line("")
				if held != null:
					held.queue_free()
				var bp := at - out * 0.75 - side * 0.3
				held = _rock(world, Vector3(bp.x, ground.call(bp.x, bp.z), bp.z), 1.6, 0, 1.1)
				maud.acting.gaze(Vector2(0.0, -0.04))
				var tw := maud.create_tween()
				tw.tween_interval(2.2)
				tw.tween_callback(func() -> void: maud.acting.gaze(Vector2.ZERO))
				tw.tween_interval(0.8)
				tw.tween_callback(func() -> void:
					maud.express(&"deadpan_warm", 0.9)
					maud.acting.blink())
				tw.tween_interval(0.9)
				tw.tween_callback(func() -> void:
					cin.line("This is the happiest I have ever been.")
					maud.acting.say(1.9))},
		# 7. Wide two-shot by the river. Hold.
		{"from": at - out * 0.6 + side * 4.2 + Vector3(0, 1.1, 0), "to": at - out * 0.9 + side * 5.0 + Vector3(0, 1.35, 0),
			"look": at + Vector3(0, 0.5, 0) - out * 0.8 - side * 0.6, "time": 3.4, "fov": 44.0,
			"call": func() -> void: cin.line("")},
	]
	# Face shots frame her after her turn: turn her for a moment to measure, then back.
	var yaw0 := maud.rotation.y
	maud.rotation.y = yaw_you
	var turned_face: Vector3 = face_pt.call()
	maud.rotation.y = yaw0
	for s: Dictionary in shots:
		if s.has("_face"):
			var fp := turned_face
			# Off her face toward you but swung to her right, clear of your body.
			var toward := (to_you * 0.65 + side * 0.85).normalized()
			s["from"] = fp + toward * 2.1 + Vector3(0, -0.04 - float(s["_face"]), 0)
			s["look"] = fp + Vector3(0, -0.06 - float(s["_face"]) * 1.5, 0)
			s.erase("_face")
	var hidden := StageActor.clear_set(world, at, 16.0)
	await cin.play(shots, {"freeze": [player], "skippable": false, "host": world})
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
