extends SceneTree
## WALKED INTO THE DEPOT, STUCK (docs/REPEATS.md 5). At every building and big thing by the house she runs in from all round on the real
## keys, hops at it, and is set down inside it; then she has to be able to get 4 m away on the same keys. systems/watch/rule_stuck.gd looks on.
##   tools/slot.sh ... -s res://scenes/test/stuck_probe.gd -- --people [--only=Depot]      STUCKP <where> OK | BAD      STUCKP_DONE bad=
const Boot := preload("res://scenes/test/ps_boot.gd")
const RI := preload("res://test_input/real_input.gd")
const WAYS := 8

var ranch: Node
var player: CharacterBody3D
var bad := 0
var n := 0


func _initialize() -> void:
	_run.call_deferred()


func _ticks(secs: float) -> void:
	for i in ceili(secs * 60.0):
		await physics_frame
		if String(ranch.call("blocking_menu")) != "" and i % 20 == 0:
			RI.key(KEY_ESCAPE, true)
			await process_frame
			RI.key(KEY_ESCAPE, false)


func _run_to(to: Vector3, secs: float, hop := false) -> void:
	var rig: Node3D = ranch.get("hunt").get("encounters").get("rig")
	var d := to - player.global_position
	rig.call("reset_look", atan2(-d.x, -d.z))
	RI.press(&"move_forward")
	if hop:
		RI.press(&"jump")
	await _ticks(secs)
	RI.release(&"move_forward")
	RI.release(&"jump")


## On the keys, a second and a half each way: is she off by 4 m?
func _gets_away() -> float:
	var from := player.global_position
	var most := 0.0
	for i in WAYS * 2:
		var a := TAU * i / WAYS
		await _run_to(player.global_position + Vector3(cos(a), 0, sin(a)) * 5.0, 1.0, i >= WAYS)
		most = maxf(most, Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length())
		if most > 4.0:
			break
	return most


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	for f in ["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained"]:
		ranch.call("get_story").call("set_flag", f)
	if "--spots" in OS.get_cmdline_user_args():
		await _spots()
		print("STUCKP_DONE bad=%d of %d" % [bad, n])
		quit()
		return
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	if only in ["", "talk"]:
		await _color_day()
	for b: Node3D in ranch.get_node(^"Buildings").get_children():
		if only != "" and b.name != only or not b.is_visible_in_tree():
			continue
		var mid := b.global_position
		for i in WAYS:
			var a := TAU * i / WAYS
			var from: Vector3 = ranch.call("_ground_point", mid + Vector3(cos(a), 0, sin(a)) * 11.0)
			ranch.call("_place_player", from + Vector3(0, 0.2, 0), 0.0)
			await _run_to(mid, 2.6, i % 2 == 1)
			var got := await _gets_away()
			_say("%s, run at from %d" % [b.name, i * 45], got)
		for i in 5:
			var off := [Vector3.ZERO, Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(0, 0, 1.5), Vector3(0, 0, -1.5)][i] as Vector3
			player.global_position = b.to_global(off) + Vector3(0, 0.4, 0)
			player.velocity = Vector3.ZERO
			await _ticks(1.2)
			_say("%s, set down inside %d" % [b.name, i], await _gets_away())
	print("STUCKP_DONE bad=%d of %d" % [bad, n])
	quit()


## WHERE THE SOAK'S BOTS STOOD AND PUSHED (2027-01-01), each way of eight, on her hooves and hopping: how far she comes from there.
const SPOTS: Array[Vector3] = [Vector3(-73.0, 3.05, 38.9), Vector3(-74.5, 3.05, 38.7), Vector3(-78.7, 3.0, 21.3), Vector3(-95.1, 3.2, 21.3), Vector3(-50.8, 3.7, 23.0), Vector3(-50.4, 2.8, 23.1), Vector3(-49.3, 3.55, 23.2), Vector3(-48.6, 2.7, 23.3),
	Vector3(-34.5, 2.0, 32.3), Vector3(-73.0, 3.4, 39.4), Vector3(-72.6, 3.5, 39.5), Vector3(-73.2, 3.5, 39.4), Vector3(-88.3, 3.9, -12.5), Vector3(-130.4, 18.8, 4.8)]

const FACTORY: Array[Vector3] = [Vector3(6.6, -156.8, 20.8), Vector3(3.0, -157.2, 0.5), Vector3(-3.0, -156.4, 25.4), Vector3(9.7, -156.3, 24.0), Vector3(10.0, -157.2, 24.0), Vector3(1.2, -156.8, 5.4), Vector3(6.6, -157.2, 21.6)]
const GORGE: Array[Vector3] = [Vector3(2166.6, -13.8, 32.9), Vector3(2032.3, -12.1, 6.1)]

func _spots() -> void:
	if not "--inside" in OS.get_cmdline_user_args():
		await _stand_at(SPOTS)
		return
	if "--far" in OS.get_cmdline_user_args():
		await _far_ones()
		return
	ranch.call("rainbow_factory").call("enter")
	await _ticks(2.0)
	await _stand_at(FACTORY)
	ranch.call("rainbow_factory").call("leave")
	await _ticks(2.0)
	ranch.call("ghastly_gorge").call("show_for_probe")
	for i in 20:
		await _ticks(0.5)
		Cinematic.shared(self).skip()
	await _stand_at(GORGE)


