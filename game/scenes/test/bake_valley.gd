extends SceneTree
## Makes the valley's bakes (world/valley_bake.gd) from one real start. Run it again after the map's
## models, its height map or the functions named in BAKED_BY change.  VALLEY_BAKE_DONE
##   gpu_run.sh bake <log> -s res://scenes/test/bake_valley.gd   (a real renderer: the headless one
##   has no meshes to read back)
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("VALLEY_BAKE_FAIL needs a renderer")
		quit(1)
		return
	ValleyBake.baking = true
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	ValleyBake.baking = false
	var ok := true
	for part: Array in [["rnl", RnlWorld.bake_mark(), ValleyBake.code(RnlWorld.BAKED_BY)],
			["rim", ValleyFrame.bake_mark(), ValleyBake.code(ValleyFrame.BAKED_BY)]]:
		var good := ValleyBake.open(part[0], part[1], part[2])
		ok = ok and good
		var f := FileAccess.open(ValleyBake.path_of(part[0]), FileAccess.READ)
		print("VALLEY_BAKE %s good=%s %d KB" % [part[0], good, f.get_length() / 1024 if f != null else 0])
	print("VALLEY_BAKE_DONE" if ok else "VALLEY_BAKE_FAIL")
	quit()
