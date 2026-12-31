extends SceneTree
## THE KICK ON EACH KIND OF HER, from the side (encounters/smash_pose.gd): coil, blow, down again; and the dig.   -- --frames=<abs dir>
##   b_<race>_<ms>.jpg, and a talk box with three answers (b_talk.jpg); f_0000.jpg last. Prints KICK lines with --kicks. BUCKFILM_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Pose := preload("res://encounters/smash_pose.gd")
const GameProps := preload("res://world/game_props.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
	_run.call_deferred()


func _pic(called: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless" or out == "":
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540)
	img.save_jpg(out.path_join(called + ".jpg"), 0.9)


func _run() -> void:
	OS.set_environment("FILLY_LIVE", "1")
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	var player: CharacterBody3D = ranch.get("player")
	var b: Node3D = ranch.call("barrels")
	for i in 60:
		await process_frame
	var sp: Node = ranch.get("spawner")
	for p: Node3D in sp.call("get_spawned"):
		sp.call("forget", p)
		p.queue_free()
	var home := player.global_position
	var at: Vector3 = b.call("g", home + Vector3(2.6, 0, 0))
	var it := GameProps.make(&"sm_crate")
	ranch.add_child(it)
	it.global_position = at + Vector3(0, 0.5, 0)
	var lens := Camera3D.new()
	root.add_child(lens)
	lens.fov = 42.0
	for race in 3:
		var look: PlayerLook = (ranch.get("_game_state") as Object).get("player")
		look.race = race
		player.call("apply_look", look)
		for what: StringName in [&"buck", &"dig"]:
			player.global_position = b.call("g", home, 0.1)
			player.velocity = Vector3.ZERO
			player.call("face", -PI * 0.5)
			lens.look_at_from_position(at + Vector3(-1.4, 1.5, 5.2), at + Vector3(-1.2, 0.8, 0))
			lens.current = true
			for k in 25:
				await physics_frame
			if what == &"buck":
				Pose.kick_at(player, at, 1.3)
			else:
				player.call("play_once", &"dig")
			var pose := Pose.attach(player)
			for ms: int in [120, 270, 330, 460] if what == &"buck" else [160, 300]:
				while pose.get("_what") != &"" and float(pose.get("_t")) * 1000.0 < ms:
					await physics_frame
				await _pic("b_%s_%s_%03d" % [["earth", "pegasus", "unicorn"][race], what, ms])
			for k in 40:
				await physics_frame
			print("BUCK ", ["earth", "pegasus", "unicorn"][race], " ", what, " given back ", not pose.get("active"), ", ", player.global_position.distance_to(at), " m off")
	# The most answers there are to anything: three.
	var talk := load("res://data/dialogue/marigold_arrival.tres") as Dialogue
	var three: Dictionary = talk.node("three")
	var box := TalkBox.new()
	ranch.add_child(box)
	await process_frame
	box.show_line({"who_name": "Marigold", "text": three.text, "choices": (three.choices as Array).map(func(c: Dictionary) -> String: return c.text)}, player, Color(0.9, 0.6, 0.2))
	await create_timer(6.0).timeout
	await _pic("b_talk")
	await _pic("f_0000")
	print("BUCKFILM_DONE")
	quit()
