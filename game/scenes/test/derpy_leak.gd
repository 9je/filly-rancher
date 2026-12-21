extends SceneTree
## N10: after Derpy's opening (played, or skipped at --skip_at seconds), nothing of it is left
## running: no looping sound, no star ring. Prints DLEAK sounds=<n playing> tweens_nodes=<n>
## then DLEAK_DONE.
const Boot := preload("res://scenes/test/ps_boot.gd")
const Derpy := preload("res://encounters/scenes/derpy_opening.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var skip_at := 7.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--skip_at="):
			skip_at = float(a.substr(10))
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	await Boot.frames(self, 30)
	var before := _playing()
	var nodes0 := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	Derpy.run(ranch, ranch.get("player"))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < skip_at * 1000.0:
		await process_frame
	if Cinematic.shared(self).playing:
		Cinematic.shared(self).skip()
	while Cinematic.shared(self).playing:
		await process_frame
	await Boot.frames(self, 90)
	print("DLEAK skip_at=%.1f sounds_before=%s sounds_after=%s nodes_delta=%d" % [skip_at, before, _playing(),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT) - nodes0])
	print("DLEAK_DONE")
	quit(0)


func _playing() -> Array:
	var out := []
	for p in root.find_children("*", "AudioStreamPlayer", true, false):
		var a := p as AudioStreamPlayer
		if a.playing and a.stream != null:
			out.append(a.stream.resource_path.get_file())
	return out