func _far_ones() -> void:
	var deep: Object = ranch.call("deep_everfree")
	deep.call("_build")
	deep.set("inside", true)
	(deep.get("rnl") as Node3D).visible = false
	ranch.call("in_the_wood", true)
	await _ticks(4.0)
	await _stand_at([Vector3(1022.3, 4.6, 221.0), Vector3(1023.9, 4.3, 209.1)])
	deep.set("inside", false)
	ranch.call("in_the_wood", false)
	var caves: Object = ranch.call("crystal_caves")
	caves.call("_build")
	caves.call("step_in", true)
	await _ticks(4.0)
	await _stand_at([Vector3(2517.3, 2.7, -718.8)])
	caves.call("step_in", false)
	ranch.call("appleloosa").call("show_for_probe")
	await _ticks(4.0)
	await _stand_at([Vector3(890.7, 10.4, -894.6)])


func _stand_at(spots: Array[Vector3]) -> void:
	for at in spots:
		var line := []
		var most := 0.0
		for i in WAYS * 2:
			var a := TAU * (i % WAYS) / WAYS
			player.global_position = at + Vector3(0, 0.02, 0)
			player.velocity = Vector3.ZERO
			await _ticks(0.15)
			var from := player.global_position
			await _run_to(from + Vector3(cos(a), 0, sin(a)) * 5.0, 1.2, i >= WAYS)
			var got := Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length()
			most = maxf(most, got)
			line.append(snappedf(got, 0.1))
		print("STUCKP spot %s runs %s hops %s" % [at, line.slice(0, WAYS), line.slice(WAYS)])
		_round(at)
		player.global_position = at + Vector3(0, 0.02, 0)
		player.velocity = Vector3.ZERO
		await _ticks(0.15)
		_say("spot %s" % at, await _gets_away())


func _round(at: Vector3) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.3
	q.shape = ball
	q.transform.origin = at + Vector3(0, 0.7, 0)
	q.collision_mask = player.collision_mask
	q.exclude = [player.get_rid()]
	var told := {}
	for h in player.get_world_3d().direct_space_state.intersect_shape(q, 16):
		var c := h.collider as CollisionObject3D
		var o := c.shape_find_owner(h.shape)
		var t := c.global_transform * c.shape_owner_get_transform(o)
		if told.has([c, o]):
			continue
		told[[c, o]] = true
		print("STUCKP   %s %s at %s size %s" % [c.name, c.shape_owner_get_shape(o, 0).get_class(), t.origin.snapped(Vector3.ONE * 0.1), c.shape_owner_get_shape(o, 0).get_debug_mesh().get_aabb().size.snapped(Vector3.ONE * 0.1)])


## THE COLOR DAY TALK (owner: soft-locked there). Marigold asks, on the real keys: "A minute." and she is free, and is asked again;
## Esc in the middle; "Let's go." and the lift is asked for.
func _color_day() -> void:
	for f in ["old_reveal", "invited", "color_day"]:
		ranch.call("get_story").call("set_flag", f)
	var people: Node = ranch.get("people")
	var m := people.call("npc", &"marigold") as Node3D
	for turn in 3:
		ranch.call("_place_player", ranch.call("_ground_point", m.global_position + Vector3(1.6, 0, 0)) + Vector3(0, 0.2, 0), 0.0)
		player.velocity = Vector3.ZERO
		await _ticks(0.6)
		if not bool(people.call("talk_id", &"marigold", &"marigold_color_day")):
			n += 1
			bad += 1
			print("STUCKP color day talk %d BAD never began" % turn)
			continue
		if turn == 1:
			for i in 2:
				await _key(KEY_ESCAPE)
				await _real(0.6)
		for i in 60:
			if bool((people.get("runner") as Object).call("has_choices")) and not bool(people.get("talk_box").call("is_revealing")):
				break
			await _key(KEY_E)
			await _real(0.3)
		await _real(0.8)
		await _key(KEY_DOWN)
		await _real(0.3)
		await _key(KEY_ENTER)
		for i in 20:
			await _real(0.4)
			if not bool(people.call("is_talking")):
				break
			await _key(KEY_ENTER)
		if bool(people.call("is_talking")) or paused:
			n += 1
			bad += 1
			print("STUCKP color day talk %d BAD talking %s paused %s" % [turn, people.call("is_talking"), paused])
		else:
			_say("color day talk %d" % turn, await _gets_away())


func _key(k: Key) -> void:
	RI.key(k, true)
	await process_frame
	await process_frame
	RI.key(k, false)
	await process_frame


func _real(secs: float) -> void:
	await create_timer(secs).timeout


func _say(what: String, got: float) -> void:
	n += 1
	if got < 4.0:
		bad += 1
	print("STUCKP %s %s %.1f m at %s" % [what, "OK" if got >= 4.0 else "BAD", got, player.global_position.snapped(Vector3.ONE * 0.1)])
