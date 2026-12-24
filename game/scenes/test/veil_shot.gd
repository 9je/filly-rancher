extends SceneTree
## The shield round an unbought area, from the lawn: -- --out=/abs/dir
const BootIntentScript := preload("res://world/boot_intent.gd")
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()
func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var r: Node = null
	for i in 4000:
		await process_frame
		r = current_scene
		if r != null and bool(r.get("boot_done")):
			break
	var cs: Node = r.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	for i in 30:
		await process_frame
	paused = false
	var player := r.get("player") as CharacterBody3D
	var cam := Camera3D.new()
	r.add_child(cam)
	for v in r.get("_veils"):
		var c: Vector2 = v.fence.region().centre
		var g: Vector3 = v.fence.gate_point(-3.0)
		var d := Vector3(g.x - c.x, 0, g.z - c.y).normalized()
		for step in 2:
			player.global_position = Vector3(c.x, g.y + 0.5, c.y) + d * (v.radius() + [0.3, 6.0][step])
			cam.global_position = player.global_position + d * 6.0 + Vector3(0, 2.2, 0)
			cam.look_at(player.global_position + Vector3(0, 1.0, 0))
			cam.make_current()
			for i in 12:
				v.hold(player, false)
				await process_frame
			cam.make_current()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, v.fence.region().id, step])
	print("VEIL_DONE")
	quit()
