extends GutTest
## rule_body.gd sees each thing that was ever wrong with a pony's body, and nothing wrong with one who only stands there.

const Rule := preload("res://systems/watch/rule_body.gd")
const Bodies := preload("res://systems/watch/pony_bodies.gd")


## Lays its own turn over a bone, as a scene's pose or a broken modifier does.
class Bend:
	extends SkeletonModifier3D
	var bone := ""
	var turn := Quaternion.IDENTITY
	var by := Vector3.ZERO
	var size := 1.0
	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		var b := sk.find_bone(bone)
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * turn)
		sk.set_bone_pose_position(b, sk.get_bone_pose_position(b) + by)
		sk.set_bone_pose_scale(b, sk.get_bone_pose_scale(b) * size)


var _got: Array = []


func _pony(id: String) -> Pony:
	var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
	p.setup(load("res://data/ponies/%s.tres" % id))
	add_child_autofree(p)
	p.set_physics_process(false)
	return p


func _wrong(p: Pony, clip := &"idle") -> Array:
	var o := Bodies.one(p.visuals.get_child(0))
	Bodies.name_of(o)
	o.anim.play(clip, 0.0)
	await wait_process_frames(3)
	_got = []
	o.sk.skeleton_updated.connect(func() -> void: _got = Rule.faults(o).map(func(f: Array) -> String: return f[0]), CONNECT_ONE_SHOT)
	await wait_process_frames(2)
	return _got


func _bend(p: Pony, bone: String, turn := Quaternion.IDENTITY, by := Vector3.ZERO, size := 1.0) -> void:
	var b := Bend.new()
	b.bone = bone
	b.turn = turn
	b.by = by
	b.size = size
	p.visuals.find_child("Skeleton3D", true, false).add_child(b)


func test_whole_ones() -> void:
	for id in ["octavia", "twilight", "rainbowdash", "scootaloo", "fluttershy"]:
		for clip: StringName in [&"idle", &"gallop", &"sit", &"sleep"]:
			assert_eq(await _wrong(_pony(id), clip), [], "%s %s" % [id, clip])


func test_tipped_over() -> void:
	var p := _pony("rarity")
	p.visuals.rotation.x = 0.9
	assert_has(await _wrong(p), "pitched")
	p = _pony("rarity")
	p.visuals.rotation.z = 0.8
	assert_has(await _wrong(p), "on her side")
	p = _pony("rarity")
	p.visuals.rotation.z = PI
	assert_has(await _wrong(p), "upside down")
	p = _pony("rarity")
	p.visuals.rotation.z = PI
	p.set_meta(&"meant_upside", true)
	assert_eq(await _wrong(p), [], "head down for the joke of it")


func test_neck_and_head() -> void:
	var p := _pony("octavia")
	_bend(p, "Neck", Quaternion(Vector3.UP, 1.6))
	assert_has(await _wrong(p), "neck twisted")
	p = _pony("octavia")
	_bend(p, "Head", Quaternion(Vector3.UP, 2.6))
	assert_has(await _wrong(p), "head twisted")


func test_a_leg_off() -> void:
	var p := _pony("octavia")
	var o := Bodies.one(p.visuals.get_child(0))
	_bend(p, o.sk.get_bone_name(o.legs[0][0]), Quaternion(Vector3(1, 1, 1).normalized(), 2.6))
	var got := await _wrong(p)
	assert_true(got.has("leg the wrong way") or got.has("leg bent backward"), str(got))


func test_tail_off_and_bones_grown() -> void:
	var p := _pony("octavia")
	var o := Bodies.one(p.visuals.get_child(0))
	_bend(p, o.sk.get_bone_name(o.tail), Quaternion.IDENTITY, Vector3(0, 0.3, 0))
	assert_has(await _wrong(p), "tail off")
	p = _pony("octavia")
	_bend(p, "Neck", Quaternion.IDENTITY, Vector3.ZERO, 1.6)
	assert_has(await _wrong(p), "bone the wrong size")


func test_parts_gone() -> void:
	for row: Array in [["octavia", "manes", "no mane"], ["octavia", "tails", "no tail"], ["octavia", "_bodies_", "no body"], ["octavia", "_heads_", "no head"],
			["twilight", "Base_Iris", "no pupils"]]:
		var p := _pony(row[0])
		var n := 0
		for mi: MeshInstance3D in p.visuals.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).contains(row[1]):
				mi.visible = false
				n += 1
		assert_gt(n, 0, "%s has a %s" % [row[0], row[1]])
		assert_has(await _wrong(p), row[2])


