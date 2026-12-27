extends SceneTree
## DOES IT COME BY ITSELF? (P122: "Tumble said that she was going up, but nothing happened there".) A morning with her behind
## you: at the Depot's door on Day 3, and far from it on Day 5. Nothing is started by hand; it says how long you waited.
##   TUMBLE_ASKS <where> after <s> | NEVER: <what holds it>     TUMBLE_ASKS_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var day5 := OS.get_cmdline_user_args().has("--day5")
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	(ranch.get("_world") as Object).call("set_elapsed", (4 if day5 else 2) * 1200.0 + 200.0)
	ranch.call("finish_arrival")
	var people: Node = ranch.get("people")
	people.call("populate")
	var player: CharacterBody3D = ranch.get("player")
	var paper: Node3D = ranch.call("tumble_paper")
	var door: Transform3D = paper.call("_door")
	var at := door * Vector3(2.0, 0, 9.0) if not day5 else player.global_position
	at.y = (ranch.call("_ground_point", at) as Vector3).y + 0.1
	ranch.call("_place_player", at, 0.0)
	var t: Node3D = people.call("npc", &"tumble")
	t.global_position = at + Vector3(1.6, 0, 0.6)
	t.call("set_mode_follow", player)
	var story: Object = ranch.call("get_story")
	var secs := 0.0
	while secs < 180.0 and not bool(story.call("has_flag", "tumble_wish")):
		await physics_frame
		secs += 1.0 / 60.0
		if Cinematic.is_playing() and not bool(story.call("has_flag", "tumble_wish")):
			print("TUMBLE_ASKS another scene first at %.0f s" % secs)
			while Cinematic.is_playing():
				await process_frame
	if bool(story.call("has_flag", "tumble_wish")):
		print("TUMBLE_ASKS %s after %.0f s, paper on her: %s, playing: %s" % ["Day 5, anywhere" if day5 else "Day 3, at the door", secs, is_instance_valid(paper.get("paper")), Cinematic.is_playing()])
		var s := 0
		while bool(paper.get("_busy")) and s < 1800:
			await physics_frame
			s += 1
		print("TUMBLE_ASKS it ran %.1f s, she follows again: %s" % [s / 60.0, not t.has_meta(&"in_scene")])
	else:
		print("TUMBLE_ASKS NEVER: with you %s, mid_story %s, scene_free %s, %.1f m off" % [ranch.call("tumble_with_you"), ranch.call("mid_story"), ranch.call("scene_free"), t.global_position.distance_to(player.global_position)])
	print("TUMBLE_ASKS_DONE")
	quit()
