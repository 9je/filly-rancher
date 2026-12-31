extends SceneTree
## HOW FAR APART THE VALLEY'S PONIES ARE STOOD (owner 2026-12-24: "spawned ponies piling up on each other ... not have 2 ponies in that
## activation range"), as it is played: the ranch open, one time of day after another for some days, everypony who comes let come. Two who
## stand nearer than twice a game's range are said, with where the spawner stood them.
##   tools/slot.sh godot --headless --audio-driver Dummy --fixed-fps 30 --path game -s res://scenes/test/spawn_apart.gd -- [--days=6]
##   APART {day, phase, ponies, pairs under 14 m, under 8 m, nearest}    APART_SUM {...}    APART_DONE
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
	while not bool(ranch.get("boot_done")):
		await process_frame
	var gs: Object = ranch.get("_game_state")
	for fence: Node in ranch.call("get_region_fences"):
		var r: RegionData = fence.call("region")
		if String(r.id) in ["orchard", "lake"]:
			gs.get("unlocks").append(String(r.permit_id()))
			fence.call("set_open", true)
	var w: Object = ranch.get("_world")
	var sp: Spawner = ranch.get("spawner")
	var day_s := float(w.get("CYCLE_SECONDS"))
	var sum := {"looks": 0, "under_14": 0, "under_8": 0, "nearest": INF}
	for d in range(1, days + 1):
		for q in 4:
			w.call("set_elapsed", d * day_s + float([5.0, 125.0, 665.0, 785.0][q]))
			var t := 0.0
			while t < 3.0 or sp.pending_arrivals() > 0 and t < 90.0:
				await process_frame
				t += root.get_process_delta_time()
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
