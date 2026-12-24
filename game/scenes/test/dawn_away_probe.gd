extends SceneTree
## The dawn cart's scene waits while she is in another place (the valley is hidden there).
## Run: godot --headless --path game -s res://scenes/test/dawn_away_probe.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = (load("res://world/ranch.tscn") as PackedScene).instantiate()
	root.add_child(ranch)
	current_scene = ranch
	await create_timer(3.0).timeout
	var bad := 0
	var cine: Object = (load("res://systems/cinematic.gd") as GDScript).call("shared", self)
	for place: String in ["tide_beach", "crystal_caves", "appleloosa", "deep_everfree", "canterlot"]:
		var area: Object = ranch.call(place)
		await create_timer(0.5).timeout
		area.set("inside", true)
		var names: Array[String] = ["Test"]
		ranch.call("_cart_cinematic", Vector3(-60, 0, 0), names)
		await create_timer(1.0).timeout
		var early: bool = cine.get("playing")
		area.set("inside", false)
		await create_timer(0.7).timeout
		var late: bool = cine.get("playing")
		print("DAWN %s away=%s home=%s" % [place, early, late])
		if early or not late:
			bad += 1
		cine.set("_skip", true)
		await create_timer(2.0).timeout
	print("DAWN_DONE bad=%d" % bad)
	quit(bad)
