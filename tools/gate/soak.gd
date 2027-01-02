extends Node
## THE SOAK BOT (tools/soak.sh). Owner, 2026-12-31: "Build a bot that plays with random but valid inputs: walks, talks to everyone,
## starts and quits minigames, sleeps through days, mashes E, pauses at random. Run it for hours on the exported Windows and Linux
## builds every night starting tonight, with invariants on. Every violation is a bug."
## An autoload put in by override.cfg beside the exported program, like long.gd. It plays with the keys the game has bound just now
## (and the pad's right stick for the camera: without a screen there is no mouse to catch), and walks everywhere. What it knows it
## asks the ranch, only by looking; what it does not do by a key is logged as SOAK_DID with "(by hand)": sleeping up to the start day, and,
## seldom, being put down in a far place.
##   --seed=1  --secs=1200 (real seconds)  --start=1 (the day to start on; the ranch has a --day of its own)  --continue (what lies in the save slot, as Continue does)
##   --jumps (every 4 to 8 minutes straight to a story, a place of its own or a pony's game: world/jumps.gd, "SOAK_JUMP t kind id ..." in the log
##   and "jump" in a finding: how it got there)   --jump-to=place:Palace,game:rarity (these first)   --jump-every=<s>
##   --quit-at=<s> (saves and quits by the menu then; seldom, and by chance, without it)
##   --fault=error|crash|freeze (at 100 s, on purpose: does the log name file and line?)
##   --stop=<file> (it ends when that file is there)   and --watch for the game's own rules
## SOAK_DID t what             all it does
## SOAK_BAD {json}             what it found itself; SOAK_LAST after it, and after a WATCH_BAD: the last 40 things it did
## SOAK_MIN {json}             each minute: where, memory, nodes
## SOAK_SEEN {json}            how much of everything it got to
## SOAK_OK why                 the end. None: a crash or a freeze (soak.sh says which)
## The same seed makes the same choices; what the valley does in between hangs on the time, so a finding comes again only nearly.

const KEEP := 40
const SCENE_LONG := 170.0
const HELD_LONG := 30.0
const SHUT_LONG := 45.0
const DAY_S := 1200.0
const MOVES: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right"]
const LOOKS: Array[StringName] = [&"look_left", &"look_right", &"look_up", &"look_down"]
const HOUSES: Array[String] = ["Market", "Depot", "Board", "Mailbox", "Barn", "Farmhouse", "Palace"]
## Out in the valley, so that it gets everywhere in the end.
const CORNERS: Array[Vector2] = [Vector2(-52, 44), Vector2(74, 56), Vector2(64, -30), Vector2(20, -94), Vector2(0, 0), Vector2(100, 10), Vector2(-70, -40), Vector2(-20, 80), Vector2(118, -12)]

var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var watch: Node
var rng := RandomNumberGenerator.new()
var t := 0.0
var secs := 1200.0
var last: Array[String] = []
var seen := {}
var talked := {}
var _over := false
var _why := ""
var _down := {}
var _pause_at := 30.0
var _bed_at := 700.0
var _bed_day := -1
var _live := false
var _t0 := 0
var _min := 0
var _bads := {}
var _watched := 0
var _watch_told := {}
var _tried := {}
var _been := {}
var _doing := "boot"
var _nav: GDScript
var _consts := {}


func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + k:
			return "1"
		if a.begins_with("--" + k + "="):
			return a.split("=", true, 1)[1]
	return d


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	rng.seed = int(arg("seed", "1")) * 7919 + 13
	seed(rng.seed)
	secs = float(arg("secs", "1200"))
	_t0 = Time.get_ticks_msec()
	_pause_at = rng.randf_range(15.0, 60.0)
	_jumps = arg("jumps", "") != ""
	_jump_every = float(arg("jump-every", "0"))
	_jump_at = rng.randf_range(60.0, 180.0) if _jump_every == 0.0 else 20.0
	_jump_list = arg("jump-to", "").split(",", false)
	_bed_at = rng.randf_range(120.0, 1150.0)
	Cinematic.name_callers = true
	# The button for the log opens its folder: a bot pressed it, and three windows stood open on the owner's screen (2027-01-02).
	(load("res://systems/friend_log.gd") as GDScript).set(&"shell", func(_where: String) -> int: return OK)
	var bi: GDScript = load("res://world/boot_intent.gd")
	bi.set("driven", true)
	bi.set("bot", true)
	if arg("continue", "") == "":
		bi.call("request_new_game")
	print("SOAK_START seed %s secs %s day %s continue '%s' on %s %s" % [arg("seed", "1"), secs, arg("start", "1"), arg("continue", ""), OS.get_name(), Engine.get_version_info().get("string", "")])
	_run.call_deferred()


func real() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0


# --- what it says --------------------------------------------------------------------------------------------

func did(what: String) -> void:
	var s := "%.1f %s" % [t, what]
	if not last.is_empty() and last[-1].substr(last[-1].find(" ") + 1) == what:
		return
	last.append(s)
	if last.size() > KEEP:
		last.pop_front()
	print("SOAK_DID " + s)


func count(k: String, n := 1) -> void:
	seen[k] = int(seen.get(k, 0)) + n


func doing(what: String) -> void:
	_doing = what
	if is_instance_valid(watch):
		watch.set("doing", what)
	did(what)


func bad(what: String, more := {}) -> void:
	_bads[what] = int(_bads.get(what, 0)) + 1
	if int(_bads[what]) > 25:
		return
	var line := {"rule": "soak", "what": what}
	line.merge(_here())
	line["seed"] = arg("seed", "1")
	if not more.is_empty():
		line["more"] = more
	print("SOAK_BAD " + JSON.stringify(line))
	print("SOAK_LAST " + JSON.stringify(last))


func _here() -> Dictionary:
	var out := {"t": snappedf(t, 0.1), "doing": _doing}
	if not _there():
		return out
	var p := player.global_position
	var e := _elapsed()
	if not _jump.is_empty():
		out["jump"] = "%s %s, %d s before" % [_jump.kind, _jump.id, int(t - float(_jump.t))]
	out.merge({"where": [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)], "day": int(e / DAY_S) + 1, "hour": int(fposmod(e, DAY_S)),
		"scene": _filming(), "menu": _menu(), "game": bool(ranch.call("at_a_game")), "place": _place()})
	return out


func _elapsed() -> float:
	var w: Variant = ranch.get("_world")
	return float((w as Object).call("elapsed")) if w is Object else 0.0


func _place() -> String:
	if bool(ranch.get("_in_palace")):
		return "Palace"
	var p: Variant = ranch.call("place_inside")
	return String((p as Node).name) if p is Node else ""


func _rss() -> float:
	if OS.get_name() != "Linux":
		return -1.0
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	while f != null and not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("VmRSS"):
			return snappedf(l.get_slice(":", 1).strip_edges().to_float() / 1024.0, 0.1)
	return -1.0


# --- what it sees ---------------------------------------------------------------------------------------------

func _there() -> bool:
	return _live and is_instance_valid(ranch) and ranch.is_inside_tree() and is_instance_valid(player) and get_tree().current_scene == ranch


func _filming() -> bool:
	return Cinematic.is_playing()


func _menu() -> String:
	return String(ranch.call("blocking_menu")) if _there() else ""


func _asleep() -> bool:
	return bool(ranch.get("_sleeping")) or bool(ranch.get("_palace_moving"))


## Nothing over it: she could walk.
func _free() -> bool:
	return _there() and not _over and not _filming() and _menu() == "" and not get_tree().paused and not _asleep()


