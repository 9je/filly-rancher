extends "res://test_input/input_test.gd"
## CHAOS MONKEY (OVERHAUL.md 4b). A new game from the title screen, then `--minutes` of random
## REAL input: every action is an InputEvent (RealInput) or a window event a player causes
## (focus lost, window resized). It walks into walls and corners, jumps everywhere, spams the
## beam and E, opens and closes the pause menu and every menu key, pauses mid-cutscene, saves
## and loads from the pause menu at odd moments, sleeps at odd times, and alt-tabs.
##
## It never sets game state. It READS the game only to log what went wrong:
##   CHAOS_BUG fell <pos>          the player under the terrain or far off the map
##   CHAOS_BUG softlock <what>     inputs for 30 s and nothing on screen changed state
##   CHAOS_BUG stuck_menu <name>   a menu that Escape could not close in 10 s
## and every engine error and warning lands in the session log (--session-log).
##
##   ... -s res://bots/chaos_bot.gd -- --minutes=20 --seed=3 --shots=/abs/dir --session-log=/abs/log.jsonl
##
## Prints CHAOS_DONE <bugs> <errors> when the time is up.

const ACTIONS: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right",
	&"jump", &"sneak", &"sprint", &"beam", &"treat", &"whistle", &"gallop", &"interact",
	&"toggle_hints", &"zoom_in", &"zoom_out"]
const MOVES: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right"]
const SHOT_EVERY_S := 20.0

var minutes := 15.0
var seed_value := 1
var shots_dir := ""
var rng := RandomNumberGenerator.new()
var bugs: Array[String] = []
var _held: Dictionary = {}
var _t := 0.0
var _last_state := ""
var _same_since := 0.0
var _actions := {}


func name() -> String:
	return "chaos_bot"


func _play() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--minutes="):
			minutes = float(a.substr(10))
		elif a.begins_with("--seed="):
			seed_value = int(a.substr(7))
		elif a.begins_with("--shots="):
			shots_dir = a.substr(8)
	rng.seed = seed_value
	_deadline_s = minutes * 60.0 + 600.0
	if not await boot_new_game():
		return
	await wait(2.0)
	# Even the creator gets mashed a little before it is accepted.
	for i in 10:
		await _random_tap()
	if RI.find_text(root, "This is me") != null:
		await finish_creator()
	if shots_dir != "":
		DirAccess.make_dir_recursive_absolute(shots_dir)
		_shoot_every()
	var end_ms := Time.get_ticks_msec() + int(minutes * 60000.0)
	while Time.get_ticks_msec() < end_ms and not _done:
		var roll := rng.randf()
		if roll < 0.45:
			await _random_walk()
		elif roll < 0.70:
			await _random_tap()
		elif roll < 0.78:
			await _random_look()
		elif roll < 0.84:
			await _pause_poke()
		elif roll < 0.88:
			await _save_or_load()
		elif roll < 0.92:
			await _focus_blip()
		elif roll < 0.95:
			await _resize()
		else:
			await _mash_menus()
		_watch()
	_release_everything()
	var sl := root.get_node_or_null(^"SessionLog")
	if sl != null:
		sl.call(&"finish")
	print("CHAOS_DONE bugs=%d actions=%s" % [bugs.size(), JSON.stringify(_actions)])
	for b in bugs:
		print("CHAOS_BUG %s" % b)
	ok("chaos done")


func _count(kind: String) -> void:
	_actions[kind] = int(_actions.get(kind, 0)) + 1


func _bug(s: String) -> void:
	if s in bugs:
		return
	bugs.append(s)
	print("CHAOS_BUG %s" % s)
	var sl := root.get_node_or_null(^"SessionLog")
	if sl != null:
		sl.call(&"event", "bot_bug", {"bot": "chaos", "what": s})


func _release_everything() -> void:
	for a: StringName in _held.keys():
		RI.release(a)
	_held.clear()


func _random_walk() -> void:
	_count("walk")
	var a: StringName = MOVES[rng.randi_range(0, MOVES.size() - 1)]
	RI.press(a)
	_held[a] = true
	if rng.randf() < 0.4:
		RI.press(&"sprint")
		_held[&"sprint"] = true
	var secs := rng.randf_range(0.3, 4.0)
	var t := 0.0
	while t < secs:
		if rng.randf() < 0.08:
			await tap(&"jump")
		RI.look(Vector2(rng.randf_range(-30, 30), rng.randf_range(-4, 4)))
		await wait(0.1)
		t += 0.1
	_release_everything()


func _random_tap() -> void:
	_count("tap")
	var a: StringName = ACTIONS[rng.randi_range(0, ACTIONS.size() - 1)]
	await tap(a, rng.randi_range(1, 40))


