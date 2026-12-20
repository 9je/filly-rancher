extends SceneTree
## ONE PONY ARRIVING, TIMED IN PARTS (playtest 2026-12-20 P1): the model load from disk, the
## spawn (instantiate + rig + setup), and the frames after (first draw). Prints PSPAWN lines.
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyRegistryScript := preload("res://systems/pony_registry.gd")
var ranch: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	await Boot.frames(self, 90)
	var sp: Node = ranch.get("spawner")
	var here := {}
	for p in sp.call("get_spawned"):
		if p.get_data() != null:
			here[p.get_data().id] = true
	var player: Node3D = ranch.get("player")
	var n := 0
	for data: PonyData in sp.call("_spawnable_entries"):
		if here.has(data.id) or data.model_path.is_empty() or ResourceLoader.has_cached(data.model_path):
			continue
		if "--mane" in OS.get_cmdline_user_args() and not data.id in [&"twilight", &"rainbowdash", &"rarity", &"pinkiepie", &"applejack", &"fluttershy"]:
			continue
		var at := player.global_position + Vector3(4.0 + n * 2.0, 0.5, -6.0)
		var t0 := Time.get_ticks_usec()
		var res := load(data.model_path)
		var t1 := Time.get_ticks_usec()
		var pony: Node = sp.call("spawn_guest", data, {}, at)
		var t2 := Time.get_ticks_usec()
		if "--mane" in OS.get_cmdline_user_args():
			print("PSPAWN   (inst-only pass) ", data.id)
		var worst := 0.0
		var last := t2
		for i in 10:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
		print("PSPAWN %-16s load=%.1f ms spawn=%.1f ms next10_worst=%.1f ms ok=%s" % [data.id, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, worst, pony != null])
		n += 1
		if n >= 6:
			break
		await Boot.frames(self, 30)
	var StockPal := load("res://systems/stock_palette.gd")
	var Gen := load("res://systems/pony_generator.gd")
	for i in 6:
		var sdata: PonyData = sp.call("_registry_for_stock").by_id(StockPal.IDS[i % StockPal.IDS.size()])
		var look = Gen.generate(1000 + i * 77, {})
		var at := player.global_position + Vector3(-4.0 - i * 2.0, 0.5, -6.0)
		var t1 := Time.get_ticks_usec()
		var pony: Node = sp.call("spawn_guest", sdata, look.to_dict(), at)
		var t2 := Time.get_ticks_usec()
		var worst := 0.0
		var last := t2
		for k in 10:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
		print("PSPAWN stock donor=%-12s marking=%s spawn=%.1f ms next10_worst=%.1f ms ok=%s" % [look.donor, look.marking, (t2 - t1) / 1000.0, worst, pony != null])
		await Boot.frames(self, 20)
	FileAccess.open("/home/admin/Documents/filly-rancher/scratchpad/pspawn.done", FileAccess.WRITE).store_string("ok")
	quit(0)
