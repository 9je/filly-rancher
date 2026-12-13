extends SceneTree
## OVERHAUL M2 (audit section 1): a new game, saved, then loaded again. Before the uniqueness
## registry the reload stood the same Drifters back in the fields. Counts wild Drifters whose
## look (PonyUniqueness.key_of) appears in both boots, and names that repeat across both.
##   FILLY_TEST_SAVE_DIR=<tmp> godot --headless --path game -s res://scenes/test/dup_reload_probe.gd
## Prints DUP_RELOAD_OK <a> <b> <shared looks> <shared names> or DUP_RELOAD_FAILED.

const BootIntentScript := preload("res://world/boot_intent.gd")
const U := preload("res://systems/pony_uniqueness.gd")
const G := preload("res://systems/pony_generator.gd")


func _initialize() -> void:
	_run.call_deferred()


func _boot(new_game: bool) -> Node:
	BootIntentScript.driven = true
	if new_game:
		BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 240000:
		await create_timer(0.2).timeout
		var r := current_scene
		if r != null and r.get("spawner") != null:
			var sp: Node = r.get("spawner")
			if (sp.call("get_spawned") as Array).size() > 10:
				await create_timer(3.0).timeout
				return r
	var r := current_scene
	print("DUP_RELOAD_DEBUG scene=%s people=%s spawned=%s" % [r.name if r else "null",
		r.get("people") if r else "-", (r.get("spawner").call("get_spawned") as Array).size()
		if r and r.get("spawner") else -1])
	return null


func _keys(r: Node) -> Dictionary:
	var out := {"looks": {}, "names": {}}
	for p: Node in r.get("spawner").call("get_spawned"):
		if not bool(p.call("is_stock")):
			continue
		var d: Dictionary = p.call("get_stock")
		if int(d.get("seed", 0)) == 0:
			continue
		out.looks[U.key_of(PonyLook.from_dict(d))] = true
		out.names[G.make_name(int(d.get("seed", 0)))] = true
	return out


func _run() -> void:
	# --phase=1: new game, save, write the crowd to --dump. --phase=2: load that save in a NEW
	# process (a real restart) and compare. No phase: both in one process.
	var phase := ""
	var dump := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--phase="):
			phase = a.substr(8)
		elif a.begins_with("--dump="):
			dump = a.substr(7)
	var a := {}
	if phase != "2":
		var a_scene := await _boot(true)
		if a_scene == null:
			print("DUP_RELOAD_FAILED first boot")
			quit(1)
			return
		a = _keys(a_scene)
		a_scene.call("save_game")
		if phase == "1":
			var f := FileAccess.open(dump, FileAccess.WRITE)
			f.store_string(JSON.stringify({"looks": a.looks.keys(), "names": a.names.keys()}))
			f.close()
			print("DUP_RELOAD_PHASE1 %d" % a.looks.size())
			quit(0)
			return
	else:
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dump))
		a = {"looks": {}, "names": {}}
		for k in j.looks:
			a.looks[k] = true
		for n in j.names:
			a.names[n] = true
	var b_scene := await _boot(false)
	if b_scene == null:
		print("DUP_RELOAD_FAILED reload")
		quit(1)
		return
	var b := _keys(b_scene)
	var shared := 0
	for k in b.looks:
		if a.looks.has(k):
			shared += 1
	var shared_n := 0
	for n in b.names:
		if a.names.has(n):
			shared_n += 1
	print("DUP_RELOAD_OK first=%d reload=%d shared_looks=%d shared_names=%d" % [a.looks.size(), b.looks.size(), shared, shared_n])
	quit(0)
