extends Node
## THE RELEASE GATE'S PLAYER (tools/release_gate.sh): an autoload put into the SHIPPED build by an override.cfg.
## The way a player goes: new game, race, a color dragged, markings, confirm, the whole welcome, then after Tumble.
var ranch: Node
var t0 := Time.get_ticks_msec()
func say(s: String) -> void:
	print("GATE %.1f %s" % [(Time.get_ticks_msec() - t0) / 1000.0, s])
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="): return a.split("=")[1]
	return d
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	say("ready")
	run.call_deferred()
func wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout
func run() -> void:
	seed(int(arg("seed", "1")))
	await wait(4.0)
	var bi: Object = load("res://world/boot_intent.gd")
	bi.set("driven", true)
	bi.call("request_new_game")
	get_tree().change_scene_to_file("res://world/ranch.tscn")
	while get_tree().current_scene == null or get_tree().current_scene.get("boot_done") == null or not bool(get_tree().current_scene.get("boot_done")):
		await get_tree().process_frame
	ranch = get_tree().current_scene
	say("booted")
	var cs: Node = ranch.get("creation_screen")
	for i in 600:
		await get_tree().process_frame
		if cs != null and bool(cs.call("is_open")): break
	say("creation open=%s" % cs.call("is_open"))
	var race := int(arg("race", "1"))
	for m in ["set_race"]:
		if cs.has_method(m): cs.call(m, race)
	await wait(0.5)
	for i in int(arg("drags", "25")):
		cs.call("set_custom_colour", &"coat", Color.from_hsv(randf(), randf(), randf_range(0.3, 1.0)))
		await get_tree().process_frame
	say("dragged")
	# THE COLOR LEAK (2026-12-24): each shade settled on kept its own set of cards, 1.6 MB a time.
	var mem0 := 0.0
	for i in 24:
		cs.call("set_custom_colour", &"coat", Color.from_hsv(i / 24.0, 0.6, 0.8))
		await wait(0.45)
		if i == 4:
			mem0 = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
	var grew := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0 - mem0
	say("COLORS grew video memory by %.1f MB: %s" % [grew, "ok" if grew < 12.0 else "LEAKING"])
	for st in [1, 2, 3]:
		cs.call("set_step", st)
		await wait(0.5)
	for k in int(arg("marks", "12")):
		var m := randi() % 5
		say("marking %d" % m)
		cs.call("set_marking", m)
		if cs.has_method("react"): cs.call("react")
		await wait(randf_range(0.05, 0.5))
	cs.call("confirm")
	say("confirmed")
	for i in 900:
		await get_tree().process_frame
		if Cinematic.is_playing(): break
	say("scene on=%s, stories %d interactive=%s" % [Cinematic.is_playing(), (ranch.get("_kept_stories") as Array).size(), ranch.get("_interactive")])
	var names0 := {}
	for c in ranch.get_children(): names0[c.get_instance_id()] = true
	if arg("skip", "0") == "1":
		await wait(randf_range(1.0, 14.0))
		Cinematic.shared(get_tree()).skip()
		say("skipped")
	var was := -1
	while Cinematic.is_playing():
		await get_tree().process_frame
		var kids := ranch.get_child_count()
		if kids != was:
			was = kids
			say("  children %d stories %d turns %d" % [kids, (ranch.get("_kept_stories") as Array).size(), (ranch.get("_turns") as Array).size()])
	say("scene off")
	for c in ranch.get_children():
		if c.is_queued_for_deletion(): say("  being deleted: %s %s" % [c.name, c.get_script().resource_path if c.get_script() != null else c.get_class()])
	await wait(0.5)
	for p in ranch.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v: Variant = ranch.get(p.name)
			if typeof(v) == TYPE_OBJECT and v != null and not is_instance_valid(v): say("  DEAD member %s" % p.name)
			elif typeof(v) == TYPE_OBJECT and str(v).contains("reed"): say("  DEAD member %s" % p.name)
	var dead := 0
	for k: Variant in ranch.get("_kept_stories"):
		if not is_instance_valid(k): dead += 1
	say("STORIES %d of them DELETED but still in use: %d" % [(ranch.get("_kept_stories") as Array).size(), dead])
	var player: Node3D = ranch.get("player")
	var until := Time.get_ticks_msec() + int(float(arg("secs", "60")) * 1000)
	var n := 0
	var rig: Node3D = ranch.get("_rig")
	while Time.get_ticks_msec() < until:
		n += 1
		if n % 60 == 0: rig.global_rotation.y += randf_range(-1.2, 1.2)
		if n % 300 == 0: say("walk %s vram=%.0f" % [player.global_position.round(), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		Input.action_press(&"move_forward")
		if n % 45 == 0: Input.action_press(&"jump")
		elif n % 45 == 5: Input.action_release(&"jump")
		if n % 200 == 0: Input.action_press(&"interact")
		elif n % 200 == 3: Input.action_release(&"interact")
		await get_tree().process_frame
	say("GATE_OK")
	get_tree().quit()
