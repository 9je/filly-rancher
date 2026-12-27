extends SceneTree
## THE PLACES BETWEEN THE PLACES (world/valley_places.gd), looked at and used.
##   look.sh valley_x valley_probe VALLEY_DONE 12 --stills=stills.json [--hour=day|dusk|night]
##       one picture a line of the file: {"name", "from": [x, up from the ground, z], "to": [x, up, z], "fov"}
##   ... --do=steps.json   played with real keys, a picture every --every frames. A step: {"at": [x, z]} put there, {"face": [x, z]},
##       {"go": secs} forward, {"to": [x, z]} all the way there, {"hold": [action, secs]}, {"e": 1}, {"wait": secs}, {"up": deg} the lens, {"say": "a note in the log"},
##       {"send": [ids]} they are sent, {"hour": "night"}, {"dash": 1} the gallop on or off,
##       {"own": [ids]} caught and out for the night
##   --big: the pictures 1600 wide, as they are played
const Boot := preload("res://scenes/test/ps_boot.gd")
const Shot := preload("res://scenes/test/shot_image.gd")
const RI := preload("res://test_input/real_input.gd")
const Book := preload("res://scenes/test/frame_book.gd")
var out := ""
var stills := ""
var steps := ""
var every := 12
var big := false
var _n := 0
var phase := 1
var shots := 0
var ranch: Node3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a == "--big":
			big = true
		elif a.begins_with("--stills="):
			stills = a.substr(9)
		elif a.begins_with("--do="):
			steps = a.substr(5)
		elif a.begins_with("--every="):
			every = int(a.substr(8))
		elif a.begins_with("--hour="):
			phase = {"dawn": 0, "day": 1, "dusk": 2, "night": 3}[a.substr(7)]
	_run.call_deferred()


func _save() -> void:
	var img := Shot.of(root)
	if not big:
		img.resize(960, 540)
	img.save_jpg(out.path_join("f_%04d.jpg" % shots), 0.9)
	shots += 1


func _y(x: float, z: float) -> float:
	return float((ranch.get("rnl_world") as Object).call("height_at", x, z))


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	(ranch.get("_world") as Object).call("pin", phase, 0)
	for i in 240:
		await process_frame
	if stills != "":
		await _stills()
	if steps != "":
		await _play()
	print("VALLEY_DONE")
	quit()


func _for(secs: float) -> void:
	for i in int(secs * 60.0):
		await process_frame
		_n += 1
		if _n % every == 0:
			_save()


