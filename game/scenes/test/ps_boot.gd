extends RefCounted
## The PS evidence probes' shared start (ps_spike_shot, ps_toast_shot, ps_bounce_shot,
## ps_hay_shot): a new game booted as the player boots it, the creator confirmed, the welcome
## letter closed by its own button, the tree unpaused, xvfb's mouse pushed to a corner; and
## Marigold's welcome talked through line by line when asked.
const BootIntentScript := preload("res://world/boot_intent.gd")


## `n` frames, and never less than `n` frames at 30 a second: a floor for settling (fades,
## eases) on a GPU that draws hundreds a second. Strips through a cinematic are spaced in
## seconds instead (p8_checks.gd); at six a second (the software renderer's pace) this floor
## made a world probe slower on the GPU than it had been without it.
const AUTHORED_FPS := 30.0


static func frames(tree: SceneTree, n: int) -> void:
	var until := Time.get_ticks_msec() + int(float(n) / AUTHORED_FPS * 1000.0)
	for i in n:
		await tree.process_frame
	while Time.get_ticks_msec() < until:
		await tree.process_frame


static func shot(tree: SceneTree, out: String, name: String) -> void:
	await preload("res://scenes/test/shot_image.gd").drawn()
	tree.root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("SHOT ", name)


static func mouse_to_corner() -> void:
	var m := InputEventMouseMotion.new()
	m.position = Vector2(4, 4)
	m.global_position = Vector2(4, 4)
	Input.parse_input_event(m)
	Input.warp_mouse(Vector2(4, 4))


## FILLY_OPEN=rainbow_run,cloudsdale: the calendar opens one story a day, in order (systems/story_calendar.gd); a probe that
## jumps to a day says whose turn it is, or nopony comes ("no hello", 2026-12-25).
## FILLY_FILM=1: whatever probe it is films itself for scratchpad/look.sh (frames.gd reads its --frames and --every).
## FILLY_CLIPS=1: whatever probe it is notes each clip cut off before its end (clip_watch.gd).
## FILLY_FAR=1: names what the draw budget used to hide by mistake (far_watch.gd).
## FILLY_LIVE=1: with no screen the valley keeps its own clock and answers the keys all the same (ranch.gd _interactive).
## FILLY_MAYOR=kept|all: whatever probe it is, you sat down to tea four days before its first morning, every job of the
## Mayor's is done and the town has its straight road. kept: two sent. all: every pony there is, and Spike is next (his own story waits).
static func boot(tree: SceneTree) -> Node:
	if OS.get_environment("FILLY_FILM") != "":
		(load("res://scenes/test/frames.gd") as Script).call("on", tree)
	if OS.get_environment("FILLY_CLIPS") != "":
		(load("res://scenes/test/clip_watch.gd") as Script).call("on", tree)
	if OS.get_environment("FILLY_FAR") != "":
		(load("res://scenes/test/far_watch.gd") as Script).call("on", tree)
	var ranch := await _boot(tree)
	var ids := OS.get_environment("FILLY_OPEN")
	if ranch != null and ids != "":
		var story: Object = ranch.call("get_story")
		for id in ids.split(",", false):
			story.call("set_var", preload("res://systems/story_calendar.gd").key(StringName(id)), 0)
	if ranch != null and OS.get_environment("FILLY_LIVE") != "":
		ranch.set("_interactive", true)
	if ranch != null and OS.get_environment("FILLY_MAYOR") != "":
		mayors(ranch, OS.get_environment("FILLY_MAYOR") == "all")
	return ranch


static func mayors(ranch: Node, all: bool) -> void:
	var story: Object = ranch.call("get_story")
	for f: String in ["first_sight", "gold_seen", "pump_primed", "pump_tumble", "imp_seen", "imp_ball", "imp_press", "imp_saw", "imp_water", "imp_carpet", "imp_stack", "road_done"]:
		story.call("set_flag", f)
	var ids := ["carrottop", "lyra"]
	if all:
		ids = Array(DirAccess.get_files_at("res://data/ponies")).filter(func(f: String) -> bool: return f.ends_with(".tres")).map(func(f: String) -> String: return f.get_basename())
	for id: String in ids:
		story.call("set_flag", "cine_" + id)
	var vars := {"reveal_route": "steward", "fs_her": "lyra", "imp_from": 7, "imp_day": 9, "road_day": 9, "road_walk": 9, "gray_sent": ids.size() + (7 if all else 3), "pump_sent": 99,
		"pump_day": 5, "tumble_off": 99, ranch.get("DELIVERED_IDS_VAR"): ids}
	for k: String in vars:
		story.call("set_var", k, vars[k])
	# (Those sent go the moment they are: nopony waves at you who is up there.)
	ranch.get("spawner").call("strike_gone")
	# Who pays you, and what.
	var purse: Object = ranch.get("_economy")
	var had := [int(purse.get("bits"))]
	purse.connect("bits_changed", func(n: int) -> void:
		print("PURSE %+d by %s" % [n - had[0], get_stack().slice(1, 8).map(func(f: Dictionary) -> String: return String(f.source).get_file())])
		had[0] = n)
	print("MAYOR'S SIDE, %d sent" % ids.size())


