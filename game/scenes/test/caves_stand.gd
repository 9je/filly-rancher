extends SceneTree
## CAN IT BE DONE FROM WHERE YOU STAND? (world/cave_light.gd). At every step, from eight places round the
## gem that has the light, the lens is turned to what the light wants and it is seen whether it lands.
## Steps are set here: caves_follow.gd is the one that plays.   -- [--off=<degrees>]   CVN_DONE
const LEANS := 1.7

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var off := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--off="):
			off = deg_to_rad(a.substr(6).to_float())
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	var player := ranch.get("player") as CharacterBody3D
	var rig := ranch.get("_rig") as Node3D
	var caves: Node3D = ranch.call("crystal_caves")
	var light: Node3D = caves.get("light")
	((ranch.get("_game_state") as Object).get("story") as Object).call("set_flag", "caves_met")
	caves.call("_build")
	caves.call("step_in", true)
	var hits := [0]
	light.set("may_rest", func(_s: int) -> bool:
		hits[0] += 1
		return false)
	var steps: Array = light.STEPS
	for s in steps.size():
		while int(light.get("_step")) < s:
			light.call("_do", light.get("_step"), true)
			light.set("_step", int(light.get("_step")) + 1)
			light.call("_hand_on", true)
		var panes: Array = [-1] if s < 12 else (range(5) if s == 12 else [])
		for pane: int in panes:
			light.set("pane", pane)
			for src: int in ([steps[s][2]] if s < 12 else range(8, 12)):
				var line := ""
				for k in 8:
					var g: Vector3 = light.call("_post", src)
					var at := Vector2(g.x, g.z) + Vector2.from_angle(TAU * k / 8.0) * LEANS
					player.global_position = caves.call("at", at.x, at.y, 0.15)
					player.velocity = Vector3.ZERO
					for i in 12:
						await physics_frame
					var l: Vector3 = caves.call("local", player.global_position)
					if Vector2(l.x, l.z).distance_to(at) > 1.2:
						line += " -"
						continue
					light.call("let_go")
					light.call("use")
					if int(light.get("on")) != src:
						line += " ?"
						continue
					var p: Vector3 = (light.call("_target", s) as Dictionary).at
					if src == 3:
						p.x = 22.0 - p.x
					elif src == 6:
						p.x = 16.0 - p.x
					for i in 60:
						var cam := root.get_camera_3d()
						var d := (caves.call("place", p) as Vector3) - cam.global_position
						var look := -cam.global_basis.z
						rig.call("add_look_delta", -angle_difference(atan2(-look.x, -look.z), atan2(-d.x, -d.z) + off), -(asin(d.normalized().y) - asin(look.y)))
						await physics_frame
						if i == 45:
							hits[0] = 0
					var end: PackedVector3Array = light.get("_gems")[src].points
					line += " ok" if hits[0] > 8 else " NO(%.0f,%.0f,%.0f)" % [end[end.size() - 1].x, end[end.size() - 1].y, end[end.size() - 1].z]
				print("CVN step %d pane %d by gem %d:%s" % [s, pane, src, line])
	print("CVN_DONE")
	quit()
