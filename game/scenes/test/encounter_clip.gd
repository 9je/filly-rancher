extends SceneTree
## THE PERSONALITY SCENES, PLAYED (docs/ENCOUNTERS.md). One scene per run, played with real
## input (the move keys, the rig turned toward where she is, E at the tree), on the game camera.
##   --scene=race   a show-off at the North Meadow: she rears, points, races; the player wins
##   --scene=seek   an escape artist by the east houses: hide and seek, three finds
##   --scene=buck   a glutton under a Sweet Apple tree: buck it, she eats the apples
## Then a few seconds of her setting off home on her own.
## Run: gpu run [--write-movie <dir>/f.png --fixed-fps 30] -s res://scenes/test/encounter_clip.gd
##   -- --out=<abs dir> --scene=<name>     (prints CLIP_START/CLIP_END <frame>, writes done.png)
const BootIntentScript := preload("res://world/boot_intent.gd")
const GeneratorScript := preload("res://systems/pony_generator.gd")
const LayersScript := preload("res://world/collision_layers.gd")
var out := ""
var scene := "race"
var ranch: Node
var player: Node3D
var hunt: Hunt
var frame := 0
var staged: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--scene="):
			scene = a.substr(8)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


var watch: Node3D = null


func _process(_delta: float) -> bool:
	frame += 1
	if watch != null and is_instance_valid(watch) and frame % 30 == 0 and hunt != null:
		var st: Dictionary = hunt.encounters._state.get(watch.get_instance_id(), {})
		print("ENC_T f=%d phase=%s n=%s pony=%s player=%s dash=%s" % [frame, st.get("phase", "-"),
			st.get("n", "-"), watch.global_position.snapped(Vector3.ONE * 0.1),
			player.global_position.snapped(Vector3.ONE * 0.1), watch.call("is_dashing")])
	return false


func _ground(p: Vector3) -> Vector3:
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 30, 0), p + Vector3(0, -60, 0),
		LayersScript.TERRAIN)
	var hit := space.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else p


func _spawn(seed_value: int, id: StringName, at: Vector3, quirk: StringName) -> Node3D:
	var reg: PonyRegistry = ranch.get("spawner").call("_registry_for_stock")
	var data: PonyData = reg.by_id(id)
	var look: Dictionary = GeneratorScript.generate(seed_value).to_dict()
	var pony: Node3D = ranch.get("spawner").call("spawn_guest", data, look, _ground(at) + Vector3(0, 0.2, 0), 6.0)
	pony.set(&"quirk", quirk)
	staged.append(pony)
	return pony


func _aim(dir: Vector3) -> void:
	var rc := ranch.get("_rig") as Node3D
	if rc != null and dir.length_squared() > 0.001:
		var want := atan2(-dir.x, -dir.z)
		rc.rotation.y = lerp_angle(rc.rotation.y, want, 0.12)


## Walk (or run) toward `target` until within `near` m or `cap` physics frames.
func _go(target_of: Callable, near: float, cap: int, run := false) -> void:
	if run:
		Input.action_press(&"sprint")
	for i in cap:
		var t: Vector3 = target_of.call()
		var to := t - player.global_position
		to.y = 0.0
		if to.length() <= near:
			break
		_aim(to)
		Input.action_press(&"move_forward")
		await physics_frame
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")


