extends SceneTree
## WADING, FILMED (world/wade.gd): the player runs across the town canal and out the far bank, then
## out of the Lake, on real keys.   -- --out=<abs dir>     WADE_FILM_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var out := ""
var n := 0
var ranch: Node3D
var player: CharacterBody3D
var rig: Node3D
## [from, toward]
const RUNS := [[Vector2(27, 2), Vector2(20, -20)], [Vector2(8, 34), Vector2(-14, 34)]]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _shoot() -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540)
	img.save_jpg(out.path_join("%02d.jpg" % n), 0.9)
	n += 1


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	player = ranch.get("player")
	rig = (ranch.get("hunt").get("encounters") as Node).get("rig")
	var rnl: Object = ranch.get("rnl_world")
	for r: Array in RUNS:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		player.global_position = Vector3(a.x, float(rnl.call("height_at", a.x, a.y)) + 0.2, a.y)
		player.velocity = Vector3.ZERO
		var d := b - a
		rig.call("reset_look", atan2(-d.x, -d.y))
		for i in 20:
			await process_frame
		Input.action_press(&"move_forward")
		for k in 8:
			for i in 12:
				await process_frame
			var p := player.global_position
			print("WADE %d at=%s depth=%.2f floor=%s speed=%.1f" % [n, p.snapped(Vector3.ONE * 0.1), Wade.depth_at(p.x, p.z), player.is_on_floor(), Vector2(player.velocity.x, player.velocity.z).length()])
			await _shoot()
		Input.action_release(&"move_forward")
	print("WADE_FILM_DONE")
	quit()
