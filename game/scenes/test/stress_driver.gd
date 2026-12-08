extends Node
## Playtest 2026-12-07: the Windows release died silently every few minutes. Export templates
## ignore `-s`, so this rides inside the real exported game instead: launched with
## `-- --stress --save=<slot json> --minutes=N`, the title screen hands the process to this
## node, which loads the save and loops what the friend was doing when it died: catch a pony
## with the real beam, pen her, upgrade a pen, talk, sleep (the herd turns over), save. A STEP
## line per action and a MEM line per round, so a death names its step.
const Boot := preload("res://scenes/test/laneb_boot.gd")
const PonyScript := preload("res://actors/pony/pony.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")

var fixture := Boot.FIXTURE
var minutes := 20.0


static func wanted() -> bool:
	return OS.get_cmdline_user_args().has("--stress")


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			fixture = a.substr(7)
		elif a.begins_with("--minutes="):
			minutes = float(a.substr(10))
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kill = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("--kill-"))
	_run.call_deferred()


## Bisection switches for the Windows device loss: each `--kill-<feature>` switches that
## feature off on every frame, from the first frame of the boot.
var _kill: Array = []


func _process(_delta: float) -> void:
	if _kill.is_empty():
		return
	var root := get_tree().root
	if "--kill-particles" in _kill:
		for n in root.find_children("*", "GPUParticles3D", true, false):
			(n as GPUParticles3D).emitting = false
			(n as GPUParticles3D).visible = false
	if "--kill-volfog" in _kill or "--kill-env" in _kill:
		for n in root.find_children("*", "WorldEnvironment", true, false):
			var e := (n as WorldEnvironment).environment
			if e != null:
				e.volumetric_fog_enabled = false
				if "--kill-env" in _kill:
					e.glow_enabled = false
					e.fog_enabled = false
					e.ssao_enabled = false
					e.sdfgi_enabled = false
					e.ssr_enabled = false
	if "--kill-decals" in _kill:
		for n in root.find_children("*", "Decal", true, false):
			(n as Decal).visible = false
	if "--kill-shadows" in _kill:
		for n in root.find_children("*", "Light3D", true, false):
			(n as Light3D).shadow_enabled = false
	if "--kill-subviewports" in _kill:
		for n in root.find_children("*", "SubViewport", true, false):
			(n as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED


func _mb(info: int) -> float:
	return RenderingServer.get_rendering_info(info) / 1048576.0


func _report(tag: String) -> void:
	print("MEM %s vram=%.0f tex=%.0f buf=%.0f static=%.0f objects=%d nodes=%d" % [
		tag, _mb(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
		_mb(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		_mb(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED),
		OS.get_static_memory_usage() / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _catch(ranch: Node, id: String, at2: Vector3) -> bool:
	var terrain: Node = ranch.get("terrain")
	var at := Vector3(at2.x, float(terrain.call("height_at", at2.x, at2.z)), at2.z)
	var pony: Node3D = ranch.get("spawner").call("spawn_guest",
		load("res://data/ponies/%s.tres" % id), {}, at, 9.0)
	if pony == null:
		return false
	pony.set("_state_timer", 60.0)
	pony.call("_transition_to", PonyScript.State.GRAZE)
	for i in 20:
		Boot.stand(ranch, at + Vector3(0, 0.3, 4.2), at + Vector3(0, 0.6, 0))
		await get_tree().physics_frame
	var beam: Node = ranch.get("player").call("get_magic_beam")
	var caught := [false]
	pony.connect(&"captured", func() -> void: caught[0] = true)
	Input.action_press(&"beam")
	beam.set("_beaming", true)
	beam.call("_begin_hold", pony)
	for i in 900:
		await get_tree().physics_frame
		if caught[0]:
			break
	Input.action_release(&"beam")
	await _frames(200)
	return caught[0]


func _talk(ranch: Node) -> void:
	var people: Node = ranch.get("people")
	if people == null:
		return
	var ids: Array = (people.get("npcs") as Dictionary).keys()
	ids.shuffle()
	for id: StringName in ids:
		if bool(people.call("talk", String(id))):
			print("STRESS talk %s" % id)
			var runner: Object = people.get("runner")
			for step in 30:
				await _frames(20)
				if not bool(people.call("is_talking")):
					break
				if bool(runner.call("has_choices")):
					people.call("_on_chose", 0)
				else:
					people.call("_on_advanced")
			return


func _run() -> void:
	print("STRESS start save=%s minutes=%.0f" % [fixture, minutes])
	var gp := PonyGenerator.params()
	print("NAME_PROBE first=%d second=%d name=%s" % [gp.name_first.size(), gp.name_second.size(), PonyGenerator.make_name(12345)])
	var ranch: Node = await Boot.boot(get_tree(), fixture, Vector2i(1600, 900))
	_report("boot")
	var bag: Storage = ranch.get("player").call("get_magic_beam").call("get_storage")
	var ids: Array = []
	for f: String in DirAccess.get_files_at("res://data/ponies"):
		ids.append(f.trim_suffix(".remap").trim_suffix(".tres"))
	var t0 := Time.get_ticks_msec()
	var r := 0
	while Time.get_ticks_msec() - t0 < int(minutes * 60000.0):
		var id: String = ids[(r * 7) % ids.size()]
		while bag.count() > 0:
			bag.release()
		print("STRESS %d catch %s" % [r, id])
		var ok := await _catch(ranch, id, Vector3(20 + float(r % 4) * 5.0, 0, -30))
		if bag.count() == 0:
			bag.store(PonyInstanceScript.create(StringName(id)))
		var penned := false
		for slot: PlotSlot in ranch.call("plot_slots"):
			var pen := slot.get_built() as Pen
			if pen == null:
				continue
			if pen.is_full():
				# Room for the next one: the oldest goes back to the bag and out.
				var first: PonyInstance = pen.ponies()[0]
				print("STRESS %d unpen %s" % [r, first.data_id])
				pen.call("remove_pony", first.uid)
				await _frames(10)
			print("STRESS %d pen %s" % [r, slot.slot_id])
			penned = ranch.call("_move_pony_into_pen", slot)
			break
		await _frames(60)
		if r % 3 == 1:
			await _talk(ranch)
		if r % 4 == 2:
			print("STRESS %d sleep" % r)
			ranch.call("sleep_till_dawn")
			await _frames(120)
		if r % 5 == 4:
			print("STRESS %d save" % r)
			ranch.call("save_game")
			await _frames(30)
		_report("round=%d id=%s caught=%s penned=%s t=%ds" % [r, id, ok, penned,
			(Time.get_ticks_msec() - t0) / 1000])
		r += 1
	print("STRESS_OK rounds=%d" % r)
	get_tree().quit(0)
