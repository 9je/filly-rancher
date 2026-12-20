extends SceneTree
## WHICH PHYSICS SCRIPT TAKES THE PHASE-CHANGE STALL (playtest 2026-12-20 P1). The handler
## itself is ~1 ms (perf_phase_split.gd); the frame after a boundary costs 0.2-2 s of physics.
## Each round crosses a boundary with one group of physics-processing nodes (grouped by
## script) frozen for the crossing frames, and times the worst frame. Prints PHBIS lines.
const Boot := preload("res://scenes/test/ps_boot.gd")
var ranch: Node
var world: WorldState
var _flip := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	await Boot.frames(self, 90)
	world = ranch.call("get_world_state")
	var groups := {}
	for n in root.find_children("*", "", true, false):
		if n.is_physics_processing() or n.is_processing():
			var k := _key(n)
			if not groups.has(k):
				groups[k] = 0
			groups[k] += 1
	print("PHBIS groups %s" % groups)
	print("PHBIS baseline %.1f ms" % await _cross(""))
	print("PHBIS baseline %.1f ms" % await _cross(""))
	print("PHBIS baseline %.1f ms" % await _cross(""))
	print("PHBIS baseline %.1f ms" % await _cross(""))
	for k in ["pony.gd", "night_lights.gd", "happenings.gd", "sky_dome.gd", "sky_events.gd", "world_tone.gd", "night_carts.gd", "area_ambience.gd", "ranch.gd", "player.gd", "hud.gd", "people.gd", "npc.gd", "pen.gd", "race_runner.gd", "race_track.gd", "forage.gd", "talk_box.gd"]:
		print("PHBIS off %-28s n=%d worst %.1f ms" % [k, groups[k], await _cross(k)])
	print("PHBIS baseline %.1f ms" % await _cross(""))
	FileAccess.open("/home/admin/Documents/filly-rancher/scratchpad/phbis.done", FileAccess.WRITE).store_string("ok")
	quit(0)


func _key(n: Node) -> String:
	return n.get_class() if n.get_script() == null else (n.get_script() as Script).resource_path.get_file()


## Cross the next boundary (DAY->DUSK, DUSK->NIGHT, alternating back to DAY) with group `k`
## frozen; return the worst frame of the 20 after.
func _cross(k: String) -> float:
	var bounds := [660.0, 780.0, 1200.0, 1320.0]
	var b: float = bounds[_flip % 4] + 1200.0 * (1 + _flip / 4)
	_flip += 1
	world.set_elapsed(b - 1.5)
	await Boot.frames(self, 30)
	var frozen: Array = []
	if k != "":
		for n in root.find_children("*", "", true, false):
			if (n.is_physics_processing() or n.is_processing()) and _key(n) == k:
				frozen.append([n, n.is_physics_processing(), n.is_processing()])
				n.set_physics_process(false)
				n.set_process(false)
	var worst := 0.0
	var last := Time.get_ticks_usec()
	for i in 150:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	for f in frozen:
		if is_instance_valid(f[0]):
			f[0].set_physics_process(f[1])
			f[0].set_process(f[2])
	await Boot.frames(self, 20)
	return worst