func _idle(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 1200:
		await process_frame
		ranch = current_scene
		if ranch != null and bool(ranch.get("boot_done")) and i > 30:
			break
	for i in 60:
		await process_frame
	var cs: Node = ranch.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	var story: Object = ranch.call("get_story")
	if story != null:
		story.call("set_flag", "arrival_flyover")
	for i in 10:
		await process_frame
	for c in root.get_children():
		if c.has_method("skip") and c.has_method("play"):
			c.call("skip")
	var lp: Node = ranch.get("letter_panel")
	if lp != null and bool(lp.call("is_open")):
		lp.call("close")
	paused = false
	player = ranch.get("player")
	hunt = ranch.get("hunt")
	var people: Node = ranch.get("people")
	if people != null:
		people.get("library").call("mark_seen", &"marigold_arrival")
	hunt.ponies = func() -> Array: return staged.filter(func(p): return is_instance_valid(p))
	for p in ranch.get("spawner").call("get_spawned"):
		p.visible = false
		p.set_physics_process(false)
	var won := [false]
	hunt.won_over.connect(func(_p: Node3D, _i: PonyInstance) -> void: won[0] = true)

	var pony: Node3D
	var start: Vector3
	match scene:
		"race":
			start = _ground(Vector3(-34, 0, -92))
			pony = _spawn(5101, &"stock_bold", start + Vector3(0, 0, -16), &"showoff")
		"seek":
			start = _ground(Vector3(80, 0, -80))
			pony = _spawn(5202, &"stock_bold", start + Vector3(2, 0, -11), &"escapee")
		"buck":
			var world: Node = ranch.get("rnl_world")
			var tree: Vector3 = world.call("tree_near", Vector3(-52, 0, 44), 30.0)
			print("BUCK tree ", tree)
			pony = _spawn(5303, &"stock_bold", tree + Vector3(3, 0, 2), &"glutton")
			start = _ground(tree + Vector3(3, 0, 17))
	player.global_position = start + Vector3(0, 0.3, 0)
	player.set("velocity", Vector3.ZERO)
	var face := pony.global_position - start
	face.y = 0.0
	(ranch.get("_rig") as Node3D).rotation.y = atan2(-face.x, -face.z)
	watch = pony
	await _idle(40)
	print("CLIP_START ", frame)
	var enc: Encounters = hunt.encounters
	match scene:
		"race":
			# Walk up while she waves; then run for the flags.
			await _go(func() -> Vector3: return pony.global_position, 5.5, 400)
			for i in 120:
				await physics_frame
				if StringName(enc.state_of(pony)["phase"]) == &"race_run":
					break
			var finish: Vector3 = enc.state_of(pony)["spot"]
			await _go(func() -> Vector3: return finish, 1.0, 400, true)
		"seek":
			for round in 4:
				await _idle(50)
				if won[0]:
					break
				await _go(func() -> Vector3:
					if not is_instance_valid(pony):
						return player.global_position
					return pony.global_position, 1.6, 500, true)
				await _idle(20)
				if won[0]:
					break
		"buck":
			await _idle(60)
			var tree: Vector3 = enc.state_of(pony)["spot"]
			var side: Vector3 = (tree - pony.global_position)
			side.y = 0.0
			side = side.normalized().rotated(Vector3.UP, PI * 0.5)
			var beside := tree + side * 1.9
			await _go(func() -> Vector3: return beside + side * 4.0, 1.5, 300)
			await _go(func() -> Vector3: return beside, 0.8, 300)
			print("BUCK at ", player.global_position, " tree ", tree)
			var space := (ranch as Node3D).get_world_3d().direct_space_state
			for h: float in [0.3, 0.8, 1.5]:
				var q := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, h, 0), tree + Vector3(0, h, 0), 0xFFFFFFFF)
				q.exclude = [player.get_rid()]
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					var c: Object = hit["collider"]
					var shp: Object = (c as CollisionObject3D).shape_owner_get_owner((c as CollisionObject3D).shape_find_owner(int(hit["shape"]))) if c is CollisionObject3D else null
					print("BUCK_BLOCK h=", h, " at ", hit["position"], " by ", c, " ", (c as Node).get_path() if c is Node else "", " shape ", shp, " ", (shp as CollisionShape3D).shape if shp is CollisionShape3D else "", " xf ", (shp as Node3D).global_position if shp is Node3D else "")
				else:
					print("BUCK_CLEAR h=", h)
			await _idle(10)
			var ev := InputEventAction.new()
			ev.action = &"interact"
			ev.pressed = true
			Input.parse_input_event(ev)
			Input.action_press(&"interact")
			await _idle(3)
			Input.action_release(&"interact")
			for i in 600:
				await physics_frame
				if won[0]:
					break
	print("ENC won=", won[0], " phase=", enc.state_of(pony)["phase"] if is_instance_valid(pony) else "-")
	# A few seconds of her setting off home.
	await _idle(150)
	print("CLIP_END ", frame)
	root.get_texture().get_image().save_png(out.path_join("done.png"))
	print("CLIP_OK")
	quit(0)
