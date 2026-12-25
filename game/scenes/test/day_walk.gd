extends SceneTree
## A WHOLE DAY ON FOOT, for frame_book.gd (lag 1A, 2026-12-25): up before dawn, through the dawn by the ranch, over to
## town, round the valley, into the casino and to every table, out again, the menus, dusk, night, and the next dawn,
## with the real keys and the clock at four times its pace (so nothing is jumped over).
##   -- --hitches [--day=4] [--clear (every story done with: an ordinary day)] [--night (straight to the evening)] [--short (dawn, town and the menus)]   DAY_WALK_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Book := preload("res://scenes/test/frame_book.gd")
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var world: Object
var _film := 0.0


func _initialize() -> void:
	_run.call_deferred()


func arg(key: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + key:
			return "1"
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return d


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	rig = ranch.get("_rig")
	world = ranch.get("_world")
	var story: Object = ranch.call("get_story")
	for f: String in ["has_scoop", "met_fennel", "tumble_joined", "met_bramble", "met_pip", "depot_explained", "palace_open", "permit_lake"]:
		story.call("set_flag", f)
	if arg("clear") != "":
		for d: Dictionary in load("res://systems/story_calendar.gd").ORDER:
			for f: String in d.begun:
				story.call("set_flag", f)
			story.call("set_flag", d.done)
	(ranch.get("_economy") as Object).call("grant", 3000)
	for f in ranch.call("get_region_fences"):
		f.call("set_open", true)
	var day := int(arg("day", "4"))
	Book.part = "PROBE jump"
	world.call("set_elapsed", 1200.0 * day - 25.0)
	await wait(4.0)
	(load("res://systems/tuning.gd") as Script).call("set_value", &"world.clock_speed", 4.0)
	if arg("night") == "":
		Book.part = "dawn, the ranch"
		await go([Vector2(-59, 20), Vector2(-75, 6), Vector2(-60, -2)])
		Book.part = "into town"
		await go([Vector2(-40, 2), Vector2(-20, 4), Vector2(-4, 8), Vector2(8, 0), Vector2(2, -14)])
		if arg("short") != "":
			await _menus()
			print("DAY_WALK_DONE")
			quit()
			return
		Book.part = "round the valley"
		await go([Vector2(30, -20), Vector2(60, -10), Vector2(98, 4), Vector2(80, 40), Vector2(60, 60), Vector2(30, 50), Vector2(6, 20)])
		await _casino(1)
		await _casino(2)
		Book.part = "after the casino"
		await go([Vector2(0, -10), Vector2(-14, -30), Vector2(10, -60), Vector2(36, -90)])
		await _menus()
		Book.part = "back to the ranch"
		await go([Vector2(0, -40), Vector2(-20, 4), Vector2(-59, 20)])
	Book.part = "PROBE jump"
	world.call("set_elapsed", 1200.0 * day + 650.0)
	await wait(3.0)
	Book.part = "dusk"
	await go([Vector2(-40, 2), Vector2(-4, 8), Vector2(-20, 4)])
	await till(780.0)
	Book.part = "nightfall"
	await go([Vector2(2, -14), Vector2(-14, -30), Vector2(-40, 2)])
	Book.part = "night"
	await go([Vector2(-59, 20), Vector2(-75, 6), Vector2(-59, 20)])
	Book.part = "PROBE jump"
	world.call("set_elapsed", 1200.0 * day + 1170.0)
	await wait(3.0)
	Book.part = "the next dawn"
	await go([Vector2(-75, 6), Vector2(-59, 20), Vector2(-40, 2), Vector2(-4, 8)])
	print("DAY_WALK clock at the end %.0f, day %d" % [fposmod(float(world.call("elapsed")), 1200.0), world.call("cycle_index")])
	print("DAY_WALK_DONE")
	quit()


## A drawn frame of somebody at the keys: scenes are watched for a while and then held away, talks are clicked through.
func frame() -> void:
	await process_frame
	paused = paused and _menu != null
	if Cinematic.is_playing():
		_film += root.get_process_delta_time()
		if _film > 12.0:
			Cinematic.shared(self).skip()
	else:
		_film = 0.0
	if Engine.get_process_frames() % 20 == 0:
		var people: Node = ranch.get("people")
		if people != null and bool(people.call("is_talking")):
			if bool((people.get("runner") as Object).call("has_choices")):
				people.call("_on_chose", 0)
			else:
				people.call("_on_advanced")
		var lp: Node = ranch.get("letter_panel")
		if lp != null and lp.get("visible") and lp.has_method("close_button_node"):
			(lp.call("close_button_node") as Button).pressed.emit()


var _menu: Object


func wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await frame()
		t += root.get_process_delta_time()


func till(clock: float) -> void:
	while fposmod(float(world.call("elapsed")), 1200.0) < clock:
		await frame()


func go(way: Array) -> void:
	for to: Vector2 in way:
		await _to(to)
	Input.action_release(&"move_forward")


func _to(to: Vector2) -> void:
	var t := 0.0
	var best := INF
	var since := 0.0
	while t < 14.0:
		await frame()
		var dt := root.get_process_delta_time()
		t += dt
		var d := to - Vector2(player.global_position.x, player.global_position.z)
		if d.length() < 3.0:
			return
		if Cinematic.is_playing():
			Input.action_release(&"move_forward")
			continue
		Input.action_press(&"move_forward")
		# The camera is brought round, not snapped.
		var want := atan2(-d.x, -d.y)
		var f := -rig.global_basis.z
		var off := wrapf(want - atan2(-f.x, -f.z), -PI, PI)
		if absf(off) > 2.4:
			rig.call("reset_look", want)
		else:
			rig.call("add_look_delta", clampf(off, -2.5 * dt, 2.5 * dt), 0.0)
		if d.length() < best - 0.5:
			best = d.length()
			since = 0.0
		since += dt
		if since > 1.2:
			# In the way of something: past it, at the same pace.
			Input.action_release(&"move_forward")
			var mask := player.collision_mask
			player.collision_mask = 0
			for i in 60:
				await physics_frame
				if Cinematic.is_playing() or paused:
					break
				var p := player.global_position + Vector3(d.x, 0, d.y).normalized() * minf(0.12, d.length())
				p.y = float(ranch.get("rnl_world").call("surface_at", p.x, p.z)) + 0.1
				player.global_position = p
				player.velocity = Vector3.ZERO
				d = to - Vector2(p.x, p.z)
				if d.length() < 1.0:
					break
			player.collision_mask = mask
			best = INF
			since = 0.0
	print("DAY_WALK never got to %s, at %s: put there" % [to, player.global_position])
	var was := Book.part
	Book.part = "PROBE jump"
	ranch.call("_place_player", Vector3(to.x, float(ranch.get("rnl_world").call("surface_at", to.x, to.y)) + 0.2, to.y), 0.0)
	await wait(0.5)
	Book.part = was


func _casino(n: int) -> void:
	Book.part = "into the casino %d" % n
	for i in 200:
		if bool(ranch.call("enter_palace")):
			break
		await wait(0.1)
	while bool(ranch.get("_palace_moving")) or not bool(ranch.get("_in_palace")):
		await frame()
	await wait(2.0)
	for id: String in ["slots", "wheel", "blackjack", "racing", "rainboom", "cloud_drop"]:
		Book.part = "casino %s %d" % [id, n]
		ranch.call("_open_palace_station", id)
		await wait(1.0)
		for m: String in ["slots_menu", "wheel_menu", "blackjack_menu", "race_menu", "rainboom_menu", "cloud_drop_menu"]:
			var mm: Variant = ranch.get(m)
			if mm is Object and (mm as Object).has_method("is_open") and (mm as Object).call("is_open"):
				(mm as Object).call("close")
		await wait(0.5)
	Book.part = "out of the casino %d" % n
	paused = false
	ranch.call("exit_palace")
	await wait(0.5)
	while bool(ranch.get("_palace_moving")):
		await frame()
	await wait(3.0)


func _menus() -> void:
	for m: String in ["pause_menu", "market_menu", "depot_menu"]:
		_menu = ranch.get(m)
		if _menu == null:
			continue
		for n in 2:
			Book.part = "%s %d" % [m, n + 1]
			_menu.call("open")
			await wait(0.6)
			if m == "pause_menu":
				for page in 6:
					_menu.call("open_page", page)
					await wait(0.3)
			_menu.call("close")
			await wait(0.4)
	_menu = null
	paused = false
