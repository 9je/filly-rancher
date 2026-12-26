class_name MaudBoulder
extends RefCounted
## MAUD'S VISIT, "WHERE IS BOULDER" (docs/encounter_roster.json; cinema proof 2026-12-15).
## The joke is the stillness (docs/research/cinema_refs.md): she barely moves, the camera holds
## on her face and lets the silence play; emotion is one slow blink, an eye slide, the smallest
## mouth curve. The find: Boulder is lost; a gray rock on the bank catches the eye; it is
## not Boulder. (Owner, take 5: no rock set down by anyone, no Boulder found here, and "This
## is the happiest I have ever been" waits for when you bring him back.) One side of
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
	# Out in front and away from Boulder's side, so the offered rock's close shot never has
	# Boulder in it (take 10 gave the reveal away there).
	# Off to her side, not between you (take 6: "the rock is sitting in-between them").
	# Take 7 (owner's idea): not a rock among rocks but a literal BOULDER, far taller than her,
	# one of a kind, further along the bank. "Is that Boulder?" No: her Boulder is a pocket rock.
	# Searched, not guessed: the first spot, near the wanted one, with bank under it and all
	# round it (t8b: the wanted spot was over the river).
	var land0 := _body_under(world, at)
	var rp := at + cam_side * 7.4 + to_you * 2.8
	var found := false
	# Take 8 ("the opening camera gets stuck behind the boulder"): at cam_side 5, to_you 1.2
	# it stood 0.6 m off the opening shot's sight line to her. Now every spot is also kept
	# 1.9 m (its radius and a margin) off each sight line from the opening and the close-ups.
	var sights: Array = [[at + cam_side * 6.4 + to_you * 0.4 + Vector3(0, 1.5, 0), at + to_you * 1.3],
		[at + cam_side * 4.9 + to_you * 0.2 + Vector3(0, 1.3, 0), at + to_you * 1.1],
		[at + cam_side * 6.4 + to_you * 0.4, at], [at + cam_side * 4.9 + to_you * 0.2, at]]
	var off_sight := func(c: Vector3) -> float:
		var best := 99.0
		for sl: Array in sights:
			var a2 := Vector2((sl[0] as Vector3).x, (sl[0] as Vector3).z)
			var b2 := Vector2((sl[1] as Vector3).x, (sl[1] as Vector3).z)
			var c2 := Vector2(c.x, c.z)
			var t := clampf((c2 - a2).dot(b2 - a2) / maxf((b2 - a2).length_squared(), 0.001), 0.0, 1.0)
			best = minf(best, c2.distance_to(a2.lerp(b2, t)))
		return best
	# Far enough along the bank that the pan finds it whole, 6 m or more from its camera (t9b at
	# cam_side 5 it filled the frame).
	for tries: Array in [[7.4, 2.8], [7.0, 3.6], [8.0, 2.2], [6.6, 4.2], [7.8, 3.8], [6.4, 2.8],
			[8.4, 3.0], [6.0, 4.6], [5.4, 3.2]]:
		var c := at + cam_side * float(tries[0]) + to_you * float(tries[1])
		var ok: bool = float(off_sight.call(c)) > 1.9
		for k in 8:
			var e := c + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * 1.6
			if _body_under(world, e) != land0:
				ok = false
		if ok and _body_under(world, c) == land0:
			rp = c
			found = true
			break
	print("PATH_BOULDER spot found: %s, %.2f m off the opening sight lines" % [str(found), float(off_sight.call(rp))])
	rp.y = float(ground.call(rp.x, rp.z))
	# THE INSERT: low by the rock, looking at it, her forehooves standing behind it (take 3:
	# looking past it at her legs left the rock small in a corner and out of focus).
	# Nearly straight on from your side, so Boulder (far side, behind) falls outside its
	# frame (m9: the old three-quarter looked straight past the rock at Boulder).
	# Measured: from here Boulder sits 30 degrees off the look line, outside the 22 degree
	# lens's frame (19 degrees each side).
	var insert_from := rp + to_you * 1.3 - cam_side * 0.5 + Vector3(0, 0.42, 0)
	var insert_look := rp - to_you * 0.15 + Vector3(0, 0.12, 0)
	# BOULDER has been right beside her front hoof the whole time. Nobody looked down.
	# On her FAR side, behind her forelegs from every land-side camera (r5: by her hoof in
	# plain view from the first frame, so the reveal was no reveal). The reveal and the end
	# look at it from your side of her.
	var bp := at - cam_side * 0.55 + to_you * 0.3
	bp.y = float(ground.call(bp.x, bp.z))
	var boulder_from := bp + to_you * 1.15 - cam_side * 0.15 + Vector3(0, 0.42, 0)
	var boulder_to := bp + to_you * 0.9 - cam_side * 0.12 + Vector3(0, 0.36, 0)
	var boulder_look := bp + Vector3(0, 0.18, 0)
	var maud := StageActor.spawn(world, &"maudpie", at)
	var bow: SkeletonModifier3D = (load("res://encounters/splat_pose.gd") as GDScript).call("attach",
		maud.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	for k: String in ["front", "hind", "splay", "tail"]:
		bow.set(k, 0.0)
	bow.set("neck", deg_to_rad(42.0))
	# She starts looking out over the water with her back to you, turned a little toward the
	# camera so the opening sees her profile; the turn to you then swings her face past it.
	maud.face(at - to_you * 0.95 + cam_side * 0.3)
	maud.express(&"deadpan", 0.0)
	maud.acting.talk_size = 0.4
	# One deliberate blink a beat, not the idle blinker's every few seconds.
	maud.acting.blink_interval = Vector2(40.0, 60.0)
	var pan_from := talk + cam_side * 1.1 - to_you * 0.3 + Vector3(0, 1.15, 0)
	# Where the pan rests on the boulder: a little under its middle, so all of it is in frame.
	const BOULDER_H := 2.1
	var giant_look := rp + Vector3(0, BOULDER_H * 0.45, 0)
	# Rocks all along the bank: dozens, all grey, none of them Boulder.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var land := _body_under(world, at)
	# Clear ground round her, you, and most of all round where Boulder goes, so the last
	# frame reads Boulder and not one rock among several.
	var keep_clear := [[at, 1.3], [talk, 1.3], [rp, 3.0], [insert_from, 1.3], [at.lerp(talk, 0.5), 1.3],
		[bp, 1.2], [boulder_from, 1.0]]
	# ...and clear of every camera and its line to her: take 6 had a rock right under the
	# opening camera, a see-through blur across her legs.
	var cams: Array[Vector3] = [at + cam_side * 6.4 + to_you * 0.4, at + cam_side * 4.9 + to_you * 0.2,
		insert_from, at.lerp(rp, 0.5) + to_you * 2.2 + cam_side * 1.6, at.lerp(talk, 0.45) + cam_side * 5.4]
	for c in cams:
		for k in 9:
			keep_clear.append([c.lerp(at, k / 10.0), 1.0])
	for i in 34:
		var p := at + side * rng.randf_range(-7.0, 7.0) + out * rng.randf_range(-4.0, 0.2)
		var near := false
		for c: Array in keep_clear:
			var cp: Vector3 = c[0]
			if Vector2(p.x - cp.x, p.z - cp.z).length() < float(c[1]):
				near = true
		if near:
			continue
		# Only on the same ground she stands on: the river is its own body, 4 cm lower, so a
		# height test missed it (take 2 had rocks in the water).
		if _body_under(world, p) != land:
			continue
		# Nothing in the pan's sweep, her face to the boulder and 12 degrees past either end,
		# so the one big rock is the only rock it finds (take 7: "it pans past other identical
		# rocks").
		var pa := atan2(p.x - pan_from.x, p.z - pan_from.z)
		var a0 := atan2(at.x - pan_from.x, at.z - pan_from.z)
		var a1 := atan2(rp.x - pan_from.x, rp.z - pan_from.z)
		var span := absf(wrapf(a1 - a0, -PI, PI))
		var mid_a := a0 + wrapf(a1 - a0, -PI, PI) * 0.5
		if absf(wrapf(pa - mid_a, -PI, PI)) < span * 0.5 + deg_to_rad(12.0):
			continue
		_rock(world, Vector3(p.x, ground.call(p.x, p.z), p.z), rng.randf_range(1.1, 2.0), rng.randi() % ROCKS.size(), rng.randf() * TAU)
	# A plain gray rock that was on the bank all along, about Boulder's size: is that him?
	var plain_rock := _boulder(world, rp, BOULDER_H)
	player.global_position = Vector3(talk.x, talk.y, talk.z)
	var pd := at - talk
	# As Staging.make: the walk-up's own yaw and drawn pose reset (the game plays this one).
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation.y = 0.0
	player.rotation.y = atan2(-pd.x, -pd.z)
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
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
	# The second close-up: more frontal (20 degrees) and a touch low, so it is not the first.
	var toward2 := (to_you * cos(deg_to_rad(20.0)) + cam_side * sin(deg_to_rad(20.0))).normalized()
	var close2_from := fp + toward2 * 2.0 + Vector3(0, -0.18, 0)
	var end_from := bp + (to_you * 0.9 - cam_side * 0.25).normalized() * 2.6 + Vector3(0, 0.55, 0)
	# A slow blink: the lid comes down and goes back up in about a third of a second each way.
	var slow_blink := func(face: StringName) -> void:
		var w: Dictionary = (PonyActing.FACES[face] as Dictionary).duplicate()
		w[&"CloseEyes"] = 1.0
		maud.acting.set_weights(w, 0.28)
		var tb := maud.create_tween()
		tb.tween_interval(0.42)
		tb.tween_callback(func() -> void: maud.express(face, 0.34))
	# Her turn to you, the long way round through the camera so her face sweeps past it.
	var turn_by := wrapf(yaw_you - yaw0, -PI, PI)
	var mid := yaw0 + turn_by * 0.5
	if Vector3(-sin(mid), 0, -cos(mid)).dot(cam_side) < 0.0:
		turn_by -= signf(turn_by) * TAU
	var two := at.lerp(talk, 0.45)
	# Over your shoulder (camera side, so the line holds), onto her face.
	# A MEDIUM SINGLE, wider and more side-on than the close-up, clear of your head (r4: the
	# over-the-shoulder had your head across a third of the frame).
	var med_dir := (to_you * cos(deg_to_rad(68.0)) + cam_side * sin(deg_to_rad(68.0))).normalized()
	var med_from := fp + med_dir * 3.4 + Vector3(0, -0.15, 0)
	var med_look := fp + Vector3(0, -0.2, 0)
	# The pan's camera: your side, low and wide of the line, so her face and the rock are
	# both a turn of the head away.
	# From beside you, well back (take 7: closer in, her legs filled the frame).

	var shots := [
		# 1. The riverbank. A slow push in on a grey pony among grey rocks, looking out at the
		# water, you at the edge of frame. Then, without a cut, she turns her whole body to you
		# (never just the head), slowly.
		{"from": at + cam_side * 6.4 + to_you * 0.4 + Vector3(0, 1.5, 0), "to": at + cam_side * 4.9 + to_you * 0.2 + Vector3(0, 1.3, 0),
			"look": at + to_you * 1.3 + Vector3(0, 0.75, 0), "look_to": at + to_you * 1.1 + Vector3(0, 0.85, 0),
			"time": 4.2, "fov": 42.0, "ease": "linear",
			"call": func() -> void:
				SceneSound.music(world, &"maud_open")
				var tw := maud.create_tween()
				tw.tween_interval(1.0)
				tw.tween_property(maud, "rotation:y", yaw0 + turn_by, 2.4) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)},
		# 2. Her face. A long hold. One slow blink. "I have lost Boulder." Then nothing.
		# (Owner, playtest 2026-12-20 C7: "still has that really long pause" -- ~9 s of nothing
		# between her two lines. The beats stay; the dead air goes: ~4 s now.)
		{"from": close_from, "ease": "hold", "look": close_look, "time": 3.6, "fov": 30.0, "dof": "look",
			"call": func() -> void:
				var tw := maud.create_tween()
				tw.tween_interval(0.7)
				SceneSound.fade(fx["river"], -7.0, 1.2)
				SceneSound.fade(fx["breeze"], -10.0, 1.2)
				tw.tween_callback(func() -> void: slow_blink.call(&"deadpan"))
				tw.tween_interval(0.6)
				tw.tween_callback(func() -> void: maud.speak("maudpie/1_a", "I have lost Boulder.", cin))},
		# 3. A slow pan off her, along the bank, to a gray rock about Boulder's size. Is that him?
		{"from": pan_from, "look": fp + Vector3(0, -0.1, 0), "look_to": giant_look,
			"time": 1.2, "fov": 30.0, "fov_to": 36.0, "ease": "inout", "dof": "look",
			"call": func() -> void:
				# The camera stands where you do: your legs filled the frame (take 8).
				player.visible = false
				SceneSound.fade(fx["river"], -12.0, 2.0)
				SceneSound.fade(fx["breeze"], -14.0, 2.0)},
		# 3a. Held on it. A huge boulder, the only one. A beat: is THAT Boulder?
		{"holds": true, "from": pan_from, "look": giant_look, "time": 0.8, "fov": 36.0, "ease": "hold", "dof": "look"},
		# 3b. Then just as slowly back to her, deadpan: "That's a rock. It's not Boulder."
		# (take 6: pan off to the side slow, then back to her).
		{"holds": true, "from": pan_from, "look": giant_look, "look_to": fp + Vector3(0, -0.1, 0),
			"time": 1.6, "fov": 36.0, "fov_to": 30.0, "ease": "inout", "dof": "look",
			"call": func() -> void:
				var tw := maud.create_tween()
				tw.tween_interval(1.5)
				tw.tween_callback(func() -> void: maud.speak("maudpie/2_a", "That's a rock. It's not Boulder.", cin))},
		# 5. She looks back up at you. One slow blink. Nothing else. (Help her find him.)
		{"from": close2_from, "ease": "hold", "look": close_look, "time": 3.4, "fov": 27.0, "dof": "look",
			"call": func() -> void:
				player.visible = true
				SceneSound.music(world, &"maud_end")
				maud.acting.gaze(Vector2.ZERO)
				var tw := maud.create_tween()
				tw.tween_interval(1.0)
				tw.tween_callback(func() -> void: slow_blink.call(&"deadpan"))
				SceneSound.fade(fx["river"], 0.0, 2.5)
				SceneSound.fade(fx["breeze"], 0.0, 2.5)},
	]
	var hidden := StageActor.clear_set(world, at, 30.0)
	# Nothing of the world's between any camera and her (take 7: a prop under the opening
	# camera smeared a see-through blur across her legs; a trunk filled the last shot).
	var looks: Array[Vector3] = [at + cam_side * 6.4 + to_you * 0.4 + Vector3(0, 1.5, 0),
		at + cam_side * 4.9 + to_you * 0.2 + Vector3(0, 1.3, 0), close_from, pan_from, med_from, two + cam_side * 5.4 + Vector3(0, 1.15, 0), two + cam_side * 5.7 + Vector3(0, 1.2, 0)]
	hidden.append_array(StageActor.clear_view(world, looks, at + Vector3(0, 0.7, 0), [maud, player, plain_rock]))
	fx["river"] = SceneSound.bed(world, &"river", 0.0, 1.5)
	fx["breeze"] = SceneSound.bed(world, &"breeze", 0.0, 2.0)
	await cin.play(shots, {"freeze": [player], "skippable": Staging.skippable, "host": world})
	player.visible = true
	SceneSound.stop(fx["river"], 1.5)
	SceneSound.stop(fx["breeze"], 1.5)
	StageActor.restore_set(hidden)
	maud.queue_free()


