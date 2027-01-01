extends SceneTree
## WHAT IS IN THE WAY AT A GATE, in the booted ranch (followers left behind, 2026-12-31): a map of the ground round each gate, for a pony of
## the line and for you, what each solid thing in it is, and what puts a pony back who walks to a given spot.
##   tools/slot.sh godot --headless --audio-driver Dummy --fixed-fps 30 --path game -s res://scenes/test/ground_probe.gd -- [--regions=lake,everfree]
##       [--from=32.14,-51.38 --to=33.23,-52.35]
##   MAP rows from 14 m before the gate to 14 m behind it, 0.5 m a letter:  . free  p solid to a pony only  y to you only  # to both
##   THING {what, where, layer}     BACK {tick, from, to, by}      GROUND_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Layers := preload("res://world/collision_layers.gd")
var ranch: Node
var player: CharacterBody3D
var _before := Vector3.INF


func _initialize() -> void:
	_run.call_deferred()


func _ground(p: Vector3) -> Vector3:
	var hit := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 25, p + Vector3.DOWN * 30, Layers.TERRAIN))
	return hit.position if not hit.is_empty() else p


func _solid(at: Vector3, mask: int, radius: float) -> Array:
	var s := SphereShape3D.new()
	s.radius = radius
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.transform = Transform3D(Basis(), at + Vector3.UP * (radius + 0.45))
	q.collision_mask = mask & ~Layers.TERRAIN
	return root.get_world_3d().direct_space_state.intersect_shape(q, 6).filter(func(h: Dictionary) -> bool: return not h.collider is CharacterBody3D)


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	var arg := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	for f: Node in ranch.call("get_region_fences"):
		if f.call("region") != null:
			(ranch.get("_game_state").get("unlocks") as Array).append(String(f.call("region").call("permit_id")))
	ranch.set("_interactive", false)
	ranch.call("_apply_permits")
	ranch.set("_interactive", true)
	player = ranch.get("player")
	for i in 60:
		await physics_frame
	for fence: Node in ranch.call("get_region_fences"):
		if fence.call("region") == null or not String(fence.call("region").id) in String(arg.get("regions", "lake,everfree")).split(","):
			continue
		var mid: Vector3 = fence.call("gate_point", 0.0)
		var out: Vector3 = ((fence.call("gate_point", 5.0) as Vector3) - mid) * Vector3(1, 0, 1) / 5.0
		var side := out.cross(Vector3.UP)
		print("MAP %s gate at %s, out %s, side %s" % [fence.call("region").id, mid.snappedf(0.1), out.snappedf(0.01), side.snappedf(0.01)])
		var things := {}
		for i in range(28, -29, -1):
			var row := ""
			var low := INF
			var high := -INF
			for j in range(-20, 21):
				var p := _ground(mid + out * i * 0.5 + side * j * 0.5)
				low = minf(low, p.y)
				high = maxf(high, p.y)
				var hers := _solid(p, Layers.PONY_WALKABLE, 0.35)
				var yours := _solid(p, player.collision_mask, 0.35)
				for h: Dictionary in hers + yours:
					var k := str((h.collider as Node).get_path()).trim_prefix("/root/")
					if not things.has(k):
						things[k] = [p.snappedf(0.1), (h.collider as CollisionObject3D).collision_layer, 0]
					things[k][2] += 1
				row += "#" if not hers.is_empty() and not yours.is_empty() else "p" if not hers.is_empty() else "y" if not yours.is_empty() else "."
			print("MAP %+5.1f %s  y %.1f to %.1f" % [i * 0.5, row, low, high])
		for k: String in things:
			print("THING %s at %s layer %d in %d cells" % [k.right(90), things[k][0], things[k][1], things[k][2]])
	if arg.has("from"):
		var a := String(arg.from).split_floats(",")
		var b := String(arg.to).split_floats(",")
		var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
		p.setup(load("res://data/ponies/bonbon.tres"))
		p.collision_mask = Layers.PONY_WALKABLE
		ranch.add_child(p)
		p.global_position = _ground(Vector3(a[0], 1.5, a[1])) + Vector3.UP * 0.1
		var goal := _ground(Vector3(b[0], 1.5, b[1]))
		p.start_following(player)
		var marks: Array[Node] = []
		for late: bool in [false, true]:
			var n := Mark.new()
			n.her = p
			n.process_physics_priority = 100000 if late else -100000
			ranch.add_child(n)
			marks.append(n)
		for t in 240:
			p.follow_point(goal, 0.0)
			p.set(&"_set_back", 0)
			await physics_frame
			if t < 60 or t > 100:
				continue
			var hits: Array = []
			for i in p.get_slide_collision_count():
				var c := p.get_slide_collision(i)
				hits.append("%s n %s d %.3f" % [str((c.get_collider() as Node).get_path()).right(60), c.get_normal().snappedf(0.01), c.get_depth()])
			var touching: Array = []
			var shaper := p.find_children("*", "CollisionShape3D", false, false)
			for c: CollisionShape3D in shaper:
				if c.disabled or c.shape == null:
					continue
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = c.shape
				q.transform = c.global_transform
				q.collision_mask = p.collision_mask
				q.exclude = [p.get_rid()]
				q.margin = 0.02
				for h: Dictionary in root.get_world_3d().direct_space_state.intersect_shape(q, 8):
					touching.append("%s shape %d layer %d" % [str((h.collider as Node).get_path()).right(50), h.shape, (h.collider as CollisionObject3D).collision_layer])
				var rest := root.get_world_3d().direct_space_state.get_rest_info(q)
				if not rest.is_empty():
					touching.append("rest at %s n %s" % [(rest.point as Vector3).snappedf(0.01), (rest.normal as Vector3).snappedf(0.01)])
			if t < 74:
				print("TOUCH %d %s" % [t, touching])
			print("BACK %d start %s end %s vel %s floor %s wall %s hits %s" % [t, marks[0].at.snappedf(0.001), marks[1].at.snappedf(0.001), p.velocity.snappedf(0.01), p.is_on_floor(), p.is_on_wall(), hits])
	print("GROUND_DONE")
	quit(0)


class Mark extends Node:
	var her: Node3D
	var at := Vector3.ZERO
	func _physics_process(_delta: float) -> void:
		at = her.global_position
