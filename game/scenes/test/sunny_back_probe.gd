extends SceneTree
## SUNNY ACRES FROM BEHIND (world/sunny_back.gd). Pictures from round it, and a film of a walk round
## it by day and by night.  Prints SBP lines, ends with SBP_DONE.
##   gpu_run.sh <name> <a picture> -s res://scenes/test/sunny_back_probe.gd -- --out=<abs dir> [--map] [--walk] [--fps=20]
const Boot := preload("res://scenes/test/ps_boot.gd")

## In the building's own frame (front +z, its back -z): from, to, fov.
const VIEWS := {
	"front": [Vector3(3, 2.2, 18), Vector3(0, 4.5, 0), 60.0],
	"back": [Vector3(0, 2.2, -17), Vector3(0, 4.5, -3), 62.0],
	"back_l": [Vector3(15, 2.2, -14), Vector3(0, 4.0, -3), 60.0],
	"back_r": [Vector3(-15, 2.2, -14), Vector3(0, 4.0, -3), 60.0],
	"back_near": [Vector3(2, 1.7, -10), Vector3(-1, 3.0, -3), 70.0],
	"side_l": [Vector3(20, 2.2, 0), Vector3(0, 4.5, 0), 60.0],
	"side_r": [Vector3(-20, 2.2, 0), Vector3(0, 4.5, 0), 60.0],
	"path": [Vector3(14, 2.2, 14), Vector3(2, 5.0, -2), 60.0],
	"hill": [Vector3(-3, 2.6, -24), Vector3(1.6, 1.8, -37), 55.0],
	"pipes": [Vector3(-9, 3.4, 1), Vector3(1.0, 0.0, -24), 60.0],
	"smoke": [Vector3(12, 2.2, -20), Vector3(1.5, 13.0, -4), 50.0],
	"far": [Vector3(6, 3.0, -34), Vector3(0, 6.0, 0), 45.0],
	"top": [Vector3(0, 46, 0), Vector3(0, 0, -0.1), 60.0],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var b := ranch.get_node(^"Buildings/Depot") as Node3D
	print("SBP depot at %s front %s walls %s w=%s d=%s" % [b.global_position, b.global_basis.z, b.get("_walls_rect"), b.get("width"), b.get("depth")])
	var player := ranch.get("player") as CharacterBody3D
	if args.has("--map"):
		for i in 1200:
			if bool((load("res://world/pony_nav.gd") as GDScript).call("is_ready")):
				break
			await process_frame
		_map(ranch, b, player)
	var night := args.has("--night")
	var world: Object = ranch.get("_world")
	world.call("set_elapsed", 830.0 if night else 330.0)
	world.call("pin", 3 if night else 1, 0)
	(ranch.get("sky_rig") as Node).call("apply_immediately", world)
	for i in 30:
		await process_frame
	if args.has("--walk"):
		await _walk(ranch, b, player)
	if args.has("--style"):
		await _style(ranch, b, player, out)
	if args.has("--noviews"):
		print("SBP_DONE")
		quit()
		return
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.far = 400.0
	player.visible = false
	for id: String in VIEWS:
		var v: Array = VIEWS[id]
		cam.fov = v[2]
		var from := b.to_global(v[0])
		from.y = maxf(from.y, float(ranch.get("rnl_world").call("height_at", from.x, from.z)) + 1.7)
		cam.look_at_from_position(from, b.to_global(v[1]), Vector3.UP if id != "top" else Vector3(1, 0, 0))
		cam.make_current()
		for i in 25:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join(id + ".jpg"), 0.92)
		print("SBP shot ", id)
	print("SBP_DONE")
	quit()


## Round it on hoof, in the building's frame: from the front, past the letter slot, along the back, out
## between the house and the pen. She looks at the house all the way.
const WAY: Array[Vector2] = [Vector2(6.5, 9), Vector2(9.5, 3), Vector2(10.0, -4), Vector2(8.0, -9.5), Vector2(3.0, -11.5), Vector2(-1.7, -10.5),
	Vector2(-5.5, -10.0), Vector2(-7.4, -6.4), Vector2(-7.4, 1), Vector2(-7.0, 7)]


func _walk(ranch: Node, b: Node3D, player: CharacterBody3D) -> void:
	var rig := ranch.get("_rig") as Node3D
	var start := b.to_global(Vector3(4, 0, 13))
	start.y = float(ranch.get("rnl_world").call("height_at", start.x, start.z)) + 0.1
	player.global_position = start
	rig.global_rotation.y = b.global_rotation.y - 0.1
	for i in 45:
		await process_frame
	print("SBP film from frame ", Engine.get_process_frames())
	var leg := 0
	var stuck := 0.0
	var rest := 0.0
	var last := player.global_position
	for i in 6000:
		await physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		var p := b.to_local(player.global_position)
		while leg < WAY.size() and Vector2(p.x, p.z).distance_to(WAY[leg]) < 0.9:
			leg += 1
			# In the middle of the back she stops and looks.
			if leg == 5:
				rest = 3.5
		if leg >= WAY.size():
			break
		var goal := b.to_global(Vector3(WAY[leg].x, 0, WAY[leg].y))
		var way := goal - player.global_position
		var see := b.to_global(Vector3(-0.5, 0, -2)) - player.global_position
		var look := (Vector2(way.x, way.z).normalized() * (0.0 if rest > 0.0 else 1.0) + Vector2(see.x, see.z).normalized() * 0.9)
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-look.x, -look.y), 0.04)
		# She is steered from where the camera looks: turn the way into its frame.
		var f := Vector3(way.x, 0, way.z).normalized().rotated(Vector3.UP, -rig.global_rotation.y)
		rest -= dt
		var go := 0.0 if rest > 0.0 else 0.62
		for e: Array in [[&"move_right", f.x], [&"move_left", -f.x], [&"move_back", f.z], [&"move_forward", -f.z]]:
			var k := maxf(0.0, float(e[1])) * go
			if k > 0.05:
				Input.action_press(e[0], k)
			else:
				Input.action_release(e[0])
		stuck = stuck + dt if rest <= 0.0 and player.global_position.distance_to(last) < 0.2 * dt else 0.0
		last = player.global_position
		if stuck > 2.0:
			print("SBP STUCK at ", p, " leg ", leg)
			break
	for a: StringName in [&"move_right", &"move_left", &"move_back", &"move_forward"]:
		Input.action_release(a)
	for i in 20:
		await process_frame
	print("SBP film to frame ", Engine.get_process_frames(), " leg ", leg)


