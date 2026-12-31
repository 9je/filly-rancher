extends "res://scenes/test/human_days.gd"
## WHAT AN ORDINARY FRAME COSTS WITH A FULL RANCH (docs/LAG.md): day 16 as human_days.gd sets it up, three pens and more ponies
## to follow, and then a number of seconds at each station with frame_book.gd writing: still by the pens at noon, in the
## square, on the hill; a gallop from the ranch to town and back; the game saved; the menus and the book opened.
##   tools/quiet.sh tools/bin/godot --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://scenes/test/lag_map.gd
##     -- --as-seen --hitches=16 [--day=16] [--only=pens,town,meadow,gallop,save,menus] [--secs=20]
##   cast (only when named): every body that is being posed now, how far off, seen or not, and what runs on her.
##   unseen (only when named): systems/unseen.gd on and off by turns, three times five seconds each, at three places.
##   split (only when named): the same view with one kind of work switched off at a time, by class and by script: what the rest is made of.
##   LAG_NODES <when> nodes, orphans, objects, memory     LAG_MAP_DONE
const Book := preload("res://scenes/test/frame_book.gd")


func _count_all(when: String) -> void:
	print("LAG_NODES %s nodes %d orphans %d objects %d memory %.0f MB" % [when, Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), OS.get_static_memory_usage() / 1048576.0])


func _hold(part: String, secs: float) -> void:
	Book.part = part
	for i in int(secs * 60.0):
		await process_frame
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		paused = false


func _run() -> void:
	Book.part = "boot"
	day = int(args.get("day", "16")) - 1
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	story = ranch.call("get_story")
	world = ranch.get("_world")
	player = ranch.get("player")
	hud = ranch.get_node_or_null(^"HUD")
	enc = ranch.get("hunt").get("encounters")
	rig = enc.get("rig")
	seed(77)
	world.call("set_elapsed", day * DAY_S + 300.0)
	_history()
	for s: Dictionary in Cal.ORDER:
		for f: String in s.begun:
			_flag(f)
		_flag(s.done)
	ranch.set("_interactive", true)
	var pens := _pens()
	print("LAG_MAP pens %d with %d ponies" % [pens.size(), pens.reduce(func(n: int, q: Object) -> int: return n + (q.call("ponies") as Array).size(), 0)])
	var only := String(args.get("only", "pens,town,meadow,gallop,save,menus")).split(",")
	var secs := float(args.get("secs", "20"))
	var gate: Vector3 = (pens[0] as Object).call("gate_point")
	await _at(gate + Vector3(0, 0, 4))
	await _hold("settling", 25.0)
	await _count_all("settled")
	if "unseen" in only:
		for row: Array in [["by the pens", gate + Vector3(0, 0, 4)], ["town", Vector3(2, 0, -4)], ["meadow", Vector3(60, 0, 40)]]:
			await _at(row[1])
			await _hold("settling", 8.0)
			await _unseen(row[0])
	if "offer" in only:
		await _at(Vector3(2, 0, -4))
		await _hold("settling", 8.0)
		for k in 3:
			for every: int in [1, 3]:
				ranch.set("offer_every", every)
				print("LAG_OFFER every %d: %.2f ms a frame" % [every, await _work(5.0)])
	if "depot" in only:
		var depot: Object = ranch.get("depot_menu")
		for k in 3:
			for first: int in [999, 6]:
				depot.get_script().set("at_once", first)
				await _hold("between", 1.0)
				Book.part = "depot, %d tiles at once" % first
				var worst := 0.0
				var from := Time.get_ticks_usec()
				depot.call("open")
				var opened := (Time.get_ticks_usec() - from) / 1000.0
				for i in 30:
					from = Time.get_ticks_usec()
					await process_frame
					worst = maxf(worst, (Time.get_ticks_usec() - from) / 1000.0)
				print("LAG_DEPOT first %d: open() %.1f ms, longest frame after %.1f ms" % [first, opened, worst])
				depot.call("close")
				paused = false
	if "gala" in only:
		Book.part = "the palace goes up"
		var palace: Object = ranch.call("canterlot")
		palace.call("begin")
		for i in 7200:
			await process_frame
			if bool(palace.get("_built")):
				break
		print("LAG_GALA built %s after %.1f s" % [palace.get("_built"), i_secs()])
	if "pens" in only:
		await _hold("still by the pens", secs)
	if "cast" in only:
		_cast()
	if "split" in only:
		await _split(secs)
	if "town" in only:
		await _at(Vector3(2, 0, -4))
		await _hold("settling", 8.0)
		await _hold("still in town", secs)
	if "meadow" in only:
		await _at(Vector3(60, 0, 40))
		await _hold("settling", 8.0)
		await _hold("still in the meadow", secs)
	if "gallop" in only:
		await _at(gate + Vector3(0, 0, 4))
		await _hold("settling", 5.0)
		for turn in 2:
			for to: Vector2 in [Vector2(-40, 2), Vector2(-20, 4), Vector2(2, -4), Vector2(30, -20), Vector2(60, -10), Vector2(90, 10), Vector2(60, 60), Vector2(6, 40), Vector2(0, 0), Vector2(-20, 4), Vector2(-59, 20)]:
				await _ride(to, "gallop %d" % (turn + 1))
	if "save" in only:
		for i in 5:
			Book.part = "save %d" % i
			ranch.call("save_game")
			await process_frame
			await process_frame
			await _hold("between saves", 1.0)
	if "menus" in only:
		for m: String in ["pause_menu", "market_menu", "depot_menu"]:
			var menu: Object = ranch.get(m)
			for n in 2:
				Book.part = "%s opens %d" % [m, n + 1]
				menu.call("open")
				for i in 40:
					await process_frame
				if m == "pause_menu":
					for page in 6:
						Book.part = "%s page %d, %d" % [m, page, n + 1]
						menu.call("open_page", page)
						for i in 20:
							await process_frame
				Book.part = "%s closes" % m
				menu.call("close")
				for i in 20:
					await process_frame
				paused = false
	_count_all("end")
	print("LAG_MAP_DONE")
	quit()


