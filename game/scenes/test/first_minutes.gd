extends SceneTree
## THE FIRST MINUTES, FILMED (2026-12-22): a new game as a player starts it (creator confirmed), the
## Mayor's welcome, then a bot that walks after Tumble from one tour stop to the next and on to the
## first pony. A still a second, and a line for everything that changes.
##   run with --fixed-fps 30   -- --out=<abs> [--secs=200] [--skip]     FIRST <t> <what>    FIRST_DONE
## --skip leaves the welcome out.
const BootIntentScript := preload("res://world/boot_intent.gd")
var out := ""
var secs := 200.0
var skip := false
var ranch: Node
var player: CharacterBody3D
var on := false
var _n := 0
var _t0 := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--secs="):
			secs = float(a.substr(7))
		elif a == "--skip":
			skip = true
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _now() -> float:
	return (Engine.get_process_frames() - _t0) / 30.0


func _frame() -> void:
	await process_frame
	if not on:
		return
	_n += 1
	if _n % 30 == 0:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(640, 360)
		img.save_jpg(out.path_join("%04d.jpg" % (_n / 30)), 0.88)


func _say(what: String) -> void:
	print("FIRST %.1f %s" % [_now(), what])


func _run() -> void:
	root.get_window().size = Vector2i(1280, 720)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	while current_scene == null or current_scene.get("boot_done") == null or not bool(current_scene.get("boot_done")):
		await process_frame
	ranch = current_scene
	for i in 600:
		await process_frame
		var cs: Node = ranch.get("creation_screen")
		if cs != null and bool(cs.call("is_open")):
			cs.call("confirm")
		if Cinematic.is_playing():
			break
	player = ranch.get("player")
	_t0 = Engine.get_process_frames()
	on = true
	_say("welcome playing=%s" % Cinematic.is_playing())
	if skip:
		Cinematic.shared(self).skip()
	var story: Object = ranch.call("get_story")
	var rig: Node3D = ranch.get("_rig")
	var was := ""
	var scene := true
	var stuck := 0.0
	var last := player.global_position
	var dodge := 0.0  # wedged: another way for a second, hopping
	var dodge_yaw := 0.0
	while _now() < secs:
		await _frame()
		if Cinematic.is_playing() != scene:
			scene = Cinematic.is_playing()
			_say("scene %s" % ("on" if scene else "off"))
		if scene:
			Input.action_release(&"move_forward")
			continue
		var o: Dictionary = ranch.call("current_objective")
		var words := String(o.get("words", ""))
		if words != was:
			was = words
			_say("goal '%s'" % words)
		if story.call("has_flag", "tour_pony"):
			_say("first pony")
			break
		var place: Array = ranch.call("_guide_place", StringName(o.get("goal", &"catch")))
		var n := place[0] as Node3D if not place.is_empty() else null
		if n == null:
			if _n % 300 == 0:
				_say("NOWHERE TO GO goal=%s" % str(o))
				for p: Node3D in ranch.get("spawner").call("get_spawned"):
					var reg: RegionData = ranch.call("_regions_registry").region_at(Vector2(p.global_position.x, p.global_position.z))
					print("  WILD %s d=%.0f at=%s canon=%s region=%s open=%s" % [(p.call("get_data") as PonyData).id, p.global_position.distance_to(player.global_position),
						p.global_position.round(), p.get_meta(&"canon_id", ""), reg.id if reg != null else &"-", ranch.call("is_region_open", reg.id) if reg != null else true])
			continue
		var d := n.global_position - player.global_position
		dodge -= 1.0 / 30.0
		var want := atan2(-d.x, -d.z) + (dodge_yaw if dodge > 0.0 else 0.0)
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, want, 0.2)
		Input.action_press(&"move_forward")
		if dodge > 0.0 and _n % 12 == 0:
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		if _n % 15 == 0:
			stuck = stuck + 0.5 if player.global_position.distance_to(last) < 0.6 else 0.0
			last = player.global_position
			if stuck >= 1.0:
				stuck = 0.0
				dodge = 1.5
				dodge_yaw = (1.6 + randf()) * (1.0 if randf() > 0.5 else -1.0)
				_say("stuck at %s" % last)
	Input.action_release(&"move_forward")
	for i in 750:
		await _frame()
	_say("end at %s" % player.global_position)
	print("FIRST_DONE")
	quit()