## What keeps a story from beginning here and now, in one line.
static func why(ranch: Node) -> String:
	var hap: Object = ranch.get("happenings")
	var you := ranch.get("player") as CharacterBody3D
	var against := []
	for i in you.get_slide_collision_count():
		var c := you.get_slide_collision(i)
		if c.get_normal().y < 0.5 and c.get_collider() != null:
			against.append("%s at %s" % [(c.get_collider() as Node).get_path(), c.get_position()])
	return "WHY against %s free %s for a story %s room %s (%.1f) nothing on %s mid %s game %s talking %s film %s out %s you %s" % [against, ranch.call("scene_free"), ranch.call("_free_for_the_end"),
		ranch.call("room_since"), ranch.get("_room"), ranch.call("_nothing_on"), ranch.call("mid_story"), ranch.call("at_a_game"),
		(ranch.get("people") as Object).call("is_talking"), Cinematic.is_playing(), hap != null and bool(hap.call("out_and_free")), (ranch.get("player") as Node3D).global_position]


static func _boot(tree: SceneTree) -> Node:
	tree.root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	# --as-seen without a screen (systems/reader.gd no_picture): the tour of the shaders reads every prop and keeps it, and
	# it waits for pictures nobody draws.
	var drawn := func() -> void: RenderingServer.frame_post_draw.emit()
	var unseen: bool = DisplayServer.get_name() == "headless" and not preload("res://systems/reader.gd").no_picture
	if unseen:
		tree.process_frame.connect(drawn)
	tree.change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 900:
		await tree.process_frame
		ranch = tree.current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	# A player gets to the creator when loading is over, and so does a probe: confirmed before that, half the ranch was
	# not there yet, and the tour of the shaders put the creator's pause back for good (2026-12-27).
	for i in 7200:
		if ranch == null or ranch.get("boot_done") != false:
			break
		await tree.process_frame
	if unseen:
		tree.process_frame.disconnect(drawn)
	await frames(tree, 120)
	mouse_to_corner()
	# A probe looks at the world, not at the new game's valley flyover (idea F1), which would
	# take the camera and freeze her.
	var story: Object = ranch.call("get_story")
	if story != null:
		story.call("set_flag", "arrival_flyover")
		# Nor the Mayor's welcome and tour, nor Derpy's scene after it.
		for f: String in ["intro_mayor", "tour_done", "cine_derpyhooves"]:
			story.call("set_flag", f)
	var cs: Node = ranch.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	for i in 90:
		await tree.process_frame
		var lp: Node = ranch.get("letter_panel")
		if lp != null and lp.get("visible") and lp.has_method("close_button_node"):
			(lp.call("close_button_node") as Button).pressed.emit()
			print("LETTER closed by its button")
			break
	tree.paused = false
	mouse_to_corner()
	preload("res://scenes/test/frame_book.gd").begin(tree)
	return ranch


static func talk_through(tree: SceneTree, ranch: Node) -> void:
	var people: Node = ranch.get("people")
	for i in 400:
		if bool(people.call("is_talking")):
			print("TALK opened after %.1f s" % (i * 0.1))
			break
		await frames(tree, 6)
	var talks := 0
	var idle := 0.0
	while idle < 6.0 and talks < 6:
		if bool(people.call("is_talking")):
			talks += 1
			idle = 0.0
			var runner: Object = people.get("runner")
			var lines := 0
			while bool(people.call("is_talking")) and lines < 60:
				var cur: Dictionary = runner.call("current")
				print("TALK ", cur.get("who", ""), ": ", String(cur.get("text", "")).left(120))
				await frames(tree, 20)
				if bool(runner.call("has_choices")):
					people.call("_on_chose", 0)
				else:
					people.call("_on_advanced")
				lines += 1
			await frames(tree, 10)
		else:
			await frames(tree, 6)
			idle += 0.1
	print("TALKS ", talks, " has_scoop ", ranch.call("get_story").call("has_flag", "has_scoop"))
