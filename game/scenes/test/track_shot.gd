extends SceneTree
## The race track on the valley's ground: down its length, low at the start, and its far corner.
##   -s res://scenes/test/track_shot.gd -- --out=<dir>
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0].trim_prefix("--out=")
	var ranch: Node3D = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	var dirt := ranch.get_node(^"Strip/Track/Dirt") as MeshInstance3D
	var box := dirt.global_transform * dirt.get_aabb()
	var cam := Camera3D.new()
	ranch.add_child(cam)
	cam.make_current()
	var c := box.get_center()
	var views := [[Vector3(box.position.x - 3, box.end.y + 3.0, c.z), c], [Vector3(box.position.x + 4, box.end.y + 0.8, box.position.z - 3.0), c],
		[Vector3(box.end.x + 6, box.end.y + 3.0, box.position.z - 2), c + Vector3(8, 1, 3)],
		[Vector3(c.x + 4, box.end.y + 1.7, box.position.z + 1.0), Vector3(box.end.x - 4, box.end.y + 2.0, box.end.z + 2)]]
	for i in views.size():
		cam.global_position = views[i][0]
		cam.look_at(views[i][1])
		cam.make_current()
		await Boot.frames(self, 20)
		await Boot.shot(self, out, "%02d" % i)
	print("TRACK_DONE")
	quit(0)
