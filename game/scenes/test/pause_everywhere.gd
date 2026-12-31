extends SceneTree
## PAUSE, PRESSED IN EVERY STATE THERE IS (docs/REPEATS.md 11; owner: "Pause works in every state, including dialogue"). A real Esc: the world must
## stand still with the pause menu up (or the menu that was open steps back), and a second Esc gives everything back as it was.
##   tools/slot.sh tools/bin/godot-4.7.2 --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://scenes/test/pause_everywhere.gd -- --people [--only=scene,talk] [--not=..]
##   PAUSE <state> OK | BAD why      PAUSE_DONE bad=<n> of <n>
## What systems/watch/rule_pause.gd says of it stands between (WATCH_BAD): both have to be silent.
const Boot := preload("res://scenes/test/ps_boot.gd")
const SeenScript := preload("res://systems/seen.gd")
const RI := preload("res://test_input/real_input.gd")
const MENUS := {"build": "build_menu", "market": "market_menu", "depot": "depot_menu", "casino": "casino_menu", "slots": "slots_menu", "wheel": "wheel_menu", "blackjack": "blackjack_menu",
	"race": "race_menu", "rainboom": "rainboom_menu", "cloud_drop": "cloud_drop_menu", "gem_dig": "gem_dig_menu", "prize": "prize_menu", "letter": "letter_panel", "morning": "morning_card", "show": "show_menu"}
const STATIONS := {"slots": "slots", "wheel": "wheel", "blackjack": "blackjack", "race": "racing", "rainboom": "rainboom", "cloud_drop": "cloud_drop", "gem_dig": "gem_dig", "prize": "cage"}
const PLACES := {"beach": "tide_beach", "caves": "crystal_caves", "wood": "deep_everfree", "appleloosa": "appleloosa", "cloudsdale": "cloudsdale", "gala": "canterlot", "gorge": "ghastly_gorge", "vegas": "las_pegasus"}

var ranch: Node
var pm: Node
var player: CharacterBody3D
var people: Node
var bad := 0
var n := 0
var only := PackedStringArray()
var but := PackedStringArray()


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
		if a.begins_with("--not="):
			but = a.substr(6).split(",")
	_run.call_deferred()


func _wants(s: String) -> bool:
	return (only.is_empty() or Array(only).any(func(o: String) -> bool: return s.begins_with(o))) and not Array(but).any(func(o: String) -> bool: return s.begins_with(o))


func _wait(secs: float) -> void:
	for i in ceili(secs * 60.0):
		await process_frame


func _esc(held := 0.1) -> void:
	RI.key(KEY_ESCAPE, true)
	await _wait(held)
	RI.key(KEY_ESCAPE, false)
	await _wait(0.4)


func _say(state: String, why: String) -> void:
	n += 1
	bad += 1 if why != "" else 0
	print("PAUSE %s %s" % [state, "OK" if why == "" else "BAD " + why])


func _clock() -> float:
	return float((ranch.get("_world") as Object).call("elapsed"))


## In the world, a talk, a scene, a game: the pause menu, and back.
func _over(state: String) -> void:
	var talk := bool(people.call("is_talking"))
	var scene := Cinematic.is_playing()
	await _esc()
	if not bool(pm.call("is_open")):
		_say(state, "Esc did nothing (menu %s)" % ranch.call("blocking_menu"))
		return
	if not paused:
		_say(state, "the menu is up and the world runs")
		return
	var c := Cinematic.shared(self)
	var was := [player.global_position, _clock(), c.shot_no, c._camera.global_position if scene and c._camera != null else Vector3.ZERO]
	await _wait(1.5)
	var why := ""
	if player.global_position.distance_to(was[0]) > 0.02:
		why = "she moved %.2f m under it" % player.global_position.distance_to(was[0])
	elif absf(_clock() - float(was[1])) > 0.05:
		why = "the clock went on"
	elif scene and (not Cinematic.is_playing() or c.shot_no != was[2] or c._camera.global_position.distance_to(was[3]) > 0.01):
		why = "the scene went on under it"
	elif not (pm as CanvasLayer).visible or SeenScript.over(pm as CanvasLayer) != "":
		why = "it can not be seen (%s)" % SeenScript.over(pm as CanvasLayer)
	await _esc()
	if why == "":
		if bool(pm.call("is_open")):
			why = "the second Esc did not close it"
		elif paused:
			why = "the world stayed still"
		elif talk != bool(people.call("is_talking")) or talk and not scene and not (people.get("talk_box") as CanvasLayer).visible:
			why = "the talk did not come back"
		elif scene and not Cinematic.is_playing():
			why = "the scene did not come back"
		elif scene and (people.get("talk_box") as CanvasLayer).visible:
			why = "the talk stands over the scene"
	_say(state, why)


