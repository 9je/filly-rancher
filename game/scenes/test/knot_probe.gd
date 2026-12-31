extends SceneTree
## FIVE BEHIND YOU BUNCH AS YOU STOP (review of 252cd340, 2026-12-31; owner: ponies piling up). 28 walks of six stops, half on open ground and half
## to and fro through a doorway; ten seconds after each stop, who is over 1.5 m from her place in the line? No ranch: a floor, the real line, real ponies.
##   tools/slot.sh godot --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://scenes/test/knot_probe.gd [-- --walks=14 --seed=0 --tell --tight --shuffle]
##   --tight: legs of 2 to 6 m, as often as not straight back; --shuffle: you step half a meter to and fro as you stand
##   KNOT {kind, stops, left (stops), ponies, held, merged, shook, trades: most in one stop, late: in its last five seconds}
const Rule := preload("res://systems/watch/rule_body.gd")
## (--wait=900: do they come later, or never?)
var wait := 600
const AWAY := 1.5
var walks: Array = []


class Him extends Node3D:
	var pace := 0.0
	func get_ground_speed() -> float:
		return pace
	func body_footprint() -> Dictionary:
		return BodySpace.default_footprint(self, 0.0)


func _initialize() -> void:
	_run.call_deferred()


func _block(at: Vector3, size: Vector3, layer: int) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	body.add_child(shape)
	body.collision_layer = layer
	body.position = at
	root.add_child(body)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _run() -> void:
	var arg := {"walks": "14", "seed": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		arg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	wait = int(arg.get("wait", 600))
	_block(Vector3(0, -0.5, 0), Vector3(1500, 1, 1500), 1)
	for i in int(arg.walks) * 2:
		var door := i % 2 == 1
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + i + int(arg.seed) * 1000
		var c := Vector3((i % 6) * 90.0 - 220.0, 0, floorf(i / 6.0) * 90.0 - 220.0)
		if door:
			for side: float in [-1.0, 1.0]:
				_block(c + Vector3(0, 1.5, side * 8.7), Vector3(0.4, 3, 16), 2)
		var legs: Array = []
		var at := Vector3(6, 0, 0)
		for s in 6:
			var to: Array = []
			if door:
				var next := Vector3(-signf(at.x) * rng.randf_range(3.0, 12.0), 0, rng.randf_range(-6.0, 6.0))
				to = [Vector3(signf(at.x) * 1.0, 0, 0), Vector3(-signf(at.x) * 1.0, 0, 0), next]
			else:
				for n in rng.randi_range(1, 3) if not arg.has("tight") else 0:
					to.append(Vector3(rng.randf_range(-12.0, 12.0), 0, rng.randf_range(-12.0, 12.0)))
				if arg.has("tight"):
					var from := at
					for n in rng.randi_range(1, 3):
						var way := Vector3(rng.randf_range(2.0, 6.0), 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
						if to.size() > 0 and rng.randf() < 0.5:
							way = ((at if to.size() == 1 else to[-2]) - from).normalized() * way.length()
						from += way
						to.append(from)
			at = to[-1]
			legs.append({"pace": [1.5, 2.6, 4.5, 7.8][rng.randi() % 4], "to": to})
		var him := Him.new()
		var vis := Node3D.new()
		vis.name = "Visuals"
		him.add_child(vis)
		root.add_child(him)
		him.position = c + Vector3(6, 0, 0)
		BodySpace.join(him)
		var host := Node3D.new()
		root.add_child(host)
		var bag := Storage.new(5)
		var line: FollowerLine = FollowerLine.new()
		root.add_child(line)
		line.bind(him, bag, host)
		for id: StringName in [&"lyra", &"bonbon", &"applejack", &"octavia", &"derpyhooves"]:
			bag.store(PonyInstance.create(id))
		line.sync()
		walks.append({"i": i, "c": c, "door": door, "him": him, "vis": vis, "line": line, "legs": legs, "stood": 0, "w": {}, "shook": 0, "merged": 0.0, "takes": {}, "trades": 0, "late": 0})
	for t in 30:
		await physics_frame
	var sum := {false: {"kind": "open", "stops": 0, "left": 0, "ponies": 0, "held": 0, "blocked": 0, "merged": 0, "shook": 0, "after": 0.0, "trades": 0, "all_trades": 0, "late": 0}, true: {"kind": "doorway", "stops": 0, "left": 0, "ponies": 0, "held": 0, "blocked": 0, "merged": 0, "shook": 0, "after": 0.0, "trades": 0, "all_trades": 0, "late": 0}}
	var r := Rule.new()
	var busy := true
	var t := 0
	while busy:
		busy = false
		t += 1
		for w: Dictionary in walks:
			if (w.legs as Array).is_empty():
				continue
			busy = true
			var him: Him = w.him
			var leg: Dictionary = w.legs[0]
			if not (leg.to as Array).is_empty():
				var goal: Vector3 = w.c + leg.to[0]
				him.pace = leg.pace
				var d := goal - him.position
				(w.vis as Node3D).rotation.y = lerp_angle((w.vis as Node3D).rotation.y, atan2(-d.x, -d.z), 0.15)
				him.position = him.position.move_toward(goal, him.pace / 60.0)
				if d.length() < 0.05:
					(leg.to as Array).pop_front()
				continue
			him.pace = 0.0
			if arg.has("shuffle") and int(w.stood) % 120 < 30:
				him.pace = 1.0
				him.position.x += (1.0 if int(w.stood) % 240 < 120 else -1.0) / 60.0
			w.stood += 1
			var line: FollowerLine = w.line
			var ponies := line.bodies()
			for b: Pony in ponies:
				var whose: Variant = b.get("_takes")
				var id: int = (whose as Pony).get_instance_id() if is_instance_valid(whose) else 0
				if w.takes.get(b.name, id) != id:
					w.trades += 1
					w.late += int(w.stood > wait / 2)
				w.takes[b.name] = id
			var off: Array = []
			for k in ponies.size():
				# (Her place is where she means to stand: one she traded for or moved aside to counts, if it is a place of the line's.)
				var goal: Vector3 = ponies[k].get("_follow_goal")
				var own := _flat(ponies[k].global_position, line.call("_spot", k))
				var of_line := range(ponies.size()).any(func(n: int) -> bool: return _flat(goal, line.call("_spot", n)) < 2.4)
				off.append(snappedf(_flat(ponies[k].global_position, goal) if of_line and goal != Vector3.INF else own, 0.01))
			if w.stood > wait - 200:
				r.set("_t", t / 60.0)
				for b: Pony in ponies:
					w.shook = maxi(w.shook, r.call("_to_and_fro", w.w, "x%s" % b.name, b.position.x, 0.004, false))
					w.shook = maxi(w.shook, r.call("_to_and_fro", w.w, "yaw%s" % b.name, b.visuals.rotation.y, 0.01, true))
			for a in ponies.size():
				for b in a:
					w.merged = maxf(w.merged, BodySpace.overlap(BodySpace.footprint_of(ponies[a]), BodySpace.footprint_of(ponies[b])))
			if w.stood < wait:
				continue
			var s: Dictionary = sum[w.door]
			var away := range(ponies.size()).filter(func(k: int) -> bool: return off[k] > AWAY)
			s.stops += 1
			s.left += int(not away.is_empty())
			s.ponies += away.size()
			s.held += away.filter(func(k: int) -> bool: return ponies[k].get("_turn_held")).size()
			s.blocked += away.filter(func(k: int) -> bool: return ponies[k].get("_blocked") > 0.0).size()
			s.merged += int(w.merged > 0.2)
			s.after = maxf(s.after, w.merged)
			s.trades = maxi(s.trades, w.trades)
			s.all_trades += w.trades
			s.late += w.late
			w.trades = 0
			w.late = 0
			s.shook += int(w.shook >= Rule.SHAKES)
			if arg.has("tell") and (not away.is_empty() or w.shook >= Rule.SHAKES):
				var spots: Array = range(ponies.size()).map(func(k: int) -> Vector3: return (line.call("_spot", k) - w.c).snappedf(0.1))
				print("LEFT %d %s stop %d off %s spots %s" % [w.i, "door" if w.door else "open", 7 - (w.legs as Array).size(), off, spots])
				for k: int in away:
					var b: Pony = ponies[k]
					print("   %d at %s yaw %.2f held %s blocked %.1f no_nearer %.1f goal %s" % [k, (b.position - w.c).snappedf(0.1), b.visuals.rotation.y, b.get("_turn_held"), b.get("_blocked"), b.get("_no_nearer"), (b.get("_follow_goal") - w.c).snappedf(0.1)])
			w.stood = 0
			w.merged = 0.0
			w.shook = 0
			w.w = {}
			(w.legs as Array).pop_front()
		await physics_frame
	for k in sum:
		print("KNOT ", JSON.stringify(sum[k]))
	quit(0)
