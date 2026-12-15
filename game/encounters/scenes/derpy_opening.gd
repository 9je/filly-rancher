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
	# The wall she hits: the Market's west face, found by a ray along her line of flight.
	var fly_y: float = ground.call(-70.0, 3.0) + 2.0
	var wall := _wall_hit(world, Vector3(-86.0, fly_y, 3.0), Vector3(-48.0, fly_y, 3.0))
	var hit := wall + Vector3(-0.55, 0, 0)
	var start := Vector3(-95.0, fly_y + 3.0, 8.0)
	var derpy := StageActor.spawn(world, &"derpyhooves", start, -90.0)
	derpy.flight.take_off(0.01)
	derpy.express(&"happy", 0.0)
	var face := derpy.body.find_children("Face", "SkeletonModifier3D", true, false)[0] as PonyFace
	var stars: Node3D = null
	var cin := Cinematic.shared(ranch.get_tree())
	var g_mail: float = ground.call(-69.0, 9.0)
	var shots := [
		# 1. The homestead on a quiet morning; a speck of grey in the sky, coming in.
		{"from": Vector3(-80.0, g_mail + 2.4, 27.0), "to": Vector3(-79.0, g_mail + 2.1, 24.5),
			"look": Vector3(-82.0, g_mail + 3.6, 4.0), "look_to": Vector3(-76.0, g_mail + 3.0, 3.5), "time": 3.2, "fov": 50.0,
			"call": func() -> void:
				derpy.glide([Vector3(-88.0, fly_y + 1.2, 5.0), hit + Vector3(0.6, 0, 0)], 7.2)},
		# 2. Alongside her: grinning, waving at you, looking anywhere but ahead.
		{"follow": derpy, "from": Vector3(0.6, 0.2, 4.2), "to": Vector3(-0.4, 0.35, 3.6),
			"look_node": derpy, "look_height": 0.85, "time": 2.4, "fov": 38.0, "dof": "look",
			"call": func() -> void:
				derpy.express(&"grin")
				face.look_target = player.global_position + Vector3(0, 1.0, 0)
				face.look_weight = 1.0
				derpy.acting.gaze(Vector2(0.0, 0.03))},
		# 3. From the wall: she's coming straight at it, still waving the other way.
		{"from": hit + Vector3(-0.2, 0.5, 3.4), "ease": "hold",
			"look": hit + Vector3(-5.0, 0.6, 0.0), "time": 1.0, "fov": 42.0},
		# 4. SMACK. A held side frame; the hit lands a beat in.
		{"from": hit + Vector3(-3.4, 0.1, 5.4), "ease": "hold", "look": hit + Vector3(-0.2, -0.6, 0.0),
			"time": 2.3, "fov": 44.0, "shake": 0.0,
			"call": func() -> void:
				var tw := derpy.create_tween()
				tw.tween_interval(0.25)
				tw.tween_callback(func() -> void:
					face.look_weight = 0.0
					derpy.acting.gaze(Vector2.ZERO)
					derpy.stop()
					derpy.global_position = hit
					derpy.squash(Vector3(0, 0, 1), 0.38, 0.3)
					derpy.express(&"wince", 0.0)
					cin.kick(0.09)
					FlyingLetters.burst(world, hit + Vector3(-0.2, 0.6, 0), Vector3(-1, 0.3, 0.4), 40, ground))
				# She sticks for a beat, then slides down the wall, wings folding.
				tw.tween_interval(0.45)
				tw.tween_callback(func() -> void: derpy.flight.land(0.5, false))
				tw.tween_property(derpy, "global_position", Vector3(hit.x - 0.15, float(ground.call(hit.x, hit.z)), hit.z), 0.75) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_callback(func() -> void:
					# She bounced off: sitting with her back to the wall, facing the yard.
					derpy.set_yaw(90.0)
					derpy.clip(&"sit", 0.1)
					derpy.express(&"dazed", 0.06)
					derpy.squash(Vector3(0, 1, 0), 0.22, 0.25))},
		# 5. On the ground: dazed, eyes every which way, little stars round her head.
		{"from": Vector3.ZERO, "look": Vector3.ZERO, "time": 2.4, "fov": 34.0,
			"dof": "look", "ease": "hold", "_close": true,
			"call": func() -> void:
				stars = _stars(world, derpy)},
		# 6. She shakes it off and pops up, beaming: "I'm okay!"
		{"from": Vector3.ZERO, "look": Vector3.ZERO, "time": 2.3, "fov": 36.0, "dof": "look",
			"ease": "hold", "_close": true,
			"call": func() -> void:
				if stars != null:
					stars.queue_free()
				derpy.clip(&"shake", 0.1)
				var t2 := derpy.create_tween()
				t2.tween_interval(0.55)
				t2.tween_callback(func() -> void:
					derpy.clip(&"idle", 0.15)
					derpy.express(&"grin", 0.08)
					derpy.acting.say(0.9))},
		# 7. Then she sees it: letters all over the farm.
		{"from": hit + Vector3(-5.5, 2.4, 5.0), "to": hit + Vector3(-4.6, 2.0, 4.2),
			"look": hit + Vector3(-1.6, 0.4, 0.8), "time": 3.2, "fov": 50.0,
			"call": func() -> void:
				derpy.face(hit + Vector3(-6.0, 0, 4.0))
				derpy.express(&"gasp", 0.08)},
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
				return {"from": fp + fwd * 2.1 - side * 0.7 + Vector3(0, 0.02, 0), "look": fp + Vector3(0, 0.0, 0)}
	var hidden := StageActor.clear_set(world, hit, 16.0)
	await cin.play(shots, {"freeze": [player], "skippable": false, "host": world})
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
