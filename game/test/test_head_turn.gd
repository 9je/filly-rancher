extends GutTest
## SHE LOOKS AT THE ONE IN FRONT OF HER (2026-12-31). PonyFace's head turn took her for facing -Z in her skeleton's space, where both rigs
## face +Z: her head never turned to anypony before her, and a little when they were behind; and PonyLife's own, seeing PonyFace at it,
## stood back. Measured on her head's bone, both rigs, with everything on her that a drawn pony has.

const Rule := preload("res://systems/watch/rule_body.gd")
const Bodies := preload("res://systems/watch/pony_bodies.gd")
const WHO: Array[String] = ["octavia", "derpyhooves", "applebloom", "mane_allgood", "twilight", "rainbowdash", "fluttershy", "applejack"]


const Faster := preload("res://test/faster.gd")
var _clock := []


func before_all() -> void:
	_clock = Faster.start()


func after_all() -> void:
	Faster.stop(_clock)


func _body(id: String) -> Node3D:
	var b := PonyVisuals.build(load("res://data/ponies/%s.tres" % id))
	add_child_autofree(b)
	return b


## Which way her head points, radians from straight ahead of her, plus to her +X (skeleton space).
func _head_yaw(o: Bodies.One) -> float:
	var f: Vector3 = Rule.turned(o.sk, o.head) * Vector3.BACK
	return atan2(f.x, f.z)


## [mean head yaw, what the watch says of her] with somepony standing `deg` off her nose.
func _look(id: String, deg: float, clip := &"idle", height := 1.2) -> Array:
	var body := _body(id)
	var o := Bodies.one(body)
	Bodies.name_of(o)
	var face := body.find_children("*", "PonyFace", true, false)
	face = body.find_children("Face", "", true, false) if face.is_empty() else face
	var f := face[0] as PonyFace
	o.anim.play(clip, 0.0)
	if deg < 900.0:
		var a := deg_to_rad(deg)
		f.look_target = o.sk.global_transform.orthonormalized() * Vector3(sin(a) * 2.5, height, cos(a) * 2.5)
		f.look_weight = 1.0
	await wait_seconds(1.1)
	var sum := [0.0, 0]
	var wrong := {}
	var read := func() -> void:
		sum[0] += _head_yaw(o)
		sum[1] += 1
		for w: Array in Rule.faults(o):
			wrong[w[0]] = true
	o.sk.skeleton_updated.connect(read)
	await wait_process_frames(12)
	o.sk.skeleton_updated.disconnect(read)
	body.queue_free()
	return [float(sum[0]) / maxi(1, sum[1]), wrong.keys()]


func test_her_head_comes_round_to_the_one_in_front() -> void:
	for id in WHO:
		var ahead: float = (await _look(id, 999.0))[0]
		var said := "HEAD %-13s" % id
		for deg: float in [-50.0, -25.0, 25.0, 50.0]:
			var r := await _look(id, deg)
			var turned := rad_to_deg(angle_difference(ahead, r[0]))
			said += "  %+d: %+.0f" % [deg, turned]
			assert_almost_eq(turned, deg, 12.0, "%s, somepony %d off her nose" % [id, deg])
			assert_eq(r[1], [], "%s whole at %d" % [id, deg])
		gut.p(said)


## Past what she can turn to she lets it go little by little; one behind her she does not look round for.
func test_no_neck_past_its_limit() -> void:
	for id in ["octavia", "twilight", "mane_allgood"]:
		var ahead: float = (await _look(id, 999.0))[0]
		var said := "FAR  %-13s" % id
		for deg: float in [70.0, 84.0, 86.0, 130.0, 178.0, -178.0]:
			var r := await _look(id, deg)
			var turned := rad_to_deg(angle_difference(ahead, r[0]))
			said += "  %+d: %+.0f" % [deg, turned]
			assert_lt(absf(turned), 58.0, "%s at %d" % [id, deg])
			assert_eq(r[1], [], "%s whole at %d" % [id, deg])
			if absf(deg) > 100.0:
				assert_lt(absf(turned), 6.0, "%s looks ahead with somepony at %d" % [id, deg])
		for clip: StringName in [&"walk", &"sit", &"graze"]:
			for deg: float in [-55.0, 55.0]:
				assert_eq((await _look(id, deg, clip))[1], [], "%s %s at %d" % [id, clip, deg])
		gut.p(said)


