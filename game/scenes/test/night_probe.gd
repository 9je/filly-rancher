extends SceneTree
## THE PRESSES AT NIGHT (world/night_presses.gd) with the real keys: calm waits for each press and goes
## easy; run sprints the whole way; blunder walks on without looking.
##   -- [--how=calm|hasty|run|blunder] [--n=6] [--out=<abs>]   NTP_DONE
const IDS: Array[StringName] = [&"lyra", &"carrottop", &"berrypunch", &"minuette", &"bonbon", &"caramel", &"cheerilee", &"cloudchaser", &"flitter", &"lotusblossom"]
var out := ""
var shot := 0
var hist: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var how := "calm"
	var n := 6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--how="):
			how = a.substr(6)
		elif a.begins_with("--n="):
			n = int(a.substr(4))
		elif a.begins_with("--out="):
			out = a.substr(6)
	if DisplayServer.get_name() == "headless":
		out = ""
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	for i in 60:
		await process_frame
	Cinematic.shared(self).skip()
	var works: Node3D = ranch.call("rainbow_factory")
	works.call("enter", Vector3(0, 1.4, 31.0), PI)
	var room: Node3D = (load("res://world/night_presses.gd") as Script).new()
	ranch.add_child(room)
	room.call("setup", ranch, player, works)
	room.call("begin", IDS.slice(0, n))
	if "--trace" in OS.get_cmdline_user_args():
		var l: Node3D = room.get("line")
		l.connect("pressed", func(p: Node3D) -> void:
			for h: String in hist:
				print("NTP       was ", h)
			hist.clear()
			print("NTP     PRESSED z=%.2f you z=%.2f press phase=%s running=%s" % [p.global_position.z - works.global_position.z, player.global_position.z - works.global_position.z,
				fposmod(works.get("_t"), 7.5), l.get("running")])
			for q: Dictionary in (l.get("line") if (room.get("gone") as Array).size() < 2 else []):
				print("NTP       %s z=%.2f on=%.2f of %.2f in=%s waits=%s gone=%s" % [q.node.name, (q.node as Node3D).global_position.z - works.global_position.z, q.on, l.call("length"), q["in"], q.waits, q.gone]))
	print("NTP how=%s n=%d open from %.2f s after the bite" % [how, n, room.call("open_from")])
	if how == "run":
		player.set("sprint_on", true)
	var t := 0.0
	var frame := 0
	var said := 0.0
	var stood := 0.0
	var zs: Array = works.get("PRESS_Z")
	while t < 100.0 and int(room.get("state")) == 1:
		await physics_frame
		var dt := root.get_physics_process_delta_time()
		t += dt
		if "--trace" in OS.get_cmdline_user_args():
			frame += 1
			if frame % 5 == 0:
				hist.append("t=%.2f clock=%.2f ms=%d you=%.2f %s" % [t, works.get("_t"), Time.get_ticks_msec() % 100000, player.global_position.z - works.global_position.z,
					(room.get("line").get("line") as Array).map(func(p: Dictionary) -> String: return "%.1f%s" % [(p.node as Node3D).global_position.z - works.global_position.z, "w" if p.waits else ""])])
				if hist.size() > 26:
					hist.pop_front()
		var q: Vector3 = player.global_position - works.global_position
		var go := q.z < (61.8 if int(room.get("line").call("with_you")) > 0 else 64.0)
		if how in ["calm", "hasty"] and go:
			for i in zs.size():
				# At the edge of one: only with all of its time ahead, and only with the rest near.
				if q.z > zs[i] - 2.3 and q.z < zs[i] - 1.6:
					go = not bool(room.call("shut_in", 0.0, 1.5, i)) and _tail(room, q.z, works) < (3.2 if how == "hasty" else 0.0) + 5.3 + 1.1 * (ceili(int(room.get("line").call("with_you")) / 2.0) - 2)
		stood += 0.0 if go else dt
		(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", PI)
		if go:
			Input.action_press(&"move_right")
		else:
			Input.action_release(&"move_right")
		if t > said:
			said += 4.0
			print("NTP   %5.1f s you z=%.1f y=%.2f with=%d out=%d gone=%d tail=%.1f hits=%d" % [t, q.z, q.y, room.get("line").call("with_you"), (room.get("out") as Array).size(), (room.get("gone") as Array).size(), _tail(room, q.z, works), room.get("hits")])
			if out != "":
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
				img.save_jpg(out.path_join("%s_%02d.jpg" % [how, shot]), 0.9)
				shot += 1
	Input.action_release(&"move_right")
	print("NTP end state=%d in %.1f s, stood %.1f s: out=%s gone=%s lost=%d hits=%d" % [room.get("state"), t, stood, room.get("out"), room.get("gone"),
		(room.get("line").get("line") as Array).filter(func(p: Dictionary) -> bool: return p.lost).size(), room.get("hits")])
	room.call("end")
	print("NTP put back: mult=%s sprint=%s" % [player.get("speed_mult"), player.get("sprint_on")])
	print("NTP_DONE")
	quit()


## How far behind you the last of those with you is.
func _tail(room: Node3D, z: float, works: Node3D) -> float:
	var most := 0.0
	for p: Dictionary in room.get("line").get("line"):
		if not p.lost and not p.gone:
			most = maxf(most, z - ((p.node as Node3D).global_position.z - works.global_position.z))
	return most
