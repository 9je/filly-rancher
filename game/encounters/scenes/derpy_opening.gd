class_name DerpyOpening
extends RefCounted
## DERPY'S LEGEND, THE OPENING (docs/encounter_roster.json, "The Great Mail Mix-Up"; cinema
## proof 2026-12-15). She flies into the homestead waving at you instead of looking where she
## is going, smacks into the Market's wall, slides down it while her mailbag bursts, sits
## dazed, pops up "I'm okay!", then sees the letters all over the farm.
## Show reference: playtest/refs/derpy_flying, derpy_crash, derpy_smile.

## Run it in the ranch. `player` is frozen and watched; returns when the scene ends.
static func run(ranch: Node, player: Node3D) -> void:
	var world := ranch.get_tree().current_scene as Node3D
	var terrain: Object = ranch.get("terrain")
	var ground := func(x: float, z: float) -> float:
		return float(terrain.call("height_at", x, z)) if terrain != null else 2.33
	# The wall she hits: the Market's south face (a long plain wall; its west face has the
	# porch, whose posts hid the hit and which has no collision to stop her). Found by a ray.
	var g_wall: float = ground.call(-59.0, 16.0)
	var fly_y := g_wall + 1.9
	var wall := _wall_hit(world, Vector3(-59.0, fly_y, 30.0), Vector3(-59.0, fly_y, 0.0))
	# Every place in the scene is laid out from the wall: n out of it, t along it, so the
	# crash can move to another wall by changing the ray above.
	var n := Vector3(0, 0, 1)
	var t := -n.cross(Vector3.UP)
	var hit := wall + n * 0.55
	var W := func(out: float, up: float, along: float) -> Vector3:
		return hit + n * out + Vector3(0, up, 0) + t * along
	# In from the open grass south-west, dropping to the wall's height.
	var start: Vector3 = W.call(22.0, 4.2, -26.0)
	var via: Vector3 = W.call(11.0, 2.0, -13.0)
	var path := [via, W.call(4.5, 0.6, -4.0), W.call(-0.6, 0.0, 0.0)]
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
	var cin := Cinematic.shared(ranch.get_tree())
	var shots := [
		# 1. The homestead on a quiet morning; a speck of grey in the sky, coming in.
		{"from": W.call(14.0, 0.8, -6.5), "to": W.call(13.4, 0.75, -6.0),
			"look_node": derpy, "look_height": 0.6, "time": 3.2, "fov": 30.0, "fov_to": 40.0,
			"call": func() -> void:
				derpy.glide(path, 7.2)
				fx["flaps"] = SceneSound.bed(world, &"wing_flaps", -10.0, 0.5)
				SceneSound.fade(fx["flaps"], -4.0, 3.0)
				fx["music"] = SceneSound.music(world, &"derpy_theme")
				var tw := derpy.create_tween()
				tw.tween_interval(2.4)
				tw.tween_callback(func() -> void: derpy.face(hit))},
		# 2. Alongside her: grinning, waving at you, looking anywhere but ahead.
		{"follow": derpy, "from": fside * 4.1 + fdir * 0.9 + Vector3(0, 0.55, 0), "to": fside * 3.8 - fdir * 0.2 + Vector3(0, 0.6, 0),
			"look_node": derpy, "look_height": 1.0, "time": 2.4, "fov": 40.0, "dof": "look",
			"call": func() -> void:
				derpy.express(&"grin")
				face.look_target = player.global_position + Vector3(0, 1.0, 0)
				face.look_weight = 0.45
				var tw := derpy.create_tween()
				tw.tween_interval(0.5)
				tw.tween_callback(func() -> void: derpy.speak("derpy_idx/3_a", "Special delivery!", cin))},
		# 3. From the wall: she's coming straight at it, still looking the other way.
		{"from": W.call(0.35, 0.3, 2.6), "ease": "hold",
			"look_node": derpy, "look_height": 0.6, "time": 1.0, "fov": 46.0,
			"call": func() -> void: SceneSound.play(world, &"whoosh_by")},
		# 4. SMACK. A held side frame: she sticks, peels off backwards, spins as she falls
		# and lands on her rump facing the yard.
		{"from": W.call(3.4, -0.4, 5.4), "ease": "hold", "look": W.call(0.6, -0.6, 0.0),
			"time": 2.6, "fov": 46.0,
			"call": func() -> void:
				var lp: Vector3 = hit + n * 0.75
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
					FlyingLetters.burst(world, W.call(0.2, 0.6, 0.0), n + Vector3(0, 0.3, 0) + t * 0.4, 40, ground))
				# Stuck to the wall, sliding a hand's width.
				tw.tween_property(derpy, "global_position", hit + Vector3(0, -0.18, 0), 0.35) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				# Peel off: wings fold, she tips back off the wall and drops, turning round.
				tw.tween_callback(func() -> void:
					derpy.flight.land(0.25, false)
					SceneSound.play(world, &"fall_whistle")
					SceneSound.play(world, &"spin_swish", -4.0))
				tw.set_parallel(true)
				tw.tween_method(func(k: float) -> void:
					var p: Vector3 = hit + Vector3(0, -0.18, 0)
					derpy.global_position = Vector3(lerpf(p.x, land.x, k),
						lerpf(p.y, land.y, k * k), p.z), 0.0, 1.0, 0.5)
				tw.tween_property(derpy, "rotation:y", derpy.rotation.y + PI, 0.5) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				tw.tween_property(derpy.body, "rotation:x", -0.5, 0.3) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.set_parallel(false)
				# Bump: on her rump, a bounce, and still.
				tw.tween_callback(func() -> void:
					derpy.clip(&"sit", 0.06)
					SceneSound.play(world, &"rump_thud")
					derpy.squash(Vector3(0, 1, 0), 0.25, 0.3)
					derpy.express(&"dazed", 0.06)
					cin.kick(0.03))
				tw.tween_property(derpy.body, "rotation:x", 0.0, 0.35) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)},
		# 5. On the ground: dazed, eyes every which way, little stars round her head. "Oopsie."
		{"from": Vector3.ZERO, "look": Vector3.ZERO, "time": 2.4, "fov": 34.0,
			"dof": "look", "ease": "hold", "_close": true,
			"call": func() -> void:
				fx["stars"] = _stars(world, derpy)
				fx["stars_snd"] = SceneSound.bed(world, &"dazed_stars", 0.0, 0.3)
				var tw := derpy.create_tween()
				tw.tween_interval(1.0)
				tw.tween_callback(func() -> void: derpy.speak("derpy_idx/1_a", "Oopsie!", cin))},
		# 6. She shakes it off and pops up, beaming: "I'm okay!"
		{"from": Vector3.ZERO, "look": Vector3.ZERO, "time": 2.5, "fov": 36.0, "dof": "look",
			"ease": "hold", "_close": true,
			"call": func() -> void:
				if fx.has("stars"):
					(fx["stars"] as Node).queue_free()
					fx.erase("stars")
				if is_instance_valid(fx.get("stars_snd")):
					SceneSound.stop(fx["stars_snd"], 0.15)
				SceneSound.play(world, &"head_shake")
				derpy.clip(&"shake", 0.1)
				var t2 := derpy.create_tween()
				t2.tween_interval(0.55)
				t2.tween_callback(func() -> void:
					derpy.clip(&"idle", 0.15)
					SceneSound.play(world, &"okay_sparkle")
					derpy.express(&"grin", 0.08))
				t2.tween_interval(0.15)
				t2.tween_callback(func() -> void: derpy.speak("derpy_idx/2_a", "I'm okay!", cin))},
		# 7. Then she sees it: letters all over the farm.
		{"from": W.call(0.6, 0.1, -3.6), "to": W.call(0.7, 0.05, -3.2),
			"look": W.call(2.8, -1.5, 2.0), "time": 3.6, "fov": 50.0,
			"call": func() -> void:
				SceneSound.music(world, &"derpy_tag")
				derpy.face(W.call(3.5, 0.0, 2.5))
				derpy.express(&"gasp", 0.08)
				var tw := derpy.create_tween()
				tw.tween_interval(1.6)
				tw.tween_callback(func() -> void: derpy.express(&"grin", 0.1))},
	]
	# Shots 5 and 6 frame her face wherever she has landed, measured as each starts.
	for s: Dictionary in shots:
		if s.get("_close", false):
			s.erase("_close")
			s["setup"] = func() -> Dictionary:
				var fp := derpy.face_point()
				var fwd := -derpy.global_basis.z
				fwd.y = 0.0
				fwd = fwd.normalized()
				var side := fwd.cross(Vector3.UP)
				return {"from": fp + fwd * 2.1 - side * 0.7 + Vector3(0, 0.02, 0), "look": fp}
	var hidden := StageActor.clear_set(world, hit, 16.0)
	var amb := SceneSound.bed(world, &"homestead_day", 0.0, 1.0)
	await cin.play(shots, {"freeze": [player], "skippable": false, "host": world})
	SceneSound.stop(amb, 1.0)
	StageActor.restore_set(hidden)
	derpy.queue_free()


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


## Three little stars circling her head (the show's dazed gag): flat five-point stars that
## always face the camera, wheeling round above her ears.
static func _stars(world: Node3D, a: StageActor) -> Node3D:
	var ring := Node3D.new()
	world.add_child(ring)
	ring.global_position = a.face_point() + Vector3(0, 0.42, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.3)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var star := _star_mesh(0.075, 0.032)
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = star
		m.material_override = mat
		ring.add_child(m)
		var ang := TAU * i / 3.0
		m.position = Vector3(cos(ang), 0.04 * sin(ang * 2.0), sin(ang)) * 0.3
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "rotation:y", TAU, 0.9).from(0.0)
	return ring


## A flat five-point star in the XY plane.
static func _star_mesh(outer: float, inner: float) -> ArrayMesh:
	var v := PackedVector3Array()
	for k in 10:
		var r := outer if k % 2 == 0 else inner
		var ang := PI / 2.0 + TAU * k / 10.0
		v.append(Vector3(cos(ang) * r, sin(ang) * r, 0))
	var tris := PackedVector3Array()
	for k in 10:
		tris.append(Vector3.ZERO)
		tris.append(v[k])
		tris.append(v[(k + 1) % 10])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
