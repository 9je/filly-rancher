extends SceneTree
## THE FAINTING COUCH AS THE PLAYER SEES IT (owner 2026-12-26, Q8: "faint Easter egg scene is glitchy af"): with the E key,
## through her own lens, faster than the ticks (--fixed-fps 120), a line of numbers a frame.   FAINT_DONE
##   -- [--side=front|back|head|foot] [--times=3] [--leave=2.4 (a step taken so late)] [--spin=0.6] [--frames=<abs> --every=0.05]
const BIT := 1.0 / 60.0

class Last extends Node:
	var what: Callable
	func _process(_d: float) -> void:
		what.call()


var side := "front"
var times := 1
var leave := 0.0
var spin := 0.0
var id := "couch"


func _arg(a: String, k: String) -> String:
	return a.substr(k.length()) if a.begins_with(k) else ""


func _wait(secs: float) -> void:
	for i in int(secs / BIT):
		await physics_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if _arg(a, "--side=") != "": side = _arg(a, "--side=")
		if _arg(a, "--times=") != "": times = int(_arg(a, "--times="))
		if _arg(a, "--leave=") != "": leave = float(_arg(a, "--leave="))
		if _arg(a, "--spin=") != "": spin = float(_arg(a, "--spin="))
		if _arg(a, "--id=") != "": id = _arg(a, "--id=")
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	var odd: Node3D = ranch.call("odd_things")
	await _wait(1.0)
	var at: Vector3 = odd.call("_spot", id)
	ranch.call("_place_player", at + Vector3(0, 0.2, 7.0), 0.0)
	odd.call("tick", 0, 1)
	var hold := (odd.get("_nodes") as Dictionary)[id] as Node3D
	ranch.set("_interactive", true)
	await _wait(2.0)
	var out: Vector3 = {"front": Vector3(0, 0, 1.6), "back": Vector3(0, 0, -1.6), "head": Vector3(1.75, 0, 0.3), "foot": Vector3(-1.75, 0, 0.3)}[side]
	var by := hold.global_transform * out
	var to := hold.global_position - by
	ranch.call("_place_player", ranch.call("_ground_point", by) + Vector3(0, 0.05, 0), atan2(-to.x, -to.z) + spin)
	await _wait(1.5)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	var body := player.get("visuals") as Node3D
	var was := [body.global_position, Vector3.ZERO, 0.0, 0.0, 0]
	var began := [Time.get_ticks_msec(), 0]
	var log_it := func() -> void:
		var p := body.global_position
		var step: Vector3 = p - was[0]
		var back := step.dot(was[1]) < -0.0004
		was[4] += 1
		if back:
			was[2] += 1.0
		was[3] = maxf(was[3], step.length())
		if was[4] % 24 == 0 or back and int(was[2]) < 40:
			var anim := player.get("_anim") as AnimationPlayer
			print("AT %d %.2f %.2f %.2f roll %.2f yaw %.2f %s %.2f%s" % [was[4], p.x - hold.global_position.x, p.y - hold.global_position.y,
				p.z - hold.global_position.z, body.rotation.z, body.rotation.y, anim.current_animation, anim.current_animation_position, "  BACK" if back else ""])
		was[0] = p
		was[1] = step
	# (After everypony's own _process: where she is DRAWN. process_frame is before it, and half its shaking was its own.)
	var last := Last.new()
	last.process_priority = 10000
	last.what = log_it
	root.add_child(last)
	print("FAINT paused %s, interaction %s, focus %s" % [paused, ranch.call("current_interaction"), root.gui_get_focus_owner()])
	paused = false
	for k in times:
		print("FAINT %d offer '%s' from %s" % [k, odd.call("offer", player.global_position), hold.global_transform.affine_inverse() * player.global_position])
		Input.action_press(&"interact")
		await _wait(0.12)
		Input.action_release(&"interact")
		if leave > 0.0:
			await _wait(leave)
			Input.action_press(&"move_forward")
			await _wait(0.8)
			Input.action_release(&"move_forward")
			await _wait(1.5)
		else:
			await _wait(8.2)
	last.free()
	print("FAINT drawn going back on itself %d frames of %d, longest step %.2f m" % [int(was[2]), int(was[4]), was[3]])
	print("FAINT_DONE")
	quit()
