extends SceneTree
## THE PLACES BETWEEN THE PLACES (world/valley_places.gd), looked at and used.
##   look.sh valley_x valley_probe VALLEY_DONE 12 --stills=stills.json [--hour=day|dusk|night]
##       one picture a line of the file: {"name", "from": [x, up from the ground, z], "to": [x, up, z], "fov"}
##   ... --do=steps.json   played with real keys, a picture every --every frames. A step: {"at": [x, z]} put there, {"face": [x, z]},
##       {"go": secs} forward, {"to": [x, z]} all the way there, {"hold": [action, secs]}, {"e": 1}, {"wait": secs}, {"up": deg} the lens, {"say": "a note in the log"},
##       {"send": id} she is sent, {"hour": "night"}, {"dash": 1} the gallop on or off
const Boot := preload("res://scenes/test/ps_boot.gd")
const Shot := preload("res://scenes/test/shot_image.gd")
const RI := preload("res://test_input/real_input.gd")
var out := ""
var stills := ""
var steps := ""
var every := 12
var _n := 0
var phase := 1
var shots := 0
var ranch: Node3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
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
			print("STEP %d %s  at %s  offer '%s'" % [shots, s.say, player.global_position.snappedf(0.1), (ranch.call("valley_places") as Object).call("offer", player.global_position)])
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
		if s.has("hold"):
			RI.press(StringName(s.hold[0]))
			await _for(float(s.hold[1]))
			RI.release(StringName(s.hold[0]))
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
