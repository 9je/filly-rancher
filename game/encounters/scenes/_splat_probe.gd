extends RefCounted
## PROBE (not a scene in the game): Derpy held in the full splat, seen from the side, the front
## and above, with each hoof's and the head's height printed. For tuning splat_pose.gd.

const SplatPoseScript := preload("res://encounters/splat_pose.gd")


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	var st := Staging.make(ranch, player, &"derpyhooves", spot, you_dir, 4.0)
	var d := st.actor
	player.global_position = st.at + Vector3(0, -50, 0)
	d.clip(&"idle", 0.0)
	var sk := d.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var splat: SkeletonModifier3D = SplatPoseScript.attach(sk)
	splat.influence = 1.0
	d.body.position.y = -0.42
	var fwd := -d.global_basis.z
	var side := fwd.cross(Vector3.UP)
	var c := st.at + Vector3(0, 0.3, 0)
	var report := func() -> void:
		var names := ["Head", "Nose", "LeftBall", "RightBall", "LeftFoot", "RightFoot", "Pelvis", "Chest2",
			"LeftShoulder", "LeftThigh", "Neck"]
		var line := "SPLAT_PROBE ground=%.2f" % st.at.y
		for n: String in names:
			var b := sk.find_bone(n)
			if b < 0:
				continue
			var p := sk.global_transform * sk.get_bone_global_pose(b).origin
			line += " %s=(f%.2f s%.2f y%.2f)" % [n, (p - st.at).dot(fwd), (p - st.at).dot(side), p.y - st.at.y]
		print(line)
		print("SPLAT_ORDER ", sk.get_children().map(func(n: Node) -> String: return n.name))
	var shots := [
		{"from": c + side * 3.2 + Vector3(0, 0.2, 0), "look": c, "time": 1.2, "fov": 40.0, "ease": "hold",
			"call": report},
		{"from": c + fwd * 3.2 + Vector3(0, 0.4, 0), "look": c, "time": 1.0, "fov": 40.0, "ease": "hold"},
		{"from": c + Vector3(0, 3.6, 0) + fwd * 0.3, "look": c, "time": 1.0, "fov": 40.0, "ease": "hold",
			"call": report},
	]
	await st.play(shots)
	st.done()