func _prompt() -> String:
	var hud := ranch.get_node_or_null(^"HUD")
	return String(hud.call("prompt_text")) if hud != null and hud.has_method("prompt_text") else ""


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Every frame, whatever the hands are at.
var _scene_t := 0.0
var _scene_said := false
var _shot_was := -1
var _held_t := 0.0
var _held_at := Vector3.INF
var _fell_t := 0.0
var _boot_t := 0.0
var _still_t := 0.0
var _place_t := 0.0
var _held := false
var _stop_t := 2.0
var _e_held := 0.0


func _process(delta: float) -> void:
	t += delta
	_stop_t -= delta
	if _stop_t < 0.0:
		_stop_t = 2.0
		if not _over and arg("stop", "") != "" and FileAccess.file_exists(arg("stop", "")):
			_over = true
			_why = "asked to stop"
	if _fault != "" and t > 100.0:
		_break()
	if real() > secs and not _over:
		_over = true
		_why = "time is up"
	if int(real() / 60.0) > _min:
		_min = int(real() / 60.0)
		var line := {"min": _min, "real": int(real())}
		line.merge(_here())
		line.merge({"mb": _rss(), "nodes": get_tree().get_node_count(), "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
			"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), "fps": Engine.get_frames_per_second()})
		print("SOAK_MIN " + JSON.stringify(line))
	var now := get_tree().current_scene
	if not is_instance_valid(ranch) or now != ranch:
		_live = false
		if now != null and now.get("boot_done") != null and bool(now.get("boot_done")) and now.get("player") != null:
			_begin(now)
		else:
			_boot_t += delta
			if _boot_t > 240.0:
				_boot_t = 0.0
				bad("the ranch does not come up", {"scene": String(now.name) if now != null else "none"})
			return
	_boot_t = 0.0
	if not _there():
		return
	# (What the game's own rules have found: with what was done just before.)
	if is_instance_valid(watch):
		var c: Dictionary = watch.get("count")
		var n := 0
		for k: Variant in c:
			n += int(c[k])
			if int(c[k]) > int(_watch_told.get(k, 0)):
				_watch_told[k] = int(c[k])
				if int(c[k]) <= 12:
					print("SOAK_LAST " + JSON.stringify(last))
		_watched = n
	# (One picture of it, not the whole: a day's story with four parts to play lasts five minutes, and each part has its own end.)
	var shot := Cinematic.shared(get_tree()).shot_no if _filming() else -1
	_scene_t = _scene_t + delta if shot >= 0 and shot == _shot_was else 0.0
	_shot_was = shot
	if _scene_t > SCENE_LONG and not _scene_said:
		_scene_said = true
		bad("a scene without an end", {"words": _caption()})
	if _scene_t == 0.0:
		_scene_said = false
	# THE WORLD STANDS, and nothing is open that would say so.
	_still_t = _still_t + delta if get_tree().paused and _menu() == "" and not _filming() and not _asleep() else 0.0
	if _still_t > 10.0:
		_still_t = 0.0
		bad("the world stands still and no menu is open")
		get_tree().paused = false
	var p := player.global_position
	_fell_t = _fell_t + delta if p.y < -230.0 or not p.is_finite() or player.velocity.y < -30.0 and not player.is_on_floor() else 0.0
	if _fell_t > 2.0:
		_fell_t = -20.0
		bad("fell out of the world", {"v": player.velocity.y})
		_stuck_for_good = true
	# KEYS DOWN AND SHE STANDS: nothing works any longer.
	var pushing := MOVES.any(func(a: StringName) -> bool: return bool(_down.get(a, false)))
	if not _free() or _riding():
		_held_t = 0.0
		_held_at = p
	elif pushing:
		_held_t += delta
	if _held_at == Vector3.INF or flat(p, _held_at) > 0.7 or absf(p.y - _held_at.y) > 1.5:
		_held_at = p
		_held_t = 0.0
		_held = false
	# (Sat down in somepony's story, E is the way on: the mud bath, seed 11. Only what E does not end either is a finding.)
	if _held_t > 6.0 and _prompt() != "" and t > _e_held:
		_e_held = t + 3.0
		did("held, E on '%s'" % _prompt())
		_tap(&"interact", 0.1)
	if _held_t > (HELD_LONG if _prompt() == "" else HELD_LONG * 2.0) and not _held:
		_held = true
		bad("nothing works: walks and stays where she is%s" % (", in a pony's game" if bool(ranch.call("at_a_game")) else ""), {"can": player.can_process(), "physics": player.is_physics_processing(), "floor": player.is_on_floor(),
			"v": str(player.velocity.snapped(Vector3.ONE * 0.1)), "story": bool(ranch.call("mid_story")), "prompt": _prompt(), "against": _against()})
		_stuck_for_good = true


var _stuck_for_good := false
var _fault := arg("fault", "")


## ON PURPOSE: to see that the watch over the night sees it.
func _break() -> void:
	var how := _fault
	_fault = ""
	did("breaks on purpose: " + how)
	if how == "error":
		var nopony: Node = null
		nopony.queue_free()
	elif how == "crash":
		OS.crash("SOAK fault: a crash on purpose")
	elif how == "freeze":
		while true:
			pass


func _against() -> Array:
	var out := []
	for i in player.get_slide_collision_count():
		var c := player.get_slide_collision(i)
		if c != null and c.get_normal().y < 0.6 and c.get_collider() is Node:
			out.append(String((c.get_collider() as Node).get_path()).right(70))
	return out


## What is written in the scene, and who plays it. (The label keeps the last scene's words, not shown, till the new one says something.)
func _caption() -> String:
	var c := Cinematic.shared(get_tree())
	var l: Variant = c.get("_caption")
	var words := String((l as Label).text).left(80) if l is Label and (l as Label).modulate.a > 0.05 else ""
	return ("%s %s" % [Cinematic.now_from, words]).strip_edges()


func _riding() -> bool:
	var g := _game_by(14.0, true)
	return g != null and bool(g.get("riding"))


func _begin(now: Node) -> void:
	ranch = now
	player = now.get("player")
	rig = now.get("_rig")
	watch = now.get_node_or_null(^"Watch")
	_live = true
	_held_at = Vector3.INF
	_stuck_for_good = false
	_tried.clear()
	_place_t = 0.0
	_nav = load("res://world/pony_nav.gd")
	var pm: Node = now.get("pause_menu")
	if pm != null and pm.has_signal("quit_requested"):
		pm.connect("quit_requested", func() -> void:
			# (At the end it goes out by the menu as well: that is not a player's quitting, after which soak.sh begins again.)
			if not _over:
				_why = "quit from the pause menu"
			count("quits"))
	count("ranch loads")
	did("the ranch is up, watch %s" % (watch != null))


func _exit_tree() -> void:
	_seen_line()
	if _why == "":
		bad("the game closed by itself")
		_why = "closed by itself"
	print("SOAK_OK " + _why)


func _seen_line() -> void:
	var out := seen.duplicate()
	out["talked"] = talked
	out["real"] = int(real())
	out["game_s"] = int(t)
	out["bad"] = _bads
	out["watch"] = watch.get("count") if is_instance_valid(watch) else {}
	print("SOAK_SEEN " + JSON.stringify(out))


# --- its hands ------------------------------------------------------------------------------------------------

## The key an action is bound to now (settings may have changed it).
func _event(action: StringName) -> InputEvent:
	var other: InputEvent = null
	for e: InputEvent in InputMap.action_get_events(action):
		if e is InputEventKey or e is InputEventMouseButton:
			return e.duplicate()
		if other == null:
			other = e.duplicate()
	return other


func _send(action: StringName, on: bool) -> void:
	var e := _event(action)
	if e is InputEventKey:
		var k := e as InputEventKey
		k.pressed = on
		if k.keycode == KEY_NONE:
			k.keycode = k.physical_keycode
		if k.physical_keycode == KEY_NONE:
			k.physical_keycode = k.keycode
	elif e is InputEventMouseButton:
		(e as InputEventMouseButton).pressed = on
	elif e is InputEventJoypadButton:
		(e as InputEventJoypadButton).pressed = on
	elif e is InputEventJoypadMotion:
		(e as InputEventJoypadMotion).axis_value = signf((e as InputEventJoypadMotion).axis_value) if on else 0.0
	if e != null:
		Input.parse_input_event(e)


func _hold(action: StringName, on: bool) -> void:
	if bool(_down.get(action, false)) == on:
		return
	_down[action] = on
	_send(action, on)


func _let_go() -> void:
	for a: StringName in _down:
		if bool(_down[a]):
			_down[a] = false
			_send(a, false)
	for a in LOOKS:
		if Input.is_action_pressed(a):
			Input.action_release(a)


## (Plain waiting: nothing may break it off but the end.)
func _wait(s: float) -> void:
	var until := t + s
	while t < until:
		await get_tree().process_frame


func _tap(action: StringName, hold := 0.05) -> void:
	_send(action, true)
	var until := t + hold
	await get_tree().process_frame
	while t < until:
		await get_tree().process_frame
	_send(action, false)
	await get_tree().process_frame


func _type(k: Key) -> void:
	for on: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = on
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _click(c: Control) -> void:
	var at := c.get_viewport().get_screen_transform() * (c.get_global_transform_with_canvas() * (c.size * 0.5))
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = Vector2(3, 3)
	Input.parse_input_event(m)
	await get_tree().process_frame
	for on: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = on
		b.position = at
		b.global_position = at
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if on else 0
		Input.parse_input_event(b)
		await get_tree().process_frame
		await get_tree().process_frame


## ONE FRAME OF WHATEVER IT IS AT. False: something has come over it (a scene, a menu, the end), see to that first.
func _step() -> bool:
	await get_tree().process_frame
	if not _free() or _stuck_for_good:
		_let_go()
		return false
	if t > _pause_at:
		await _pause("a game" if bool(ranch.call("at_a_game")) else "walking")
		return _free()
	_fidget()
	return true


## The keys nobody needs just now, as somebody new to it tries them.
var _fidget_at := 0.0


func _fidget() -> void:
	if t < _fidget_at:
		return
	_fidget_at = t + rng.randf_range(1.0, 7.0)
	var a: StringName = [&"jump", &"jump", &"jump", &"sprint", &"gallop", &"sneak", &"beam", &"treat", &"whistle", &"toggle_hints", &"zoom_in", &"zoom_out"][rng.randi() % 12]
	if InputMap.has_action(a):
		_tap(a, rng.randf_range(0.03, 1.2 if a in [&"sprint", &"gallop", &"sneak"] else 0.3))


# --- pause ------------------------------------------------------------------------------------------------------

func _pause_open() -> bool:
	var pm: Variant = ranch.get("pause_menu") if _there() else null
	return is_instance_valid(pm) and bool((pm as Node).call("is_open"))


func _pause(over: String) -> void:
	_pause_at = t + rng.randf_range(12.0, 90.0)
	if not _there():
		return
	_let_go()
	did("pauses over " + over)
	for tries in 3:
		await _tap(&"pause")
		await _wait(0.4)
		if not _there() or _pause_open():
			break
		# (By its own rule it does not open over a scene, a black screen, another menu.)
		if _filming() or _asleep() or bool(ranch.call("_black")) or not _menu() in ["", "talk"]:
			count("pause not now")
			return
	if not _there():
		return
	if not _pause_open():
		bad("pause does not open over " + over)
		return
	count("pause over " + over)
	if not get_tree().paused:
		bad("the pause menu is open and the world goes on")
	if rng.randf() < 0.3:
		await _press_about(rng.randi_range(2, 14))
	else:
		await _wait(rng.randf_range(0.1, 3.0))
	await _shut("PauseMenu")


## The whole way there with the keys: down to a row, and Enter.
func _pause_row(row: String) -> bool:
	_let_go()
	if not _pause_open():
		await _tap(&"pause")
		await _wait(0.3)
	if not _pause_open():
		return false
	var pm: Node = ranch.get("pause_menu")
	var want := int(((pm.get_script() as Script).get_script_constant_map()["Row"] as Dictionary)[row])
	for i in 14:
		if not _pause_open():
			return false
		if int(pm.call("selected_index")) == want:
			await _tap(&"ui_accept")
			return true
		await _tap(&"ui_down")
	bad("the pause menu's row cannot be reached: " + row)
	return false


# --- menus --------------------------------------------------------------------------------------------------------

func _press_about(n: int) -> void:
	for i in n:
		if not _there() or _over or _menu() == "":
			return
		var r := rng.randf()
		if r < 0.2:
			var all: Array[Control] = []
			for m: Node in ranch.get_children():
				if m is CanvasLayer and (m as CanvasLayer).visible and m.has_method("is_open") and bool(m.call("is_open")):
					for b: Node in m.find_children("*", "Button", true, false):
						if (b as Button).is_visible_in_tree() and not (b as Button).disabled:
							all.append(b)
			if not all.is_empty():
				await _click(all[rng.randi() % all.size()])
		else:
			await _tap([&"ui_down", &"ui_down", &"ui_down", &"ui_up", &"ui_right", &"ui_left", &"ui_accept", &"ui_accept", &"ui_accept", &"interact", &"ui_focus_next"][rng.randi() % 11])
		await _wait(rng.randf_range(0.02, 0.8))


## Shut, as a player shuts it. A question on the way ("keep it?") wants an answer.
func _shut(name_: String) -> void:
	var from := t
	while _there() and _menu() == name_:
		var r := rng.randf()
		await _tap(&"ui_cancel" if t - from < 3.0 or r < 0.6 else ([&"ui_accept", &"ui_right", &"ui_down", &"interact"] as Array)[rng.randi() % 4])
		await _wait(rng.randf_range(0.15, 0.4))
		if t - from > SHUT_LONG:
			bad("menu will not shut: " + name_)
			var m: Node = null
			for c: Node in ranch.get_children():
				if String(c.name) == name_:
					m = c
			if m != null and m.has_method("close"):
				m.call("close")
			await _wait(1.0)
			return
	if not _there() or _filming():
		return
	await _wait(0.5)
	if _there() and _menu() == "" and get_tree().paused and not _filming() and not _asleep():
		bad("still paused after a menu was shut: " + name_)
		get_tree().paused = false


func _in_menu(m: String) -> void:
	_let_go()
	if m == "talk":
		await _talk()
		return
	count("menu " + m)
	doing("in " + m)
	if m == "CreationScreen":
		await _press_about(rng.randi_range(0, 40))
		var cs: Node = ranch.get("creation_screen")
		for i in 60:
			if not _there() or _menu() != m:
				return
			var b := cs.get("_confirm") as Button
			if b != null and b.is_visible_in_tree():
				await _click(b)
			await _wait(0.4)
		bad("the character screen's button does nothing")
		cs.call("confirm")
		return
	if m in ["MorningCard", "LetterPanel"]:
		await _wait(rng.randf_range(0.0, 2.5))
		await _tap([&"interact", &"ui_accept", &"ui_cancel"][rng.randi() % 3])
		await _wait(0.4)
	elif m == "epilogue":
		await _wait(rng.randf_range(1.0, 5.0))
		await _press_about(4)
		if _there() and _menu() == m:
			_place_t += 1.0
			if _place_t > 60.0:
				_place_t = 0.0
				bad("the ending does not let go")
				_over = true
				_why = "after the ending"
		return
	else:
		await _press_about(rng.randi_range(2, 40 if not m == "PauseMenu" else 12))
	if _there() and _menu() == m:
		await _shut(m)


func _talk() -> void:
	var from := t
	var mash := rng.randf() < 0.5
	var pr: Variant = ranch.get("people")
	var who := ""
	if pr is Object and (pr as Object).get("runner") is Object:
		var cur: Variant = ((pr as Object).get("runner") as Object).call("current")
		who = String((cur as Dictionary).get("who", "")) if cur is Dictionary else ""
	talked[who] = int(talked.get(who, 0)) + 1
	count("talks")
	doing("%s with %s" % ["mashes through a talk" if mash else "talks", who])
	while _there() and _menu() == "talk" and not _over:
		if t > _pause_at:
			await _pause("talk")
			continue
		if rng.randf() < 0.25:
			await _tap(&"ui_down")
		await _tap(&"interact" if rng.randf() < 0.85 else &"ui_accept")
		await _wait(rng.randf_range(0.02, 0.12) if mash else rng.randf_range(0.6, 3.0))
		if t - from > 180.0:
			bad("a talk without an end: " + who)
			await _shut("talk")
			return


func _scene() -> void:
	_let_go()
	var r := rng.randf()
	var way := "watches" if r < 0.45 else ("skips" if r < 0.8 else "mashes")
	var skip_at := t + rng.randf_range(0.0, 14.0)
	count("scenes " + way)
	doing("%s a scene (%s)" % [way, _caption()])
	while _there() and _filming():
		if _over and way != "skips":
			way = "skips"
		if t > _pause_at:
			# (Escape held is its skip; tapped it is nothing at all.)
			_pause_at = t + rng.randf_range(12.0, 60.0)
			count("pause pressed in a scene")
			did("presses pause in a scene")
			await _tap(&"pause")
		if way == "skips" and t > skip_at or _scene_t > SCENE_LONG + 5.0:
			did("holds Escape: skips")
			await _tap(&"ui_cancel", 1.3)
			skip_at = t + 1.0
			if _scene_t > SCENE_LONG + 40.0:
				Cinematic.shared(get_tree()).call("skip")
				did("ends the scene (by hand)")
				await _wait(3.0)
		elif way == "mashes":
			await _tap([&"interact", &"interact", &"ui_accept", &"jump", &"ui_cancel"][rng.randi() % 5])
			await _wait(rng.randf_range(0.03, 0.5))
		await get_tree().process_frame


# --- hooves ----------------------------------------------------------------------------------------------------------

func _steer(way: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if way == Vector3.ZERO or cam == null:
		for a in MOVES:
			_hold(a, false)
		return
	var f := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var x := way.dot(f.cross(Vector3.UP))
	var y := way.dot(f)
	_hold(&"move_forward", y > 0.38)
	_hold(&"move_back", y < -0.38)
	_hold(&"move_right", x > 0.38)
	_hold(&"move_left", x < -0.38)


func _look(way: Vector3) -> void:
	var x := 0.0
	if way != Vector3.ZERO and is_instance_valid(rig):
		x = clampf(-angle_difference(rig.global_rotation.y, atan2(-way.x, -way.z)) * 1.4, -1.0, 1.0)
	for a: Array in [[&"look_right", x], [&"look_left", -x]]:
		if float(a[1]) > 0.08:
			Input.action_press(a[0], a[1])
		elif Input.is_action_pressed(a[0]):
			Input.action_release(a[0])


## Straight at it, asking no way of the valley's map (a tunnel is not on it).
var _straight := false


## "there", "off" (something came over it), "late", "stuck". `at`: a place, or somebody who moves.
func _walk(at: Variant, stop: float, limit: float) -> String:
	var until := t + limit
	var plan_t := 0.0
	var next := Vector3.INF
	var bow := rng.randf_range(-0.35, 0.35) if not _straight else 0.0
	var from := player.global_position
	var from_t := t
	var side := 0.0
	var side_t := 0.0
	var stuck := 0
	var run := rng.randf() < 0.5
	while t < until:
		if typeof(at) == TYPE_OBJECT and not is_instance_valid(at):
			_let_go()
			return "off"
		var to: Vector3 = (at as Node3D).global_position if at is Node3D else at
		var here := player.global_position
		if flat(here, to) < stop:
			_steer(Vector3.ZERO)
			_look(Vector3.ZERO)
			_hold(&"sprint", false)
			return "there"
		if t > plan_t:
			plan_t = t + 0.7
			next = to
			if _place() == "" and not _straight and flat(here, to) > 4.0:
				for p: Vector3 in _nav.call("route", here, to):
					if flat(p, here) > 1.1:
						next = p
						break
		var way := ((next - here) * Vector3(1, 0, 1)).normalized()
		way = way.rotated(Vector3.UP, (side * 1.25 if side_t > t else bow * smoothstep(3.0, 9.0, flat(here, next))))
		_steer(way)
		_look(way)
		if run:
			_hold(&"sprint", true)
		if t - from_t > 1.6:
			if flat(here, from) < 0.7:
				stuck += 1
				side = 1.0 if rng.randf() < 0.5 else -1.0
				side_t = t + rng.randf_range(0.5, 1.6)
				_tap(&"jump", 0.12)
				if stuck > 7:
					_let_go()
					count("walks stuck")
					return "stuck"
			from = here
			from_t = t
		if not await _step():
			return "off"
		if _game_by(12.0) != null:
			_let_go()
			return "off"
		if rng.randf() < 0.004 and _prompt() != "":
			await _press()
	_let_go()
	return "late"


## E on what offers it.
func _press() -> void:
	var p := _prompt()
	did("E on '%s'" % p if p != "" else "E on nothing")
	count("E on something" if p != "" else "E on nothing")
	await _tap(&"interact", rng.randf_range(0.02, 0.2))
	await _wait(0.25)


# --- somepony's game ----------------------------------------------------------------------------------------------------

func _game_by(within: float, left_too := false) -> Node3D:
	if not _there():
		return null
	var hunt: Variant = ranch.get("hunt")
	if not is_instance_valid(hunt) or (hunt as Object).get("encounters") == null:
		return null
	var games: Dictionary = ((hunt as Object).get("encounters") as Object).get("_games")
	for id: Variant in games:
		var g: Variant = games[id]
		if not is_instance_valid(g) or bool(g.get("won")) or bool(g.get("done")) or not left_too and float(_tried.get(id, -1.0)) > t:
			continue
		var pony: Variant = g.get("pony")
		if is_instance_valid(pony) and StringName(g.get("phase")) in [&"show", &"play"] and flat((pony as Node3D).global_position, player.global_position) < within:
			return g
	return null


func _game(g: Node3D) -> void:
	_let_go()
	var pony: Node3D = g.get("pony")
	var key := pony.get_instance_id()
	var who := String(pony.call("get_data").id) if pony.has_method("get_data") and pony.call("get_data") != null else String(pony.name)
	var r := rng.randf()
	var way := "plays" if r < 0.55 else ("quits midway" if r < 0.8 else ("mashes at" if r < 0.92 else "stands about in"))
	var until := t + (rng.randf_range(60.0, 110.0) if way == "plays" else rng.randf_range(2.0, 25.0))
	count("games " + way)
	doing("%s %s's game" % [way, who])
	var was := false
	var jumped := false
	var e_at := 0.0
	var wrong := 0.0
	var show_t := 0.0
	while t < until and is_instance_valid(g) and is_instance_valid(pony) and not bool(g.get("won")) and not bool(g.get("done")):
		if not await _step():
			# (A scene in the middle of it, a pause: back to it after.)
			if not _there() or _over or _stuck_for_good:
				return
			if _filming():
				await _scene()
			elif _menu() != "":
				await _in_menu(_menu())
			else:
				await get_tree().process_frame
			continue
		if not is_instance_valid(g) or not is_instance_valid(pony):
			break
		if flat(pony.global_position, player.global_position) > 45.0:
			break
		if way == "stands about in":
			_steer(Vector3.ZERO)
			continue
		if way == "mashes at":
			if t > e_at:
				e_at = t + rng.randf_range(0.05, 0.3)
				_steer(Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) if rng.randf() < 0.7 else Vector3.ZERO)
				_tap(&"interact" if rng.randf() < 0.7 else &"jump")
			continue
		# (Her show: she is walked up to, and some do not wait for the end of it.)
		if StringName(g.get("phase")) != &"play":
			show_t += get_process_delta_time()
			if show_t > 28.0:
				break
			var to_her := (pony.global_position - player.global_position) * Vector3(1, 0, 1)
			_steer(to_her.normalized() if to_her.length() > 3.0 else Vector3.ZERO)
			_look(to_her.normalized())
			if t > e_at and to_her.length() < 4.0:
				e_at = t + rng.randf_range(0.8, 4.0)
				_tap(&"interact")
			continue
		if rng.randf() < 0.003:
			wrong = t + rng.randf_range(0.5, 3.0)
		var b: Dictionary = g.call("bot", t > wrong)
		var to: Vector3 = b.get("to", Vector3.INF)
		var way_to := Vector3.ZERO if not to.is_finite() else (to - player.global_position) * Vector3(1, 0, 1)
		_steer(way_to.normalized() if way_to.length() > 0.35 else Vector3.ZERO)
		var eyes: Vector3 = b.get("look", to)
		_look(((eyes - player.global_position) * Vector3(1, 0, 1)).normalized() if eyes.is_finite() and flat(eyes, player.global_position) > 1.5 else Vector3.ZERO)
		var act := bool(b.get("act", false))
		if act and (not was or t > e_at):
			e_at = t + rng.randf_range(0.25, 0.6)
			_tap(&"interact")
		was = act
		var hop := bool(b.get("jump", false))
		if hop and not jumped:
			_tap(&"jump", 0.12)
		jumped = hop
	_let_go()
	_tried[key] = t + rng.randf_range(60.0, 240.0)
	if is_instance_valid(g) and bool(g.get("won")):
		count("games won")
		did("won " + who)
		return
	did("leaves %s's game (%s)" % [who, "%s, %d misses, %.0f s of play" % [g.get("phase"), int(g.get("misses")), float(g.get("play_t"))] if is_instance_valid(g) else "it is gone"])
	if _free() and way != "plays":
		var a := rng.randf() * TAU
		await _walk(player.global_position + Vector3(sin(a), 0, cos(a)) * 40.0, 3.0, 14.0)


# --- what to do next -------------------------------------------------------------------------------------------------------

func _group(names: Array, within: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for g: StringName in names:
		for n: Node in get_tree().get_nodes_in_group(g):
			if n is Node3D and n != player and (n as Node3D).is_visible_in_tree() and not n.is_in_group(&"penned") and flat((n as Node3D).global_position, player.global_position) < within \
					and absf((n as Node3D).global_position.y - player.global_position.y) < 40.0 and n not in out:
				out.append(n)
	return out


## One of them, those longest not been to first.
func _one_of(all: Array) -> Node3D:
	if all.is_empty():
		return null
	var best: Node3D = null
	var low := INF
	for n: Node3D in all:
		var s := float(_been.get(n.get_instance_id(), -400.0)) + rng.randf() * 300.0 + flat(n.global_position, player.global_position)
		if s < low:
			low = s
			best = n
	_been[best.get_instance_id()] = t
	return best


func _name(n: Node) -> String:
	if n.has_method("get_data") and n.call("get_data") != null:
		return String(n.call("get_data").id)
	for k: String in ["npc_id", "who", "id"]:
		if n.get(k) != null:
			return str(n.get(k))
	return String(n.name)


func _go_and_press(what: String, at: Variant, stop: float, limit: float) -> void:
	doing(what)
	var got: String = await _walk(at, stop, limit)
	count("walks " + got)
	if got != "there" or not _free():
		return
	await _face(at)
	for i in rng.randi_range(1, 4):
		if not _free():
			return
		if _prompt() != "" or rng.randf() < 0.15:
			await _press()
		await _wait(rng.randf_range(0.1, 1.2))


## Nopony is offered a talk whom she does not look at.
func _face(at: Variant) -> void:
	var until := t + rng.randf_range(0.7, 1.6)
	while t < until and await _step():
		if typeof(at) == TYPE_OBJECT and not is_instance_valid(at):
			break
		var to: Vector3 = (at as Node3D).global_position if at is Node3D else at
		_look(((to - player.global_position) * Vector3(1, 0, 1)).normalized())
	_let_go()


func _house(n: String) -> Vector3:
	var b := ranch.get_node_or_null("Buildings/" + n) as Node3D
	if b == null:
		return Vector3.INF
	if n == "Palace":
		return ranch.call("palace_threshold_point")
	var deep: Variant = b.get("depth")
	return b.global_position + b.global_basis.z * ((float(deep) if deep != null else 0.0) * 0.5 + 1.2)


func _next() -> void:
	var hour := fposmod(_elapsed(), DAY_S)
	var day := int(_elapsed() / DAY_S)
	if _quit_at > 0.0 and t > _quit_at:
		_quit_at = t + 60.0
		await _save_and_quit()
		return
	if _jumps and t > _jump_at:
		await _jump_on()
		return
	if _place() != "":
		await _inside()
		return
	_place_t = t
	if not _jump.is_empty() and t - float(_jump.t) < 170.0 and rng.randf() < 0.7:
		await _about_the_jump()
		return
	if hour > _bed_at and _bed_day != day:
		await _bed(day)
		return
	var r := rng.randf() * 100.0
	if r < 20.0:
		var pal := _one_of(_group([&"townsfolk"], 400.0))
		if pal != null:
			await _go_and_press("to %s, to talk" % _name(pal), pal, 1.9, 50.0)
	elif r < 38.0:
		var w := _one_of(_group([&"pony_body", &"can_win"], 90.0))
		if w != null:
			doing("to the pony " + _name(w))
			var got: String = await _walk(w, 3.0, 45.0)
			count("walks " + got)
			if got == "there" and _free():
				await _face(w)
				if _free():
					await _press()
				await _wait(rng.randf_range(0.5, 4.0))
	elif r < 50.0:
		var g: Variant = ranch.call("guide_target")
		if is_instance_valid(g) and (g as Node3D).is_inside_tree():
			await _go_and_press("where the goal points: " + String((ranch.call("current_objective") as Dictionary).get("words", "")), g, 2.0, 70.0)
	elif r < 60.0:
		var h: String = HOUSES[rng.randi() % HOUSES.size()]
		var at := _house(h)
		if at.is_finite() and h != "Farmhouse":
			await _go_and_press("to the " + h, at, 1.6, 70.0)
	elif r < 67.0:
		var s := _one_of(_group([&"small_thing", &"scene_cast", &"has_his_job"], 120.0))
		if s != null:
			await _go_and_press("to look at " + _name(s), s, 1.8, 40.0)
	elif r < 76.0:
		var slots: Array = ranch.call("_plot_slots")
		if not slots.is_empty():
			var slot: Node3D = slots[rng.randi() % slots.size()]
			var pen: Variant = slot.call("get_built")
			var at := slot.global_position
			if pen is Node3D and (pen as Node3D).has_method("gate_point"):
				at = (pen as Node3D).call("gate_point")
			await _go_and_press("to the pen " + String(slot.name), at, 1.4, 50.0)
	elif r < 81.0:
		await _go_and_press("to the Palace", _house("Palace"), 0.8, 90.0)
	elif r < 88.0:
		var c: Vector2 = CORNERS[rng.randi() % CORNERS.size()]
		var at := Vector3(c.x + rng.randf_range(-14, 14), 0, c.y + rng.randf_range(-14, 14))
		if flat(at, player.global_position) > 90.0 and rng.randf() < 0.12:
			doing("is put down at %s (by hand)" % at.round())
			count("put down")
			ranch.call("_place_player", (ranch.call("_ground_point", at) as Vector3) + Vector3(0, 0.3, 0), rng.randf() * TAU)
			await _wait(1.0)
		else:
			await _go_and_press("off to %s" % at.round(), at, 3.0, 80.0)
	elif r < 93.0:
		doing("mashes E")
		count("mashes")
		var until := t + rng.randf_range(2.0, 9.0)
		var turn := 0.0
		while t < until and await _step():
			if t > turn:
				turn = t + rng.randf_range(0.2, 1.0)
				_steer(Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU))
			await _tap(&"interact", 0.02)
		_let_go()
	elif r < 96.5:
		var k: Key = [KEY_TAB, KEY_M, KEY_J, KEY_I, KEY_ESCAPE][rng.randi() % 5]
		doing("the key " + OS.get_keycode_string(k))
		await _type(k)
		await _wait(0.6)
	elif r < 98.0:
		doing("changes settings")
		if await _pause_row("SETTINGS"):
			count("settings")
			await _press_about(rng.randi_range(4, 25))
			await _shut("PauseMenu")
	elif r < 99.4:
		doing("saves and loads")
		if await _pause_row("SAVE"):
			await _wait(0.5)
			if _there() and await _pause_row("LOAD"):
				count("loads")
				await _wait(2.0)
	elif real() > 240.0:
		await _save_and_quit()


func _save_and_quit() -> void:
	doing("saves and quits")
	if await _pause_row("SAVE"):
		await _wait(0.5)
		if _there():
			await _pause_row("QUIT")
			await _wait(3.0)


func _bed(day: int) -> void:
	doing("to bed")
	for tries in 3:
		var got: String = await _walk(_house("Farmhouse"), 1.4, 110.0)
		count("walks " + got)
		if got == "off":
			return
		if got == "there":
			break
	for i in 6:
		if not _free():
			break
		if _prompt().to_lower().contains("sleep") or _prompt().to_lower().contains("rest") or _prompt().to_lower().contains("bed"):
			await _press()
			await _wait(1.0)
			if _there() and _asleep():
				count("nights")
				did("sleeps")
				for k in 1800:
					if not _there() or not _asleep():
						break
					await get_tree().process_frame
				if _there() and _asleep() and not _filming():
					bad("she does not wake up")
				break
		else:
			await _walk(_house("Farmhouse") + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5)), 0.4, 4.0)
	# (Nor again and again on the same day: the bed may be somepony's story tonight.)
	if _there() and int(_elapsed() / DAY_S) == day:
		_bed_at = fposmod(_elapsed(), DAY_S) + rng.randf_range(20.0, 90.0)
		if _bed_at > DAY_S - 10.0:
			_bed_day = day
	else:
		_bed_at = rng.randf_range(100.0, 1190.0)
		did("up on day %d, to bed at %d" % [int(_elapsed() / DAY_S) + 1 if _there() else 0, int(_bed_at)])


