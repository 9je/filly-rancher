extends SceneTree
## THE TRAIN RIDE, RECORDED: what the game plays from one station to the other, there and home, as a wav each, and the
## score at each second. Real time, no window.   -- --out=<abs dir> [--dread=0.4]   LISTEN_DONE

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(String(a.out))
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var town: Node3D = ranch.call("appleloosa")
	for i in 60:
		await process_frame
	if town.get("train") == null:
		town.call("_stand_halt")
	town.call("build_all")
	AudioServer.set_bus_mute(0, false)
	ranch.set("_interactive", true)
	var music := root.get_node(^"Music")
	var rec := AudioEffectRecord.new()
	rec.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(0, rec)
	for i in AudioServer.bus_count:
		print("LISTEN bus %s %.1f dB mute %s" % [AudioServer.get_bus_name(i), AudioServer.get_bus_volume_db(i), AudioServer.is_bus_mute(i)])
	for way: String in ["_ride_out", "_ride_home"]:
		if a.has("dread"):
			music.call("set_dread", String(a.dread).to_float())
		rec.set_recording_active(true)
		var t0 := Time.get_ticks_msec()
		var said := -1
		var done := [false]
		var go := func() -> void:
			await town.call(way)
			done[0] = true
		go.call()
		var after := 0.0
		while after < 6.0:
			await process_frame
			var t := (Time.get_ticks_msec() - t0) / 1000.0
			if done[0]:
				after += root.get_process_delta_time()
			if int(t) / 3 != said:
				said = int(t) / 3
				var n: Node = town.get("_train_noise")
				print("LISTEN %s t %.0f v %.1f hill %s tune %s drone %.0f dB fps %.0f on %s" % [way, t, town.get("_v"), town.call("_in_hill"), music.get("context"), (music.get("_drone") as AudioStreamPlayer).volume_db, Engine.get_frames_per_second(), n.get("on")])
		rec.set_recording_active(false)
		rec.get_recording().save_to_wav(String(a.out).path_join(way.trim_prefix("_") + ".wav"))
		town.get("story").call("_new_cues_keep")
		Cinematic.shared(self).skip()
		for i in 30:
			await process_frame
	print("LISTEN_DONE")
	quit()