## Over a menu of its own: it steps back, and nothing is left standing still.
func _menu(state: String, m: Node) -> void:
	for i in 6:
		await _esc()
		if not bool(m.call("is_open")):
			break
	await _wait(0.4)
	var why := ""
	if bool(m.call("is_open")):
		why = "six presses did not close it"
	elif paused and String(ranch.call("blocking_menu")) == "":
		why = "closed, and the world stands still"
	for i in 6:
		if not paused:
			break
		await _esc()
	_say(state, why)


func story_flag(f: String) -> void:
	ranch.call("get_story").call("set_flag", f)


func _calm() -> void:
	for i in 40:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		elif String(ranch.call("blocking_menu")) == "talk":
			RI.key(KEY_E, true)
			await _wait(0.05)
			RI.key(KEY_E, false)
		elif paused:
			await _esc()
		else:
			break
		await _wait(0.6)
	paused = false
	player.velocity = Vector3.ZERO
	await _wait(0.3)


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	# Esc all the way through the loading.
	var booting := [true]
	if _wants("boot"):
		(func() -> void:
			while booting[0]:
				RI.key(KEY_ESCAPE, true)
				await process_frame
				RI.key(KEY_ESCAPE, false)
				for i in 25:
					await process_frame).call()
	ranch = await Boot.boot(self)
	booting[0] = false
	while not bool(ranch.get("boot_done")):
		await process_frame
	await _wait(0.5)
	pm = ranch.call("get_pause_menu")
	player = ranch.get("player")
	people = ranch.get("people")
	if _wants("boot"):
		await _esc()
		await _wait(0.5)
		var open := bool(pm.call("is_open")) and paused
		if open:
			await _esc()
		_say("boot", "" if open and not paused else "after Esc all through the loading: menu %s paused %s" % [pm.call("is_open"), paused])
	var story: Object = ranch.call("get_story")
	for f in ["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained"]:
		story.call("set_flag", f)
	ranch.set("_interactive", true)
	ranch.get("_economy").call("grant", 5000)
	people.call("populate")
	await _calm()
	await _states()
	print("PAUSE_DONE bad=%d of %d" % [bad, n])
	quit()