## IN THE PALACE, or a place of its own (Cloudsdale, the caves, ...): what stands there, wherever, and out again some time.
func _inside() -> void:
	var place := _place()
	if not _been.has("in " + place):
		_been["in " + place] = true
		count("place " + place)
		did("in " + place)
	if place == "Palace":
		var pal: Variant = ranch.get("palace_interior")
		if not is_instance_valid(pal):
			await _wait(0.5)
			return
		var out := t - _place_t > 150.0 or rng.randf() < 0.12
		var ids: Array = (pal as Node).get("STATIONS")
		var at: Vector3 = (pal as Node3D).to_global(Vector3(0, 0, 14.8))
		var id := "way out"
		if not out:
			id = str(ids[rng.randi() % ids.size()])
			at = (pal as Node).call("station_point", ids[ids.map(func(v: Variant) -> String: return str(v)).find(id)])
			if not at.is_finite():
				return
		await _go_and_press("in the hall: " + id, at, 1.0, 16.0)
		return
	if t - _place_t > 420.0:
		_place_t = t
		count("left by a load")
		doing("has seen enough of %s: loads" % place)
		if not await _pause_row("LOAD"):
			await _wait(1.0)
		await _wait(2.0)
		return
	var r := rng.randf()
	var g: Variant = ranch.call("guide_target")
	if r < 0.35 and is_instance_valid(g) and (g as Node3D).is_inside_tree() and flat((g as Node3D).global_position, player.global_position) < 200.0:
		await _go_and_press("in %s, to the goal" % place, g, 1.8, 40.0)
	elif r < 0.7:
		var n := _one_of(_group([&"small_thing", &"scene_cast", &"pony_body", &"townsfolk", &"can_win", &"has_his_job"], 90.0))
		if n != null:
			await _go_and_press("in %s, to %s" % [place, _name(n)], n, 1.8, 30.0)
			return
		r = 0.8
	if r >= 0.7:
		var a := rng.randf() * TAU
		await _go_and_press("about in " + place, player.global_position + Vector3(sin(a), 0, cos(a)) * rng.randf_range(4.0, 30.0), 1.5, 14.0)


