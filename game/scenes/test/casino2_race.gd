extends SceneTree
## N47, N59, N50: the form guide's faces, a whole race with its finish card, and the blackjack
## table's dead buttons.  -s res://scenes/test/casino2_race.gd -- --out=<dir>
const Boot := preload("res://scenes/test/laneb_boot.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	print("OWNED ", ranch.call("_owned_named_ids").size(), " crowd short of ", ranch.call("_owned_named_ids"))
	var gs = ranch.get("_game_state")
	gs.casino.add_chips(400)
	ranch.get("_economy").set("bits", 400)
	gs.story.set_flag("palace_open")
	ranch.call("enter_palace", true)
	for i in 30:
		await process_frame
	var bj: CanvasLayer = ranch.get("blackjack_menu")
	bj.call("open")
	for k in 60:
		var r: Dictionary = ranch.call("play_blackjack", 50)
		bj.call("finish_animation")
		if bj.call("hand_live"):
			break
	await Boot.shot(self, out.path_join("bj.png"), 10)
	bj.call("close")
	ranch.get("_economy").set("bits", 900)
	var menu: Node = ranch.get("race_menu")
	for i in 30:
		await process_frame
	print("OPEN ", menu.call("open"), " can ", ranch.call("casino_can_enter"), " alone ", ranch.call("_no_menu_but", menu), " bj ", bj.visible)
	for i in 120:
		await process_frame
	await Boot.shot(self, out.path_join("guide.png"), 5)
	var uid: StringName = menu.call("entry_uid")
	var r: Dictionary = ranch.call("start_race", uid, 50, 2)
	if not bool(r["ok"]):
		print("RACE_FAIL")
		quit(1)
		return
	var result: Dictionary = r["result"]
	var home: float = float(result["times"][int(result["winner"])])
	print("ORDER ", result["order"], " TIMES ", result["times"])
	var track: Node = ranch.get("race_track")
	var n := 0
	for at in [1.0, 2.6, home * 0.35, home * 0.6, home * 0.8, home * 0.93, home + 0.5, home + 1.2, home + 3.2]:
		while bool(track.call("is_running")) and float(track.get("_elapsed")) < at:
			await process_frame
		if not bool(track.call("is_running")):
			for i in 40:
				await process_frame
		await Boot.shot(self, out.path_join("run_%d.png" % n), 0)
		n += 1
		# The stands, close, twice: mid race and at the wire.
		if n == 4 or n == 7:
			var was := root.get_camera_3d()
			var cam := Camera3D.new()
			cam.fov = 50.0
			ranch.add_child(cam)
			cam.global_position = track.call("lane_point", 4, 0.67) + Vector3(0, 2.6, -3.0)
			cam.look_at(track.call("lane_point", 5, 0.67) + Vector3(0, 1.5, 6.0))
			cam.make_current()
			await Boot.shot(self, out.path_join("stands_%d.png" % n), 2)
			cam.queue_free()
			if is_instance_valid(was):
				was.make_current()
	print("CASINO2_RACE_DONE")
	quit(0)
