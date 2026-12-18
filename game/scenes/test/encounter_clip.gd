extends SceneTree
## THE PERSONALITY SCENES, PLAYED (docs/ENCOUNTERS.md). One scene per run, played with real
## input (the move keys, the rig turned toward where she is, E at the tree), on the game camera.
##   --scene=race   a show-off at the North Meadow: she rears, points, races; the player wins
##   --scene=seek   an escape artist by the east houses: hide and seek, three finds
##   --scene=buck   a glutton under a Sweet Apple tree: buck it, she eats the apples
##   --scene=stars  a night owl at night: sit beside her, three shooting stars
##   --scene=friends a social pony: alone she sulks, then tags along to meet a pony
##   --scene=sparkle a sparkler: catch three of her sparkles under the rings
##   --scene=treats a glutton with no tree near: toss her three treats
## Then a few seconds of her setting off home on her own.
## Run: gpu run [--write-movie <dir>/f.png --fixed-fps 30] -s res://scenes/test/encounter_clip.gd
##   -- --out=<abs dir> --scene=<name>     (prints CLIP_START/CLIP_END <frame>, writes done.png)
const BootIntentScript := preload("res://world/boot_intent.gd")
const GeneratorScript := preload("res://systems/pony_generator.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const PonyTraitsScript := preload("res://systems/pony_traits.gd")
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
		print("ENC_T f=%d phase=%s stir=%.2f n=%s pony=%s player=%s dash=%s" % [frame, st.get("phase", "-"), float(st.get("stir", 0.0)),
			st.get("n", "-"), watch.global_position.snapped(Vector3.ONE * 0.1),
			player.global_position.snapped(Vector3.ONE * 0.1), watch.call("is_dashing")],
			" look=", hunt.encounters._looking_at(watch.global_position), " rig=", snappedf((ranch.get("_rig") as Node3D).rotation.y, 0.01))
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
	var best := INF
	var stuck := 0
	var side := 0
	for i in cap:
		var t: Vector3 = target_of.call()
		var to := t - player.global_position
		to.y = 0.0
		if to.length() <= near:
			break
		# Blocked (a fence, a hedge): walk round it, sidestepping as a player would.
		if to.length() < best - 0.05:
			best = to.length()
			stuck = 0
		else:
			stuck += 1
		if stuck > 25 and side == 0:
			side = 50
		if side > 0:
			side -= 1
			_aim(to.rotated(Vector3.UP, -1.2))
			if side == 0:
				stuck = 0
				best = INF
		else:
			_aim(to)
		Input.action_press(&"move_forward")
		await physics_frame
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")


func _press_interact() -> void:
	await _press(&"interact")


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.action_press(action)
	await _idle(3)
	Input.action_release(action)


## Open grass with no tree within `r` m, near `want`.
func _treeless(want: Vector3, r: float) -> Vector3:
	var world: Node = ranch.get("rnl_world")
	for ring in 12:
		for k in 8:
			var p := want + Vector3(cos(k * 0.785), 0, sin(k * 0.785)) * (ring * 6.0)
			if (world.call("tree_near", p, r) as Vector3) == Vector3.INF:
				return _ground(p)
	return _ground(want)


func _idle(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	# Headless (a logic check, no frames): still a played game, so the interact verb runs.
	if DisplayServer.get_name() == "headless":
		BootIntentScript.bot = true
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
	# Past the first catch (that one is the trust-ring tutorial, hunt.gd first_easy).
	hunt.first_easy = func() -> bool: return false
	for p in ranch.get("spawner").call("get_spawned"):
		p.visible = false
		p.set_physics_process(false)
	var won := [false]
	hunt.won_over.connect(func(_p: Node3D, _i: PonyInstance) -> void: won[0] = true)

	if scene == "probe":
		for zi in range(20, 116, 4):
			var row := "z=%4d " % zi
			for xi in range(-24, 40, 3):
				row += "%5.1f" % _ground(Vector3(xi, 0, zi)).y
			print(row)
		quit(0)
		return
	if scene == "stars":
		var w: Object = ranch.get("_world")
		w.call("pin", WorldStateScript.Phase.NIGHT, WorldStateScript.Weather.CLEAR)
		var sky: Node = ranch.get("sky_rig")
		if sky != null and sky.has_method("apply_immediately"):
			sky.call("apply_immediately", w)
		PonyTraitsScript.night = true
		PonyTraitsScript.dusk = false
	var pony: Node3D
	var start: Vector3
	var friend: Node3D = null
	match scene:
		"race":
			# The open grass east of the orchard (the North Meadow is undressed: 2026-12-18 clip).
			start = _ground(Vector3(-14, 0, 58))
			pony = _spawn(5101, &"stock_bold", start + Vector3(0, 0, -16), &"showoff")
		"seek":
			start = _ground(Vector3(80, 0, -80))
			pony = _spawn(5202, &"stock_bold", start + Vector3(2, 0, -18), &"escapee")
		"buck":
			var world: Node = ranch.get("rnl_world")
			var tree: Vector3 = world.call("tree_near", Vector3(-52, 0, 44), 30.0)
			print("BUCK tree ", tree)
			pony = _spawn(5303, &"stock_bold", tree + Vector3(3, 0, 2), &"glutton")
			start = _ground(tree + Vector3(3, 0, 17))
		"creep":
			var world: Node = ranch.get("rnl_world")
			var tree: Vector3 = world.call("tree_near", Vector3(-52, 0, 30), 30.0)
			print("CREEP tree ", tree)
			pony = _spawn(5404, &"stock_bold", tree + Vector3(1.5, 0, -1.5), &"skittish")
			start = _ground(tree + Vector3(2, 0, 16))
		"tiptoe":
			var world: Node = ranch.get("rnl_world")
			var tree: Vector3 = world.call("tree_near", Vector3(-52, 0, 30), 30.0)
			print("TIPTOE tree ", tree)
			pony = _spawn(5505, &"stock_bold", tree + Vector3(1, 0, 1.5), &"sleepy")
			start = _ground(tree + Vector3(2, 0, 17))
		"flower":
			# On the river's west bank, south of town.
			start = _ground(Vector3(-9, 0, 98))
			pony = _spawn(5606, &"stock_bold", Vector3(-4, 0, 84), &"loner")
		"stars":
			start = _ground(Vector3(-14, 0, 58))
			pony = _spawn(5707, &"stock_bold", start + Vector3(0, 0, -14), &"night_owl")
		"friends":
			start = _ground(Vector3(-14, 0, 58))
			pony = _spawn(5808, &"stock_bold", start + Vector3(0, 0, -12), &"social")
			# Somepony to meet, sitting on her own a little way off.
			friend = _spawn(5909, &"stock_bold", start + Vector3(14, 0, -22), &"loner")
		"sparkle":
			start = _ground(Vector3(-14, 0, 58))
			pony = _spawn(6010, &"stock_bold", start + Vector3(0, 0, -14), &"sparkler")
		"treats":
			var open := _treeless(Vector3(-14, 0, 58), 32.0)
			print("TREATS open ", open)
			pony = _spawn(6111, &"stock_bold", open, &"glutton")
			start = _ground(open + Vector3(0, 0, 14))
			var gs: Object = ranch.get("_game_state")
			(gs.get("inventory") as Inventory).add(&"apple", 5)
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
		"creep":
			# Walk up till she is in the game, then turn your back and wait; glance back once.
			await _go(func() -> Vector3: return pony.global_position, 12.0, 300)
			await _idle(30)
			var rc := ranch.get("_rig") as Node3D
			var face_away := rc.rotation.y + PI
			for i in 50:
				rc.rotation.y = lerp_angle(rc.rotation.y, face_away, 0.12)
				await physics_frame
			for i in 150:
				await physics_frame
			# A look back: she freezes.
			var back_at := rc.rotation.y + PI
			for i in 40:
				rc.rotation.y = lerp_angle(rc.rotation.y, back_at, 0.14)
				await physics_frame
			await _idle(50)
			for i in 40:
				rc.rotation.y = lerp_angle(rc.rotation.y, back_at + PI, 0.14)
				await physics_frame
			for i in 600:
				await physics_frame
				if won[0]:
					break
		"tiptoe":
			# First trot straight up (she wakes and huffs off to another tree), then tiptoe.
			await _go(func() -> Vector3: return pony.global_position, 3.0, 400)
			await _idle(150)
			for round in 3:
				await _go(func() -> Vector3: return pony.global_position, 8.5, 400)
				Input.action_press(&"sneak")
				await _go(func() -> Vector3: return pony.global_position, 1.4, 700)
				Input.action_release(&"sneak")
				await _idle(30)
				if won[0]:
					break
				await _idle(90)
		"flower":
			# A calm walk up (sneak held): empty-hoofed, she turns away.
			Input.action_press(&"sneak")
			await _go(func() -> Vector3: return pony.global_position, 2.6, 1200)
			Input.action_release(&"sneak")
			await _idle(70)
			var fl: Node3D = null
			for f: Variant in enc.state_of(pony)["props"]:
				if f != null and is_instance_valid(f) and (fl == null or (f as Node3D).global_position.distance_to(player.global_position) < fl.global_position.distance_to(player.global_position)):
					fl = f
			if fl != null:
				var at := fl.global_position
				await _go(func() -> Vector3: return at, 0.8, 900)
				print("FLOWER at ", at, " player ", player.global_position, " offer=", enc.offer("E"), " menus_ok=", ranch.call("_no_other_menu_open"), " act=", ranch.call("current_interaction"), " palace=", ranch.get("_in_palace"), " inter=", ranch.get("_interactive"))
				await _press_interact()
				print("FLOWER held=", enc.state_of(pony)["held"])
				await _idle(30)
				await _go(func() -> Vector3: return pony.global_position, 2.0, 900)
				await _idle(10)
				print("FLOWER give offer=", enc.offer("E"))
				await _press_interact()
				for i in 300:
					await physics_frame
					if won[0]:
						break
	match scene:
		"stars":
			# Walk up beside her (not in front: she is looking out), sit still and watch.
			var side := (pony.global_position - player.global_position).normalized().cross(Vector3.UP)
			await _go(func() -> Vector3: return pony.global_position + side * 1.9, 0.6, 600)
			await _idle(5)
			# The camera looks past her, a little up: her and the sky in one shot.
			var to_her := pony.global_position - player.global_position
			var rc := ranch.get("_rig") as Node3D
			var want := atan2(-to_her.x, -to_her.z) + 0.5
			for i in 40:
				rc.rotation.y = lerp_angle(rc.rotation.y, want, 0.12)
				await physics_frame
			for i in 900:
				await physics_frame
				if won[0]:
					break
		"friends":
			# Up to her alone: she sulks; hang about; then she tags along to the other pony.
			await _go(func() -> Vector3: return pony.global_position, 4.0, 400)
			for i in 300:
				await physics_frame
				if StringName(enc.state_of(pony)["phase"]) == &"friends_tag":
					break
			await _idle(30)
			var meet := friend.global_position
			await _go(func() -> Vector3: return meet, 3.0, 900)
			# Turn round to watch them meet.
			var rc := ranch.get("_rig") as Node3D
			for i in 400:
				var to := pony.global_position - player.global_position
				rc.rotation.y = lerp_angle(rc.rotation.y, atan2(-to.x, -to.z), 0.06)
				await physics_frame
				if won[0]:
					break
		"sparkle":
			await _go(func() -> Vector3: return pony.global_position, 7.0, 400)
			for i in 1800:
				if won[0]:
					break
				var mote: Dictionary = enc.state_of(pony).get("mote", {})
				if not mote.is_empty():
					var to: Vector3 = mote["to"]
					await _go(func() -> Vector3: return to, 0.6, 120, true)
				# Keep her and the sky in view.
				var rc := ranch.get("_rig") as Node3D
				var th := pony.global_position - player.global_position
				rc.rotation.y = lerp_angle(rc.rotation.y, atan2(-th.x, -th.z), 0.05)
				await physics_frame
		"treats":
			# Walk up; she comes sniffing; a little walk with her trotting after; three treats.
			await _go(func() -> Vector3: return pony.global_position, 4.0, 400)
			await _idle(40)
			var rc := ranch.get("_rig") as Node3D
			for k in 3:
				for i in 25:
					var to := pony.global_position - player.global_position
					rc.rotation.y = lerp_angle(rc.rotation.y, atan2(-to.x, -to.z), 0.15)
					await physics_frame
				await _press(&"treat")
				await _idle(45)
			for i in 300:
				await physics_frame
				if won[0]:
					break
	print("ENC won=", won[0], " phase=", enc.state_of(pony)["phase"] if is_instance_valid(pony) else "-")
	# A few seconds of her setting off home.
	await _idle(150)
	print("CLIP_END ", frame)
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(out.path_join("done.png"))
	print("CLIP_OK")
	quit(0)