func test_two_pairs_of_wings() -> void:
	var p := _pony("rainbowdash")
	for mi: MeshInstance3D in p.visuals.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).to_lower().contains("wing"):
			mi.visible = true
	assert_has(await _wrong(p), "two pairs of wings")


## PIP, IN HER DOORWAY, WITH BOTH PAIRS ON (2026-12-31): a townspony's body never had its flying pair folded away.
func test_a_townsponys_body_has_one_pair() -> void:
	for id in ["flitter", "derpyhooves", "rainbowdash"]:
		var body := PonyVisuals.plain("res://assets/converted/ponies/%s.glb" % id)
		autofree(body)
		var shown := {}
		for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			var n := String(mi.name).to_lower()
			if "wing" in n and mi.visible:
				shown["folded" if "closed" in n or "folded" in n else "spread"] = true
		assert_eq(shown.keys(), ["folded"], id)


## The to-and-fro: nine turns back on itself in a second and a half, and not a slow look round.
func test_shaking() -> void:
	var r := Rule.new()
	var w := {}
	var most := 0
	for i in 60:
		r.set("_t", i / 30.0)
		most = maxi(most, r.call("_to_and_fro", w, "yaw", 0.03 * (i % 2), 0.006, true))
	assert_gt(most, Rule.SHAKES)
	w = {}
	most = 0
	for i in 120:
		r.set("_t", i / 30.0)
		most = maxi(most, r.call("_to_and_fro", w, "yaw", sin(i / 10.0), 0.006, true))
	assert_lt(most, Rule.SHAKES)


func _floors(o: Bodies.One) -> Array:
	var r := Rule.new()
	var ranch := Node3D.new()
	add_child_autofree(ranch)
	r.set("ranch", ranch)
	return r.call("floor_faults", o).map(func(f: Array) -> String: return f[0])


## THE CASINO'S CASHIER ON HER STEP (palace_interior.gd _step_block): it is drawn and nothing a ray can meet, and she was said to float,
## 16 times a night. Without it under her she does.
func test_on_a_drawn_step_she_does_not_float() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(20, 1, 20)
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child_autofree(ground)
	var room := Node3D.new()
	add_child_autofree(room)
	var staff := Node3D.new()
	room.add_child(staff)
	var clerk := Node3D.new()
	staff.add_child(clerk)
	clerk.position.y = 0.45
	var body := PonyVisuals.plain("res://assets/converted/ponies/octavia.glb")
	clerk.add_child(body)
	var o := Bodies.one(body)
	Bodies.name_of(o)
	o.anim.play(&"idle", 0.0)
	await wait_physics_frames(3)
	assert_eq(o.kind, &"prop")
	assert_has(_floors(o), "floats", "on nothing")
	var step := MeshInstance3D.new()
	step.mesh = BoxMesh.new()
	(step.mesh as BoxMesh).size = Vector3(1.6, 0.45, 2.4)
	step.position.y = 0.225
	room.add_child(step)
	assert_eq(_floors(o), [], "on her step")
	step.position.x = 4.0
	assert_has(_floors(o), "floats", "with the step somewhere else")
	o.owner.set_meta(Bodies.NO_FLOOR, true)
	assert_eq(_floors(o), [], "on top of the fight (world/want_play.gd): meant")


## TWO SHORT JUMPS SOME SECONDS APART ARE NOT ONE LONG FLOAT: a look at her on the ground between them ends the first.
func test_a_hop_and_a_hop_are_no_float() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(20, 1, 20)
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child_autofree(ground)
	var ranch := Node3D.new()
	add_child_autofree(ranch)
	var who := Node3D.new()
	ranch.add_child(who)
	var body := PonyVisuals.plain("res://assets/converted/ponies/octavia.glb")
	who.add_child(body)
	var o := Bodies.one(body)
	Bodies.name_of(o)
	o.anim.play(&"idle", 0.0)
	for between: float in [0.0, 1.0]:
		var r := Rule.new()
		r.set("ranch", ranch)
		for i in 5:
			who.position.y = 1.0 if i % 2 == 0 else between
			await wait_physics_frames(2)
			r.set("_t", i * 0.8)
			r.call("_seen", o)
		var said := (r.get("_found") as Array).any(func(f: Array) -> bool: return String(f[0]).ends_with("floats"))
		assert_eq(said, between > 0.0, "down between them" if between == 0.0 else "up all the while")


