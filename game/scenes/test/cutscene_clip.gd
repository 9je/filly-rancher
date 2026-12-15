extends SceneTree
## core-loop review: the opening (arrival) cutscene as it plays in a fresh game, for a clip.
## Run with Godot's movie writer so every frame is kept at a fixed 30 fps:
##   gpu_run.sh clip "<dir>/done.png" --write-movie <dir>/f.png --fixed-fps 30 \
##     -s res://scenes/test/cutscene_clip.gd -- --out=<dir>
## Prints CLIP_START <frame> when the cutscene begins and CLIP_END <frame> when it ends, so the
## clip can be cut from the frame sequence.
const BootIntentScript := preload("res://world/boot_intent.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 3000:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	var started := -1
	var letter_frames := 0
	for i in 9000:
		await process_frame
		var cs: Node = ranch.get("creation_screen")
		if cs != null and bool(cs.call("is_open")):
			cs.call("confirm")
		# Letters shut after a beat, the way a player reads one and closes it.
		var lp: Node = ranch.get("letter_panel")
		if lp != null and bool(lp.call("is_open")):
			letter_frames += 1
			if letter_frames > 75:
				lp.call("close")
				letter_frames = 0
				print("CLIP_LETTER_CLOSED ", Engine.get_frames_drawn(), " open_after=", lp.call("is_open"))
		var cin := Cinematic.shared(self)
		var playing := cin != null and cin.playing
		if playing and started < 0:
			started = Engine.get_frames_drawn()
			print("CLIP_START ", started)
		elif not playing and started >= 0:
			print("CLIP_END ", Engine.get_frames_drawn())
			break
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("done.png"))
	print("CLIP_OK")
	quit()