## THE SAME PONY IN EACH PLACE, seen by the game's own camera (docs/AREA_STYLE.md, the check before a merge).
func _style(ranch: Node, b: Node3D, player: CharacterBody3D, out: String) -> void:
	var rig := ranch.get("_rig") as Node3D
	var world: Object = ranch.get("rnl_world")
	var spots := {
		"valley": [b.to_global(Vector3(3, 0, 14)), b.to_global(Vector3(0, 0, 0))],
		"backwall": [b.to_global(Vector3(-3.0, 0, -10.5)), b.to_global(Vector3(0.5, 0, 0))],
		"everfree": [Vector3(86, 0, 99), Vector3(86, 0, 120)],
	}
	for id: String in spots:
		var at: Vector3 = spots[id][0]
		var to: Vector3 = spots[id][1]
		at.y = float(world.call("surface_at", at.x, at.z)) + 0.2
		player.global_position = at
		rig.global_rotation.y = atan2(at.x - to.x, at.z - to.z)
		for i in 150:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("style_%s.jpg" % id), 0.92)
	var fac: Node3D = ranch.call("rainbow_factory")
	while Cinematic.is_playing():
		Cinematic.shared(self).skip()
		await process_frame
	fac.call("enter", Vector3(-1.2, 2.9, 25.6), PI)
	for i in 150:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("style_factory.jpg"), 0.92)
	print("SBP style done")


## Ground height and what stands there, a cell a meter, in the building's frame.
func _map(ranch: Node, b: Node3D, player: CharacterBody3D) -> void:
	var space := b.get_world_3d().direct_space_state
	var world: Object = ranch.get("rnl_world")
	var names := {}
	for z in range(4, -26, -1):
		var hs := ""
		var ws := ""
		for x in range(-16, 17):
			var at := b.to_global(Vector3(x, 0, z))
			var h := float(world.call("height_at", at.x, at.z))
			hs += "%5.1f" % (h - b.global_position.y)
			var q := PhysicsShapeQueryParameters3D.new()
			var s := CylinderShape3D.new()
			s.radius = 0.5
			s.height = 1.4
			q.shape = s
			q.transform.origin = Vector3(at.x, h + 1.2, at.z)
			q.exclude = [player.get_rid()]
			var c := "."
			for hit: Dictionary in space.intersect_shape(q, 4):
				var n := hit["collider"] as Node
				var key := String(n.get_path()).trim_prefix("/root/Ranch/")
				if not names.has(key):
					names[key] = char(65 + names.size() % 58)
				c = names[key]
			ws += c
		print("SBP z%4d %s  %s" % [z, ws, hs])
	print("SBP names ", names)
	for n: Node in ranch.find_children("*", "Node3D", true, false):
		var g := b.to_local((n as Node3D).global_position)
		if absf(g.x) < 12.0 and g.z < -30.0 and g.z > -50.0 and not n is CollisionShape3D:
			print("SBP near hill ", ranch.get_path_to(n), " ", g)
	var nav: GDScript = load("res://world/pony_nav.gd")
	print("SBP nav ready ", nav.call("is_ready"), " bakes ", (ranch.get("pony_nav") as Node).get("bakes"))
	for leg: Array in [[Vector3(0, 0, 9), Vector3(1.0, 0, -8)], [Vector3(-8, 0, -6), Vector3(8, 0, -6)], [Vector3(-1.7, 0, -8), Vector3(-13, 0, -5)], [Vector3(0, 0, -10), Vector3(0, 0, -30)]]:
		var from := b.to_global(leg[0] as Vector3)
		var to := b.to_global(leg[1] as Vector3)
		for v: int in 2:
			var q := from if v == 0 else to
			q.y = float(world.call("height_at", q.x, q.z))
			if v == 0:
				from = q
			else:
				to = q
		var way := nav.call("route", from, to) as PackedVector3Array
		var through := 0
		var long := 0.0
		for i in range(1, way.size()):
			long += way[i].distance_to(way[i - 1])
			for k in 20:
				var c := b.to_local(way[i - 1].lerp(way[i], k / 19.0))
				if absf(c.x) < 5.4 and c.z > -2.9 and c.z < 1.8:
					through += 1
		print("SBP nav %s -> %s points %d length %.1f misses the end by %.2f inside the walls %d" % [leg[0], leg[1], way.size(), long, way[-1].distance_to(to) if way.size() > 0 else -1.0, through])
	for x in range(-20, 21, 4):
		var line := ""
		for z in range(-16, -90, -4):
			var at := b.to_global(Vector3(x, 0, z))
			line += "%5.1f" % (float(world.call("height_at", at.x, at.z)) - b.global_position.y - 0.7)
		print("SBP slope x%4d z-16.. %s" % [x, line])
