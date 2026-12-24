extends GutTest
## The drawn gaits (scenes/test/bake_gaits.gd, data/gaits/): on every kind of body, a hoof on the ground goes back under
## her at the speed Gait says, on the ground, and no leg snaps from one frame to the next. Red after a change to
## Gait.CLIPS: bake them again.
const Visuals := preload("res://actors/pony/pony_visuals.gd")
const GaitScript := preload("res://systems/gait.gd")
const GaitClips := preload("res://systems/gait_clips.gd")
const HOOVES := [["LeftHand", "RightHand", "LeftFoot", "RightFoot"], ["DEF_FrontHoof.L", "DEF_FrontHoof.R", "DEF_RearHoof.L", "DEF_RearHoof.R"]]
const MARKS := ["IK_FrontHoof.L", "IK_FrontHoof.R", "IK_RearHoof.L", "IK_RearHoof.R"]
const LEGS := [["LeftShoulder", "LeftForearm", "LeftLeg1", "LeftLeg2"], ["DEF_FrontUpperLeg.L", "DEF_LowerFrontLeg.L", "DEF_RearUpperLeg.L", "DEF_RearLowerLeg.L"]]
const N := 48


func _anim(id: String) -> AnimationPlayer:
	var data := load("res://data/ponies/%s.tres" % id) as PonyData
	if data == null or not ResourceLoader.exists(data.model_path):
		return null
	var body: Node3D = Visuals.build(data)
	add_child_autofree(body)
	return body.get_node(^"AnimationPlayer") as AnimationPlayer


## Each bone's place over the clip as authored (no modifier has a say), [frame][bone].
func _poses(anim: AnimationPlayer, clip: StringName, bones: Array) -> Array:
	var sk := anim.get_parent().find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	anim.play(clip)
	var out := []
	for i in N:
		anim.seek(anim.get_animation(clip).length * i / N, true)
		out.append(bones.map(func(b: String) -> Transform3D: return sk.get_bone_global_pose(sk.find_bone(b))))
	return out


func test_every_kind_of_body_gets_them_all() -> void:
	for id in ["pokeypierce", "twilight", "mane_allgood", "pinkiepie", "fluttershy", "rainbowdash", "rarity", "applejack"]:
		var anim := _anim(id)
		if anim == null:
			continue
		for clip in GaitClips.NAMES:
			assert_true(anim.has_animation(clip), "%s has %s" % [id, clip])
			var a := anim.get_animation(clip)
			assert_eq(a.loop_mode, Animation.LOOP_NONE if clip == &"halt" else Animation.LOOP_LINEAR, "%s %s" % [id, clip])
			assert_almost_eq(a.length, GaitScript.HALT_SECONDS if clip == &"halt" else float(GaitScript.CLIPS[clip].seconds), 0.001, "%s %s" % [id, clip])


func test_a_hoof_on_the_ground_goes_back_at_the_clip_s_speed() -> void:
	for id in ["pokeypierce", "twilight", "mane_allgood", "pinkiepie", "fluttershy", "rainbowdash", "rarity"]:
		var anim := _anim(id)
		if anim == null:
			continue
		var six := 1 if (anim.get_parent().find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).find_bone("LeftHand") < 0 else 0
		for clip: StringName in GaitScript.CLIPS:
			var c: Dictionary = GaitScript.CLIPS[clip]
			var marks := _poses(anim, clip, MARKS)
			var hooves := _poses(anim, clip, HOOVES[six])
			for h in 4:
				var low := INF
				for i in N:
					low = minf(low, ((marks[i] as Array)[h] as Transform3D).origin.y)
				var speeds: Array[float] = []
				var off := 0.0
				for i in N:
					var p := ((marks[i] as Array)[h] as Transform3D).origin
					var q := ((marks[(i + 1) % N] as Array)[h] as Transform3D).origin
					if p.y > low + 0.001 or q.y > low + 0.001:
						continue
					speeds.append((p.z - q.z) * N / float(c.seconds))
					off = maxf(off, ((hooves[i] as Array)[h] as Transform3D).origin.distance_to(p))
				speeds.sort()
				assert_gt(speeds.size(), 4, "%s %s: hoof %d is down for a while" % [id, clip, h])
				# The middle one: a landing between two keys has a soft edge.
				assert_almost_eq(speeds[speeds.size() / 2], GaitScript.clip_speed(clip), GaitScript.clip_speed(clip) * 0.03, "%s %s: hoof %d slides" % [id, clip, h])
				# (Mane Allgood's marks are on her own low floor.)
				assert_lt(off, 0.30 if id != "mane_allgood" else 0.75, "%s %s: hoof %d is where its mark is" % [id, clip, h])


func test_no_leg_snaps() -> void:
	for id in ["pokeypierce", "twilight", "mane_allgood", "pinkiepie", "fluttershy", "rainbowdash", "rarity"]:
		var anim := _anim(id)
		if anim == null:
			continue
		var six := 1 if (anim.get_parent().find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).find_bone("LeftHand") < 0 else 0
		for clip: StringName in GaitScript.CLIPS:
			var poses := _poses(anim, clip, LEGS[six])
			for b in 4:
				var worst := 0.0
				for i in N:
					var p := (poses[i] as Array)[b] as Transform3D
					var q := (poses[(i + 1) % N] as Array)[b] as Transform3D
					worst = maxf(worst, rad_to_deg(p.basis.get_rotation_quaternion().angle_to(q.basis.get_rotation_quaternion())))
				assert_lt(worst, 30.0, "%s %s %s turns %.0f degrees in a 48th of a stride" % [id, clip, LEGS[six][b], worst])