func _states() -> void:
	if _wants("walk"):
		await _over("standing")
		RI.press(&"move_forward")
		await _wait(0.6)
		await _over("walking")
		RI.press(&"jump")
		await _wait(0.12)
		RI.release(&"jump")
		await _over("in a jump")
		RI.release(&"move_forward")
		await _calm()
	if _wants("talk"):
		for id: StringName in [&"marigold", &"bramble"]:
			var who: Node3D = people.call("npc", id)
			if who == null:
				continue
			ranch.call("_place_player", who.global_position + who.global_basis.z * -1.6 + Vector3(0, 0.1, 0), 0.0)
			await _wait(0.4)
			people.call("talk", String(id))
			if not bool(people.call("is_talking")):
				_say("talk %s" % id, "NOT REACHED")
				continue
			await _over("talk %s, a line coming" % id)
			await _wait(3.0)
			if bool(people.call("is_talking")):
				await _over("talk %s, a line up" % id)
			for i in 12:
				if not bool(people.call("is_talking")) or bool(people.get("runner").call("has_choices")):
					break
				people.call("_on_advanced")
				await _wait(0.3)
			if bool(people.call("is_talking")):
				await _wait(3.0)
				await _over("talk %s, a choice" % id)
			await _calm()
	for m: String in MENUS:
		if not _wants("menu"):
			break
		if (m in STATIONS or m == "casino") and not bool(ranch.call("is_in_palace")):
			ranch.call("get_story").call("set_flag", "palace_open")
			ranch.call("enter_palace", true)
			await _wait(1.0)
			await _calm()
		await _open(m)
		await _calm()
	if bool(ranch.call("is_in_palace")):
		ranch.call("exit_palace", true)
		await _wait(1.0)
	if _wants("film"):
		people.call("talk", "marigold")
		await _wait(0.5)
		if bool(people.call("is_talking")):
			var at := player.global_position
			Cinematic.shared(self).play([{"from": at + Vector3(3, 2, 3), "look": at + Vector3.UP, "time": 6.0}], {"freeze": [player], "host": ranch})
			await _wait(0.6)
			await _over("film over a talk")
			Cinematic.shared(self).skip()
			await _wait(1.0)
			_say("the talk after it", "" if (people.get("talk_box") as CanvasLayer).visible else "it is gone")
		else:
			_say("film over a talk", "NOT REACHED")
		await _calm()
	if _wants("scene"):
		await _scenes()
	if _wants("asleep"):
		ranch.call("_sleep_with_fade")
		await _wait(0.2)
		await _over("falling asleep")
		await _wait(0.2)
		await _dark("asleep, all black")
		await _wait(6.0)
		await _calm()
	if _wants("game"):
		await _games()
	if _wants("palace"):
		story_flag("palace_open")
		ranch.call("enter_palace", true)
		await _wait(1.0)
		if not bool(ranch.call("is_in_palace")):
			_say("the Palace", "NOT REACHED")
		await _calm()
		await _over("in the Palace")
		await _calm()
		ranch.call("exit_palace", true)
		await _wait(1.0)
		ranch.call("enter_palace", false)
		await _wait(0.2)
		await _dark("through the Palace door")
		await _wait(2.0)
		await _calm()
		ranch.call("exit_palace", true)
		await _wait(1.0)
	for p: String in PLACES:
		if not _wants("place"):
			break
		var place: Node3D = ranch.call(PLACES[p])
		if place == null:
			_say("in %s" % p, "NOT REACHED")
			continue
		if place.has_method("show_for_probe"):
			place.call("show_for_probe")
		elif place.has_method("step_in"):
			place.call("step_in", true)
		await _wait(3.0)
		for i in 10:
			if not Cinematic.is_playing():
				break
			await _over("a scene of %s" % p)
			Cinematic.shared(self).skip()
			await _wait(1.0)
		await _over("in %s" % p)
		await _calm()
		if place.has_method("step_in") and bool(place.get("inside")):
			place.call("step_in", false)
		elif place.has_method("be_inside"):
			place.call("be_inside", false)
		await _wait(1.0)
		await _calm()
	if _wants("works"):
		var fac: Object = ranch.call("rainbow_factory")
		fac.call("enter")
		await _wait(2.0)
		await _over("in the Rainbow Factory")
		await _calm()
		fac.call("leave")
		await _wait(1.0)


## Black when it is pressed: the answer may wait for the light, not longer.
func _dark(state: String) -> void:
	await _esc()
	for i in 40:
		if bool(pm.call("is_open")):
			break
		await _wait(0.1)
	if not bool(pm.call("is_open")):
		_say(state, "Esc did nothing in 4 s")
		return
	await _wait(0.5)
	var on: String = SeenScript.over(pm as CanvasLayer)
	await _esc()
	_say(state, "it can not be seen (%s)" % on if on != "" else "" if not paused else "the world stayed still")


func _open(m: String) -> void:
	var menu: Node = ranch.get(MENUS[m])
	if menu == null and m != "morning":
		_say("menu " + m, "NOT REACHED")
		return
	var up := false
	match m:
		"build":
			for s: Node in ranch.call("_plot_slots"):
				if s.call("get_built") == null and not up:
					up = bool(menu.call("open", s))
		"letter":
			up = bool(menu.call("open", {"sender": "Derpy", "title": "Mail", "body": "Hello."}))
		"morning":
			ranch.set("_morning_due", true)
			up = bool(ranch.call("show_morning_card"))
			menu = ranch.get("morning_card")
		"casino":
			ranch.call("_open_palace_station", "cage")
			await _wait(0.3)
			(ranch.get("prize_menu") as Object).emit_signal("lobby_requested")
			up = bool(menu.call("is_open"))
		_ when m in STATIONS:
			up = bool(ranch.call("_open_palace_station", STATIONS[m]))
		_:
			up = bool(menu.call("open"))
	await _wait(0.5)
	if not bool(menu.call("is_open")):
		_say("menu " + m, "NOT REACHED")
		return
	# A hand dealt, a wheel going: with a bet on it.
	if m in ["slots", "wheel", "blackjack", "race", "cloud_drop", "gem_dig"]:
		RI.key(KEY_ENTER, true)
		await _wait(0.05)
		RI.key(KEY_ENTER, false)
		await _wait(0.4)
	await _menu("menu " + m, menu)


