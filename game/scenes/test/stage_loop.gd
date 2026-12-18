extends "res://scenes/test/cinema_clip.gd"
## THE REPLAY STAGE: boot the game once, then play any staged scene on request, as many
## times as wanted, re-reading the scene scripts from disk before each take. A take that
## used to cost a full boot (~8-10 min) costs the scene's own length plus frame saving.
##   gpu_stage.sh starts it; tools/stage_take.sh asks for a take:
##   writes <stage>/req.txt = "scene=<name> out=<dir> [bank=x,z water=x,z]", waits for
##   <out>/done.txt. Frames are <out>/f<process frame>.png (1280x720), the shot log is
##   <out>/run.out (CIN_SHOT/CIN_END lines plus the scene's own prints are NOT captured;
##   scenes that report should also print to <out>/notes.txt via StageNotes, later).
## Run with --fixed-fps 30 so every frame steps 1/30 s whether or not it is saved.

const RELOAD := ["res://encounters/stage_actor.gd", "res://encounters/flying_letters.gd",
	"res://encounters/scene_sound.gd", "res://encounters/scenes/derpy_opening.gd",
	"res://encounters/scenes/maud_boulder.gd", "res://encounters/staging.gd",
	"res://encounters/scenes/fluttershy_hi.gd", "res://encounters/splat_pose.gd",
	"res://encounters/rainbow_trail.gd", "res://encounters/scenes/rainbow_hi.gd", "res://encounters/scenes/_splat_probe.gd", "res://encounters/wing_open.gd"]
var stage_dir := "/home/admin/Documents/filly-rancher/scratchpad/stage"


func _initialize() -> void:
	super._initialize()
	scene = "stage"
	# A worktree's own stage (its own req/ready files): --stage=<dir>.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stage="):
			stage_dir = a.substr(8)


func _flicker_test(_r: Node, _p: Node3D) -> void:
	pass


## cinema_clip's _run boots the game, then calls into match scene; "stage" matches nothing,
## so it would quit. The loop takes over from the boot instead.
func _run() -> void:
	await _boot()
	DirAccess.make_dir_recursive_absolute(stage_dir)
	print("STAGE_READY")
	FileAccess.open(stage_dir.path_join("ready.txt"), FileAccess.WRITE).store_string("ready")
	Engine.max_fps = 4
	# The world holds still between takes (an idle world ran the game's own Derpy arrival
	# event into a Maud take).
	paused = true
	while true:
		await process_frame
		var req := stage_dir.path_join("req.txt")
		if not FileAccess.file_exists(req):
			continue
		var txt := FileAccess.get_file_as_string(req).strip_edges()
		DirAccess.remove_absolute(req)
		if txt == "quit":
			quit(0)
			return
		await _take(txt)


## A first meeting (encounters/scenes/) or a later visit (encounters/visits/), by name.
func _scene_path(sname: String) -> String:
	var v := "res://encounters/visits/%s.gd" % sname
	return v if FileAccess.file_exists(v) else "res://encounters/scenes/%s.gd" % sname


