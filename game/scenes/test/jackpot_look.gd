extends SceneTree
## THE BIG WINS IN THE PALACE, as a player gets them: the ranch from a save, into the hall, a game opened at its own
## station, and the ranch's own settle with a rigged generator. A picture every few frames.   JACKPOT_LOOK_DONE
##   --what=slots,rush,wheel,blackjack,cloud,boom,dig,hall,cost   --pot=4321   --every=12
const Boot := preload("res://scenes/test/laneb_boot.gd")
var out := ""
var what: PackedStringArray = ["slots", "wheel", "blackjack", "cloud", "hall"]
var pot := 4321
var every := 12
var _n := 0
var ranch: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--what="):
			what = a.substr(7).split(",")
		elif a.begins_with("--pot="):
			pot = int(a.substr(6))
		elif a.begins_with("--step="):
			every = int(a.substr(7))
	_run.call_deferred()


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [out, _n], 0.92)
	print("PIC %d %s" % [_n, name])
	_n += 1


func _film(name: String, pics: int, step := 0) -> void:
	for k in pics:
		for i in (step if step > 0 else every):
			await process_frame
		await _snap("%s %d" % [name, k])


## A generator whose next draws give `want` (a Callable that says so of one that has been wound to a seed).
func _wind(want: Callable) -> void:
	var rng: RandomNumberGenerator = ranch.get("_casino_rng")
	for s in 400000:
		rng.seed = s
		if want.call(rng):
			rng.seed = s
			return
	print("INFO no seed")


func _open(station: String) -> Node:
	var hall: Node3D = ranch.get("palace_interior")
	var at: Vector3 = hall.call("station_point", StringName(station))
	Boot.stand(ranch, at, at + hall.global_basis * Vector3(-1, 0, 0))
	for i in 20:
		await process_frame
	print("INFO opened ", ranch.call("_open_palace_station", station))
	for i in 30:
		await process_frame
	return ranch


func _shut(menu: String) -> void:
	ranch.get(menu).call("close")
	for i in 20:
		await process_frame


