extends SceneTree
## DO THEY STILL COME (2026-12-23)? She stands beside Octavia's stage or Derpy's post office as a day they
## have never been seen on begins: how long till each stands there, and a picture.
##   -- --who=recital|mail_round [--shots=<abs dir>] CAST_WAIT_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player: CharacterBody3D = ranch.get("player")
	# One a run: --who=recital or mail_round (the first one's scene would hide the second).
	for r: Array in [["recital", "stage_at", 3], ["mail_round", "here", 4]]:
		if not OS.get_cmdline_user_args().has("--who=" + r[0]):
			continue
		var tale: Node3D = ranch.call(r[0])
		tale.call("tick", 0, 0)
		player.global_position = (tale.call(r[1]) as Vector3) + Vector3(0, 1.0, 9.0)
		(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * int(r[2]) + 330.0)
		var t0 := Time.get_ticks_msec()
		var closed := 0
		while int(tale.get("state")) == closed and Time.get_ticks_msec() - t0 < 12000:
			await process_frame
		print("CAST_WAIT %s came=%s after %d ms" % [r[0], int(tale.get("state")) != closed, Time.get_ticks_msec() - t0])
		await create_timer(2.5).timeout
		if not shots.is_empty():
			root.get_texture().get_image().save_png(shots.path_join("cast_%s.png" % r[0]))
	print("CAST_WAIT_DONE")
	quit()
