extends SceneTree
## Where the lake is water: how far the ground lies under its face, a meter to a letter. "." is land, 1 to 9 is that
## many half meters deep; "#" is something solid between the shore path and there, at the height of a pony's eyes.
const Boot := preload("res://scenes/test/ps_boot.gd")
const FACE := 1.2
const EYE := Vector2(72.2, -42.6)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("player") as Node3D).global_position = ranch.call("_ground_point", Vector3(EYE.x, 0, EYE.y))
	for i in 30:
		await physics_frame
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	print("MAP x from 50, a letter a meter")
	for z in range(-46, -8):
		var row := "MAP %4d " % z
		for x in range(50, 92):
			var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 30, z), Vector3(x, -10, z), 1)
			var hit := space.intersect_ray(ray)
			var y: float = hit.position.y if not hit.is_empty() else -9.0
			var deep := FACE - y
			var c := "." if deep < 0.05 else str(clampi(int(deep * 2.0), 0, 9))
			var g: float = (ranch.get("rnl_world") as Object).call("height_at", float(x), float(z))
			var from := Vector3(EYE.x, 2.6, EYE.y)
			var see := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, Vector3(x, 3.6, z), 0xFFFF))
			if c != "." and not see.is_empty():
				c = "#"
			if x == 70 and z == -30:
				print("MAP at 70 -30: ray %.2f height_at %.2f" % [y, g])
			row += c
		print(row)
	print("MAP_DONE")
	quit(0)
