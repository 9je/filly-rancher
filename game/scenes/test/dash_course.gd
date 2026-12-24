extends SceneTree
## How clear is Rainbow Dash's lap, wherever she may stand? Lays it out at many places in the valley.
const BootIntentScript := preload("res://world/boot_intent.gd")
const DashScript := preload("res://char_games/rainbowdash.gd")
func _initialize() -> void:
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
	for i in 5:
		await physics_frame
	var her := Node3D.new()
	var you := Node3D.new()
	r.add_child(her)
	r.add_child(you)
	var tally := {"clear": 0, "blocked": 0, "old_clear": 0}
	var worst := 0
	var places := [Vector2(6, -6)]
	for x in range(-90, 100, 30):
		for z in range(-110, 100, 30):
			places.append(Vector2(x, z))
	for at: Vector2 in places:
		var y := float(r.terrain.height_at(at.x, at.y))
		her.global_position = Vector3(at.x, y, at.y)
		you.global_position = her.global_position + Vector3(4, 0, 0)
		var g: Node3D = DashScript.new()
		g.pony = her
		g.player = you
		g.world = r.get("rnl_world")
		r.add_child(g)
		g.set_process(false)
		g.set_physics_process(false)
		if not g.is_open(her.global_position, 1.0):
			g.free()
			continue
		var mid: Vector3 = g.arena(8.5)
		var old: Array[Vector3] = []
		var a0 := atan2(you.global_position.x - mid.x, you.global_position.z - mid.z)
		for i in 6:
			var a := a0 + TAU * (i + 0.45) / 6
			old.append(g.open_spot(mid + Vector3(sin(a), 0, cos(a)) * 8.5, 1.6, 3.5, old, 5.0))
		var was: float = g._lap_blocked(old, INF)
		var ticks := 0
		while not g._find_course():
			ticks += 1
		worst = maxi(worst, ticks)
		tally["clear" if g._least <= 0.0 else "blocked"] += 1
		tally["old_clear"] += 1 if was <= 0.0 else 0
		if g._least > 0.0 or at == Vector2(6, -6):
			print("COURSE at %s old %.1f new %.1f moved %.0f m" % [at, was, g._least, g.flat(g.c, her.global_position)])
		g.free()
	print("COURSE_DONE %s worst ticks %d" % [tally, worst])
	quit()
