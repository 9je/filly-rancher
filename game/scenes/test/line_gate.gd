extends SceneTree
## FIVE BEHIND YOU THROUGH A GATE AND BACK, in the booted ranch with its routes (review of 9a48f6f5, 2026-12-31): you are walked on the real
## keys through each region's gate and back out, and stop; how far is each from her place in the line after five seconds?
##   tools/slot.sh godot --headless --audio-driver Dummy --fixed-fps 30 --path game -s res://scenes/test/line_gate.gd [-- --region=lake --many=2]
##   LINEGATE {region, turn, off, stood}     LINEGATE_DONE <away> of <all>
const Boot := preload("res://scenes/test/ps_boot.gd")
const Real := preload("res://test_input/real_input.gd")
const Rule := preload("res://systems/watch/rule_body.gd")
var ranch: Node
var player: CharacterBody3D
var rig: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


func _told(t: int, b: Pony) -> String:
	var said := "  %d %s at %s vel %s yaw %.2f wall %s floor %s" % [t, b.get_data().id, b.global_position.snappedf(0.01), b.velocity.snappedf(0.01), b.visuals.rotation.y, b.is_on_wall(), b.is_on_floor()]
	for f: StringName in [&"_follow_goal", &"_blocked", &"_wall_for", &"_turn_held", &"_no_nearer", &"_turned_back"]:
		said += " %s %s" % [f, str(b.get(f)).left(24)]
	return said


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


## By the forward key, looking where she goes. False if she never got there.
func _walk(to: Vector3) -> bool:
	var ok := false
	for i in 900:
		var d := (to - player.global_position) * Vector3(1, 0, 1)
		if d.length() < 0.8:
			ok = true
			break
		rig.call("reset_look", atan2(-d.x, -d.z))
		if i == 0:
			Real.press(&"move_forward")
		await physics_frame
	Real.release(&"move_forward")
	return ok


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	for f: Node in ranch.call("get_region_fences"):
		if f.call("region") != null:
			(ranch.get("_game_state").get("unlocks") as Array).append(String(f.call("region").call("permit_id")))
	ranch.set("_interactive", false)
	ranch.call("_apply_permits")
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	var line: FollowerLine = ranch.get("follower_line")
	line.home_at = Vector3.INF # (Anywhere is a place to be followed.)
	var beam: Object = player.call("get_magic_beam")
	var many := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--many="):
			many = a.substr(7).to_int()
	beam.set("_follow_cap", many)
	var bag: Object = beam.call("get_storage")
	for id: StringName in [&"lyra", &"bonbon", &"applejack", &"octavia", &"derpyhooves"]:
		bag.call("set_capacity", many)
		bag.call("store", PonyInstance.create(id))
	line.sync()
	await _ticks(60)
	print("LINEGATE five %d, routes %s" % [line.count(), load("res://world/pony_nav.gd").call("is_ready")])
	var away := 0
	var all := 0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--region="):
			only = a.substr(9)
	for fence: Node in ranch.call("get_region_fences"):
		if fence.call("region") == null or only != "" and String(fence.call("region").id) != only:
			continue
		for turn: float in [-7.0, -13.0]:
			ranch.call("_place_player", (fence.call("gate_point", 14.0) as Vector3) + Vector3.UP * 0.3, 0.0)
			await _ticks(20)
			for b: Node3D in line.bodies():
				b.global_position = line.call("_grounded", line.call("_spot", line.bodies().find(b))) + Vector3.UP * 0.15
			await _ticks(90)
			var got := [await _walk(fence.call("gate_point", 3.0)), await _walk(fence.call("gate_point", turn)), await _walk(fence.call("gate_point", 3.0)), await _walk(fence.call("gate_point", 7.0))]
			var r := Rule.new()
			var w := {}
			var shook := 0
			var told := 0
			for t in 300:
				await physics_frame
				r.set("_t", t / 60.0)
				for b: Pony in line.bodies():
					if shook >= Rule.SHAKES and told < 24 and _flat(b.velocity) > 0.05:
						told += 1
						print(_told(t, b))
					if t > 180:
						shook = maxi(shook, r.call("_to_and_fro", w, "x%s" % b.name, b.global_position.x, 0.004, false))
						shook = maxi(shook, r.call("_to_and_fro", w, "yaw%s" % b.name, b.visuals.rotation.y, 0.01, true))
			var off: Array = []
			for i in line.count():
				var s: Vector3 = line.call("_spot", i)
				var at := line.bodies()[i].global_position
				off.append(snappedf(Vector2(at.x - s.x, at.z - s.z).length(), 0.1))
			away += off.filter(func(d: float) -> bool: return d > 1.2).size()
			all += off.size()
			for i in line.count():
				if off[i] > 1.2:
					print(_told(300, line.bodies()[i]), " place ", (line.call("_spot", i) as Vector3).snappedf(0.01))
			print("LINEGATE ", JSON.stringify({"region": fence.call("region").id, "turn": turn, "off": off, "walked": got, "to_and_fro": shook, "you": [snappedf(player.global_position.x, 0.1), snappedf(player.global_position.z, 0.1)]}))
	print("LINEGATE_DONE %d of %d" % [away, all])
	quit(0)
