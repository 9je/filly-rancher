extends SceneTree
## EVERYTHING THAT WALKS, HOPS OR FLIES OFF BY ITSELF in odd_more.gd, odd_things.gd, show_finds.gd and swarm.gd, set going for real,
## and looked at every frame: is anything solid where it is? (Owner 2026-12-26, Q7: "they walk through a rock". The same against
## everything DRAWN: test/test_show_walks.gd.)   -- [--only=band] [--frames=<abs> --every=0.2]   WALK_BAD, WALKS_DONE
const Layers := preload("res://world/collision_layers.gd")
const Finds := preload("res://world/show_finds.gd")
const Ground := preload("res://world/open_ground.gd")
var ranch: Node
var player: CharacterBody3D
var odd: Node3D
var only := ""
var mask := Layers.WORLD | Layers.PROPS
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await physics_frame


## Follows `who` for `secs`: every one that is there, a ball of `r` about its middle.
func _watch(what: String, who: Callable, secs: float, r: float, lift: float, not_: Array[Node] = [], free_from := 0.0) -> void:
	var space := player.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = r
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = mask
	q.exclude = [player.get_rid()]
	var hit := {}
	var gone := 0.0
	var least := INF
	var last := {}
	var seen := 0
	var leap := 0.0
	var leapt := ""
	var first := {}
	for i in int(secs * 60.0):
		await physics_frame
		for v: Variant in who.call():
			if not is_instance_valid(v) or not (v as Node3D).is_visible_in_tree():
				continue
			var n := v as Node3D
			if not first.has(n):
				first[n] = n.global_position
			seen += 1
			var p := n.global_position
			if last.has(n):
				gone += p.distance_to(last[n])
				if p.distance_to(last[n]) > leap:
					leap = p.distance_to(last[n])
					leapt = "%s at %.2f s" % [n.name, i / 60.0]
			last[n] = p
			# (Out of a hollow in a tree: it is in the tree.)
			if p.distance_to(first[n]) < free_from:
				continue
			var floor_ := (ranch.call("_ground_point", p) as Vector3).y
			if p.y - floor_ < 2.0:
				least = minf(least, Ground.room(p.x, p.z))
			q.transform.origin = p + Vector3(0, maxf(lift, floor_ + r + 0.12 - p.y), 0)
			for h: Dictionary in space.intersect_shape(q, 4):
				var c: Node = h.collider
				if not_.any(func(x: Node) -> bool: return x == c or x.is_ancestor_of(c)) or c.is_in_group(&"terrain") or "errain" in String(c.name):
					continue
				var key := String(ranch.get_path_to(c))
				if not hit.has(key):
					hit[key] = [p, first[n], i / 60.0]
		if i % 15 == 0 and cam != null and not last.is_empty():
			var lead: Node3D = null
			for n: Variant in last:
				if is_instance_valid(n) and lead == null:
					lead = n
			if lead != null:
				var to := lead.global_position
				var from := to + Vector3(2.5, 3.2, 5.5)
				cam.global_position = cam.global_position.lerp(from, 0.25) if cam.global_position.distance_to(from) < 14.0 else from
				cam.look_at(to)
	print("WALK %s %s seen %d, went %.0f m, longest step %.2f (%s), least room %.1f %s" % ["BAD" if not hit.is_empty() or seen == 0 else "ok", what, seen, gone, leap, leapt, least, hit])


func _at(id: String, off := Vector3(0, 0, 1.4), of := "odd") -> Node3D:
	var from: Object = odd if of == "odd" else odd.get("finds")
	var at := (from.get("AT") as Dictionary)[id] as Vector2
	ranch.call("_place_player", ranch.call("_ground_point", Vector3(at.x, 0, at.y + 8.0)) + Vector3(0, 0.1, 0), 0.0)
	for i in 30:
		odd.call("tick", 0, 1)
		await physics_frame
	var n := (odd.get("_nodes") if of == "odd" else from.get("up") as Dictionary).get(id) as Node3D
	if n == null:
		print("WALK BAD %s never stood" % id)
		return null
	ranch.call("_place_player", ranch.call("_ground_point", n.to_global(off)) + Vector3(0, 0.1, 0), 0.0)
	await _wait(0.4)
	return n


