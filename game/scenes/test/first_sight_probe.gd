extends SceneTree
## THE FIRST SIGHT OF THE FACTORY (world/first_sight.gd): a picture of each scene, in the real game.
##   -- --out=<abs> [--who=lyra] [--only=door,hall,press,jars,tea,sit,out] [--fps=4]   FSP_DONE
const PARTS := ["door", "hall", "press", "jars", "tea", "sit"]
var out := ""
var fps := 4.0
var _n := 0
var _clock := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only: Array = PARTS
	var who := "lyra"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(",", false))
		elif a.begins_with("--who="):
			who = a.substr(6)
		elif a.begins_with("--fps="):
			fps = float(a.substr(6))
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	var world: Object = ranch.get("_world")
	var fs: Node3D = ranch.call("first_sight")
	(ranch.get("_game_state").get("story") as Object).call("set_var", "fs_her", who)
	for i in 30:
		await process_frame
	if "door" in only:
		if world.has_method("set_elapsed"):
			world.call("set_elapsed", 5.0 * 1200.0 + 1050.0)
			for i in 200:
				await process_frame
		_to("door")
		fs.set("force", true)
		await _wait(func() -> bool: return int(fs.get("step")) == 1 and not bool(fs.get("_busy")), 40.0)
		var d: Transform3D = fs.call("_door")
		ranch.call("_place_player", ranch.call("_ground_point", d * Vector3(0.5, 0, 6.0)), atan2(d.basis.z.x, d.basis.z.z))
		await _film(1.5)
		player.global_position = ranch.call("_ground_point", d * Vector3(0, 0, 2.4))
		await _film(0.6)
		print("FSP offer '%s'" % fs.call("offer", player.global_position))
		fs.call("use")
		await _film(2.0)
	else:
		fs.call("enter_works")
	var works: Node3D = fs.get("works")
	if "hall" in only:
		_to("hall")
		ranch.call("_place_player", works.call("at", 2.5, 2.85, 9.0), PI)
		await _film(5.0)
	if "press" in only:
		_to("press")
		ranch.call("_place_player", works.call("at", 2.5, 2.85, 25.0), PI)
		await _film(0.5)
		await _wait(func() -> bool: return int(fs.get("step")) == 3 and not bool(fs.get("_busy")), 60.0)
		await _film(1.0)
	else:
		fs.call("_fill_jar")
		fs.set("step", 3)
	if "jars" in only:
		_to("jars")
		ranch.call("_place_player", works.call("at", 9.0, 0.1, 77.8), PI)
		await _film(1.6)
		ranch.call("_place_player", works.call("at", 9.0, 0.1, 78.8), PI)
		await _film(0.5)
		print("FSP offer '%s'" % fs.call("offer", player.global_position))
		fs.call("use")
		await _film(0.6)
	fs.set("step", 4)
	if "tea" in only:
		_to("tea")
		ranch.call("_place_player", works.call("at", 5.3, 8.3, 76.0), 0.0)
		await _film(0.4)
		await _wait(func() -> bool: return int(fs.get("step")) == 5 and not bool(fs.get("_busy")), 60.0)
		await _film(1.5)
	if "sit" in only or "out" in only:
		_to("last")
		var sit := "sit" in only
		ranch.call("_place_player", works.call("at", 0.0, 8.3, 70.0) if sit else works.call("at", 5.3, 8.3, 78.0), 0.0)
		await _film(0.4)
		if sit:
			print("FSP offer '%s'" % fs.call("offer", player.global_position))
			fs.call("use")
		await _wait(func() -> bool: return int(fs.get("step")) == 6 and not bool(fs.get("_busy")), 40.0)
		await _film(1.0)
	var story: Object = ranch.get("_game_state").get("story")
	print("FSP route=%s done=%s at=%s inside=%s" % [story.call("get_var", "reveal_route", ""), story.call("has_flag", "first_sight"), player.global_position, works.get("inside")])
	print("FSP_DONE")
	quit()


var _part := ""
func _to(part: String) -> void:
	_part = part
	_n = 0


func _wait(done: Callable, secs: float) -> void:
	var t := 0.0
	while not bool(done.call()) and t < secs:
		await _tick()
		t += root.get_process_delta_time()
	if t >= secs:
		print("FSP_TIMEOUT ", _part)


func _film(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await _tick()
		t += root.get_process_delta_time()


func _tick() -> void:
	await process_frame
	_clock += root.get_process_delta_time()
	if _clock < 1.0 / fps:
		return
	_clock = 0.0
	var img := preload("res://scenes/test/shot_image.gd").of(root)
	img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
	img.save_jpg(out.path_join("%s_%03d.jpg" % [_part, _n]), 0.85)
	_n += 1