# --- jumps ----------------------------------------------------------------------------------------------------------------

## A PLACE OF ITS OWN: the story that leads there (told up to it, its own morning), what must be said already for its door to stand open,
## and how one goes in: on foot by the tunnel, or by the ride somepony offers.
const PLACES := {
	"Palace": {}, "RainbowFactory": {},
	"TideBeach": {"story": &"tide_beach", "flags": ["beach_open"], "of": "tide_beach"},
	"GhastlyGorge": {"story": &"ghastly_gorge", "flags": [], "of": "ghastly_gorge"},
	"CrystalCaves": {"story": &"crystal_caves", "flags": ["caves_met"], "of": "crystal_caves"},
	"DeepEverfree": {"story": &"deep_everfree", "flags": [], "of": "deep_everfree", "turned": true},
	"Appleloosa": {"story": &"appleloosa", "of": "appleloosa", "ride": "_ride_out", "by": ""},
	"Cloudsdale": {"story": &"cloudsdale", "of": "cloudsdale", "ride": "_ride_up", "by": "shift"},
	"Canterlot": {"story": &"canterlot", "of": "canterlot", "ride": "_ride_out", "by": "story"},
	"LasPegasus": {"story": &"las_pegasus", "of": "las_pegasus", "ride": "_ride_out", "by": "story"},
}
var _quit_at := float(arg("quit-at", "0"))
var _jumps := false
var _jump := {}
var _jump_at := 0.0
var _jump_every := 0.0
var _jump_list: PackedStringArray = []
var _jumped := {}