func _want(id: String) -> bool:
	return only == "" or only == id


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	odd = ranch.call("odd_things")
	var more: Node = odd.get("more")
	var finds: Node3D = odd.get("finds")
	await _wait(1.0)
	paused = false
	if DisplayServer.get_name() != "headless":
		cam = Camera3D.new()
		cam.fov = 55.0
		root.add_child(cam)
		cam.make_current()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	if _want("band"):
		var n := await _at("band", Vector3(-1.2, 0, -1.0))
		for i in 5:
			odd.set("_busy", {})
			more.call("use", "band", n)
			await _wait(0.2)
		await _watch("band", func() -> Array: return more.get("_file"), 20.0, 0.2, 0.0)
	if _want("hen"):
		var n := await _at("hen")
		for i in 2:
			more.call("use", "hen", n)
			await _watch("hen", func() -> Array: return [n.get_node(^"Hen")], 2.6, 0.2, 0.25)
	if _want("letter"):
		var n := await _at("letter")
		for i in 3:
			more.call("use", "letter", n)
			await _watch("letter", func() -> Array: return [n.get_node(^"Letter")], 4.2, 0.12, 0.15)
	if _want("stone"):
		var n := await _at("stare", Vector3(0, 0, 3.5), "finds")
		finds.set("_bird", 2)
		finds.call("_beaten", n)
		for k: String in ["Stone0", "Stone1"]:
			var f := (n.get_node(k) as Node3D).global_position
			var way: Vector3 = Ground.way_out(f, ((f - n.global_position) * Vector3(1, 0, 1)).normalized(), 11.0, 0.75, player.get_world_3d().direct_space_state, Callable(odd, "_g"))
			print("WALK way of %s from %s: %s, clear %s, room there %.1f" % [k, f, way, Ground.clear(f, f + way * 11.0, 0.75), Ground.room(f.x, f.z)])
		await _watch("freed", func() -> Array: return [n.get_node(^"Stone0"), n.get_node(^"Stone1")], 6.5, 0.2, 0.25, [n])
	if _want("tank"):
		var n := await _at("tank", Vector3(1.2, 0, 1.0), "finds")
		(ranch.call("get_story") as Object).call("set_var", "tank_day", -20)
		await _watch("tank", func() -> Array: return [n.get_node(^"Tank")], 1.0, 0.25, 0.3, [n])
		finds.call("_go_up", n.get_node(^"Tank"))
		await _watch("tank and you, aloft", func() -> Array: return [n.get_node(^"Tank"), player], 9.5, 0.35, 0.6, [n])
	if _want("ball"):
		var n := await _at("ball")
		odd.set("_balls", 2)
		var had := odd.get_children()
		print("WALK hollow at %s looks %s" % [n.global_position, n.global_basis.z])
		odd.call("_ball_emergency")
		await _watch("balls", func() -> Array: return odd.get_children().filter(func(c: Node) -> bool: return not c in had and c is Node3D and not c is AudioStreamPlayer3D), 5.0, 0.12, 0.05, [], 0.6)
	if _want("cake"):
		var n := await _at("cannon", Vector3(0, 0, -1.6))
		more.set("_times", {"cannon": 1})
		more.call("use", "cannon", n)
		await _wait(1.0)
		await _watch("cupcake", func() -> Array: return odd.get_children().filter(func(c: Node) -> bool: return "upcake" in String(c.name) or "upcake" in String(c.scene_file_path)), 2.4, 0.12, 0.05, [n], 1.0)
	if _want("derpy"):
		var n := await _at("muffin")
		odd.call("_eat")
		await _watch("derpy", func() -> Array: return n.get_children().filter(func(c: Node) -> bool: return c is StageActor), 7.0, 0.3, 0.6, [n])
	if _want("phoenix"):
		var n := await _at("phoenix", Vector3(0, 0, 1.6), "finds")
		finds.call("_rise", n, n.global_position)
		await _watch("phoenix", func() -> Array: return [n.get_node(^"Phoenix") if n.has_node(^"Phoenix") else null], 5.2, 0.35, 0.0, [n])
	if _want("bats"):
		mask |= Layers.CANOPY
		var at := Finds.AT.bats as Vector2
		ranch.call("_place_player", ranch.call("_ground_point", Vector3(at.x, 0, at.y + 2.6)) + Vector3(0, 0.1, 0), 0.0)
		StageActor.at_hand(&"fluttershy")
		for i in 400:
			finds.call("tick", 3, 1)
			await physics_frame
			if (finds.get("up") as Dictionary).has("bats"):
				break
		var n := (finds.get("up") as Dictionary).get("bats") as Node3D
		if n == null:
			print("WALK BAD bats never stood")
		else:
			finds.call("_look_up", n)
			await _wait(2.4)
			finds.call("_look_up", n)
			await _watch("bats", func() -> Array: return [n.get_node(^"Bat0"), n.get_node(^"Bat1"), n.get_node(^"Bat2")], 3.0, 0.2, 0.0, [], 3.0)
			await _watch("flutterbat", func() -> Array: return [n.get_node_or_null(^"Her")], 6.0, 0.4, 0.8, [], 3.0)
	if _want("swarm"):
		await _swarm()
	print("WALKS_DONE")
	quit()


func _swarm() -> void:
	var s: Node3D = null
	for c in ranch.get_children():
		if c.name == "Swarm":
			s = c
	if s == null:
		print("WALK BAD no Swarm node")
		return
	s.set_physics_process(false)
	s.set_process(false)
	var laid: Array = s.get("LAID")
	var holder := Node3D.new()
	root.add_child(holder)
	var ball := SphereShape3D.new()
	ball.radius = 0.5
	for i in laid.size():
		var from: Vector3 = s.call("_g", laid[i].at)
		for k in (laid[i].flits as Array).size():
			var to: Vector3 = s.call("_g", laid[i].flits[k])
			var a := from + Vector3(0, 0.55, 0)
			var b := to + Vector3(0, 0.55, 0)
			var n := Node3D.new()
			holder.add_child(n)
			var by: Vector3 = s.call("flown_by", i, k, a, b)
			n.create_tween().tween_method(func(q: float) -> void:
				n.global_position = (load("res://world/parasprites.gd") as Script).call("on_way", a, by, b, q) + Vector3(0, sin(q * PI) * 3.4, 0), 0.0, 1.0, 1.5)
			ranch.call("_place_player", to + Vector3(0, 0.1, 3), 0.0)
			await _watch("%s, flight %d" % [laid[i].id, k], func() -> Array: return [n], 1.45, 0.5, 0.0)
			n.queue_free()
			from = to
