extends SceneTree
## BY EVERY SHUT GATE, BOTH SIDES OF IT (spawner.gd stand_by_gate), in the booted ranch: is there a place, is it on the shut side, how far
## from the gate and from anypony, and can she be seen from in front of it.
##   tools/slot.sh godot --headless --audio-driver Dummy --fixed-fps 30 --path game -s res://scenes/test/gates_eight.gd
##   GATE {region, side, at, on (the region she stands in), gate, near, seen}     GATES_DONE <found> of <asked>
const Boot := preload("res://scenes/test/ps_boot.gd")
const Layers := preload("res://world/collision_layers.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		ranch.set("_lure_t", 1e9)
		await process_frame
	ranch.set("_lure_t", 1e9)
	for i in 60:
		await process_frame
	var sp: Spawner = ranch.get("spawner")
	var regions: Object = ranch.call("_regions_registry")
	var got := 0
	var asked := 0
	var used: Array = []
	for fence: Node in ranch.call("get_region_fences"):
		if fence.call("is_open") or fence.call("region") == null:
			continue
		var id: StringName = fence.call("region").id
		var gate: Vector3 = fence.call("gate_point", -6.0)
		var side: Vector3 = ((fence.call("gate_point", 0.0) as Vector3) - gate).cross(Vector3.UP).normalized()
		# (Whoever the ranch has set down there while it was built stands far off again: every gate begins empty.)
		for p: CharacterBody3D in sp.get_spawned():
			if Vector2(p.global_position.x - gate.x, p.global_position.z - gate.z).length() < 22.0:
				p.global_position = Vector3(0, 60, 400)
		for way: float in [1.0, -1.0]:
			asked += 1
			var her: Node3D = null
			for p: CharacterBody3D in sp.get_spawned():
				if not p in used and p.get_data().spawn_zones.has(id):
					her = p
					break
			if her == null:
				for p: CharacterBody3D in sp.get_spawned():
					if not p in used:
						her = p
						break
			used.append(her)
			var ok: bool = sp.stand_by_gate(her, gate, side * way)
			got += int(ok)
			var at := her.global_position
			var on: Variant = regions.call("region_at", Vector2(at.x, at.z))
			var out: Vector3 = (fence.call("gate_point", 5.0) as Vector3) + Vector3.UP * 1.6
			var hit := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(out, at + Vector3.UP * 1.0, Layers.TERRAIN))
			print("GATE ", JSON.stringify({"region": id, "side": way, "who": her.name, "ok": ok, "at": [snappedf(at.x, 0.1), snappedf(at.y, 0.1), snappedf(at.z, 0.1)] if ok else [],
				"on": on.id if on != null else &"", "gate": snappedf(Vector2(at.x - gate.x, at.z - gate.z).length(), 0.1), "near": snappedf(sp.apart_from(at, her), 0.1), "seen": hit.is_empty()} if ok else {"region": id, "side": way, "ok": false, "why": _why(sp, regions, id, gate + side * way * 7.5)}))
	print("GATES_DONE %d of %d" % [got, asked])
	quit(0)


## What turns the ground round there down, counted.
func _why(sp: Spawner, regions: Object, id: StringName, from: Vector3) -> Dictionary:
	var n := {"looked": 0, "no_room": 0, "wet": 0, "somepony": 0, "a_scene": 0, "other_region": 0, "steep": 0, "prop": 0, "fine": 0}
	var space := root.get_world_3d().direct_space_state
	for i in range(-4, 5):
		for j in range(-4, 5):
			var p := from + Vector3(i * 1.5, 0, j * 1.5)
			n.looked += 1
			var of: Variant = regions.call("region_at", Vector2(p.x, p.z))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 40, p + Vector3.DOWN * 60, Layers.WORLD))
			if of == null or of.id != id: n.other_region += 1
			elif preload("res://world/open_ground.gd").room(p.x, p.z) < 1.4: n.no_room += 1
			elif sp._dry_from(p) > 0.0: n.wet += 1
			elif sp._too_close(p, 12.0): n.somepony += 1
			elif sp._by_a_scene(p) < Spawner.SCENE_APART: n.a_scene += 1
			elif hit.is_empty() or (hit["normal"] as Vector3).y < 0.88 or not sp._level_round(hit["position"]): n.steep += 1
			elif sp._blocked_by_prop(space, hit["position"]): n.prop += 1
			else: n.fine += 1
	return n
