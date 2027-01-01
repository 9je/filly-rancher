extends SceneTree
## WHERE DO YOU FALL OUT OF A PLACE? Goes there as the soak bot does, then test/holes.gd walks to every spot of it.
##   -- --people --place=CrystalCaves [--cell=0.4] [--most=150000] [--deep=1]     HOLE <where>   HOLES <place> spots holes   HOLES_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Holes := preload("res://test/holes.gd")
const TUNNELS := {"TideBeach": ["tide_beach", "beach_open"], "GhastlyGorge": ["ghastly_gorge", ""], "CrystalCaves": ["crystal_caves", "caves_met"],
	"DeepEverfree": ["deep_everfree", ""]}
const RIDES := {"Appleloosa": ["appleloosa", "_ride_out", ""], "Cloudsdale": ["cloudsdale", "_ride_up", "shift"], "Canterlot": ["canterlot", "_ride_out", "story"],
	"LasPegasus": ["las_pegasus", "_ride_out", "story"]}
## With --deep=1, from where: x and z in its own measure (else the middle of its WAY).
const DEEP := {"LasPegasus": [Vector2(0, 5), Vector2(42, 6), Vector2(-48.5, 6), Vector2(-48.5, -6), Vector2(0, -50), Vector2(0, -101)]}
var ranch: Node
var player: CharacterBody3D


func _initialize() -> void:
	_run.call_deferred()


func arg(key: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return d


func _wait(secs: float) -> void:
	for i in int(secs * 60):
		await physics_frame
		if Cinematic.is_playing() and i % 30 == 0:
			Cinematic.shared(self).skip()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	var id := arg("place", "RainbowFactory")
	var tale: Object = ranch.call("get_story")
	if id == "Palace":
		tale.call("set_flag", "palace_open")
		ranch.call("enter_palace", true)
	elif id == "RainbowFactory":
		(ranch.call("rainbow_factory") as Object).call("enter")
	elif TUNNELS.has(id):
		if TUNNELS[id][1] != "":
			tale.call("set_flag", TUNNELS[id][1])
		var place: Node3D = ranch.call(TUNNELS[id][0])
		var con: Dictionary = (place.get_script() as Script).get_script_constant_map()
		var b: Vector2 = con["TUNNEL"][5]
		ranch.call("_place_player", (con["MOUTH"] as Vector3) + (Vector3(b.x, 0, b.y) if id == "DeepEverfree" else Vector3(b.y, 0, -b.x)) + Vector3(0, 0.8, 0), 0.0)
	else:
		# (The story that leads there builds its train, balloon or stop. Its own scene is skipped; it need not end before we go.)
		(load("res://world/jumps.gd") as GDScript).new(ranch).call("story", StringName(RIDES[id][0]))
		await _wait(25.0)
		var place: Node3D = ranch.call(RIDES[id][0])
		var who: Object = place if RIDES[id][2] == "" else place.get(RIDES[id][2])
		who.call(RIDES[id][1])
	var home := Vector3.ZERO if RIDES.has(id) else player.global_position
	for i in 90:
		await _wait(1.0)
		if player.global_position.distance_to(home) > 200.0 and not Cinematic.is_playing() and player.is_on_floor():
			break
	await _wait(3.0)
	# Every stretch of it, not only what you reach before its story has opened the rest: from the middle of each too.
	var from: Array[Vector3] = [player.global_position]
	if arg("deep") != "":
		var place: Node3D = ranch.call(TUNNELS[id][0] if TUNNELS.has(id) else RIDES[id][0])
		var spots: Array = DEEP.get(id, [])
		if spots.is_empty():
			for w: Variant in (place.get_script() as Script).get_script_constant_map()["WAY"]:
				spots.append(Vector2(w.x, w.y))
		for k: int in [mini(2, spots.size() - 1), spots.size() / 2]:
			player.global_position = (place.call("at", spots[k].x, spots[k].y, 1.0) as Vector3)
			player.velocity = Vector3.ZERO
			await _wait(10.0)
		from.clear()
		for v: Vector2 in spots:
			from.append(place.call("at", v.x, v.y, 0.4))
	print("HOLES at %s on floor %s" % [player.global_position, player.is_on_floor()])
	var not_her: Array[RID] = [player.get_rid()]
	for n: Node in root.find_children("*", "CharacterBody3D", true, false):
		not_her.append((n as CharacterBody3D).get_rid())
	var gone := Callable()
	if TUNNELS.has(id):
		var c: Dictionary = ((ranch.call(TUNNELS[id][0]) as Node3D).get_script() as Script).get_script_constant_map()
		if c.has("AWAY") and c.has("TMID"):
			var a: Vector3 = (c["MOUTH"] as Vector3) + (c["AWAY"] as Vector3)
			gone = func(p: Vector3) -> bool:
				var q := Vector2(-(p.z - a.z), p.x - a.x)
				return q.x > -4.0 and q.x < 20.0 and q.y < 25.0 and (q - (c["TMID"] as Vector2)).dot(c["TWAY"] as Vector2) < -0.4
	var t := Time.get_ticks_msec()
	var r := {"holes": [] as Array[Vector3], "open": [] as Array[Vector3], "spots": 0, "all": true}
	for start: Vector3 in from:
		if (r.open as Array).any(func(p: Vector3) -> bool: return p.distance_to(start) < 1.5):
			continue
		var one := Holes.find(player.get_world_3d().direct_space_state, start, player.collision_mask, 60.0, int(arg("most", "150000")), float(arg("cell", "0.4")), not_her, player.floor_max_angle, gone)
		print("FROM %s: %d spots, %d holes" % [start.round(), one.spots, (one.holes as Array).size()])
		(r.holes as Array).append_array(one.holes)
		for w: Array in one.ways:
			var said := PackedStringArray()
			for i in range(0, w.size(), maxi(1, w.size() / 14)):
				said.append(str((w[i] as Vector3).snappedf(0.1)))
			print("WAY to %s: %s" % [(w[-1] as Vector3).snappedf(0.1), " ".join(said)])
		(r.open as Array).append_array(one.open)
		r.spots += one.spots
		r.all = r.all and one.all
	for h: Vector3 in r.holes:
		print("HOLE %s" % h.snappedf(0.1))
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for p: Vector3 in r.open:
		lo = lo.min(p)
		hi = hi.max(p)
	print("HOLES %s: %d spots, all %s, %d holes, from %s to %s, %d s" % [id, r.spots, r.all, (r.holes as Array).size(), lo.round(), hi.round(), (Time.get_ticks_msec() - t) / 1000])
	print("HOLES_DONE")
	quit()
