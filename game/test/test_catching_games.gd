extends GutTest
## Applejack's, Rarity's, Derpy's and Soarin's games as they are since 2026-12-25: a turn in the middle that is not the
## same twice running, and the rule of each that the rest hangs on.
const APPLEJACK := preload("res://char_games/applejack.gd")
const RARITY := preload("res://char_games/rarity.gd")
const DERPY := preload("res://char_games/derpyhooves.gd")
const SOARIN := preload("res://char_games/soarin.gd")
const SmashScript := preload("res://world/smash.gd")


class Her extends CharacterBody3D:
	func dash_to(_at: Vector3, _v: float) -> void:
		pass
	func is_dashing() -> bool:
		return false
	func face(_d: Vector3) -> void:
		pass


func _game(script: GDScript) -> Node3D:
	var her := Her.new()
	add_child_autofree(her)
	her.global_position = Vector3(0, 0, -4)
	var you := CharacterBody3D.new()
	add_child_autofree(you)
	var g: Node3D = script.new()
	g.pony = her
	g.player = you
	add_child_autofree(g)
	g.phase = &"play"
	return g


func test_never_the_same_turn_twice_running() -> void:
	for script: GDScript in [APPLEJACK, RARITY, DERPY, SOARIN]:
		var was: StringName = &""
		for i in 4:
			var g := _game(script)
			g.begin()
			assert_ne(g.turn_kind, was, script.resource_path)
			was = g.turn_kind


func test_bits_are_drawn_wherever_in_the_valley_they_fly() -> void:
	# (The render budget gave them 32 m from the middle of the map: nothing broke at Sweet Apple Acres to look at.)
	var s := SmashScript.new()
	add_child_autofree(s)
	s.setup(func(_x: float, _z: float) -> float: return 0.0)
	s.kind(&"leaf", &"leaf", Color.GREEN, 4)
	for n in s.get_children():
		if n is MultiMeshInstance3D:
			assert_gt((n as MultiMeshInstance3D).visibility_range_end, 300.0)


func _post_office() -> Node3D:
	var g := _game(DERPY)
	g.begin()
	g._put_smash()
	for i in 3:
		g.boxes.append({})
	for i in 3:
		g._put_box(i, Vector3(i * 5.0 - 5.0, 0, 6))
	for w: int in [0, 1, 1]:
		g.mine.append({"n": g.model(&"pm_let_a", Vector3.ZERO), "which": w, "from": Vector3.ZERO, "t": 1.0})
	return g


func test_a_letter_box_takes_its_own_letters_and_no_others() -> void:
	var g := _post_office()
	g.player.global_position = g.boxes[1].at
	for i in 10:
		g._deliver(0.2)
	assert_eq(g.got, 2)
	assert_eq(g.mine.size(), 1)
	assert_eq(int(g.mine[0].which), 0)
	assert_eq(g.misses, 0, "the wrong box is no miss: it only shakes its head")


func test_flattened_the_bag_goes_up_and_all_of_it_comes_down_again() -> void:
	var g := _post_office()
	g._knocked(g.player)
	assert_eq(g.mine.size(), 0)
	var which: Array = g.drops.map(func(d: Dictionary) -> int: return d.which)
	which.sort()
	assert_eq(which, [0, 1, 1])
	assert_eq(g.misses, 1)
	g._knocked(g.player)
	assert_eq(g.misses, 1, "once, while the stars go round")


func test_a_big_pie_is_two_plates() -> void:
	var g := _game(SOARIN)
	g.begin()
	g._tin(1)
	assert_eq(g.eaten, 1)
	g._tin(2)
	assert_eq(g.eaten, 3)


## A clip that looks down or far aside used to turn her irises into the white of the eye: blank eyes, close up.
func test_no_clip_turns_a_pupil_into_the_eyeball() -> void:
	const Face := preload("res://actors/pony/pony_face.gd")
	var sk := Skeleton3D.new()
	add_child_autofree(sk)
	var rest := Quaternion(0.054331, 0.864533, 0.498646, -0.031346).normalized()
	for n: String in ["IK_Eye.L", "IK_Eye.R"]:
		sk.add_bone(n)
		sk.set_bone_rest(sk.find_bone(n), Transform3D(Basis(rest)))
	var face := Face.new()
	sk.add_child(face)
	for turn: Vector3 in [Vector3(14.5, -1.3, -1.3), Vector3(3.0, 17.4, 7.5), Vector3(1.2, -16.7, -7.5)]:
		var v := turn * PI / 180.0
		sk.set_bone_pose_rotation(0, Quaternion(v.normalized(), v.length()) * rest)
		face.call("_keep_irises_out", sk)
		var off := sk.get_bone_pose_rotation(0) * rest.inverse()
		var e := off.get_axis() * wrapf(off.get_angle(), -PI, PI)
		assert_lt(e.x, float(Face.EYE_DOWN) + 0.002, "no farther down than it stays on the eye")
		assert_lt(absf(e.y), float(Face.EYE_ASIDE) + 0.002, "nor aside")
	# Up it may look.
	sk.set_bone_pose_rotation(0, Quaternion(Vector3.RIGHT, -0.4) * rest)
	face.call("_keep_irises_out", sk)
	assert_almost_eq((sk.get_bone_pose_rotation(0) * rest.inverse()).get_angle(), 0.4, 0.01)