## The least jumped to so far, by the seed.
func _pick(kind: String, ids: Array) -> String:
	var low := INF
	var best := ""
	for id: Variant in ids:
		var s := float(_jumped.get("%s %s" % [kind, id], 0)) + rng.randf()
		if s < low:
			low = s
			best = String(id)
	return best


func _jump_on() -> void:
	_jump_at = t + (rng.randf_range(240.0, 480.0) if _jump_every == 0.0 else _jump_every)
	if not ResourceLoader.exists("res://world/jumps.gd"):
		_jumps = false
		bad("no jumps in this build")
		return
	# Out of where it is first, as a player would: a place is not left by being put down elsewhere.
	if not await _outside():
		return
	# (Just loaded, the scenes of the known ponies have not been handed the player yet: jumps.gd's game() asks them.)
	var canon := func() -> bool:
		var hunt: Variant = ranch.get("hunt")
		return is_instance_valid(hunt) and (hunt as Object).get("canon") is Object and is_instance_valid(((hunt as Object).get("canon") as Object).get("player"))
	if not await _until(canon, 20.0):
		return
	var j: RefCounted = (load("res://world/jumps.gd") as GDScript).new(ranch)
	var kind := ""
	var id := ""
	if not _jump_list.is_empty():
		kind = _jump_list[0].get_slice(":", 0)
		id = _jump_list[0].get_slice(":", 1)
		_jump_list.remove_at(0)
	else:
		var r := rng.randf()
		kind = "place" if r < 0.4 else ("story" if r < 0.7 else "game")
		var ids: Array = PLACES.keys() if kind == "place" else j.call("games")
		if kind == "story":
			# (Only those not over yet in this save: the others do not come again.)
			var tale: Object = ranch.call("get_story")
			ids = ((load("res://systems/story_calendar.gd") as GDScript).get_script_constant_map()["ORDER"] as Array).filter(func(o: Dictionary) -> bool: return not bool(tale.call("has_flag", o.done))).map(func(o: Dictionary) -> StringName: return o.id)
			if ids.is_empty():
				kind = "game"
				ids = j.call("games")
		id = _pick(kind, ids)
	_jumped["%s %s" % [kind, id]] = int(_jumped.get("%s %s" % [kind, id], 0)) + 1
	_let_go()
	doing("jumps to the %s %s (by hand)" % [kind, id])
	_jump = {"kind": kind, "id": id, "t": t}
	print("SOAK_JUMP %.1f %s %s" % [t, kind, id])
	var ok := false
	match kind:
		"story":
			ok = await j.call("story", StringName(id))
		"game":
			ok = bool(j.call("game", StringName(id)))
		"place":
			ok = await _to_place(j, id)
	if not _there() or _over and not ok:
		return
	_jump_at += t - float(_jump.t)
	if ok:
		_jump["at"] = player.global_position
	else:
		_jump_at = minf(_jump_at, t + 40.0)
	_place_t = t
	_held_at = Vector3.INF
	_stuck_for_good = false
	count(("jumps " + kind) if ok else "jumps that did not land")
	# (A story whose end is told already in this save does not come again, nor a pony who lives with you: not a fault of the game's.)
	print("SOAK_JUMPED %.1f %s %s %s" % [t, kind, id, "ok" if ok else "did not land"] + " " + JSON.stringify(_here()))