func _take(txt: String) -> void:
	var args := {}
	for part in txt.split(" ", false):
		var kv := part.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var o := String(args.get("out", stage_dir.path_join("take")))
	DirAccess.make_dir_recursive_absolute(o)
	# The fixed list, plus the scene asked for and every encounters/*.gd helper, so a new
	# scene never needs a stage edit (t2 replayed a stale Trixie: hers wasn't on the list).
	var paths: Array = RELOAD.duplicate()
	var asked := _scene_path(String(args.get("scene", "derpy_opening")))
	if FileAccess.file_exists(asked) and not paths.has(asked):
		paths.append(asked)
	for f in DirAccess.get_files_at("res://encounters"):
		if f.ends_with(".gd") and not paths.has("res://encounters/" + f):
			paths.append("res://encounters/" + f)
	for f in DirAccess.get_files_at("res://encounters/visits"):
		if f.ends_with(".gd") and not paths.has("res://encounters/visits/" + f):
			paths.append("res://encounters/visits/" + f)
	for p in paths:
		var sc := load(p) as GDScript
		sc.source_code = FileAccess.get_file_as_string(ProjectSettings.globalize_path(p))
		var err := sc.reload(true)
		if err != OK:
			print("STAGE_RELOAD_FAIL %s %d" % [p, err])
	Engine.max_fps = 0
	paused = false
	Cinematic.log_shots = true
	Cinematic.shot_log.clear()
	var home := player.global_transform
	var vp := root.get_viewport()
	var saving := {"on": true}
	# every=N saves one frame in N (review takes; finals save all).
	var every := maxi(1, int(args.get("every", "1")))
	# THE FACE GATE: every frame a pony's face is near the frame but cut by its edge (the
	# r3 review's "crash with her head off the top") is counted per shot and reported.
	var crops := {}
	var grab := func() -> void:
		if saving["on"] and Engine.get_process_frames() % every == 0:
			vp.get_texture().get_image().save_png(o.path_join("f%08d.png" % Engine.get_process_frames()))
		var cam := vp.get_camera_3d()
		if cam == null or Cinematic.shot_log.is_empty():
			return
		var size := Vector2(vp.get_visible_rect().size)
		for host: Node in [ranch]:
			for a in host.get_children():
				if not (a is StageActor) or not (a as Node3D).visible:
					continue
				var fp: Vector3 = (a as StageActor).face_point()
				if cam.is_position_behind(fp):
					continue
				var sp := cam.unproject_position(fp) / size
				# Bars take the top and bottom 11 %: a face centre inside 6 % of the picture's
				# edge, or just past it, is a cropped face.
				# Counts when her face is near the edge, or her body is in the picture while her
				# face is off it (r3: the crash with her head off the top).
				var bp := (a as Node3D).global_position + Vector3(0, 0.45, 0)
				var bs := Vector2(-1, -1) if cam.is_position_behind(bp) else cam.unproject_position(bp) / size
				var body_in := bs.x > 0.05 and bs.x < 0.95 and bs.y > 0.15 and bs.y < 0.85
				var near_out := body_in or (sp.x > -0.08 and sp.x < 1.08 and sp.y > 0.03 and sp.y < 0.97)
				var cut := sp.y < 0.17 or sp.y > 0.83 or sp.x < 0.04 or sp.x > 0.96
				if near_out and cut and cam.global_position.distance_to(fp) < 6.0:
					var key := "%s %s" % [Cinematic.shot_log[-1].split(" ")[1], a.name]
					crops[key] = int(crops.get(key, 0)) + 1
	process_frame.connect(grab)
	# What the scene leaves in the world (letters, rocks) goes once the take is done, so the
	# next take starts clean (s_derpy1's letters were lying there at d2's start).
	var world := ranch.get("_world") as Node
	var before := {}
	for host: Node in [ranch, world]:
		if host != null:
			for c in host.get_children():
				before[c.get_instance_id()] = true
	var t0 := Time.get_ticks_msec()
	var sname := String(args.get("scene", "derpy_opening"))
	match sname:
		"derpy_opening":
			await (load("res://encounters/scenes/derpy_opening.gd") as GDScript).call("run", ranch, player)
		"maud_boulder":
			var b := String(args.get("bank", "50.5,-17.5")).split(",")
			var w := String(args.get("water", "54,-12")).split(",")
			await (load("res://encounters/scenes/maud_boulder.gd") as GDScript).call("run", ranch, player,
				Vector3(float(b[0]), 0, float(b[1])), Vector3(float(w[0]), 0, float(w[1])))
		# Any block-built scene: encounters/scenes/<name>.gd, run(ranch, player, spot, you_dir).
		_:
			var sp := String(args.get("spot", "49.0,-20.0")).split(",")
			var yd := String(args.get("you", "-0.54,-0.84")).split(",")
			await (load(_scene_path(sname)) as GDScript).call("run", ranch, player,
				Vector3(float(sp[0]), 0, float(sp[1])), Vector3(float(yd[0]), 0, float(yd[1])))
	process_frame.disconnect(grab)
	for k in crops:
		print("FACE_CROP shot %s: %d frames" % [k, crops[k]])
	if crops.is_empty():
		print("FACE_OK")
	await process_frame
	for host: Node in [ranch, world]:
		if host != null:
			for c in host.get_children():
				if not before.has(c.get_instance_id()) and c is Node3D and c.name != &"CinematicCamera":
					print("STAGE_CLEAN ", c.name)
					c.queue_free()
	player.global_transform = home
	paused = true
	# Only the requested scene's shots: from the last "CIN_SHOT 0" on.
	var first := 0
	for i in Cinematic.shot_log.size():
		if Cinematic.shot_log[i].begins_with("CIN_SHOT 0 "):
			first = i
	var log := FileAccess.open(o.path_join("run.out"), FileAccess.WRITE)
	for l in Cinematic.shot_log.slice(first):
		log.store_line(l)
	log.close()
	print("STAGE_TAKE %s %.1fs" % [sname, (Time.get_ticks_msec() - t0) / 1000.0])
	FileAccess.open(o.path_join("done.txt"), FileAccess.WRITE).store_string("done")
	Engine.max_fps = 4