func _run() -> void:
	ranch = await Boot.boot(self, Boot.FIXTURE, Vector2i(1280, 720))
	ranch.get("_game_state").story.set_flag("palace_open")
	ranch.get("_economy").call("grant", 50000)
	ranch.call("_move_into_palace")
	# (The save has a thank you waiting.)
	for i in 1200:
		await process_frame
		if i > 90 and not Cinematic.is_playing():
			break
	ranch.call("_set_jackpot", pot)
	for i in 60:
		await process_frame
	for w in what:
		ranch.call("_set_jackpot", pot)
		match w:
			"slots", "rush":
				await _open("slots" if w == "slots" else "slots_rush")
				var menu: Node = ranch.get("slots_menu")
				var rules: GDScript = menu.get("rules")
				menu.call("set_stake_index", 2)
				_wind(func(r: RandomNumberGenerator) -> bool: return rules.spin(r) == [5, 5, 5])
				ranch.call("play_slots", 200)
				await _film(w, 14, 24)
				await _film(w, 24, 18)
				await _shut("slots_menu")
			"three":
				await _open("slots")
				var rules: GDScript = ranch.get("slots_menu").get("rules")
				_wind(func(r: RandomNumberGenerator) -> bool: return rules.spin(r) == [3, 3, 3])
				ranch.call("play_slots", 50)
				for i in 200:
					await process_frame
				await _film(w, 16, 20)
				await _shut("slots_menu")
			"wheel":
				await _open("wheel")
				var wheel: GDScript = load("res://systems/wheel.gd")
				var m: Node = ranch.get("wheel_menu")
				m.call("set_chip", 1)
				m.call("add_bet", 4)
				_wind(func(r: RandomNumberGenerator) -> bool: return wheel.spin(r) == 24)
				ranch.call("play_wheel", m.call("bets"))
				await _film(w, 6, 50)
				await _film(w, 16)
				await _shut("wheel_menu")
			"blackjack", "royal":
				await _open("blackjack")
				var round_script: GDScript = load("res://systems/blackjack_round.gd")
				var m: Node = ranch.get("blackjack_menu")
				var royal: bool = w == "royal"
				m.call("set_stake_index", 2)
				_wind(func(r: RandomNumberGenerator) -> bool:
					var h: RefCounted = round_script.deal(r, 100)
					var cards: Array = h.get("player")
					return int(h.get("ending")) == 1 and royal == (0 in cards and 11 in cards))
				ranch.call("play_blackjack", 1000 if royal else 100)
				await _film(w, 24 if royal else 18)
				await _shut("blackjack_menu")
			"cloud", "cloud8":
				await _open("cloud_drop")
				var drop: GDScript = load("res://systems/cloud_drop.gd")
				var want := 12 if w == "cloud" else 11
				_wind(func(r: RandomNumberGenerator) -> bool: return int(drop.drop(r)["bucket"]) == want)
				ranch.call("play_cloud_drop", 200)
				await _film(w, 3, 48)
				await _film(w, 24)
				await _shut("cloud_drop_menu")
			"dig":
				await _open("gem_dig")
				ranch.call("play_gem_dig", 50, 5)
				for b in 25:
					if (ranch.get("_dig_open") as Array).size() < 11 and not b in (ranch.get("_dig_bugs") as Array):
						ranch.call("dig_gem", b)
				for i in 30:
					await process_frame
				ranch.call("cash_out_gem_dig")
				await _film(w, 18)
				await _shut("gem_dig_menu")
			"boom":
				await _open("rainboom")
				var boom: GDScript = load("res://systems/rainboom.gd")
				_wind(func(r: RandomNumberGenerator) -> bool: return boom.crash_point(r) > 30.0)
				ranch.call("play_rainboom", 50)
				for i in 60 * 22:
					await process_frame
				ranch.call("cash_out_rainboom", float(ranch.get("rainboom_menu").get("_m")))
				await _film(w, 18)
				await _shut("rainboom_menu")
			"hall":
				# The sign over the slots, at rest and in its fit, from where she walks.
				var hall: Node3D = ranch.get("palace_interior")
				(ranch.get_node(^"HUD") as CanvasLayer).visible = false
				var cam := Camera3D.new()
				cam.fov = 55.0
				ranch.add_child(cam)
				cam.global_position = hall.to_global(Vector3(-2.5, 2.0, -2.0))
				cam.look_at(hall.to_global(Vector3(-13.0, 3.4, -6.2)))
				cam.make_current()
				for i in 30:
					await process_frame
				await _snap("sign at rest")
				cam.global_position = hall.to_global(Vector3(2.5, 2.2, 5.0))
				cam.look_at(hall.to_global(Vector3(-10.0, 2.8, -6.2)))
				await _film("sign from the floor", 1)
				Boot.stand(ranch, hall.to_global(Vector3(-6.0, 0.0, -3.0)), hall.to_global(Vector3(-13.0, 0.0, -6.0)))
				hall.call("celebrate", ranch.get("player").global_position)
				hall.call("set_jackpot", 1000)
				await _film("fit", 14, 24)
				cam.queue_free()
			"race":
				var card: CanvasLayer = (load("res://ui/race_result_card.gd") as GDScript).new()
				ranch.add_child(card)
				var field: Array[Dictionary] = []
				for n: String in ["Lotus", "Caramel", "Cherry Berry", "Sassaflash", "Minuette"]:
					field.append({"name": n, "player": n == "Lotus"})
				card.call("show_finish", field, {"order": [0, 3, 1, 4, 2], "times": [31.2, 32.0, 33.1, 31.6, 32.5]}, 0, 100, 1240)
				card.call("show_long_shot")
				await _film(w, 12, 20)
				card.queue_free()
			"cost":
				await _cost()
	print("JACKPOT_LOOK_DONE")
	quit()


func _cost() -> void:
	await _open("slots")
	var menu: Node = ranch.get("slots_menu")
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for part in ["idle", "jackpot, first", "jackpot, second"]:
		if part != "idle":
			ranch.call("_set_jackpot", pot)
			_wind(func(r: RandomNumberGenerator) -> bool: return menu.get("rules").spin(r) == [5, 5, 5])
			ranch.call("play_slots", 200)
		var ms: Array[float] = []
		var shown: Array[float] = []
		var t0 := Time.get_ticks_usec()
		while ms.size() < 40 or Time.get_ticks_usec() - t0 < 9000000:
			var was := Time.get_ticks_usec()
			await process_frame
			ms.append(float(Time.get_ticks_usec() - was) / 1000.0)
			if part != "idle" and bool(menu.call("_showing")):
				shown.append(ms.back())
			if ms.size() > 6000:
				break
		if part != "idle":
			shown.sort()
			print("INFO   with the board up: %d frames, median %.2f, p99 %.2f, worst %.2f ms" % [shown.size(), shown[shown.size() / 2],
				shown[int(shown.size() * 0.99)], shown.back()])
		var sorted := ms.duplicate()
		sorted.sort()
		var sum := 0.0
		for m in ms:
			sum += m
		print("INFO %s: %d frames, mean %.2f, median %.2f, p99 %.2f, worst %.2f ms" % [part, ms.size(), sum / ms.size(),
			sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.99)], sorted.back()])
	await _shut("slots_menu")
