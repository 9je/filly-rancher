extends SceneTree
## WHAT A SKIPPED FILM LEAVES BEHIND: the train home, skipped as the hill is still coming, and the walk out of the works, skipped
## as it begins. Is it light, and are you where you should be, twelve seconds later?
##   run it with --fixed-fps 60.   SLP_DONE bad=<n>
const Mayor := preload("res://encounters/scenes/mayor_intro.gd")
var bad := 0
var ranch: Node
var player: CharacterBody3D


func _initialize() -> void:
	_run.call_deferred()


func _ok(yes: bool, what: String) -> void:
	bad += int(not yes)
	print("SLP %s %s" % ["ok  " if yes else "BAD ", what])


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await process_frame


func _skip() -> void:
	Cinematic.shared(self).skip()


## Till the film of `who` (the script that plays it) is on. Any other is skipped: a film waits for the one before it.
func _till_on(who: String) -> void:
	for i in 60 * 120:
		if Cinematic.is_playing():
			var by := String(Cinematic.shared(self).get("now_from"))
			if by.begins_with(who):
				return
			print("SLP      (first: %s)" % by)
			_skip()
			await _wait(0.5)
		await process_frame


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	_skip()
	player = ranch.get("player")
	Cinematic.shared(self).set("name_callers", true)
	await _wait(1.0)
	await _train()
	await _works()
	print("SLP_DONE bad=%d" % bad)
	quit(bad)


func _train() -> void:
	var town: Node3D = ranch.call("appleloosa")
	var tale: Node3D = town.get("story")
	town.set("force_open", true)
	town.call("tick", 0, 3)
	town.call("show_for_probe")
	await _wait(1.0)
	for f: String in ["apple_ticket", "apple_met", "apple_duel", "apple_tags", "apple_done"]:
		tale.call("set_flag", f)
	town.call("_ride_home")
	await _till_on("appleloosa")
	# (Four seconds of the platform, nine on the line; the dark of the hill comes at its end.)
	await _wait(8.0)
	_ok(Cinematic.is_playing() and bool(town.get("_on_line")), "the train is on the line, and its film is on")
	_skip()
	await _wait(12.0)
	var rig: Object = ranch.get("sky_rig")
	_ok(float(rig.get("_dark")) < 0.01, "home, and it is light: dark=%.2f" % float(rig.get("_dark")))
	_ok(not bool(town.get("inside")), "and out of the town")


func _works() -> void:
	var fs: Node3D = ranch.call("first_sight")
	fs.call("enter_works")
	await _wait(1.0)
	var m: Node = Mayor.make_mayor(fs, fs.call("_w", 4.9, 8.2, 72.4), null)
	m.set_physics_process(false)
	fs.set("mayor", m)
	fs.set("step", 5)
	fs.call("_walk_out")
	await _till_on("first_sight")
	await _wait(0.5)
	_ok(Cinematic.is_playing(), "you walk out of the works, and its film is on")
	_skip()
	await _wait(12.0)
	var d: Transform3D = fs.call("_door")
	var far := player.global_position.distance_to(d.origin)
	_ok(far < 8.0, "you stand before the door: %.1f m from it" % far)