## Home from wherever it is. The hall by its door, the factory by its own way out, everything else by loading.
func _outside() -> bool:
	if _place() == "":
		return true
	var place := _place()
	doing("out of %s, to jump" % place)
	if place == "Palace":
		ranch.call("exit_palace", true)
	elif place == "RainbowFactory":
		(ranch.call("rainbow_factory") as Object).call("leave")
	else:
		var was := ranch.get_instance_id()
		await _pause_row("LOAD")
		var until := t + 60.0
		while t < until and not (_there() and ranch.get_instance_id() != was):
			await get_tree().process_frame
	await _wait(1.0)
	if _there() and _place() == "":
		return true
	count("no way out before a jump")
	_jump_at = t + 45.0
	return false


## Till something is so, seeing to scenes and talks and menus on the way.
func _until(what: Callable, limit: float, meanwhile := Callable()) -> bool:
	var until := t + limit
	while t < until and not _over:
		if not _there():
			return false
		if bool(what.call()):
			return true
		if _filming():
			await _scene()
		elif _menu() != "":
			await _in_menu(_menu())
		elif _free() and meanwhile.is_valid():
			await meanwhile.call()
		await get_tree().process_frame
	return _there() and bool(what.call())


func _to_place(j: RefCounted, id: String) -> bool:
	var tale: Object = ranch.call("get_story")
	var in_it := func() -> bool: return _place() == id
	if id == "Palace":
		tale.call("set_flag", "palace_open")
		j.call("place", _house("Palace"), 9.0)
		var try := func() -> void: await _go_and_press("to the Palace", _house("Palace"), 0.8, 30.0)
		if await _until(in_it, 45.0, try):
			return true
		did("into the Palace (by hand)")
		ranch.call("enter_palace", true)
		return await _until(in_it, 6.0)
	if id == "RainbowFactory":
		(ranch.call("rainbow_factory") as Object).call("enter")
		return await _until(in_it, 6.0)
	var p: Dictionary = PLACES.get(id, {})
	if p.is_empty():
		return false
	await j.call("story", p.story)
	if not _there():
		return false
	var place: Node3D = ranch.call(p.of)
	if place == null:
		return false
	if p.has("ride"):
		# As a player: up to whoever waits there, and E.
		var near := func() -> void:
			# (Where the story waits, as jumps.gd finds it; not what the goal points at: that may be the mailbox.)
			var spot: Vector3 = ranch.call("_valley_place", p.story, (ranch.get("_world") as Object).call("phase"))
			if spot.is_finite():
				await _go_and_press("to the ride to " + id, spot, rng.randf_range(0.8, 3.2), 15.0)
			else:
				await _go_and_press("about, for the ride to " + id, player.global_position + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)), 1.0, 6.0)
			if _free() and _prompt() != "":
				await _press()
		if await _until(in_it, 75.0, near):
			return true
		if not _there() or _over:
			return false
		did("on to the ride to %s (by hand)" % id)
		count("rides by hand")
		var who: Object = place if String(p.by) == "" else place.get(p.by)
		if not who.has_method(p.ride):
			return false
		_jump["by_hand"] = true
		who.call(p.ride)
		return await _until(in_it, 90.0)
	for f: String in p.flags:
		tale.call("set_flag", f)
	# Through the tunnel on her own hooves. (Its bends are measured from its mouth, along the way in.)
	var con: Dictionary = (place.get_script() as Script).get_script_constant_map()
	var mouth: Vector3 = con["MOUTH"]
	var away: Vector3 = con["AWAY"]
	var bends: Array[Vector3] = []
	for b: Vector2 in con["TUNNEL"]:
		bends.append(mouth + (Vector3(b.x, 0, b.y) if p.has("turned") else Vector3(b.y, 0, -b.x)))
	ranch.call("_place_player", (ranch.call("_ground_point", bends[0] + (bends[0] - bends[1]).normalized() * 3.0) as Vector3) + Vector3(0, 0.3, 0), 0.0)
	await _wait(3.0)
	_straight = true
	for i in bends.size():
		var k := i
		var there := func() -> bool: return flat(player.global_position, bends[k] + (away if _place() == id else Vector3.ZERO)) < 1.5
		var on := func() -> void: await _walk(bends[k] + (away if _place() == id else Vector3.ZERO), 1.2, 8.0)
		doing("through the tunnel to %s, %d of %d" % [id, i + 1, bends.size()])
		await _until(there, 25.0, on)
		if not _there():
			break
		# (Past the middle and still outside, or lost on the way: put down beyond it, and the place takes her in itself.)
		if i == 5 and _place() != id:
			did("on into %s (by hand)" % id)
			count("tunnels by hand")
			_jump["by_hand"] = true
			ranch.call("_place_player", bends[5] + Vector3(0, 0.8, 0), 0.0)
			await _wait(1.0)
	_straight = false
	return _there() and bool(in_it.call())


