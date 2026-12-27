extends SceneTree
## Plan 2026-12-08 C4 evidence: the Cloud Drop board idle, coins mid fall, a 25x edge win, the
## lobby with its new tile, and the cabinet in the hall.
##   -s res://scenes/test/cloud_drop_shot.gd -- --out=<dir> [--only=idle,mid,edge,lobby,hall]
const Boot := preload("res://scenes/test/laneb_boot.gd")
const MenuScript := preload("res://ui/cloud_drop_menu.gd")
var out := ""
var only: PackedStringArray = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _want(n: String) -> bool:
	return only.is_empty() or n in only


func _run() -> void:
	var ranch: Node = await Boot.boot(self, Boot.FIXTURE, Vector2i(1600, 900))
	var gs: Node = ranch.get("_game_state")
	gs.story.set_flag("palace_open")
	(ranch.call("get_economy") as Economy).bits = 4200
	ranch.call("ensure_palace_interior")
	for m: String in ["morning_card", "letter_panel", "show_menu", "depot_menu"]:
		if ranch.get(m) != null and bool((ranch.get(m) as Node).call("is_open")):
			(ranch.get(m) as Node).call("close")
	Cinematic.shared(self).skip()
	print("CD_IN ", ranch.call("enter_palace", true), " ", ranch.call("blocking_menu"))
	await process_frame
	var interior: Node3D = ranch.get("palace_interior")
	var menu: CanvasLayer = ranch.get("cloud_drop_menu")
	if _want("idle") or _want("mid") or _want("edge"):
		Boot.stand(ranch, interior.call("station_point", &"cloud_drop"),
			interior.to_global(Vector3(12.0, 1.5, 0.0)))
		await process_frame
		ranch.call("_open_palace_station", "cloud_drop")
		print("CD_OPEN ", menu.call("is_open"))
		if _want("idle"):
			await Boot.shot(self, out.path_join("cd_idle.png"), 40)
		if _want("mid"):
			# Three coins at different heights, the rules drawing each fall.
			menu.set_process(false)
			for i in 3:
				var d: Dictionary = ranch.call("play_cloud_drop", 50)
				print("CD_DROP ", d)
				menu.call("advance", 0.55)
			menu.call("advance", 0.35)
			menu.call("redraw")
			await Boot.shot(self, out.path_join("cd_mid.png"), 4)
			menu.call("advance", 3.0)
			menu.call("advance", 2.0)
			menu.set_process(true)
		if _want("edge"):
			# A drawn fall to the left edge, shown the way the ranch shows one.
			menu.set_process(false)
			menu.call("show_drop", 900, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], 0, 50)
			menu.call("advance", MenuScript.total_seconds() + 0.02)
			menu.call("show_paid", 900, 1250)
			menu.call("advance", 0.35)
			menu.call("redraw")
			await Boot.shot(self, out.path_join("cd_edge.png"), 4)
			menu.call("advance", 3.0)
			menu.set_process(true)
		menu.call("close")
		await process_frame
	if _want("lobby"):
		var lobby: CanvasLayer = ranch.get("casino_menu")
		lobby.call("open")
		lobby.set("_selected", 5)
		await Boot.shot(self, out.path_join("cd_lobby.png"), 30)
		lobby.call("set_tab", 1)
		await Boot.shot(self, out.path_join("cd_rules.png"), 20)
		lobby.call("close")
		await process_frame
	if _want("hall"):
		var cam := Camera3D.new()
		cam.fov = 50.0
		ranch.add_child(cam)
		Boot.stand(ranch, interior.to_global(Vector3(9.0, 0.05, 1.9)),
			interior.to_global(Vector3(11.2, 1.0, 0.0)))
		cam.global_position = interior.to_global(Vector3(6.2, 2.5, -1.6))
		cam.look_at(interior.to_global(Vector3(11.2, 1.9, 0.2)))
		for i in 5:
			cam.make_current()
			await process_frame
		await Boot.shot(self, out.path_join("cd_hall.png"), 30)
		cam.global_position = interior.to_global(Vector3(-2.0, 3.6, -5.0))
		cam.look_at(interior.to_global(Vector3(11.0, 1.8, 0.8)))
		await Boot.shot(self, out.path_join("cd_hall_wide.png"), 20)
	print("CDS_DONE")
	print("SHOT_OK")
	quit()