## WRONG AT ONE POINT OF EVERY STRIDE, whole at every other look: told all the same, and not when it was only twice with a while between.
func test_a_fault_that_comes_with_the_stride_is_told() -> void:
	var ranch := Node3D.new()
	add_child_autofree(ranch)
	var body := PonyVisuals.plain("res://assets/converted/ponies/octavia.glb")
	ranch.add_child(body)
	var o := Bodies.one(body)
	Bodies.name_of(o)
	o.anim.play(&"idle", 0.0)
	await wait_physics_frames(2)
	o.anim.pause()
	var hip := o.hip
	var was := o.sk.get_bone_pose_rotation(hip)
	for every: int in [2, 4]:
		var r := Rule.new()
		r.set("ranch", ranch)
		for i in 9:
			# (On her side: held 0.3 s before it is told.)
			o.sk.set_bone_pose_rotation(hip, Quaternion(Vector3.FORWARD, 0.9) * was if i % every == 0 else was)
			r.set("_t", i * 0.25)
			r.call("_seen", o)
		var said := (r.get("_found") as Array).any(func(f: Array) -> bool: return String(f[0]).ends_with("on her side"))
		assert_eq(said, every == 2, "every %d looks" % every)


## NURSE REDHEART'S PATIENTS FAINT INTO THE BED: over on their side for that long, and for no longer.
func test_a_patient_faints() -> void:
	var game := Node3D.new()
	game.set_script(load("res://char_games/redheart.gd"))
	autofree(game)
	var a := StageActor.new()
	game.add_child(a)
	var o := Bodies.One.new()
	o.kind = &"actor"
	o.owner = a
	var q := {"a": a, "st": &"fall"}
	game.get("ill").append(q)
	for st: StringName in [&"sway", &"fall", &"boing", &"down"]:
		q.st = st
		assert_true(Rule.faints(o), st)
	q.st = &"ok"
	assert_false(Rule.faints(o), "up again")
	var other := StageActor.new()
	game.add_child(other)
	o.owner = other
	q.st = &"fall"
	assert_false(Rule.faints(o), "not the one beside her")


## One of her meshes taken away since they were counted: she is still looked at (it raised, and she was never looked at again).
func test_a_mesh_gone_does_not_end_the_watch_on_her() -> void:
	var p := _pony("octavia")
	await wait_process_frames(2)
	var o := Bodies.one(p.visuals.get_child(0))
	Bodies.name_of(o)
	Rule.parts(o)
	var gone: Node = Rule.meshes(o).filter(func(m: Node) -> bool: return String(m.name).to_lower().contains("tail"))[0]
	gone.free()
	o.body.get_meta(&"watch_meshes")[0] = o.sk.get_child_count() + o.body.get_child_count()
	assert_has(Rule.parts(o).map(func(f: Array) -> String: return f[0]), "no tail")


## Put away whole by her game (Starlight's, Sunset's, Vinyl's; days and games, 2026-12-31), a unicorn has not lost her horn, nor a pegasus
## her wings: nothing is said of the parts of one who is not drawn. Her horn alone gone is still told.
func test_put_away_whole_she_has_lost_nothing() -> void:
	for id: String in ["starlightglimmer", "twilight", "rainbowdash", "vinylscratch"]:
		var body := PonyVisuals.build(load("res://data/ponies/%s.tres" % id))
		add_child_autofree(body)
		await wait_process_frames(2)
		var o := Bodies.one(body)
		Bodies.name_of(o)
		var said := func() -> Array: return Rule.parts(o).map(func(w: Array) -> String: return w[0])
		assert_eq(said.call(), [], id)
		body.visible = false
		assert_eq(said.call(), [], "%s hidden" % id)
		body.visible = true
		body.scale = Vector3.ONE * 0.01
		assert_eq(said.call(), [], "%s shrunk away" % id)
		body.scale = Vector3.ONE
		# (The Mane Six have no race in the donors' table: of them the rule does not ask it.)
		if id in ["starlightglimmer", "vinylscratch"]:
			for m in body.find_children("*", "MeshInstance3D", true, false):
				if "horn" in String(m.name).to_lower():
					(m as MeshInstance3D).visible = false
			assert_eq(said.call(), ["no horn"], id)