## Where it was put down: what stands there, before it wanders off.
func _about_the_jump() -> void:
	if _jump.kind == "story" and rng.randf() < 0.6:
		var spot: Vector3 = ranch.call("_valley_place", StringName(_jump.id), (ranch.get("_world") as Object).call("phase"))
		if spot.is_finite() and flat(spot, player.global_position) < 120.0:
			await _go_and_press("after the jump, to where %s begins" % _jump.id, spot, rng.randf_range(0.8, 3.2), 40.0)
			return
	var g: Variant = ranch.call("guide_target")
	if rng.randf() < 0.45 and is_instance_valid(g) and (g as Node3D).is_inside_tree() and flat((g as Node3D).global_position, player.global_position) < 90.0:
		await _go_and_press("after the jump, to the goal", g, 1.8, 40.0)
		return
	var n: Node3D = _one_of(_group([&"pony_body", &"can_win"] if String(_jump.kind) == "game" else [&"small_thing", &"scene_cast", &"pony_body", &"townsfolk", &"has_his_job"], 35.0))
	if n != null:
		await _go_and_press("after the jump, to " + _name(n), n, 1.9, 25.0)
	elif _jump.has("at"):
		await _go_and_press("about, after the jump", (_jump.at as Vector3) + Vector3(rng.randf_range(-15, 15), 0, rng.randf_range(-15, 15)), 1.5, 15.0)


