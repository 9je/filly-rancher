extends SceneTree
## What the lens' search costs at a cut, on the real ranch: the gather with and without the sets, and other_place().   GATHER_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node3D = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	for i in 60:
		await process_frame
	var player: Node3D = ranch.get("player")
	var her := StageActor.spawn(ranch, &"pinkiepie", player.global_position + Vector3(0, 0, -3), 180.0)
	for i in 10:
		await process_frame
	var f := her.face_point()
	for n in 6:
		var c: RefCounted = (load("res://systems/clear_shot.gd") as Script).new(self)
		var cam := f + Vector3(0.4, 0.2, 3.0)
		var t := Time.get_ticks_usec()
		c.call("_gather", cam)
		var g := Time.get_ticks_usec() - t
		c.call("other_place", [cam, cam, cam], [f])
		t = Time.get_ticks_usec()
		var way: Dictionary = c.call("other_place", [cam, cam, cam], [f])
		print("GATHER %d us (%d scenery, %d of sets)  OTHER_PLACE after it %d us %s" % [g, (c.get("_set") as Array).size(), (c.get("_rest") as Array).size() if "_rest" in c else -1, Time.get_ticks_usec() - t, way])
	print("GATHER_DONE")
	quit()