func _random_look() -> void:
	_count("look")
	for i in rng.randi_range(5, 30):
		RI.look(Vector2(rng.randf_range(-80, 80), rng.randf_range(-40, 40)))
		await frames(1)


## Escape opens the pause menu; poke it, sometimes during a cutscene, then leave it.
func _pause_poke() -> void:
	_count("pause")
	await tap(&"pause")
	await wait(rng.randf_range(0.1, 1.5))
	for i in rng.randi_range(0, 3):
		RI.key(KEY_DOWN if rng.randf() < 0.7 else KEY_UP, true)
		await frames(2)
		RI.key(KEY_DOWN, false)
		RI.key(KEY_UP, false)
	await tap(&"pause")
	await wait(0.3)
	await _ensure_unpaused()


## Save, or load the last save, from the pause menu's own buttons (by mouse, like a player).
func _save_or_load() -> void:
	await tap(&"pause")
	await wait(0.5)
	var label := "Save" if rng.randf() < 0.6 else "Load"
	var c := RI.find_text(root, label)
	if c != null:
		_count(label.to_lower())
		await click(c)
		await wait(1.0)
		# A load may ask to confirm or list slots: click the first thing that reads like yes.
		for yes in ["Load", "Yes", "Continue", "Slot 1"]:
			var y := RI.find_text(root, yes)
			if y != null and rng.randf() < 0.8:
				await click(y)
				break
		await _rebind_after_load()
	await _ensure_unpaused()


## A load can rebuild the ranch: find the new player.
func _rebind_after_load() -> void:
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 60000:
		var s := current_scene
		if s != null and s.get("player") != null and s.get("people") != null:
			ranch = s
			player = s.get("player")
			return
		await wait(0.2)
	_bug("softlock load never brought the ranch back")


func _focus_blip() -> void:
	_count("focus")
	root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await wait(rng.randf_range(0.2, 3.0))
	root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await wait(0.3)
	await _ensure_unpaused()


func _resize() -> void:
	_count("resize")
	var sizes := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1024, 768), Vector2i(1920, 1080), Vector2i(800, 600)]
	root.get_window().size = sizes[rng.randi_range(0, sizes.size() - 1)]
	await wait(0.5)


## Number keys and E in a burst: the way a confused player tries every key on a menu.
func _mash_menus() -> void:
	_count("mash")
	for i in rng.randi_range(4, 16):
		var k: Key = [KEY_1, KEY_2, KEY_3, KEY_E, KEY_ENTER, KEY_SPACE, KEY_TAB, KEY_ESCAPE, KEY_LEFT, KEY_RIGHT][rng.randi_range(0, 9)]
		RI.key(k, true)
		await frames(2)
		RI.key(k, false)
		await frames(rng.randi_range(1, 8))


## Escape until play resumes; a menu that will not close in 10 s is a stuck menu.
func _ensure_unpaused() -> void:
	var t := 0.0
	while t < 10.0:
		var m := _open_menu()
		if not paused and m == "":
			return
		RI.key(KEY_ESCAPE, true)
		await frames(2)
		RI.key(KEY_ESCAPE, false)
		await wait(0.4)
		t += 0.4
	_bug("stuck_menu %s (paused=%s)" % [_open_menu(), paused])


func _open_menu() -> String:
	if ranch == null or not is_instance_valid(ranch):
		return ""
	if ranch.has_method(&"blocking_menu"):
		var m := str(ranch.call(&"blocking_menu"))
		# Talk is play, not a stuck menu: it closes by reading on.
		return "" if m == "talk" else m
	return ""


func _watch() -> void:
	if ranch == null or not is_instance_valid(ranch) or player == null or not is_instance_valid(player):
		return
	var p := player.global_position
	var terrain: Node = ranch.get("terrain")
	if terrain != null and terrain.has_method("height_at"):
		var h := float(terrain.call("height_at", p.x, p.z))
		if p.y < h - 3.0:
			_bug("fell under terrain at (%.0f, %.0f, %.0f), ground %.1f" % [p.x, p.y, p.z, h])
	if p.length() > 2000.0 or is_nan(p.x):
		_bug("fell off the map at %s" % p)
	var state := "%.0f,%.0f|%s|%s" % [p.x, p.z, _open_menu(), paused]
	var now := Time.get_ticks_msec() / 1000.0
	if state != _last_state:
		_last_state = state
		_same_since = now
	elif now - _same_since > 30.0:
		_bug("softlock: 30 s of input and the player never moved (menu '%s', paused %s, cinematic %s)"
			% [_open_menu(), paused, Cinematic.is_playing()])
		_same_since = now


func _shoot_every() -> void:
	var n := 0
	while not _done:
		await create_timer(SHOT_EVERY_S, true, true).timeout
		n += 1
		var img := root.get_texture().get_image()
		if img != null:
			img.save_png("%s/chaos_%03d.png" % [shots_dir, n])