# --- the whole of it ---------------------------------------------------------------------------------------------------------

func _run() -> void:
	while not _there():
		await get_tree().process_frame
		if _over:
			break
	var day := int(arg("start", "1"))
	if day > 1 and _there():
		await _up_to(day)
	while not _over:
		if not _there():
			_let_go()
			await get_tree().process_frame
		elif _filming():
			await _scene()
		elif _menu() != "":
			await _in_menu(_menu())
		elif _asleep() or get_tree().paused:
			_let_go()
			await get_tree().process_frame
		elif _stuck_for_good:
			await _unstick()
		elif _game_by(12.0) != null:
			await _game(_game_by(12.0))
		else:
			await _next()
			await get_tree().process_frame
	_let_go()
	# Out by the menu, as a player goes; if that does not work, all the same.
	did("the end: " + _why)
	var from := Time.get_ticks_msec()
	while _there() and Time.get_ticks_msec() - from < 25000:
		if _filming():
			await _tap(&"ui_cancel", 1.2)
		elif _menu() == "" and not _asleep() or _pause_open():
			await _pause_row("QUIT")
			await _wait(1.0)
		elif _menu() != "":
			await _tap(&"ui_cancel")
		await _wait(0.3)
	did("quits (by hand)")
	get_tree().quit()


## What stands in the menu for it, then a load, then a new start.
var _unstuck := 0


func _unstick() -> void:
	_stuck_for_good = false
	_unstuck += 1
	_held_at = Vector3.INF
	doing("stuck: the menu's Unstuck" if _unstuck % 3 != 0 else "stuck: loads")
	count("unstuck")
	await _pause_row("UNSTUCK" if _unstuck % 3 != 0 else "LOAD")
	await _wait(1.0)


## THE DAYS BEFORE IT, slept through, and what somepony would have by then (as human_days.gd does it): pens, ponies, money, permits.
func _up_to(day: int) -> void:
	while _there() and _menu() == "CreationScreen":
		await _in_menu("CreationScreen")
	did("sleeps up to day %d (by hand)" % day)
	var gs: Object = ranch.get("_game_state")
	var story: Object = ranch.call("get_story")
	for f: String in ["arrival_flyover", "intro_mayor", "tour_done", "cine_derpyhooves", "has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained", "tumble_joined", "first_bloomed_delivery"]:
		story.call("set_flag", f)
	for g: Array in [[3, "orchard"], [5, "lake"], [8, "nightmeadow"], [9, "everfree"]]:
		for fence: Node in ranch.call("get_region_fences"):
			var reg: Object = fence.call("region")
			if day >= int(g[0]) and String(reg.get("id")) == g[1]:
				(gs.get("unlocks") as Array).append(String(reg.call("permit_id")))
				fence.call("set_open", true)
	var ids: Array[StringName] = [&"carrottop", &"lyra", &"berrypunch", &"fluttershy", &"trixie", &"minuette", &"octavia", &"applejack", &"bonbon", &"pinkiepie", &"caramel", &"rarity"]
	var i := 0
	for s: Node in ranch.call("_plot_slots"):
		if i < 1 + int(day > 2) + int(day > 5) and s.call("get_built") == null:
			if s.has_method("set_overgrown"):
				s.call("set_overgrown", false)
			s.call("build", load("res://data/plots/pen_grand.tres"))
			i += 1
	var make: GDScript = load("res://systems/pony_instance.gd") if ResourceLoader.exists("res://systems/pony_instance.gd") else null
	for k in mini(day - 1, ids.size()):
		for s: Node in ranch.call("_plot_slots"):
			var pen: Variant = s.call("get_built")
			if make != null and pen is Node and pen.has_method("is_full") and not bool(pen.call("is_full")):
				story.call("set_flag", "cine_" + ids[k])
				# (She is not out there as well: the game never has two of one, and 60 findings of a night were of this, 2027-01-01.)
				var wild: Node = ranch.get("spawner")
				for p: Node in wild.get_children() if wild != null else []:
					if p.has_method("get_data") and p.call("get_data") != null and p.call("get_data").id == ids[k]:
						wild.call("forget", p)
						p.queue_free()
				var inst: Object = make.call("create", ids[k])
				gs.call("add_pony", inst)
				pen.call("add_pony", inst)
				break
	(ranch.get("_economy") as Object).call("grant", 120 + 140 * day)
	for d in day - 1:
		var until := t + 20.0
		while _there() and t < until and (_filming() or _menu() != "" or _asleep()):
			if _filming():
				Cinematic.shared(get_tree()).call("skip")
			elif _menu() != "":
				await _tap(&"ui_cancel" if rng.randf() < 0.6 else &"interact")
			await _wait(0.2)
		if not _there():
			return
		ranch.call("sleep_till_dawn")
		await _wait(1.0)
	did("it is day %d" % (int(_elapsed() / DAY_S) + 1))