func _scenes() -> void:
	var c := Cinematic.shared(self)
	var at := player.global_position
	var shots := func(until := Callable()) -> Array:
		return [{"from": at + Vector3(4, 2, 4), "to": at + Vector3(2, 2, 4), "look": at + Vector3.UP, "time": 8.0, "caption": "Hello there."}.merged({"until": until} if until.is_valid() else {}),
			{"from": at + Vector3(-4, 2, 4), "look": at + Vector3.UP, "time": 6.0}]
	c.play(shots.call(), {"freeze": [player], "host": ranch})
	await _wait(1.0)
	await _over("a scene")
	await _over("a scene, again")
	await _esc(Cinematic.SKIP_HOLD + 0.25)
	await _wait(1.0)
	_say("a scene, Esc held: skipped", "" if not Cinematic.is_playing() and not bool(pm.call("is_open")) and not paused else "playing %s menu %s" % [Cinematic.is_playing(), pm.call("is_open")])
	await _calm()
	c.play(shots.call(), {"freeze": [player], "host": ranch, "skippable": false})
	await _wait(1.0)
	await _over("a scene that is not skipped")
	c.skip()
	await _wait(1.5)
	var on := [true]
	c.play(shots.call(func() -> bool: return not on[0]), {"host": ranch, "skippable": false})
	await _wait(1.0)
	await _over("a scene you play in")
	on[0] = false
	await _wait(0.2)
	await _calm()
	# One of the ranch's own, asked for while the menu is up: it waits.
	await _esc()
	c.play(shots.call(), {"freeze": [player], "host": ranch})
	await _wait(1.0)
	var early := Cinematic.is_playing()
	await _esc()
	await _wait(0.6)
	_say("a scene asked for under the menu", "it began under it" if early else "" if Cinematic.is_playing() else "it never came")
	await _calm()


func _games() -> void:
	var hunt: Node = ranch.get("hunt")
	var enc: Node = hunt.get("encounters")
	var sp: Node = ranch.get("spawner")
	(hunt.get("canon") as Node).set(&"busy", false)
	ranch.get("_world").call("set_elapsed", 1400.0)
	for id: StringName in [&"milkyway", &"carrottop"]:
		var data := load("res://data/ponies/%s.tres" % id) as PonyData
		for p: Node3D in sp.call("get_spawned"):
			if p.call("get_data") != null and p.call("get_data").id == id:
				sp.call("forget", p)
				p.queue_free()
		await _wait(0.1)
		(sp.get("_arrivals") as Array).clear()
		var m: Node3D = sp.call("get_markers")[2]
		var at: Vector3 = sp.call("_ground_point", m, 723)
		var pony: Node3D = sp.call("spawn_guest", data, {}, at + Vector3(0, 0.05, 0))
		if pony == null:
			_say("game %s" % id, "NOT REACHED")
			continue
		pony.set_meta(&"first_turn", true)
		ranch.call("_place_player", ranch.call("_ground_point", at + Vector3(5, 0, 0)) + Vector3(0, 0.2, 0), PI * 0.5)
		var g: Node = null
		for i in 720:
			await physics_frame
			g = (enc.get("_games") as Dictionary).get(pony.get_instance_id())
			if g != null and not bool(g.call("waiting")):
				break
		if g == null:
			_say("game %s" % id, "NOT REACHED")
			continue
		await _over("game %s, she shows it" % id)
		for i in 900:
			if g.get("phase") == &"play":
				break
			await physics_frame
		await _over("game %s, played" % id)
		g.call("win")
		await _wait(0.4)
		await _over("game %s, won" % id)
		for k in 5:
			await _wait(1.3)
			if Cinematic.is_playing():
				await _over("game %s, her scene after" % id)
				break
			var card := String(ranch.call("blocking_menu"))
			if card != "" or paused:
				print("PAUSE_NOTE after the win: %s paused %s" % [card, paused])
				break
		await _wait(3.0)
		await _over("game %s, she follows" % id)
		await _calm()
