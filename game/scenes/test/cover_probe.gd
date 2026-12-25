extends SceneTree
## THE PLAN UNDER THE SHEET (world/heist_board.gd): a look before there is anything to see, then, with six ponies
## sent for the Mayor and the valley gray, the sheet comes off.
##   -- --out=<abs>   CVP_DONE

var _ranch: Node
var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)
	_ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(_ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var story: Object = _ranch.get("_game_state").get("story")
	(load("res://scenes/test/voice_watch.gd") as Script).call("on", self)
	var player := _ranch.get("player") as CharacterBody3D
	(_ranch.get("_world") as Object).call("set_elapsed", 3.0 * 1200.0 + 400.0)
	var h: Node3D = _ranch.call("heist_board")
	# (Headless the ranch's own story clock does not run: here it is called by hand.)
	var clock := func() -> void: h.call("tick", (_ranch.get("_world") as Object).call("phase"), (_ranch.get("_world") as Object).call("cycle_index"))
	clock.call()
	print("CVP day=%s route=[%s]" % [(_ranch.get("_world") as Object).call("cycle_index"), story.call("get_var", "reveal_route", "")])
	print("CVP covered=%s calling=%s" % [h.call("covered"), h.call("calling")])
	var stand: Vector3 = (h.get("_call_spot") as Node3D).global_position
	player.global_position = stand + Vector3(1.0, 0.2, 0.0)
	Cinematic.shared(self).skip()
	await _wait(60)
	print("CVP offer=%s" % h.call("offer", player.global_position))
	h.call("use")
	await _film("a_peek", h)
	print("CVP again today=[%s]" % h.call("offer", player.global_position))
	# You sat down, and sent six.
	story.call("set_flag", "first_sight")
	story.call("set_var", "reveal_route", "steward")
	story.call("set_var", "fs_her", "lyra")
	story.call("set_var", "delivered_ids", ["octavia", "lyra", "rarity", "maudpie", "applejack", "trixie"])
	story.call("set_var", "gray_sent", 6)
	(_ranch.get("_world") as Object).call("set_elapsed", 9.0 * 1200.0 + 400.0)
	clock.call()
	player.global_position = stand + Vector3(14.0, 1.0, 8.0)
	await _wait(200)
	Cinematic.shared(self).skip()
	print("CVP wants=%s card=%s" % [h.call("wants"), _ranch.call("current_objective").get("words")])
	player.global_position = stand + Vector3(1.0, 0.2, 0.0)
	await _wait(60)
	Cinematic.shared(self).skip()
	await _wait(5)
	print("CVP offer=%s called=%s" % [h.call("offer", player.global_position), not bool(h.call("calling"))])
	h.call("use")
	await _film("b_pull", h)
	await _wait(120)
	print("CVP route=%s seen=%s ahead=%s card=%s gray=%.2f" % [story.call("get_var", "reveal_route", ""), story.call("has_flag", "heist_seen"),
		h.call("ahead"), _ranch.call("current_objective").get("words"), (_ranch.get("_gray_valley") as Object).call("want") if _ranch.get("_gray_valley") != null else -1.0])
	print("CVP_DONE")
	quit()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _film(id: String, h: Node) -> void:
	var i := 0
	await _wait(3)
	while bool(h.get("_busy")) and i < (9000 if OS.get_cmdline_user_args().has("--voices") else 1500):
		if i % 24 == 0:
			await _snap("%s_%03d" % [id, i])
		i += 1
		await process_frame


func _snap(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(_out + "/" + id + ".jpg", 0.85)
