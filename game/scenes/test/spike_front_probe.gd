extends SceneTree
## "MY CHARACTER STANDING IN FRONT OF SPIKE'S SMOKE SCENE, BLOCKING IT" (owner, 2026-12-24). After dark she stands before him, beside him
## and behind him, looks at him and presses E; his scene plays to its end. systems/watch/rule_scene.gd says if she is before the lens; this
## one counts by itself too: is her body drawn within the picture, nearer than he is?
##   tools/slot.sh ... -s res://scenes/test/spike_front_probe.gd -- --people      SPF <where> OK | BAD      SPF_DONE bad=
const Boot := preload("res://scenes/test/ps_boot.gd")
const RI := preload("res://test_input/real_input.gd")
const SpikeBong := preload("res://world/spike_bong.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	for f in ["has_scoop", "met_fennel", "met_bramble", "met_pip"]:
		ranch.call("get_story").call("set_flag", f)
	var player: CharacterBody3D = ranch.get("player")
	var world: Object = ranch.get("_world")
	world.call("set_elapsed", 1200.0 * 2 + 900.0)
	for i in 240:
		await physics_frame
		if Cinematic.is_playing() and i % 20 == 0:
			Cinematic.shared(self).skip()
	var bad := 0
	print("SPF begins")
	for i in 6:
		(ranch.call("get_story").get("flags") as Dictionary).erase(SpikeBong.FLAG)
		(load("res://systems/watch/rule_scene.gd") as GDScript).get("told").clear()
		var spike: Node3D = ranch.get("spike")
		var a := TAU * i / 6.0
		var at := spike.global_position + (spike.global_basis.z * cos(a) + spike.global_basis.x * sin(a)) * 1.7
		var d := spike.global_position - at
		ranch.call("_place_player", ranch.call("_ground_point", at) + Vector3(0, 0.1, 0), atan2(-d.x, -d.z))
		ranch.get("hunt").get("encounters").get("rig").call("reset_look", atan2(-d.x, -d.z))
		for k in 40:
			await physics_frame
		var began := false
		for k in 5:
			RI.press(&"interact")
			for j in 4:
				await physics_frame
			RI.release(&"interact")
			for j in 20:
				await physics_frame
			if Cinematic.is_playing():
				began = true
				break
		if not began:
			print("SPF %d NOT REACHED (E is for %s)" % [i * 60, ranch.call("current_interaction")])
			continue
		var c := Cinematic.shared(self)
		var before := 0
		var all := 0
		while Cinematic.is_playing():
			await process_frame
			all += 1
			if all % 900 == 0:
				var w: Variant = c.get("_caption")
				print("SPF %d the scene goes on: %d frames, held %s, paused %s, '%s', shot %s" % [i * 60, all, c.get("held"), paused, w.text if w is Label else "", c.get("shot_no")])
				if all >= 9000:
					bad += 1
					c.skip()
			var vis := player.get_node(^"Visuals") as Node3D
			var mid := player.global_position + Vector3.UP * 0.7
			if c._camera != null and vis.is_visible_in_tree() and c._camera.is_position_in_frustum(mid) \
					and c._camera.global_position.distance_to(mid) < c._camera.global_position.distance_to(spike.global_position):
				before += 1
		bad += int(before > 3)
		print("SPF %d %s before him in %d of %d frames" % [i * 60, "BAD" if before > 3 else "OK", before, all])
		for k in 60:
			await physics_frame
		if not player.get_node(^"Visuals").is_visible_in_tree():
			bad += 1
			print("SPF %d BAD she did not come back" % (i * 60))
	print("SPF_DONE bad=%d" % bad)
	quit()
