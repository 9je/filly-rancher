class_name DerpyOpening
extends RefCounted
## DERPY'S LEGEND, THE OPENING (docs/encounter_roster.json, "The Great Mail Mix-Up"; cinema
## proof 2026-12-15). She flies into the homestead waving at you instead of looking where she
## is going, smacks into the NO FLYING sign, which swings back with her while her mailbag bursts, sits
## dazed, pops up "I'm okay!", then sees the letters all over the farm.
## Show reference: playtest/refs/derpy_flying, derpy_crash, derpy_smile.

## Run it in the ranch. `player` is frozen and watched; returns when the scene ends.
const SplatPoseScript := preload("res://encounters/splat_pose.gd")
## How far her body drops when she lies splatted, legs out flat (metres, her rig's scale).
const MailbagScript := preload("res://encounters/mailbag.gd")
const SPLAT_DROP := -0.58  # belly on the ground (take 4: -0.42 left her legs in the air)


static func run(ranch: Node, player: Node3D) -> void:
	var world := ranch.get_tree().current_scene as Node3D
	var terrain: Object = ranch.get("terrain")
	var ground := func(x: float, z: float) -> float:
		return float(terrain.call("height_at", x, z)) if terrain != null else 2.33
	# What she hits: the NO FLYING sign (world/no_fly_sign.gd). Until 2026-12-22 it was "the first
	# wall on the line", which had become the hop barrier over a fence: she stopped dead in the air.
	var sign_board := ranch.get_tree().get_first_node_in_group(NoFlySign.GROUP) as NoFlySign
	var wall: Vector3
	if sign_board != null:
		sign_board.set_broken(false)
		wall = sign_board.face_point()
		wall.y = float(ground.call(wall.x, wall.z)) + 1.45
	else:
		var fly_y: float = float(ground.call(-59.0, 16.0)) + 1.9
		wall = _wall_hit(world, Vector3(-59.0, fly_y, 30.0), Vector3(-59.0, fly_y, 0.0))
	# Every place in the scene is laid out from the wall: n out of it, t along it, so the
	# crash can move to another wall by changing the ray above.
	var n := Vector3(0, 0, 1)
	var t := -n.cross(Vector3.UP)
	# Her muzzle reaches about 0.75 m ahead of her middle: stop her there, not inside the wall.
	# 0.88, not 0.75: at 0.75 her squashed head sank into the wall at impact (r5).
	var hit := wall + n * 0.88
	var stuck := hit + Vector3(0, -0.18, 0) - (n * 0.26 if sign_board != null else Vector3.ZERO)
	var W := func(out: float, up: float, along: float) -> Vector3:
		return hit + n * out + Vector3(0, up, 0) + t * along
	# In from the open grass south-west, dropping to the wall's height.
	# High enough to come in over the barn's roof.
	var start: Vector3 = W.call(22.0, 9.5, -26.0)
	var via: Vector3 = W.call(11.0, 2.0, -13.0)
	# The flight ends exactly where she meets the wall (hit), the moment the impact shot
	# freezes her: take 10 kept gliding past it and put her nose 0.78 m into the wall.
	var path := [via, W.call(4.5, 0.6, -4.0), hit]
	StageActor.report_path(world, start, path, 0.9)
	# The tracking camera rides off her right side, square to her line of flight.
	var fdir: Vector3 = (hit - via)
	fdir.y = 0.0
	fdir = fdir.normalized()
	var fside := fdir.cross(Vector3.UP)
	var derpy := StageActor.spawn(world, &"derpyhooves", start, -90.0)
	derpy.face(via)
	derpy.flight.take_off(0.01)
	derpy.express(&"happy", 0.0)
	var face := derpy.body.find_children("Face", "SkeletonModifier3D", true, false)[0] as PonyFace
	# Things one beat makes and a later beat clears (lambdas capture values, so share a dict).
	var fx := {}
	var splat: SkeletonModifier3D = SplatPoseScript.attach(
		derpy.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	# Her mailbag, so the letters burst out of something (take-4 note).
	var bag: Node3D = MailbagScript.attach(
		derpy.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	var cin := Cinematic.shared(ranch.get_tree())
	var shots := [
		# 1. The homestead on a quiet morning; a speck of grey in the sky, coming in.
		# From beside the sign (from the barnyard, the barn's wall filled this shot).
		{"from": W.call(1.6, -0.5, 4.4), "to": W.call(1.9, -0.45, 4.1),
			"look_node": derpy, "look_height": 0.2, "time": 3.2, "fov": 26.0, "fov_to": 34.0,
			"call": func() -> void:
				derpy.glide(path, 6.85)
				fx["flaps"] = SceneSound.bed(world, &"wing_flaps", -10.0, 0.5)
				SceneSound.fade(fx["flaps"], -4.0, 3.0)
				fx["music"] = SceneSound.music(world, &"derpy_theme")
				var tw := derpy.create_tween()
				tw.tween_interval(2.4)
				tw.tween_callback(func() -> void: derpy.face(hit))},
		# 2. Alongside her: grinning, waving at you, looking anywhere but ahead.
		{"follow": derpy, "from": fside * 4.1 + fdir * 0.9 + Vector3(0, 0.55, 0), "to": fside * 3.8 - fdir * 0.2 + Vector3(0, 0.6, 0),
			"look_node": derpy, "look_height": 1.0, "time": 3.4, "fov": 40.0, "dof": "look",
			"call": func() -> void:
				derpy.express(&"grin")
				face.look_target = player.global_position + Vector3(0, 1.0, 0)
				face.look_weight = 0.45
				var tw := derpy.create_tween()
				tw.tween_interval(0.5)
				tw.tween_callback(func() -> void: derpy.speak("derpyhooves/special_delivery", "Special delivery!", cin))
				# (The wall's own view of her coming was one second between two other cameras: she is heard going by.)
				tw.tween_interval(1.9)
				tw.tween_callback(func() -> void: SceneSound.play(world, &"whoosh_by"))},
		# 4. SMACK. A held side frame: she sticks, peels off backwards, spins as she falls
		# and lands on her rump facing the yard.
		{"from": W.call(3.9, -0.2, 6.0), "ease": "hold", "look": W.call(0.7, -0.05, 0.4),
			"time": 2.6, "fov": 46.0,
			"call": func() -> void:
				var lp: Vector3 = hit + n * 0.9
				var land := Vector3(lp.x, float(ground.call(lp.x, lp.z)), lp.z)
				var tw := derpy.create_tween()
				tw.tween_interval(0.25)
				tw.tween_callback(func() -> void:
					face.look_weight = 0.0
					derpy.stop()
					derpy.global_position = hit
					derpy.squash(Vector3(0, 0, 1), 0.38, 0.3)
					derpy.express(&"wince", 0.0)
					cin.kick(0.09)
					for c: StringName in [&"bonk", &"letters_burst", &"letters_flutter", &"wall_slide"]:
						SceneSound.play(world, c)
					for k: String in ["flaps", "music"]:
						if is_instance_valid(fx.get(k)):
							SceneSound.stop(fx[k], 0.0)
					if sign_board != null:
						sign_board.smack(0.35)
					bag.call(&"burst")
					FlyingLetters.burst(world, W.call(0.2, 0.6, 0.0), n + Vector3(0, 0.3, 0) + t * 0.4, 40, ground))
				# Stuck to the wall, sliding a hand's width.
				# The sign swings back with her on it.
				tw.tween_property(derpy, "global_position", stuck, 0.35) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				# Peel off: wings fold, she tips back off the wall and drops, turning round.
				tw.tween_callback(func() -> void:
					derpy.flight.land(0.25, false)
					SceneSound.play(world, &"fall_whistle")
					SceneSound.play(world, &"spin_swish", -4.0))
				tw.set_parallel(true)
				tw.tween_method(func(k: float) -> void:
					var p := stuck
					# Out from the wall as she drops (all three axes: take 12 only moved x and y,
					# which on this south face slid her straight down the wall).
					derpy.global_position = Vector3(lerpf(p.x, land.x, k),
						lerpf(p.y, land.y, k * k), lerpf(p.z, land.z, k)), 0.0, 1.0, 0.5)
				tw.tween_property(derpy, "rotation:y", derpy.rotation.y + PI, 0.5) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				# She tumbles over onto her side as she drops (review r3: she slid down the wall
				# upright on her hind legs, then popped into a sit; never a splat).
				# Belly first, not on her side: lying sideways put her face into the ground and
				# her mouth on the side of her head (review r4).
				tw.tween_property(derpy.body, "rotation:x", -0.35, 0.45) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				# Legs flail out as she falls, so she lands already spread (r5: she landed
				# standing, then splatted).
				tw.tween_property(splat, "influence", 0.7, 0.4).set_delay(0.08)
				tw.set_parallel(false)
				# Bump: on her rump, a bounce, and still.
				tw.tween_callback(func() -> void:
					# SPLAT: flat on her belly, front legs flung forward and hind legs back, like
					# a dropped pancake (r4: the lie clip read as a heap, not a splat).
					derpy.body.rotation.x = 0.0
					derpy.clip(&"idle", 0.04)
					splat.create_tween().tween_property(splat, "influence", 1.0, 0.07)
					# Legs out flat, her belly goes down to the ground: the drop is her standing
					# chest height less a little (measured on the rig: shoulders 0.86 up).
					derpy.body.position.y = 0.0
					derpy.create_tween().tween_property(derpy.body, "position:y", SPLAT_DROP, 0.07)
					SceneSound.play(world, &"rump_thud")
					derpy.squash(Vector3(0, 1, 0), 0.5, 0.6)
					derpy.express(&"dazed_goofy", 0.06)
					cin.kick(0.03))
				tw.tween_interval(0.01)},
		# 5. On the ground: dazed, eyes every which way, little stars round her head. "Oopsie."
		{"from": Vector3.ZERO, "look": Vector3.ZERO, "time": 2.4, "fov": 34.0,
			"dof": "look", "ease": "hold", "_close": true,
			"call": func() -> void:
				fx["stars"] = _stars(world, derpy)
				fx["stars_snd"] = SceneSound.bed(world, &"dazed_stars", 0.0, 0.3)
				var tw := derpy.create_tween()
				tw.tween_interval(1.0)
				tw.tween_callback(func() -> void: derpy.speak("derpyhooves/say_oopsie", "Oopsie!", cin))},
		# 6. She scrambles up, shakes it off, beaming: "I'm okay!"
		# The camera backs off as she comes up: one picture from "Oopsie!" to "I'm okay!".
		{"holds": true, "from": Vector3.ZERO, "look": Vector3.ZERO, "time": 2.9, "fov": 42.0, "dof": "look",
			"ease": "hold", "_rise": true,
			"call": func() -> void:
				if fx.has("stars"):
					(fx["stars"] as Node).queue_free()
					fx.erase("stars")
				if is_instance_valid(fx.get("stars_snd")):
					SceneSound.stop(fx["stars_snd"], 0.15)
				# Up she gets, on camera: a beat, a scramble back upright with a hop, then the shake.
				var t2 := derpy.create_tween()
				t2.tween_interval(0.35)
				t2.tween_callback(func() -> void: fx["lying"] = false)
				t2.set_parallel(true)
				# A scramble: hooves under her (the lie pose blends to standing over half a
				# second), a wobble, a little hop, landing with a thud (r4: popped up in 4 frames).
				# Two stages, front end first (take 4: flat to standing in four frames read as a
				# flicker): chest up onto her forelegs, then the hind end follows. No overshoot.
				t2.tween_callback(func() -> void:
					var up := splat.create_tween()
					up.tween_property(splat, "front", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					up.tween_property(splat, "influence", 0.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					SceneSound.play(world, &"spin_swish"))
				t2.tween_property(derpy.body, "rotation:x", -0.22, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				t2.tween_property(derpy.body, "position:y", SPLAT_DROP * 0.45, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				t2.chain().tween_property(derpy.body, "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				t2.tween_property(derpy.body, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				t2.tween_property(derpy.body, "rotation:z", 0.12, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				t2.set_parallel(false)
				t2.tween_property(derpy.body, "rotation:z", -0.08, 0.2).set_trans(Tween.TRANS_SINE)
				t2.tween_property(derpy.body, "rotation:z", 0.0, 0.15).set_trans(Tween.TRANS_SINE)
				t2.tween_property(derpy.body, "position:y", 0.18, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				t2.tween_property(derpy.body, "position:y", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t2.tween_callback(func() -> void:
					SceneSound.play(world, &"rump_thud")
					derpy.squash(Vector3(0, 1, 0), 0.18, 0.3))
				t2.tween_interval(0.1)
				t2.tween_callback(func() -> void:
					SceneSound.play(world, &"head_shake")
					derpy.clip(&"shake", 0.1))
				t2.tween_interval(0.55)
				t2.tween_callback(func() -> void:
					derpy.clip(&"idle", 0.15)
					SceneSound.play(world, &"okay_sparkle")
					derpy.express(&"grin", 0.08))
				t2.tween_interval(0.15)
				t2.tween_callback(func() -> void: derpy.speak("derpyhooves/say_i_m_okay", "I'm okay!", cin))},
		# 7. Then she sees it: letters all over the farm.
		# Her face, with the letters strewn on the ground between her and us (review r3: the
		# old reverse saw only her back).
		{"from": W.call(4.4, -0.55, 1.7), "to": W.call(4.1, -0.6, 1.5),
			"look": W.call(1.4, -1.0, 0.5), "time": 3.6, "fov": 50.0,
			"call": func() -> void:
				SceneSound.music(world, &"derpy_tag")
				derpy.face(W.call(3.0, 0.0, 0.9))
				derpy.express(&"happy", 0.0)
				# She looks down. Letters. Everywhere. Eyes up to us, then a sheepish grin.
				var tw := derpy.create_tween()
				tw.tween_interval(0.5)
				# Her whole head goes down to the letters, not just her eyes (r5: she stared at
				# us and never saw them). The splat modifier with only its neck turned on.
				tw.tween_callback(func() -> void:
					derpy.acting.gaze(Vector2(0.0, 0.1))  # down is +y (take-4 sign fix)
					for k: String in ["front", "hind", "splay", "tail"]:
						splat.set(k, 0.0)
					splat.set("neck", deg_to_rad(40.0))
					splat.create_tween().tween_property(splat, "influence", 1.0, 0.35) \
						.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT))
				tw.tween_interval(1.0)
				tw.tween_callback(func() -> void:
					SceneSound.play(world, &"letters_flutter")
					derpy.express(&"oh", 0.08))
				tw.tween_interval(0.9)
				tw.tween_callback(func() -> void:
					derpy.acting.gaze(Vector2.ZERO)
					splat.create_tween().tween_property(splat, "influence", 0.0, 0.3) \
						.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					derpy.express(&"worried", 0.15))
				tw.tween_interval(0.5)
				tw.tween_callback(func() -> void:
					SceneSound.play(world, &"okay_sparkle")
					derpy.express(&"grin", 0.12))},
	]
	# Shots 5 and 6 frame her face wherever she has landed, measured as each starts.
	for s: Dictionary in shots:
		if s.get("_rise", false):
			s.erase("_rise")
			# Wider and higher than a close-up: she starts flat and ends standing.
			s["setup"] = func() -> Dictionary:
				var fp := derpy.face_point()
				var fwd := -derpy.global_basis.z
				fwd.y = 0.0
				fwd = fwd.normalized()
				var side := fwd.cross(Vector3.UP)
				# Wide enough for both: flat at the start, standing by the end (r3: head cropped).
				return {"from": fp + fwd * 3.8 - side * 1.0 + Vector3(0, 0.5, 0), "look": fp + Vector3(0, 0.45, 0)}
		if s.get("_close", false):
			s.erase("_close")
			s["setup"] = func() -> Dictionary:
				var fp := derpy.face_point()
				var fwd := -derpy.global_basis.z
				fwd.y = 0.0
				fwd = fwd.normalized()
				var side := fwd.cross(Vector3.UP)
				# Low, at her eye level in front: she is flat on the ground with her chin down.
				return {"from": fp + fwd * 2.0 - side * 0.6 + Vector3(0, -0.38, 0), "look": fp + Vector3(0, -0.14, 0)}
	# Measured, not eyeballed: how far her deepest bone gets past the wall's face while she is
	# at it. Printed once the crash is over (WALL_DEPTH; above 0 means she went into it).
	var sk := derpy.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# Her mane and tail are spring bones: at the bonk they fling on into the wall (take 11:
	# a mane tip 0.78 m through it). The wall is a collision plane for them (+Y = its normal).
	var spring := sk.get_node_or_null(^"HairSpring") as SpringBoneSimulator3D
	if spring != null:
		var plane := SpringBoneCollisionPlane3D.new()
		spring.add_child(plane)
		var px := t.normalized()
		plane.global_transform = Transform3D(Basis(px, n, px.cross(n)), wall + n * 0.04)
		for i in spring.get_setting_count():
			spring.set_enable_all_child_collisions(i, true)
	var depth := {"max": -9.0, "frames": 0, "at": 0, "bone": ""}
	var watch := func() -> void:
		for b in sk.get_bone_count():
			var p := sk.global_transform * sk.get_bone_global_pose(b).origin
			# Only bones in front of the face's span count (the plane runs on past the corners).
			if absf(t.dot(p - wall)) > 4.0:
				continue
			var d := -n.dot(p - wall)
			if d > float(depth["max"]):
				depth["max"] = d
				depth["at"] = Engine.get_process_frames()
				depth["bone"] = sk.get_bone_name(b)
		depth["frames"] = int(depth["frames"]) + 1
	ranch.get_tree().process_frame.connect(watch)
	# While she lies on her side, rest her on the ground by measurement: the lowest body bone
	# (not hair or tail) sits a few centimetres above the ground under her.
	var lie_lock := func() -> void:
		if not bool(fx.get("lying", false)):
			return
		var low := INF
		for b in sk.get_bone_count():
			var bn := sk.get_bone_name(b).to_lower()
			# Not hair, tail or wings, and not the rig's control bones: the IK hoof targets stay
			# where her standing hooves were, so they held her up off the ground (take d9).
			if "hair" in bn or "tail" in bn or "wing" in bn or bn.begins_with("ik_") or bn.begins_with("con_"):
				continue
			low = minf(low, (sk.global_transform * sk.get_bone_global_pose(b).origin).y)
		var gp := derpy.global_position
		var gy := float(ground.call(gp.x, gp.z))
		if low < INF:
			derpy.body.global_position.y += (gy + 0.05) - low
	ranch.get_tree().process_frame.connect(lie_lock)
	var hidden := StageActor.clear_set(world, hit, 30.0)
	var keep: Array = [derpy, player]
	if sign_board != null:
		keep.append(sign_board)
	hidden.append_array(StageActor.clear_view(world, [W.call(3.4, -0.4, 5.4), W.call(0.35, 0.3, 2.6),
		W.call(0.6, 0.1, -3.6)], hit + n * 0.6 + Vector3(0, -1.2, 0), keep))
	var amb := SceneSound.bed(world, &"homestead_day", 0.0, 1.0)
	await cin.play(shots, {"freeze": [player], "skippable": Staging.skippable, "host": world})
	SceneSound.stop(amb, 1.0)
	StageActor.restore_set(hidden)
	if sign_board != null:
		sign_board.set_broken(true)
	ranch.get_tree().process_frame.disconnect(watch)
	ranch.get_tree().process_frame.disconnect(lie_lock)
	print("WALL_DEPTH %.3f at frame %d (%s) over %d frames" % [float(depth["max"]), int(depth["at"]), depth["bone"], int(depth["frames"])])
	derpy.queue_free()
	# SKIPPED BEFORE THE STARS WERE CLEARED (playtest 2026-12-21 N10, "laggy after"): the dizzy
	# ring hangs off the world, not off her, and its looping tween ran for the rest of the session.
	var stars: Variant = fx.get("stars")
	if is_instance_valid(stars) and stars is Node and not (stars as Node).is_queued_for_deletion():
		(stars as Node).queue_free()
	for k: String in ["flaps", "music", "stars_snd"]:
		var snd: Variant = fx.get(k)
		if is_instance_valid(snd) and snd is Node and not (snd as Node).is_queued_for_deletion():
			SceneSound.stop(snd, 0.3)


## The first wall along a line, or the line's end.
static func _wall_hit(world: Node3D, from: Vector3, to: Vector3) -> Vector3:
	var space := world.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var r := space.intersect_ray(q)
	if r.is_empty():
		push_warning("DerpyOpening: no wall on the flight line; using the line's end")
		return to
	print("DERPY_WALL ", r.position, " ", r.collider)
	return r.position


## Little stars circling her head (the show's dazed gag). Take 7 ("stars around head could be
## better"): puffy toon stars (a raised middle, shaded, a dark gold outline) on a tilted ring that
## wobbles and follows her head, each turned to the camera, rolling and twinkling on its own
## beat. The ring turns once in 1.7 s: slow enough that 30 fps never strobes it.
static func _stars(world: Node3D, a: StageActor) -> Node3D:
	var ring := Node3D.new()
	world.add_child(ring)
	var hub := Node3D.new()
	ring.add_child(hub)
	ring.global_position = a.face_point() + Vector3(0, 0.12, 0)
	var outline := StandardMaterial3D.new()
	outline.albedo_color = Color(0.62, 0.36, 0.05)
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.cull_mode = BaseMaterial3D.CULL_FRONT
	outline.grow = true
	outline.grow_amount = 0.008
	var cols := [Color(1.0, 0.86, 0.2), Color(1.0, 0.95, 0.55), Color(1.0, 0.8, 0.15), Color(1.0, 0.93, 0.45)]
	var star := _star_mesh(0.07, 0.03, 0.026)
	var stars: Array[MeshInstance3D] = []
	const N := 4
	for i in N:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cols[i]
		mat.emission_enabled = true
		mat.emission = cols[i]
		mat.emission_energy_multiplier = 0.45
		mat.roughness = 0.6
		# Both faces drawn: t8b's stars were wound the culled way round and never showed.
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.next_pass = outline
		var m := MeshInstance3D.new()
		m.mesh = star
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hub.add_child(m)
		var ang := TAU * i / float(N)
		m.position = Vector3(cos(ang), 0.0, sin(ang)) * 0.55
		stars.append(m)
	# The tilt: 16 degrees, its low side wandering round (a lazy wobble, 0.4 Hz).
	ring.rotation = Vector3(deg_to_rad(16.0), 0, 0)
	var tw := ring.create_tween().set_loops()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(a):
			return
		ring.global_position = ring.global_position.lerp(a.face_point() + Vector3(0, 0.12, 0), 0.35)
		ring.rotation.x = deg_to_rad(16.0) * cos(t * TAU * 0.4)
		ring.rotation.z = deg_to_rad(16.0) * sin(t * TAU * 0.4)
		hub.rotation.y = -t * TAU / 1.7
		var cam := ring.get_viewport().get_camera_3d()
		for i in stars.size():
			var st := stars[i]
			if cam != null:
				st.look_at(cam.global_position, Vector3.UP, true)
			# Roll, and a twinkle: a quick swell once a turn, each on its own beat.
			st.rotate_object_local(Vector3(0, 0, 1), sin(t * 2.2 + i) * 0.5)
			var k := fposmod(t / 1.7 + float(i) / stars.size(), 1.0)
			var tw_k := exp(-pow((k - 0.5) / 0.08, 2.0))
			st.scale = Vector3.ONE * (0.9 + 0.35 * tw_k)
			(st.material_override as StandardMaterial3D).emission_energy_multiplier = 0.45 + 1.2 * tw_k, 0.0, 17.0, 17.0)
	return ring


## A puffy five-point star in the XY plane: its middle raised `puff` front and back, so it
## shades like a little cushion, normals computed.
static func _star_mesh(outer: float, inner: float, puff := 0.0) -> ArrayMesh:
	var v := PackedVector3Array()
	for k in 10:
		var r := outer if k % 2 == 0 else inner
		var ang := PI / 2.0 + TAU * k / 10.0
		v.append(Vector3(cos(ang) * r, sin(ang) * r, 0))
	var stool := SurfaceTool.new()
	stool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		var c := Vector3(0, 0, puff * side)
		for k in 10:
			var p0 := v[k]
			var p1 := v[(k + 1) % 10]
			if side > 0.0:
				stool.add_vertex(c)
				stool.add_vertex(p1)
				stool.add_vertex(p0)
			else:
				stool.add_vertex(c)
				stool.add_vertex(p0)
				stool.add_vertex(p1)
	stool.generate_normals()
	return stool.commit()