## One who stands at the very edge of what she looks round for does not have her head going to and fro.
func test_at_the_edge_she_is_still() -> void:
	var body := _body("octavia")
	var o := Bodies.one(body)
	var f := body.find_children("Face", "", true, false)[0] as PonyFace
	f.look_weight = 1.0
	var r := Rule.new()
	var w := {}
	var most := 0
	for i in 150:
		var a := deg_to_rad(85.0 + 1.0 * signf(sin(i * 0.5)))
		f.look_target = o.sk.global_transform.orthonormalized() * Vector3(sin(a) * 2.5, 1.2, cos(a) * 2.5)
		await wait_process_frames(1)
		r.set("_t", i / 60.0)
		most = maxi(most, r.call("_to_and_fro", w, "yaw", f._look_yaw, 0.01, true))
	assert_lt(most, Rule.SHAKES)


## One who sleeps, lies, cowers or eats keeps her head where the clip has it while you stand by; and whoever has her head round to you lets
## it go when her game takes her in hand (`posed`) or a film stops her: it stayed at your old place, 36 degrees round, with you 60 m off.
func test_asleep_at_her_food_or_held_her_head_is_not_after_you() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(400, 1, 400)
	floor_body.add_child(shape)
	floor_body.collision_layer = 0xFFFF
	floor_body.position.y = -0.5
	add_child_autofree(floor_body)
	var you: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(you)
	var cam: Camera3D = add_child_autofree(Camera3D.new())
	var x := 0.0
	for id: String in ["octavia", "fluttershy"]:
		var said := "POSE %-11s" % id
		for how: StringName in [&"", &"sit", &"sleep", &"lie", &"cower", &"graze", &"posed", &"film"]:
			x += 9.0
			var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
			p.setup(load("res://data/ponies/%s.tres" % id))
			add_child_autofree(p)
			p.position = Vector3(x, 0.05, 0)
			p.scene_hold = true
			p.scene_pose = &"" if how in [&"posed", &"film"] else how
			you.global_position = Vector3(x + 2.2, 0.05, -2.2)
			cam.look_at_from_position(Vector3(x, 2.5, -7), Vector3(x, 1, 0))
			cam.make_current()
			await wait_physics_frames(2)
			p.set(&"_player", you)
			p.calm = 999.0
			p.face(Vector3(0, 0, -1))
			var face := p.visuals.find_children("Face", "", true, false)[0] as PonyFace
			await wait_seconds(6.0)
			var near := absf(rad_to_deg(face._look_yaw))
			if how == &"posed":
				p.posed = true
			elif how == &"film":
				p.process_mode = Node.PROCESS_MODE_DISABLED
				Cinematic._stand(p) # (As its _freeze does: her clip runs on.)
			if how in [&"posed", &"film"]:
				assert_gt(near, 15.0, "%s had her head round to you" % id)
				you.global_position.z = -60.0
				await wait_seconds(2.0)
				assert_almost_eq(face.look_weight, 0.0, 0.01, "%s %s: it lets go" % [id, how])
				near = absf(rad_to_deg(face._look_yaw))
			said += "  %s %.0f" % [how if how != &"" else &"stands", near]
			if how in [&"", &"sit"]:
				assert_gt(near, 15.0, "%s %s looks at you" % [id, how])
			else:
				assert_lt(near, 3.0, "%s %s" % [id, how])
			p.queue_free()
		gut.p(said)