static func _rock(world: Node3D, at: Vector3, size: float, kind: int, yaw: float,
		tint := Color(0.58, 0.58, 0.62)) -> Node3D:
	var scn: PackedScene = load("res://assets/models/nature/%s.glb" % ROCKS[kind])
	var r := scn.instantiate() as Node3D
	world.add_child(r)
	r.global_position = at
	r.rotation.y = yaw
	r.scale = Vector3.ONE * size
	# Maud's rocks are grey (Boulder is): the pack's are clay with teal tops.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 1.0
	for m in r.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = mat
	return r


## THE BOULDER: built, one of a kind, about `h` tall. Take 8 ("the boulder looks bad": a
## faceted lumpy crag): a toon boulder like the show's, plain gray and ROUND: a big smooth
## rounded base, a smaller round stone stacked on it a little off center, two pebbles at its
## foot. Smooth shading, two grays so the layers read, outlined like every prop.
static func _boulder(world: Node3D, at: Vector3, h: float) -> Node3D:
	var r := Node3D.new()
	r.name = "TheBoulder"
	world.add_child(r)
	r.global_position = at
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.56, 0.56, 0.6)
	dark.roughness = 1.0
	var light := StandardMaterial3D.new()
	light.albedo_color = Color(0.66, 0.66, 0.7)
	light.roughness = 1.0
	# [centre, radii, material]: base, top stone, two pebbles.
	# Wide and low, the top stone sunk well into the base and off to one side, a third lump
	# against its flank (t9b: two equal balls stacked read as a snowman).
	for part: Array in [[Vector3(0, h * 0.3, 0), Vector3(1.25, h * 0.33, 1.05), dark],
			[Vector3(0.25, h * 0.62, -0.1), Vector3(0.9, h * 0.3, 0.8), light],
			[Vector3(-0.75, h * 0.28, 0.35), Vector3(0.62, h * 0.24, 0.6), light],
			[Vector3(1.2, 0.12, 0.55), Vector3(0.3, 0.2, 0.26), light],
			[Vector3(-1.1, 0.09, 0.75), Vector3(0.22, 0.14, 0.2), dark]]:
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 32
		sm.rings = 16
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = part[2]
		r.add_child(mi)
		mi.position = part[0]
		mi.scale = part[1]
	r.rotation.y = 0.5
	# Sunk a touch so it sits in the ground, not on it.
	r.global_position = at - Vector3(0, 0.08, 0)
	ToonStyler.style(r, &"prop", {})
	print("BOULDER %.2f m tall" % h)
	return r


## The collider straight under a point (the ground body), or null.
static func _body_under(world: Node3D, p: Vector3) -> Object:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 40.0, p.z), Vector3(p.x, p.y - 20.0, p.z))
	return world.get_world_3d().direct_space_state.intersect_ray(q).get("collider")
