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
