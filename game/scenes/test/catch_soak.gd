extends SceneTree
## Playtest 2026-12-07: the Windows release crashed while catching (twice on Apple Bloom),
## penning and talking. Catches named ponies with the real beam, one after another, through
## the whole catch moment (beam, card, portrait), then talks to Mayor Mare, printing a line per
## step so a crash names the step it died in.
##   -s res://scenes/test/catch_soak.gd -- --rounds=8
const Boot := preload("res://scenes/test/laneb_boot.gd")
const PonyScript := preload("res://actors/pony/pony.gd")
const NAMES := ["applebloom", "rainbowdash", "derpyhooves", "fluttershy", "braeburn",
	"applejack", "rarity", "lyra", "minuette", "berrypunch"]
var rounds := 8
var fixture := Boot.FIXTURE


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rounds="):
			rounds = int(a.substr(9))
		elif a.begins_with("--save="):
			fixture = a.substr(7)
	_run.call_deferred()


func _catch(ranch: Node, id: String, base: Vector3) -> bool:
	var terrain: Node = ranch.get("terrain")
	var at := Vector3(base.x, float(terrain.call("height_at", base.x, base.z)), base.z)
	var pony: Node3D = ranch.get("spawner").call("spawn_guest",
		load("res://data/ponies/%s.tres" % id), {}, at, 9.0)
	if pony == null:
		print("SOAK skip %s (already out)" % id)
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
	for i in 300:
		await process_frame
	return caught[0]


func _run() -> void:
	var ranch: Node = await Boot.boot(self, fixture)
	var bag: Storage = ranch.get("player").call("get_magic_beam").call("get_storage")
	var base := Vector3(20, 0, -30)
	var n := 0
	for r in rounds:
		var ids: Array = NAMES.duplicate()
		for f: String in DirAccess.get_files_at("res://data/ponies"):
			var stem := f.trim_suffix(".remap").trim_suffix(".tres")
			if not ids.has(stem):
				ids.append(stem)
		for id: String in ids:
			while bag.count() > 0:
				bag.release()
			print("SOAK catch %d %s start" % [n, id])
			if n >= rounds * 12:
				break
			var ok := await _catch(ranch, id, base + Vector3(float(n % 4) * 5.0, 0, 0))
			print("SOAK catch %d %s caught=%s" % [n, id, ok])
			if ok:
				n += 1
		var people: Node = ranch.get("people")
		if people != null:
			print("SOAK talk mayor start")
			var talked: bool = people.call("talk", "Mayor Mare")
			for i in 240:
				await process_frame
			print("SOAK talk mayor done talked=%s" % talked)
	print("SOAK_OK catches=%d" % n)
	quit(0)
