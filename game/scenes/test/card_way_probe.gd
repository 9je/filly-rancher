extends SceneTree
## CAN SHE WALK TO WHAT THE CARD NAMES (systems/watch/rule_stuck.gd)? Every place the valley has a story at, from her barn, the plaza and the far
## field, by the ponies' own mesh, gates open.    CARDWAY <place> from <where>: ends <m> short
##   tools/slot.sh tools/bin/godot-4.7.2 --headless --audio-driver Dummy --fixed-fps 30 --path game -s res://scenes/test/card_way_probe.gd -- --people [--at=125.6,-4.4]
const Nav := preload("res://world/pony_nav.gd")
const Cal := preload("res://systems/story_calendar.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as GDScript).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as GDScript).call("boot", self)
	current_scene = ranch
	Cinematic.shared(self).skip()
	for fence: Node in ranch.call("get_region_fences"):
		fence.call("set_open", true)
	for i in 1200:
		await process_frame
		if i > 300 and Nav.is_ready():
			break
	var goals := {}
	for s: Dictionary in Cal.ORDER:
		var at: Vector3 = ranch.call("_valley_place", s.id, 0)
		if at != Vector3.INF:
			goals[String(s.id)] = at
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			for one in a.substr(5).split(";"):
				goals[one] = Vector3(float(one.get_slice(",", 0)), 0.9, float(one.get_slice(",", 1)))
	var starts := {"barn": Vector3(-76, 0, 10), "plaza": Vector3(-5, 0, -6), "west": Vector3(-111, 0, -13), "ridge": Vector3(-73, 0, -7), "east": Vector3(110, 0, -4)}
	for g: String in goals:
		for from: String in starts:
			var a: Vector3 = ranch.call("_ground_point", starts[from])
			var way: PackedVector3Array = Nav.route(a, goals[g])
			var end := way[-1] if not way.is_empty() else a
			var short := Vector2(end.x - goals[g].x, end.z - goals[g].z).length()
			print("CARDWAY %s%s from %s: ends %.1f short at %s, %d points" % ["" if short < 5.0 else "BAD ", g, from, short, end, way.size()])
	print("CARDWAY_DONE")
	quit()