func i_secs() -> float:
	return Time.get_ticks_msec() / 1000.0


func _at(p: Vector3) -> void:
	Book.part = "PROBE jump"
	ranch.call("_place_player", (ranch.call("_ground_point", p) as Vector3) + Vector3(0, 0.1, 0), 0.0)
	player.velocity = Vector3.ZERO
	await process_frame


## At 11 m a second over the ground, the way a gallop goes, through whatever is in the way.
func _ride(to: Vector2, part: String) -> void:
	Book.part = part
	var mask := player.collision_mask
	player.collision_mask = 0
	for i in 900:
		await physics_frame
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		paused = false
		var at := Vector2(player.global_position.x, player.global_position.z)
		if at.distance_to(to) < 0.5:
			player.collision_mask = mask
			return
		var p := at.move_toward(to, 11.0 / 60.0)
		player.global_position = (ranch.call("_ground_point", Vector3(p.x, 0, p.y)) as Vector3) + Vector3(0, 0.05, 0)
		player.velocity = Vector3(to.x - at.x, 0, to.y - at.y).normalized() * 11.0
	player.collision_mask = mask
	print("LAG_MAP never got to %s, stood at %s, inside %s" % [to, player.global_position, ranch.call("blocking_menu")])


func _work(secs: float) -> float:
	var n := int(secs * 60.0)
	var all := PackedFloat32Array()
	for i in n:
		var c: float = Book._cpu_ms()
		await process_frame
		if i > 5:
			all.append(Book._cpu_ms() - c)
	all.sort()
	return all[all.size() / 2]


