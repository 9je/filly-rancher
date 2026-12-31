extends SceneTree
## A SAVE MADE IN THE MIDDLE OF THE SMOKY DAY, loaded: does the smoke lie there at once (world/dragonshy.gd)?   SMOKE_LOAD_DONE
var ranch: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.get("_world").call("set_elapsed", 16 * 1200.0 + 420.0)
	for i in 900:
		await process_frame
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
	print("SMOKE before the save: ", _there())
	ranch.call("save_game")
	reload_current_scene()
	for i in 10:
		await physics_frame
	ranch = null
	while ranch == null or not bool(ranch.get("boot_done")):
		await process_frame
		ranch = current_scene
	print("SMOKE day %s phase %s" % [ranch.get("_world").call("cycle_index"), ranch.get("_world").call("phase")])
	var least := 2.0
	for i in 360:
		await process_frame
		var k := _there()
		if k >= 0.0:
			least = minf(least, k)
		if i % 60 == 0:
			print("SMOKE %d frames after: %.2f" % [i, k])
	print("%s least of it seen after loading: %.2f" % ["SMOKE" if least == 1.0 else "BAD", least])
	print("SMOKE_LOAD_DONE")
	quit(0)


## How much of it lies there; -1 is none.
func _there() -> float:
	var d: Node3D = ranch.get("_dragonshy")
	var lid: Variant = d.get("_lid") if d != null else null
	return float(lid.there) if is_instance_valid(lid) else -1.0
