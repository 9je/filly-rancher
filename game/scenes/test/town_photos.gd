extends SceneTree
## Pictures of the town's landmarks from eight sides at a pony's height, to pick from (world/dead_letters.gd).
## Places are from world/data/valley_sizes.json (the town is multimeshes: no nodes to look for).
##   -- --out=<abs>   TPH_DONE
const WHAT: Dictionary = {"spa": Vector2(-9.2, -0.3), "sugarcube": Vector2(-7.9, -24.7), "oak": Vector2(16.3, -50.5), "boutique": Vector2(45.2, 30.7), "station": Vector2(-50.4, -35.5),
	"burger": Vector2(-15.0, -13.3), "hospital": Vector2(49.8, -53.6), "balloon": Vector2(-0.4, 25.3), "carrot": Vector2(-79.4, 51.3), "tower": Vector2(10.2, -27.0), "wide": Vector2(5.2, -38.6), "school": Vector2(-45.4, -13.5)}
const FAR := 11.5


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node3D = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	(ranch.get("_world") as Object).call("set_elapsed", 6 * 1200.0 + 300.0)
	for q in 20:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await create_timer(0.3).timeout
	for l: Node in ranch.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	var player := ranch.get("player") as Node3D
	player.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 52.0
	var ball := SphereShape3D.new()
	ball.radius = 0.6
	var k := 0
	for w: String in WHAT:
		var c: Vector2 = WHAT[w]
		for i in 8:
			var d := Vector2.from_angle(TAU * i / 8.0)
			var p := c + d * FAR
			var at: Vector3 = ranch.call("_ground_point", Vector3(p.x, 3.0, p.y))
			player.global_position = at + Vector3(d.x, 0.3, d.y) * 1.5
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = ball
			q.transform.origin = at + Vector3(0, 1.0, 0)
			q.exclude = [(player as CollisionObject3D).get_rid()]
			await physics_frame
			await physics_frame
			var hit := ranch.get_world_3d().direct_space_state.intersect_shape(q, 1)
			print("TPH %03d %s %d (%.1f, %.1f) %s" % [k, w, i, p.x, p.y, "free" if hit.is_empty() else "BLOCKED"])
			cam.global_position = at + Vector3(0, 1.7, 0)
			cam.look_at(Vector3(c.x, at.y + 2.6, c.y))
			for f in 5:
				cam.make_current()
				await process_frame
			if out != "":
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_jpg("%s/t_%04d.jpg" % [out, k])
			k += 1
	print("TPH_DONE")
	quit()
