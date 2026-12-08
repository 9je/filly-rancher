extends SceneTree
## Playtest 2026-12-07 crashes (GTX 1660, 6 GB): does memory climb as ponies come and go?
## Catches a pony with the real beam, puts her in a pen, takes her back out, again and again,
## and prints video memory, process memory and the pony LOD cache after every round. On the GPU
## (not headless), where PonyLod runs.
##   -s res://scenes/test/mem_soak.gd -- --rounds=40 --save=<slot json>
const Boot := preload("res://scenes/test/laneb_boot.gd")
const PonyScript := preload("res://actors/pony/pony.gd")
const PonyLodScript := preload("res://actors/pony/pony_lod.gd")
var rounds := 40
var fixture := Boot.FIXTURE


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rounds="):
			rounds = int(a.substr(9))
		elif a.begins_with("--save="):
			fixture = a.substr(7)
	_run.call_deferred()


func _mb(info: int) -> float:
	return RenderingServer.get_rendering_info(info) / 1048576.0


func _report(tag: String) -> void:
	print("MEM %s vram=%.0f tex=%.0f buf=%.0f static=%.0f objects=%d resources=%d nodes=%d lod_cache=%d lod_pending=%d" % [
		tag, _mb(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
		_mb(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		_mb(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED),
		OS.get_static_memory_usage() / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		PonyLodScript._cache.size(), PonyLodScript._pending.size()])


func _catch(ranch: Node, id: String, base: Vector3) -> bool:
	var terrain: Node = ranch.get("terrain")
	var at := Vector3(base.x, float(terrain.call("height_at", base.x, base.z)), base.z)
	var pony: Node3D = ranch.get("spawner").call("spawn_guest",
		load("res://data/ponies/%s.tres" % id), {}, at, 9.0)
	if pony == null:
		return false
	pony.set("_state_timer", 60.0)
	pony.call("_transition_to", PonyScript.State.GRAZE)
	var stand := at + Vector3(0, 0.3, 4.2)
	for i in 20:
		Boot.stand(ranch, stand, at + Vector3(0, 0.6, 0))
		await physics_frame
	var beam: Node = ranch.get("player").call("get_magic_beam")
	var caught := [false]
	pony.connect(&"captured", func() -> void: caught[0] = true)
	Input.action_press(&"beam")
	beam.set("_beaming", true)
	beam.call("_begin_hold", pony)
	for i in 900:
		await physics_frame
		if caught[0]:
			break
	Input.action_release(&"beam")
	for i in 240:
		await process_frame
	return caught[0]


func _run() -> void:
	var ranch: Node = await Boot.boot(self, fixture, Vector2i(1920, 1080))
	_report("boot")
	var bag: Storage = ranch.get("player").call("get_magic_beam").call("get_storage")
	var ids: Array = []
	for f: String in DirAccess.get_files_at("res://data/ponies"):
		ids.append(f.trim_suffix(".remap").trim_suffix(".tres"))
	var base := Vector3(20, 0, -30)
	var t0 := Time.get_ticks_msec()
	for r in rounds:
		var id: String = ids[r % ids.size()]
		while bag.count() > 0:
			bag.release()
		var ok := await _catch(ranch, id, base + Vector3(float(r % 4) * 5.0, 0, 0))
		var penned := false
		for slot: PlotSlot in ranch.call("plot_slots"):
			var pen := slot.get_built() as Pen
			if pen != null and not pen.is_full() and bag.count() > 0:
				penned = ranch.call("_move_pony_into_pen", slot)
				break
		for i in 120:
			await process_frame
		_report("round=%d id=%s caught=%s penned=%s t=%ds" % [r, id, ok, penned,
			(Time.get_ticks_msec() - t0) / 1000])
	print("MEM_SOAK_OK")
	quit(0)