func _play() -> void:
	var player: CharacterBody3D = ranch.get("player")
	var rig: Object = ((ranch.get("hunt") as Object).get("encounters") as Object).get("rig")
	for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(steps)):
		if s.has("say"):
			Book.part = s.say
			print("STEP %d %s  at %s  offer '%s'" % [shots, s.say, player.global_position.snappedf(0.1), (ranch.call("valley_places") as Object).call("offer", player.global_position)])
		if s.has("send"):
			var st: Object = ranch.call("get_story")
			for id: String in s.send:
				var gone: Array = (ranch.call("_delivered_named_ids") as Array).duplicate()
				gone.append(id)
				st.call("set_var", "delivered_ids", gone)
			for p: Node in (ranch.call("valley_places") as Node).get_children():
				if p.has_method("hours"):
					p.call("hours")
		if s.has("own"):
			var out_there: Array = []
			for id: String in s.own:
				out_there.append({"data_id": id})
			(ranch.call("get_story") as Object).call("set_var", "escaped_tonight", out_there)
		if s.has("hour"):
			(ranch.get("_world") as Object).call("pin", {"dawn": 0, "day": 1, "dusk": 2, "night": 3}[s.hour], 0)
			for i in 200:
				await process_frame
		if s.has("at"):
			player.global_position = Vector3(s.at[0], float(s.at[2]) if s.at.size() > 2 else _y(s.at[0], s.at[1]) + 0.1, s.at[1])
			player.velocity = Vector3.ZERO
			for i in 150:
				await process_frame
		if s.has("face"):
			rig.call("reset_look", atan2(player.global_position.x - float(s.face[0]), player.global_position.z - float(s.face[1])))
			await _for(0.3)
		if s.has("up"):
			rig.call("add_look_delta", 0.0, deg_to_rad(-float(s.up)))
		if s.has("dash"):
			RI.press(&"sprint")
			await process_frame
			RI.release(&"sprint")
		if s.has("go"):
			RI.press(&"move_forward")
			# (Straight on: a pony with something to say may turn the lens.)
			for i in int(float(s.go) * 60.0):
				if s.has("face") and Vector2(player.global_position.x - float(s.face[0]), player.global_position.z - float(s.face[1])).length() > 0.6:
					(rig as Node3D).global_rotation.y = atan2(player.global_position.x - float(s.face[0]), player.global_position.z - float(s.face[1]))
				await _for(0.017)
			RI.release(&"move_forward")
		if s.has("to"):
			var t := 0.0
			RI.press(&"move_forward")
			while Vector2(player.global_position.x - float(s.to[0]), player.global_position.z - float(s.to[1])).length() > 0.7 and t < 6.0:
				(rig as Node3D).global_rotation.y = atan2(player.global_position.x - float(s.to[0]), player.global_position.z - float(s.to[1]))
				await _for(0.017)
				t += 1.0 / 60.0
			RI.release(&"move_forward")
			if t >= 6.0:
				print("STUCK on the way to %s at %s" % [s.to, player.global_position.snappedf(0.1)])
		if s.has("star"):
			# Through the glass at Sunny Acres, as the one that goes up is due.
			var hill: Node = ((ranch.call("valley_places") as Object).get("up") as Dictionary)["star"]
			var way := Vector3(-90, 11, -6) - player.global_position
			hill.set("_look", Vector2(atan2(way.x, way.z), atan2(way.y - 1.4, Vector2(way.x, way.z).length())))
			hill.set("_up_t", 1.0)
			await _for(float(s.star))
		if s.has("hold"):
			RI.press(StringName(s.hold[0]))
			await _for(float(s.hold[1]))
			RI.release(StringName(s.hold[0]))
		if s.has("eight"):
			# Round one way at one end, round the other at the other, a little ahead of herself all the time.
			var ice: Object = ((ranch.call("valley_places") as Object).get("up") as Dictionary)["ice"]
			var a := 0.0
			for i in int(float(s.eight) * 60.0):
				var mid := Vector2(ice.get("MID")) if ice.get("MID") != null else Vector2(58.5, -128.0)
				var goal := mid + Vector2(sin(a) * 6.0, sin(2.0 * a) * 1.9)
				var at := Vector2(player.global_position.x, player.global_position.z)
				if at.distance_to(goal) < 1.5:
					a += 0.035
				var v: Vector3 = ice.get("vel")
				var wish := ((goal - at) * 2.4 - Vector2(v.x, v.z) * 0.7).limit_length(1.0)
				var cam := root.get_viewport().get_camera_3d()
				var f := Vector2(-cam.global_basis.z.x, -cam.global_basis.z.z).normalized()
				var up := wish.dot(f)
				var right := wish.dot(Vector2(-f.y, f.x))
				Input.action_press(&"move_forward", maxf(up, 0.0))
				Input.action_press(&"move_back", maxf(-up, 0.0))
				Input.action_press(&"move_right", maxf(right, 0.0))
				Input.action_press(&"move_left", maxf(-right, 0.0))
				await _for(0.017)
			for k: StringName in [&"move_forward", &"move_back", &"move_right", &"move_left"]:
				Input.action_release(k)
		if s.has("e"):
			RI.press(&"interact")
			await _for(0.1)
			RI.release(&"interact")
		if s.has("wait"):
			await _for(float(s.wait))


func _stills() -> void:
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.hide()
	var player: Node3D = ranch.get("player")
	var cam := Camera3D.new()
	root.add_child(cam)
	for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(stills)):
		var a: Array = s.from
		var b: Array = s.to
		cam.global_position = Vector3(a[0], _y(a[0], a[2]) + float(a[1]), a[2])
		cam.look_at(Vector3(b[0], _y(b[0], b[2]) + float(b[1]), b[2]))
		cam.fov = float(s.get("fov", 60.0))
		if s.has("you"):
			player.global_position = Vector3(s.you[0], _y(s.you[0], s.you[1]) + 0.1, s.you[1])
		for i in int(s.get("wait", 40)):
			cam.make_current()
			await process_frame
		print("STILL %d %s" % [shots, s.name])
		_save()
