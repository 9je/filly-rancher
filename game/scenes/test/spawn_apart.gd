extends SceneTree
## HOW FAR APART THE VALLEY'S PONIES ARE STOOD (owner 2026-12-24: "spawned ponies piling up on each other ... not have 2 ponies in that
## activation range"), as it is played: the ranch open, one time of day after another for some days, everypony who comes let come. Two who
## stand nearer than twice a game's range are said, with where the spawner stood them.
##   tools/slot.sh godot --headless --audio-driver Dummy --fixed-fps 30 --path game -s res://scenes/test/spawn_apart.gd -- [--days=6]
##   APART {day, phase, ponies, pairs under 14 m, under 8 m, nearest}    APART_SUM {...}    APART_DONE
##   --lures: ranch.gd's own _gate_lures() is held off and the one that asks Spawner.stand_by_gate() runs in its place.
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var days := 6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--days="):
			days = int(a.substr(7))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await Boot.boot(self)
	var ours := "--lures" in OS.get_cmdline_user_args()
	while not bool(ranch.get("boot_done")):
		if ours:
			ranch.set("_lure_t", 1e9)
		await process_frame
	var gs: Object = ranch.get("_game_state")
	for fence: Node in ranch.call("get_region_fences"):
		var r: RegionData = fence.call("region")
		if String(r.id) in ["orchard", "lake"]:
			gs.get("unlocks").append(String(r.permit_id()))
			fence.call("set_open", true)
	var w: Object = ranch.get("_world")
	var sp: Spawner = ranch.get("spawner")
	# (The ranch has set its own by the gates while it was built: those go back to their fields, and ours are set down.)
	if ours:
		for fence: Node in ranch.call("get_region_fences"):
			if fence.call("is_open") or fence.call("region") == null:
				continue
			var gate: Vector3 = fence.call("gate_point", -6.0)
			for p: CharacterBody3D in sp.get_spawned():
				if Vector2(p.global_position.x - gate.x, p.global_position.z - gate.z).length() > 14.0 or sp.marker_of(p) == null:
					continue
				var back := sp.ground_for(p, sp.marker_of(p).global_position, 40.0)
				print("BACK ", p.name, " ", back)
				if back != Vector3.INF:
					p.global_position = back
					p.set("_home", back)
	var day_s := float(w.get("CYCLE_SECONDS"))
	var sum := {"looks": 0, "under_14": 0, "under_8": 0, "nearest": INF}
	for d in range(1, days + 1):
		for q in 4:
			w.call("set_elapsed", d * day_s + float([5.0, 125.0, 665.0, 785.0][q]))
			var t := 0.0
			while t < 12.0 or sp.pending_arrivals() > 0 and t < 90.0:
				await process_frame
				t += root.get_process_delta_time()
				if ours:
					ranch.set("_lure_t", 1e9)
					_lures(ranch, sp, root.get_process_delta_time())
			var all: Array = sp.get_spawned().filter(func(p: Node3D) -> bool: return is_instance_valid(p) and not bool(p.call("is_leaving")))
			var near: Array = []
			for i in all.size():
				for j in range(i + 1, all.size()):
					var a: Vector3 = all[i].get("_home")
					var b: Vector3 = all[j].get("_home")
					var apart := Vector2(a.x - b.x, a.z - b.z).length()
					if apart < 14.0:
						near.append([snappedf(apart, 0.1), String(all[i].name), String(all[j].name), int(a.x), int(a.z)])
			near.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
			var eight := near.filter(func(x: Array) -> bool: return x[0] < 8.0).size()
			sum.looks += 1
			sum.under_14 += near.size()
			sum.under_8 += eight
			if not near.is_empty():
				sum.nearest = minf(sum.nearest, near[0][0])
			print("APART ", JSON.stringify({"day": d, "phase": w.call("phase"), "ponies": all.size(), "under_14": near.size(), "under_8": eight, "pairs": near.slice(0, 5)}))
	print("APART_SUM ", JSON.stringify(sum))
	print("APART_DONE")
	quit(0)


var _lure_t := 0.0
var lured := 0


## As in ranch.gd, but for where she is put.
func _lures(ranch: Node, spawner: Spawner, delta: float) -> void:
	_lure_t -= delta
	if _lure_t > 0.0:
		return
	_lure_t = 4.0
	var player: Node3D = ranch.get("player")
	for fence: Node in ranch.call("get_region_fences"):
		if fence.call("is_open") or fence.call("region") == null:
			continue
		var gate: Vector3 = fence.call("gate_point", -6.0)
		var near := 0
		var far: Array[Node3D] = []
		for p: CharacterBody3D in spawner.get_spawned():
			if not is_instance_valid(p) or p.has_meta(&"canon_id") or not (p.get_data() as PonyData).spawn_zones.has(fence.call("region").id):
				continue
			if Vector2(p.global_position.x - gate.x, p.global_position.z - gate.z).length() <= 14.0:
				near += 1
			elif not bool(p.get(&"trust_engaged")) and player.global_position.distance_to(p.global_position) > 30.0 \
					and player.global_position.distance_to(gate) > 22.0:
				far.append(p)
		var side: Vector3 = ((fence.call("gate_point", 0.0) as Vector3) - gate).cross(Vector3.UP).normalized()
		while near < 2 and not far.is_empty():
			var p: Node3D = far.pop_front()
			if not spawner.stand_by_gate(p, gate, side):
				print("LURE_NO_ROOM ", fence.call("region").id, " ", gate)
				break
			near += 1
			lured += 1
			print("LURED ", fence.call("region").id, " ", p.name, " ", p.global_position)
