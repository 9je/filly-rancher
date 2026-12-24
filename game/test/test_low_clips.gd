extends GutTest
## NO PONY GOES THROUGH THE FLOOR (owner 2026-12-24): in every clip that takes her down, her lowest skin
## lies on it, springs and all; and she gets up with the tail she had. (systems/low_clips.gd)

const SkinFloor := preload("res://scenes/test/skin_floor.gd")
const LowClips := preload("res://systems/low_clips.gd")
const Rig := preload("res://scripts/pony_rig.gd")

## Both rigs, a long tail on each, a filly, the long-legged one, and a pony in other ponies' hair.
const WHO := [["fluttershy", {}], ["rainbowdash", {}], ["octavia", {}], ["applebloom", {}], ["mane_allgood", {}],
	["lyra", {&"mane": &"pinkiepie", &"tail": &"fluttershy"}]]


func _hair(n: String) -> bool:
	return Rig.is_hair_bone(n)


func test_low_clips_lie_on_the_floor() -> void:
	var stood := []
	for row: Array in WHO:
		var pony := PonyVisuals.build(load("res://data/ponies/%s.tres" % row[0]), "", row[1])
		add_child_autofree(pony)
		stood.append([row[0], pony, SkinFloor.new(pony), pony.get_node(^"AnimationPlayer")])
	for clip in LowClips.CLIPS:
		for s: Array in stood:
			(s[3] as AnimationPlayer).play(clip)
		await wait_seconds(0.5)
		for s: Array in stood:
			var skin: SkinFloor = s[2]
			var pose := skin.live_pose()
			assert_between(skin.lowest(pose, func(n: String) -> bool: return not _hair(n)), -0.03, 0.04, "%s %s body" % [s[0], clip])
			assert_gt(skin.lowest(pose, _hair), -0.06, "%s %s tail and mane" % [s[0], clip])


func test_her_tail_comes_back_up() -> void:
	var pony := PonyVisuals.build(load("res://data/ponies/pinkiepie.tres"))
	add_child_autofree(pony)
	var skin := SkinFloor.new(pony)
	var anim: AnimationPlayer = pony.get_node(^"AnimationPlayer")
	var tail := skin.sk.find_bone("Tail2")
	anim.play(&"idle")
	anim.advance(0.1)
	var up := skin.sk.get_bone_pose_rotation(tail)
	anim.play(&"sit")
	anim.advance(0.5)
	assert_gt(up.angle_to(skin.sk.get_bone_pose_rotation(tail)), 0.05, "it lies otherwise when she sits")
	anim.play(&"walk", 0.1)
	anim.advance(0.2)
	anim.advance(0.2)
	assert_almost_eq(up.angle_to(skin.sk.get_bone_pose_rotation(tail)), 0.0, 0.01)
