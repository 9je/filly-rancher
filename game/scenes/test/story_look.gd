extends SceneTree
## What a player who reads little is shown, looked at (2026-12-25): Tumble's paper tag, the cart for whoever sent nopony,
## the strip of suns, the sheet that slips, the morning card, the ones they took on Spike's board, Tumble's jar.
##   -- --frames=<abs> --every=0.5 [--only=paper,cart,strip,sheet,morning,board,jar]   STORY_LOOK_DONE
var ranch: Node
var player: CharacterBody3D
var story: Object
var only: PackedStringArray = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
	_run.call_deferred()


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await physics_frame


func _on(part: String) -> bool:
	return only.is_empty() or only.has(part)


## Till the film that is on, or about to be, is over.
func _film(what: String) -> void:
	var t := 0.0
	while not Cinematic.is_playing() and t < 12.0:
		await _wait(0.1)
		t += 0.1
	print("STORY %s began=%s after %.1f" % [what, Cinematic.is_playing(), t])
	t = 0.0
	while Cinematic.is_playing() and t < 40.0:
		await _wait(0.1)
		t += 0.1
	print("STORY %s over after %.1f" % [what, t])


func _day(d: int, secs: float) -> void:
	ranch.get("_world").call("set_elapsed", d * 1200.0 + secs)


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	player = ranch.get("player")
	story = ranch.call("get_story")
	for f in ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "tour_done", "tumble_joined"]:
		story.call("set_flag", f)
	(ranch.get("people") as Node).call("populate")
	var depot := ranch.get_node(^"Buildings/Depot") as Node3D
	if _on("paper"):
		_day(2, 300.0)
		var door: Transform3D = (ranch.call("first_sight") as Node3D).call("_door")
		ranch.call("_place_player", ranch.call("_ground_point", door * Vector3(1.5, 0, 8.0)) + Vector3(0, 0.1, 0), depot.global_rotation.y)
		var t: Node3D = (ranch.get("people") as Node).call("npc", &"tumble")
		t.global_position = ranch.call("_ground_point", door * Vector3(0.0, 0, 6.5)) + Vector3(0, 0.1, 0)
		await _film("paper")
		await _wait(1.5)
	if _on("cart"):
		story.call("set_flag", "tumble_wish")
		_day(4, 60.0)
		await _wait(1.0)
		print("STORY cart due=%s" % ranch.call("_cart_has_her"))
		await ranch.call("play_twist")
		ranch.call("_music_dip", false)
		var signs: Node = ranch.get("_sun_signs")
		if signs != null:
			signs.call("notice", "cart")
		await _wait(5.0)
		story.call("set_flag", "preview_end")
	if _on("strip"):
		var signs: Node = ranch.get("_sun_signs")
		for place: String in ["train", "wreck", "pipe", "vat"]:
			signs.call("notice", place)
		await _wait(5.0)
	if _on("morning"):
		var card: CanvasLayer = load("res://ui/morning_card.gd").new()
		ranch.add_child(card)
		card.call("show_report", 5, [], ranch.call("next_words"), 3)
		print("STORY morning: ", card.call("drawn_lines"))
		await _wait(1.5)
		card.call("close")
		card.queue_free()
	var barn := ranch.call("heist_board") as Node3D
	if _on("sheet"):
		_day(4, 300.0)
		await _wait(1.5)
		print("STORY barn wants=%s words=%s" % [barn.call("wants"), ranch.call("next_words")])
		ranch.call("_place_player", barn.call("_b", barn.get("STAND")), 0.0)
		await _film("sheet")
		await _wait(3.0)
		print("STORY slipped=%s" % story.call("has_flag", "sheet_slipped"))
	if _on("badge"):
		var him: Npc = load("res://world/happenings.gd").call("collector", ranch, ranch.call("_ground_point", Vector3(-74, 0, 12)))
		him.set_physics_process(false)
		him.global_position = ranch.call("_ground_point", Vector3(-74, 0, 12))
		him.rotation.y = 0.0
		var eye := Camera3D.new()
		root.add_child(eye)
		eye.fov = 40.0
		eye.make_current()
		for off: Vector3 in [Vector3(0.8, 1.3, -2.6), Vector3(2.6, 1.2, -1.0)]:
			eye.global_position = him.global_position + off
			eye.look_at(him.global_position + Vector3(0, 0.9, 0))
			await _wait(1.2)
		eye.queue_free()
		him.queue_free()
	if _on("real"):
		# The real one on her (tumble_tag.gd), on your step.
		_day(9, 200.0)
		story.call("set_flag", "sheet_slipped")
		story.call("set_flag", "first_sight")
		story.call("set_var", "reveal_route", "steward")
		story.call("set_flag", "pump_primed")
		story.call("set_var", "gray_sent", 6)
		story.call("set_var", "pump_sent", 6)
		ranch.call("_place_player", ranch.call("_ground_point", Vector3(-20, 0, 60)) + Vector3(0, 0.1, 0), 0.0)
		await _wait(3.0)
		var tt := ranch.call("tumble_tag") as Node3D
		print("STORY real tag state=%s" % tt.get("state"))
		if int(tt.get("state")) == 1:
			# (As it is in play: right in front of her, and she looking somewhere else.)
			var her := tt.call("_her") as Node3D
			var by := her.global_position + Vector3(1.4, 0, 1.6)
			ranch.call("_place_player", (ranch.call("_ground_point", by) as Vector3) + Vector3(0, 0.1, 0), 0.0)
			await _wait(0.3)
			tt.call("_told")
			await _film("real")
	if _on("jar"):
		_day(9, 300.0)
		story.call("set_flag", "sheet_slipped")
		story.call("set_flag", "first_sight")
		story.call("set_var", "reveal_route", "steward")
		story.call("set_flag", "pump_primed")
		story.call("set_var", "gray_sent", 8)
		story.call("set_var", "pump_sent", 6)
		story.call("set_flag", "tumble_gone")
		(ranch.call("pump") as Node).call("note", ["ffa055", "6ec3ff"])
		ranch.call("_place_player", ranch.call("_ground_point", Vector3(-20, 0, 60)) + Vector3(0, 0.1, 0), 0.0)
		await _film("jar")
		await _wait(1.0)
	if _on("board"):
		_day(11, 300.0)
		story.call("set_var", "taken_ids", ["carrottop", "lyra", "berrypunch", "minuette"])
		story.call("set_var", "heist_day", 9)
		story.call("set_var", "reveal_route", "heist")
		await _wait(2.0)
		ranch.call("_place_player", barn.call("_b", barn.get("STAND")), 0.0)
		await _film("board")
		await _wait(2.0)
	print("STORY_LOOK_DONE")
	quit()
