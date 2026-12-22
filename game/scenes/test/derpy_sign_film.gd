extends "res://scenes/test/cine_ingame.gd"
## Derpy's crash into the NO FLYING sign, and the Mayor's welcome before it (--intro), as the
## game plays them: gpu_run.sh dsf <out>/done.txt --fixed-fps 30 --write-movie <x.avi> -s
## res://scenes/test/derpy_sign_film.gd -- --out=<out> [--intro]. Ends with DSF_DONE.


func _run() -> void:
	await _boot()
	player = ranch.get("player") as Node3D
	print("DSF boot at ", Engine.get_process_frames())
	if "--intro" in OS.get_cmdline_user_args():
		await _wait(34.0)
	else:
		var story: Object = (ranch.get("_game_state") as Object).get("story")
		story.call("set_flag", "intro_mayor")
		while Cinematic.is_playing():
			Cinematic.shared(self).set("_skip", true)
			await process_frame
		var mark: Vector3 = ranch.call("_ground_point", ranch.get("DERPY_MARK"))
		player.global_position = mark + Vector3(0, 0.2, 0)
		await _wait(1.0)
		print("DSF start at ", Engine.get_process_frames())
		await ranch.call("_play_derpy_opening")
		print("DSF over at ", Engine.get_process_frames())
		await _wait(4.0)
	var f := FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE)
	f.store_string("ok")
	f.close()
	print("DSF_DONE")
	quit()
