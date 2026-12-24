extends SceneTree
## Does the beach's toll arch trap her? Walks straight east at it along many lanes with the real keys;
## each lane must end on the beach or against the bank outside, never stuck in the arch. ARCH_DONE bad=n
const RealInputScript := preload("res://test_input/real_input.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as GDScript).set("driven", true)
	(load("res://world/boot_intent.gd") as GDScript).call("request_new_game")
	change_scene_to_file("res://world/ranch.tscn")
	while current_scene == null or current_scene.get("boot_done") == null or not bool(current_scene.get("boot_done")):
		await process_frame
	var ranch := current_scene
	((ranch.get("_game_state") as Object).get("story") as Object).call("set_flag", "intro_mayor")
	(ranch.get("_world") as Object).call("set_elapsed", 2 * 1200.0 + 200.0)
	var player: CharacterBody3D = ranch.get("player")
	var beach: Object = ranch.call("tide_beach")
	var tale: Object = beach.get("story")
	if tale == null:
		tale = beach.get("tale")
	tale.call("set_flag", "beach_met")
	tale.call("set_flag", "beach_open")
	if tale.get("_board") != null:
		tale.call("_open_board")
	await create_timer(1.5).timeout
	load("res://systems/cinematic.gd").shared(self).skip()
	await create_timer(1.5).timeout
	print("ARCH gate gone=%s" % [(tale as Node).find_children("bch_sluice*", "", true, false).is_empty()])
	var rig: Object = ranch.get("_rig")
	var bad := 0
	for z in [-13.5, -12.5, -11.5, -11.0, -10.5, -10.0, -9.5, -9.0, -8.5, -8.0, -7.5, -6.5, -5.5]:
		beach.set("inside", false)
		ranch.call("_place_player", Vector3(123.0, float((ranch.get("rnl_world") as Object).call("surface_at", 123.0, z)) + 0.3, z), -PI * 0.5)
		await create_timer(0.4).timeout
		RealInputScript.press(&"move_forward")
		var done := false
		for i in 420:
			await physics_frame
			if load("res://systems/cinematic.gd").is_playing():
				load("res://systems/cinematic.gd").shared(self).skip()
			rig.call("reset_look", -PI * 0.5)
			if bool(beach.get("inside")) or player.global_position.x > 200.0:
				done = true
				break
		RealInputScript.release(&"move_forward")
		var hit := ""
		for k in player.get_slide_collision_count():
			var c := player.get_slide_collision(k)
			if c.get_normal().y < 0.6:
				hit += " %s%s" % [(c.get_collider() as Node).get_path().get_concatenated_names().right(70), c.get_normal().snappedf(0.1)]
		var at := player.global_position
		var trapped := not done and at.x > 128.0 and at.x < 138.0  # past that the tunnel bends, and she walks straight
		bad += int(trapped)
		print("ARCH z=%.1f %s at %s%s" % [z, "in" if done else ("TRAPPED" if trapped else "outside"), at.snappedf(0.01), hit])
		await create_timer(0.3).timeout
	print("ARCH_DONE bad=%d" % bad)
	quit()
