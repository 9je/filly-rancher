extends SceneTree
## WHAT THEY DO AT HOME (world/pen_habits.gd): each of them at it in a real pen, three looks each, and then a pen of friends left to
## itself.    look.sh <tag> habits_film HABITS_DONE 1 [--only=lyra,bonbon]
const Boot := preload("res://scenes/test/ps_boot.gd")
const Shot := preload("res://scenes/test/shot_image.gd")
const Habits := preload("res://world/pen_habits.gd")
var out := ""
var shots := 0
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _snap(id: String) -> void:
	cam.make_current()
	# (tools/looks_note.sh: nothing is drawn there, and it waited here for good.)
	if DisplayServer.get_name() == "headless":
		await process_frame
		print("HABIT %d %s" % [shots, id])
		shots += 1
		return
	await RenderingServer.frame_post_draw
	var img := Shot.of(root)
	img.resize(800, 450)
	img.save_jpg(out.path_join("f_%04d.jpg" % shots), 0.88)
	print("HABIT %d %s" % [shots, id])
	shots += 1


func _run() -> void:
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 + 420.0)
	(ranch.get("_world") as Object).call("pin", 1, 1)
	for i in 320:
		await physics_frame
	var pen: Node3D = null
	for p: Node in ranch.call("_plot_slots"):
		if p.call("get_built") != null:
			pen = p.call("get_built")
			break
	var player: Node3D = ranch.get("player")
	var h: Node3D = ranch.call("pen_habits")
	h.call("setup", ranch, player)
	h.set("_look", 1.0e9)
	h.call("tick", 1, 1)
	cam = Camera3D.new()
	cam.fov = 42.0
	root.add_child(cam)
	player.global_position = pen.global_position + Vector3(0, 0.3, 9.0)
	for id: StringName in Habits.OF:
		if not only.is_empty() and not only.has(String(id)):
			continue
		var inst := PonyInstance.create(id)
		(ranch.get("_game_state") as Object).call("add_pony", inst)
		pen.call("add_pony", inst)
		for i in 25:
			await physics_frame
		var p := pen.call("body_for", inst.uid) as Node3D
		if p == null:
			print("HABIT none ", id)
			continue
		# (The Crusaders are out in town together by day, and not in your pen as well.)
		StageActor.bring_back(p)
		h.call("begin", p, pen)
		h.set("_look", 1.0e9)
		var d: Dictionary = h.get("at_it")[-1]
		for i in 560:
			if bool(d.on):
				break
			await physics_frame
		if not bool(d.on):
			print("HABIT never %s: t=%.1f listed=%s state=%s at=%s spot=%s seen=%s away=%s phase=%s ready=%s" % [id, d.t, (h.get("at_it") as Array).has(d), p.get("state"), p.global_position, d.spot,
				p.is_visible_in_tree(), p.has_meta(StageActor.AWAY), h.get("_phase"), ResourceLoader.load_threaded_get_status("res://assets/models/games/%s.glb" % Habits.OF[id][0])])
		else:
			var r: Node3D = d.root
			cam.global_position = r.to_global(Vector3(2.7, 1.75, -4.1))
			cam.look_at(r.to_global(Vector3(0, 0.95, -0.1)))
			for k in 3:
				for i in [70, 45, 110][k]:
					await physics_frame
				await _snap(String(id))
		h.call("end_all")
		pen.call("remove_pony", inst.uid)
		for i in 12:
			await physics_frame
	print("HABITS_DONE")
	quit()