## What a kind of thing costs: median with it on, off, on again.
func _split(secs: float) -> void:
	Book.part = "PROBE split"
	var kinds := {}
	for n: Node in root.find_children("*", "", true, false):
		var s := n.get_script() as Script
		if n is AnimationMixer and (n as AnimationMixer).active and n.can_process():
			kinds.get_or_add("MIXERS", []).append(n)
		elif n is SkeletonModifier3D and (n as SkeletonModifier3D).active:
			kinds.get_or_add("MODIFIERS " + (s.resource_path.get_file() if s != null else n.get_class()), []).append(n)
		elif n is GPUParticles3D or n is CPUParticles3D or n is AudioStreamPlayer3D:
			if n.is_processing_internal() or n is CPUParticles3D and (n as CPUParticles3D).emitting:
				if n is CPUParticles3D:
					print("LAG_PUFF %s amount %d at %.0f m visible %s" % [root.get_path_to(n), (n as CPUParticles3D).amount, (n as Node3D).global_position.distance_to(player.global_position), (n as Node3D).is_visible_in_tree()])
				kinds.get_or_add("INTERNAL " + n.get_class(), []).append(n)
		elif s != null and (n.is_processing() or n.is_physics_processing()) and n.can_process():
			kinds.get_or_add("script " + s.resource_path.get_file(), []).append(n)
		elif n.is_processing_internal() or n.is_physics_processing_internal():
			kinds.get_or_add("INTERNAL " + n.get_class(), []).append(n)
	var rows: Array = []
	for k: String in kinds:
		var all: Array = kinds[k]
		if all.size() < 3 and not k.contains("ranch.gd") and not k.contains("hunt") and args.get("each", "") == "":
			continue
		var before := await _work(secs)
		var was := []
		for v: Variant in all:
			if not is_instance_valid(v):
				was.append(null)
				continue
			var n := v as Node
			was.append([n.is_processing(), n.is_physics_processing(), n.is_processing_internal(), n.is_physics_processing_internal()])
			if n is AnimationMixer or n is SkeletonModifier3D:
				n.set("active", false)
			n.set_process(false)
			n.set_physics_process(false)
			n.set_process_internal(false)
			n.set_physics_process_internal(false)
		var off := await _work(secs)
		for i in all.size():
			if was[i] != null and is_instance_valid(all[i]):
				var n := all[i] as Node
				if n is AnimationMixer or n is SkeletonModifier3D:
					n.set("active", true)
				n.set_process(was[i][0])
				n.set_physics_process(was[i][1])
				n.set_process_internal(was[i][2])
				n.set_physics_process_internal(was[i][3])
		var after := await _work(secs)
		rows.append([(before + after) * 0.5 - off, "%s x%d" % [k, all.size()]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("LAG_SPLIT with everything on %.2f ms" % await _work(secs))
	for r: Array in rows:
		print("LAG_SPLIT %6.2f ms  %s" % r)
	(ranch as Node).process_mode = Node.PROCESS_MODE_DISABLED
	print("LAG_SPLIT the whole ranch asleep: %.2f ms" % await _work(secs))
	(ranch as Node).process_mode = Node.PROCESS_MODE_INHERIT


func _cast() -> void:
	var cam := root.get_camera_3d()
	for sk: Skeleton3D in root.find_children("*", "Skeleton3D", true, false):
		var ap: AnimationPlayer = null
		var up: Node = sk
		for i in 5:
			up = up.get_parent()
			if up == null:
				break
			var all := up.find_children("*", "AnimationPlayer", true, false)
			if not all.is_empty():
				ap = all[0]
				break
		var mods := sk.get_children().filter(func(n: Node) -> bool: return n is SkeletonModifier3D and (n as SkeletonModifier3D).active).map(func(n: Node) -> String:
			return (n.get_script() as Script).resource_path.get_file().get_basename() if n.get_script() != null else n.get_class())
		var plays: bool = ap != null and ap.is_playing() and ap.can_process()
		if not plays and (mods.is_empty() or not sk.can_process()):
			continue
		print("LAG_CAST %5.0f m %s %s bones %d %s %s | %s" % [sk.global_position.distance_to(cam.global_position), "seen" if cam.is_position_in_frustum(sk.global_position) else "OUT ", "shown" if sk.is_visible_in_tree() else "HIDDEN",
			sk.get_bone_count(), (String(ap.current_animation) + (" by hand" if ap.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL else "")) if plays else "-", mods, String(root.get_path_to(sk)).left(110)])


func _unseen(where: String) -> void:
	Book.part = "PROBE unseen"
	var mind := ranch.get_node(^"Unseen")
	var sums := {true: [], false: []}
	var rest := 0
	for turn in 3:
		for on: bool in [false, true]:
			if on:
				ranch.add_child(mind)
				mind.set("_all", mind.get_meta(&"had"))
			else:
				mind.set_meta(&"had", (mind.get("_all") as Array).duplicate())
				ranch.remove_child(mind)
			await _work(1.0)
			sums[on].append(await _work(5.0))
			rest = maxi(rest, int(mind.get("resting")))
	print("LAG_UNSEEN %s: all posed %s, with it %s, %d rest" % [where, sums[false].map(func(f: float) -> String: return "%.2f" % f), sums[true].map(func(f: float) -> String: return "%.2f" % f), rest])
