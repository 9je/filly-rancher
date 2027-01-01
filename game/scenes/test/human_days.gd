extends SceneTree
## A WHOLE DAY, LIVED BY SOMEBODY WHO WANDERS (owner 2026-12-24: "you play it like a robot and just go straight for things
## ... there's a lot of things invisible to us that we're working around"; "too much jank, everywhere you look"). The hands
## and eyes are human_player.gd's: real keys, only what is on the screen, late, never a straight line. She gets up, reads
## the goal and follows it for a while, sees something and goes there instead, plays a pony's game if one starts, tries E
## on what offers it, looks into the shop and the Palace, walks off the path, and goes to bed.
##   godot --headless --fixed-fps 30 --path game -s res://scenes/test/human_days.gd -- --day=3 [--secs=1000] [--seed=1] [--skill=usual]
##     [--pace] (what begins, when, and how long after the last: PACE lines, and who stands where: HERD) [--trace] [--trail] [--frames=/abs/dir --every=2] [--from=40 (s into the day)]
##     [--keep=/abs/file] ONE SAVE, DAY AFTER DAY: the first run lives --day and keeps it there; each run after it goes on from that
##     file the way Continue does, whatever day it is by then. Each prints KEPT, the ranch as it stands (scratchpad/long_life.sh).
##   DAYEV {json}    one kind of trouble: k, what, n (times), s (seconds), at (where first), when
##   DAYSUM {json}   the day in one line       DAYS_DONE
## What it looks for is in _judge(): each has its own few lines there.
const Boot := preload("res://scenes/test/ps_boot.gd")
const Human := preload("res://scenes/test/human_player.gd")
const CharGame := preload("res://char_games/char_game.gd")
const Cal := preload("res://systems/story_calendar.gd")
const Legs := preload("res://scenes/test/wander_film.gd")
const Jobs := preload("res://world/crusade_jobs.gd")
const DT := 1.0 / 60.0
const DAY_S := 1200.0
const WINS: Array[StringName] = [&"carrottop", &"lyra", &"berrypunch", &"fluttershy", &"trixie", &"minuette", &"octavia", &"applejack",
	&"derpyhooves", &"bonbon", &"pinkiepie", &"caramel", &"rarity", &"braeburn", &"maudpie", &"cheerilee", &"rainbowdash", &"twilight"]
const SENT := {&"carrottop": 0, &"lyra": 1, &"berrypunch": 3, &"minuette": 5, &"caramel": 7}

var args := {}
var day := 0
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var hud: Node
var world: Object
var story: Object
var enc: Node
var h: Human
var stub: CharGame
var rng := RandomNumberGenerator.new()
var space: PhysicsDirectSpaceState3D

var t := 0.0
var ev := {}
var _shot := 0
var _shot_at := 0.0
var _overs := 0
var _left := {}
var _was_full := false
var _came: Node3D
var _over_why := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


# --- the day as she finds it --------------------------------------------------------------------------------------

func _flag(f: String) -> void:
	story.call("set_flag", f)


func _pens() -> Array:
	return (ranch.call("_plot_slots") as Array).map(func(s: Node) -> Object: return s.call("get_built")).filter(func(p: Object) -> bool: return p != null)


## Caught on a day before: she does not stand by the road as well (Trixie by the Palace and Trixie in the pen, 91 m apart; the watch,
## 2026-12-31).
func _out_of_the_wild(id: StringName) -> void:
	for n: Node in get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p != null and not p.is_queued_for_deletion() and not p.is_in_group(&"penned") and not p.is_stock() and p.get_data() != null and p.get_data().id == id:
			p.queue_free()


func _history() -> void:
	var gs: Object = ranch.get("_game_state")
	for f in ["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained", "tumble_joined"]:
		_flag(f)
	if day > 0:
		_flag("first_bloomed_delivery")
	(ranch.get("people") as Node).call("populate")
	for g: Array in [[2, "orchard"], [4, "lake"], [7, "night_meadow"]]:
		for fence: Node in ranch.call("get_region_fences"):
			var r: RegionData = fence.call("region")
			if day >= int(g[0]) and String(r.id) == g[1]:
				gs.get("unlocks").append(String(r.permit_id()))
				fence.call("set_open", true)
	# A second pen by the third day, a third by the sixth.
	var i := 0
	for s: Node in ranch.call("_plot_slots"):
		if i < 1 + int(day >= 2) + int(day >= 5) and s.call("get_built") == null:
			if s.has_method("set_overgrown"):
				s.call("set_overgrown", false)
			s.call("build", load("res://data/plots/pen_grand.tres"))
		i += 1
	# What was done on the days before: her ponies, and the valley's stories but the last.
	for d in day:
		for k in 2:
			# (From the tenth day on there is nopony left on the list. It ran off the end of it, and nothing below was done:
			# Days 11 on were lived with none of the stories told and no money, till 2026-12-25.)
			if d * 2 + k >= WINS.size():
				break
			var id := WINS[d * 2 + k]
			_flag("cine_%s" % id)
			for p: Object in _pens():
				if not bool(p.call("is_full")):
					_out_of_the_wild(id)
					var inst := PonyInstance.create(id)
					gs.call("add_pony", inst)
					p.call("add_pony", inst)
					if SENT.has(id) and int(SENT[id]) < day:
						ranch.call("deliver_pony", inst.uid)
					break
	var had := Cal.ORDER.filter(func(s: Dictionary) -> bool: return int(s.day) < day)
	for k in had.size():
		var s: Dictionary = had[k]
		story.call("set_var", Cal.key(s.id), int(s.day))
		if k == had.size() - 1 and day % 2 == 1:
			# (Every other day yesterday's is still lying about.)
			continue
		for f: String in s.begun:
			_flag(f)
		_flag(s.done)
	for kv: Array in [["stray_day", 1], ["rec_pages", 15], ["rec_hens", 7], ["mail_posted", 3], ["burp_day", 9]]:
		if day > int(kv[1]):
			story.call("set_var", kv[0], kv[1])
	# (And the Crusaders' attempts, one a day: two days in three she joined in.)
	var tried: Array = []
	for d in range(1, day):
		var id: String = Jobs.ORDER[(d - 1) % Jobs.ORDER.size()]
		if d % 3 != 0 and not tried.has(id):
			tried.append(id)
		story.call("set_var", "cmc_job", id)
	story.call("set_var", "cmc_done", tried)
	(ranch.get("_economy") as Object).call("grant", 120 + 140 * day)
	gs.set("play_seconds", 60.0 + 1300.0 * day)


func _run() -> void:
	day = int(args.get("day", "1")) - 1
	Cinematic.name_callers = args.has("pace")
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	var going_on := args.has("keep") and FileAccess.file_exists(String(args.keep))
	if going_on:
		await _go_on()
	paused = false
	Cinematic.shared(self).skip()
	story = ranch.call("get_story")
	world = ranch.get("_world")
	player = ranch.get("player")
	hud = ranch.get_node_or_null(^"HUD")
	enc = ranch.get("hunt").get("encounters")
	rig = enc.get("rig")
	rng.seed = int(args.get("seed", "1")) * 977 + day * 31
	seed(rng.seed)
	if going_on:
		day = int(float(world.call("elapsed")) / DAY_S)
		rng.seed = int(args.get("seed", "1")) * 977 + day * 31
		seed(rng.seed)
		_kept("loaded")
	else:
		world.call("set_elapsed", day * DAY_S + float(args.get("from", "40")))
		_history()
		await process_frame
		var seen := {}
		for n: Node in get_nodes_in_group(&"pony_body"):
			if n is Pony and not (n as Pony).is_stock() and (n as Pony).get_data() != null:
				seen[(n as Pony).get_data().id] = int(seen.get((n as Pony).get_data().id, 0)) + 1
		print("DAY_DOUBLES ", seen.keys().filter(func(k: StringName) -> bool: return seen[k] > 1))
	ranch.set("_interactive", true)
	print("DAY_SEES %d things" % Human.stand_up_drawn(String(args.get("drawn", "/home/admin/Documents/filly-rancher/scratchpad/feel_ground2")), ranch))
	# Out of the door.
	var house := ranch.get_node(^"Buildings/Farmhouse") as Node3D
	var out := house.to_global(Vector3(0, 0, 6.5))
	ranch.call("_place_player", (ranch.call("_ground_point", out) as Vector3) + Vector3(0, 0.1, 0), house.global_rotation.y)
	player.velocity = Vector3.ZERO
	space = player.get_world_3d().direct_space_state
	h = Human.new()
	h.veto = _rides
	h.tree = self
	h.player = player
	h.rig = rig
	stub = CharGame.new()
	stub.phase = &"play"
	stub.player = player
	h.start(StringName(args.get("skill", "usual")), &"day", stub, rng.seed)
	for i in 60:
		await physics_frame
	await _live(float(args.get("secs", "1000")))
	h.let_go()
	_report()
	if args.has("keep"):
		await _keep()
	print("DAYS_DONE")
	quit(0)


## Another process lived up to here: its file into the slot, and in by the way Continue goes.
func _go_on() -> void:
	DirAccess.copy_absolute(String(args.keep), ProjectSettings.globalize_path(SaveIO.slot_path(0)))
	var gs: Object = ranch.get("_game_state")
	gs.set("autosave_enabled", false)
	gs.set("world_sync", Callable())
	paused = false
	# (--as-seen without a screen: the loading screen's tour waits for pictures nobody draws. As in ps_boot.gd.)
	var drawn := func() -> void: RenderingServer.frame_post_draw.emit()
	var unseen: bool = DisplayServer.get_name() == "headless" and not preload("res://systems/reader.gd").no_picture
	if unseen:
		process_frame.connect(drawn)
	change_scene_to_file("res://world/ranch.tscn")
	ranch = null
	for i in 5:
		await process_frame
	while ranch == null or ranch.get("boot_done") != true:
		await process_frame
		ranch = current_scene
	if unseen:
		process_frame.disconnect(drawn)


## To bed, up in the morning, and saved the way the game saves.
func _keep() -> void:
	Cinematic.shared(self).skip()
	paused = false
	# (She may be on her way to bed already: a second sleep on top of it woke her at dusk.)
	for i in 1200:
		if not bool(ranch.get("_sleeping")):
			break
		await physics_frame
	for tries in 8:
		if int(float(world.call("elapsed")) / DAY_S) > day:
			break
		ranch.call("sleep_till_dawn")
		for i in 240:
			await physics_frame
	for i in 600:
		await physics_frame
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
	var ok := bool(ranch.call("save_game"))
	print("KEEP saved %s" % ok)
	_kept("saved")
	if ok:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SaveIO.slot_path(0)), String(args.keep))


func _kept(what: String) -> void:
	var gs: Object = ranch.get("_game_state")
	var over := Cal.ORDER.filter(func(o: Dictionary) -> bool: return bool(story.call("has_flag", o.done))).map(func(o: Dictionary) -> String: return String(o.id))
	var on := Cal.ORDER.filter(func(o: Dictionary) -> bool: return not over.has(String(o.id)) and int(story.call("get_var", Cal.key(o.id), -1)) >= 0).map(func(o: Dictionary) -> String: return String(o.id))
	print("KEPT %s day %.2f bits %s ponies %d penned %d nodes %d orphans %d over %s open %s card '%s'" % [what, float(world.call("elapsed")) / DAY_S + 1.0,
		(ranch.get("_economy") as Object).get("bits"),
		(gs.get("ponies") as Variant).size() if gs.get("ponies") != null else -1,
		_pens().reduce(func(n: int, q: Object) -> int: return n + (q.call("ponies") as Array).size(), 0),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), over, on, _card()])


# --- living it ----------------------------------------------------------------------------------------------------------

var plan := {"k": &"look", "until": 3.0}
var _been := {}
var _shopped := false
var _palace := 0
var _bed := false
var _e_at := -9.0
var _game_t := 0.0
var _her_game: CharGame
var _tried := {}


func _live(secs: float) -> void:
	while t < secs and not _bed:
		await physics_frame
		t += DT
		if args.has("pace"):
			_pace()
		if paused or String(ranch.call("blocking_menu")) != "":
			await _menu()
			continue
		if Cinematic.is_playing():
			h.let_go()
			_count(&"scene", _scene_name(), DT)
			var c := 0
			while Cinematic.is_playing() and c < (3600 if args.has("whole") else 200):
				await physics_frame
				c += 1
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
			for i in 20:
				await physics_frame
			_quiet_from = t
			_was_at = player.global_position
			continue
		if _play_her(DT):
			_judge(DT)
			await _shoot()
			continue
		h.now += DT
		h._tap -= DT
		h._hop -= DT
		if h._tap <= 0.0:
			h._key(&"interact", false)
		if h._hop <= 0.0:
			h._key(&"jump", false)
		_mind(DT)
		h._bumps(DT)
		h._lens_check(DT)
		h._turn(DT)
		_judge(DT)
		await _shoot()
		if args.has("trace") and int(t * 60.0) % 300 == 0:
			if not player.can_process() or not player.is_physics_processing() or not player.is_on_floor():
				print("TRACE_HELD process %s physics %s floor %s v %s carried %s game %s mode %s" % [player.can_process(), player.is_physics_processing(), player.is_on_floor(), player.velocity, player.get(&"carried"), _her_game, player.process_mode])
			print("TRACE %.0f %s at %s card '%s' prompt '%s' guide %s" % [t, plan, player.global_position.snapped(Vector3.ONE * 0.1), _card(), _prompt(), ranch.call("guide_goal")])


## THE PACE OF A DAY (owner 2026-12-26: "a bit boring with the spread out ponies and then randomly a ton of ponies on you one
## after another"): each thing that begins, whether she asked for it (E within the last second and a half), and the gap before it.
var _on := ""
var _last_end := 0.0
var _herd_at := -99.0
var _quiet_said := -1


func _pace() -> void:
	var now := ""
	if Cinematic.is_playing():
		now = "scene:" + Cinematic.now_from
	else:
		for id: Variant in (enc.get("_games") as Dictionary):
			var g: Variant = (enc.get("_games") as Dictionary)[id]
			if is_instance_valid(g) and not (g as CharGame).won and StringName((g as CharGame).phase) in [&"show", &"play"] \
					and is_instance_valid((g as CharGame).pony) and CharGame.flat((g as CharGame).pony.global_position, player.global_position) < 14.0:
				now = "game:" + String((g as CharGame).pony.call("get_data").id)
				if (g as CharGame).pony.has_meta(&"first_turn"):
					_e_at = t
		var by: Object = ranch.get("_passing")
		if now == "" and by != null and not StringName(by.get("now")) in [&"", &"out"]:
			now = "pass:" + String(by.get("now"))
		# (The Crusaders' cannon was 76 s of a "wait" of 116, 2026-12-27.)
		if now == "" and bool(ranch.call("mid_story")):
			now = "story"
		if now == "" and String(ranch.call("blocking_menu")) == "talk":
			now = "talk"
	# A game left standing with somepony who is yours already.
	for id: Variant in (enc.get("_games") as Dictionary):
		var left: Variant = (enc.get("_games") as Dictionary)[id]
		if is_instance_valid(left) and is_instance_valid((left as CharGame).pony) and not _left.has(id) and not (left as CharGame).won and bool((left as CharGame).pony.call("is_following")):
			_left[id] = true
			var g := left as CharGame
			print("PACE_LEFT %d %.0f %s follows you and her game stands: phase %s waiting %s things %d hidden %s" % [day + 1, t, g.pony.call("get_data").id, g.phase, g.waiting(), g.get_child_count(), not g.visible])
	if now != _on:
		if now != "":
			print("PACE %d %.0f %s gap %.0f asked %s at (%.0f, %.0f)" % [day + 1, t, now, t - _last_end, t - _e_at < 1.5, player.global_position.x, player.global_position.z])
		else:
			_last_end = t
		_on = now
	# Somepony on her way over to you (world/coming_over.gd).
	var over: Node = ranch.get("_coming_over")
	if over != null and (over.get("had") as Array).size() != _overs:
		_overs = (over.get("had") as Array).size()
		if _overs > 0:
			print("PACE_OVER %d %.0f %s comes over, %.0f s without a game, you at (%.0f, %.0f)" % [day + 1, t, over.get("had")[-1], over.get("quiet"), player.global_position.x, player.global_position.z])
	if over != null:
		var came: Node3D = over.get("her")
		if is_instance_valid(came):
			_came = came
		elif is_instance_valid(_came):
			print("PACE_OVER %d %.0f %s stopped %.0f m from you" % [day + 1, t, _came.call("get_data").id, CharGame.flat(_came.global_position, player.global_position)])
			_came = null
		if float(over.get("quiet")) > 80.0 and float(over.get("since")) > 60.0 and String(over.get("why")) != _over_why:
			_over_why = over.get("why")
			print("PACE_OVER %d %.0f nopony: %s" % [day + 1, t, _over_why])
	# A LONG WAIT, and what keeps the road empty (world/passing.gd): every five seconds of it.
	if now == "" and t - _last_end > 35.0 and int(t) % 5 == 0 and int(t) != _quiet_said:
		_quiet_said = int(t)
		var by: Node3D = ranch.get("_passing")
		if by != null:
			var kinds: Array[String] = []
			for k: StringName in by.get("ALL"):
				var kept: Dictionary = (by.get("s") as Dictionary).duplicate()
				kinds.append("%s:%s" % [k, "had" if (by.get("_done") as Array).has(k) else "yes" if bool(by.call("may", k)) else "no"])
				by.set("s", kept)
			print("QUIET %d %.0f wait %.0f quiet %.0f since %.0f free %s room %s game %s story %s speed %.1f line %s | %s | %s" % [day + 1, t, t - _last_end,
				float(by.get("quiet")), float(by.get("since")), ranch.call("scene_free"), ranch.call("room_since"), ranch.call("at_a_game"), ranch.call("mid_story"),
				player.velocity.length(), (ranch.get("follower_line") as Object).call("count"), " ".join(kinds), _prompt()])
	if t - _herd_at >= 60.0:
		_herd_at = t
		var near: Array[float] = []
		var all: Array[String] = []
		for n: Node in get_nodes_in_group(&"pony_body"):
			var b := n as Node3D
			if b == null or not b.is_visible_in_tree() or not b.has_method("get_data") or b.is_in_group(&"penned"):
				continue
			var d: Object = b.call("get_data")
			near.append(CharGame.flat(b.global_position, player.global_position))
			all.append("%s@%.0f,%.0f" % [d.get("id") if d != null else "?", b.global_position.x, b.global_position.z])
		near.sort()
		print("HERD %d %.0f you (%.0f, %.0f) near %s all %s" % [day + 1, t, player.global_position.x, player.global_position.z,
			near.slice(0, 4).map(func(x: float) -> int: return int(x)), " ".join(all)])


func _scene_name() -> String:
	return String(ranch.call("_story_lead_kind")) if ranch.call("_story_lead") != null else "scene"


func _card() -> String:
	return String((ranch.call("current_objective") as Dictionary).get("words", ""))


func _prompt() -> String:
	return String(hud.call("prompt_text")) if hud != null else ""


## A PONY'S GAME you have come into: played till she is won, or she has had enough of it.
func _play_her(dt: float) -> bool:
	var g: CharGame = null
	for id: Variant in (enc.get("_games") as Dictionary):
		var o: Variant = (enc.get("_games") as Dictionary)[id]
		if is_instance_valid(o) and not (o as CharGame).won and is_instance_valid((o as CharGame).pony) \
				and CharGame.flat((o as CharGame).pony.global_position, player.global_position) < (26.0 if o == _her_game else 14.0) and not _tried.has(id):
			g = o
	if g == null:
		if _her_game != null or h.game != stub:
			_her_game = null
			h.game = stub
			h.id = &"day"
			plan = {"k": &"look", "until": t + 2.5}
		return false
	if g != _her_game:
		_her_game = g
		_game_t = 0.0
		h.let_go()
		var id: StringName = g.pony.call("get_data").id if g.pony.has_method("get_data") else &"?"
		h.pony = g.pony
		var on: Dictionary = h.log.on
		var lens: Array = [h.log.lens_in, h.log.lens_by]
		h.start(h.kind, id, g, hash(id) + rng.seed)
		h.log.on = on
		h.log.lens_in = lens[0]
		h.log.lens_by = lens[1]
		_count(&"game", String(id), 0.0)
	_game_t += dt
	h.tick(dt)
	# (She is sure to have won her or left her after a minute and a half: how hard they are is human_games.gd's.)
	if _game_t > 95.0:
		_tried[g.pony.get_instance_id()] = true
		_count(&"gave up", String(h.id), 0.0)
	return true


func _menu() -> void:
	h.let_go()
	var name_ := String(ranch.call("blocking_menu"))
	_count(&"menu", name_, 0.0)
	_e_menu = true
	for i in rng.randi_range(40, 110):
		await process_frame
	if name_ == "talk":
		for i in 14:
			await _tap_key(KEY_E)
			if String(ranch.call("blocking_menu")) != "talk":
				break
	elif name_ != "" and not name_.to_lower().contains("pause"):
		for k: Key in [KEY_DOWN, KEY_DOWN, KEY_UP, KEY_RIGHT]:
			if rng.randf() < 0.6:
				await _tap_key(k)
	for i in 10:
		if not paused and String(ranch.call("blocking_menu")) == "":
			break
		await _tap_key(KEY_ESCAPE if i < 7 else KEY_ENTER)
	if paused or String(ranch.call("blocking_menu")) != "":
		_count(&"menu would not shut", name_, 1.0)
		paused = false
	_quiet_from = t


func _tap_key(k: Key) -> void:
	RealInput.key(k, true)
	await process_frame
	await process_frame
	RealInput.key(k, false)
	for i in 9:
		await process_frame


## THE CRUSADERS (world/crusaders.gd). Their call is heard over the grass: in earshot she goes to see, every other time she
## notices it. In a job she goes where the patch is lit and presses what the card says, late and not always.
const EARSHOT := 70.0
var _crew_t := 0.0


func _crew() -> Node3D:
	return ranch.get("_crusaders") as Node3D


func _hears() -> bool:
	var c := _crew()
	return c != null and int(c.get("state")) in [1, 5] and int(c.get("_calls")) > 0 and not (c.get("crew") as Array).is_empty() and not _been.has("crusaders") \
			and CharGame.flat((c.get("job") as Node3D).global_position, player.global_position) < EARSHOT


func _with_crew(dt: float) -> bool:
	var c := _crew()
	if c == null or not int(c.get("state")) in [2, 3]:
		return false
	if int(c.get("state")) == 3:
		h._stand()
		return true
	_count(&"crusaders", String(c.get("job").get("id")), dt)
	var to: Vector3 = c.get("job").call("aim")
	if to == Vector3.INF:
		h._stand()
		h._look_at((c.get("job") as Node3D).global_position)
	else:
		h._go(to, 0.5, dt)
		h._look_at(to)
	_crew_t -= dt
	if String(c.get("job").call("word")) != "" and _crew_t <= 0.0:
		_crew_t = rng.randf_range(0.35, 1.1)
		h._do_press()
	return true


## THEIR FIRE AT NIGHT (world/crusader_camp.gd), as with their job by day: heard, she goes to see every other time. Sat down she looks at the
## cards a while, takes one by chance, and has had enough after a tale or two.
var _fire_t := 0.0
var _fire_up := 0.0


func _fire() -> Node3D:
	return ranch.get("_camp") as Node3D


func _hears_fire() -> bool:
	var c := _fire()
	return c != null and int(c.get("state")) == 1 and int(c.call("calls")) > 0 and not _been.has("fire") and CharGame.flat(c.call("here"), player.global_position) < EARSHOT


func _at_the_fire(dt: float) -> bool:
	var c := _fire()
	if c == null or not bool(c.get("busy")):
		_fire_up = 0.0
		return false
	h._stand()
	if _fire_up <= 0.0:
		_fire_up = rng.randf_range(45.0, 130.0)
	_fire_up -= dt
	_count(&"the fire", "sat", dt)
	_fire_t -= dt
	if _fire_up <= 0.5 and int(c.get("state")) != 3:
		_been["fire"] = t + 240.0
		c.call("get_up")
	elif String(c.call("offer", player.global_position)) != "" and _fire_t <= 0.0:
		_fire_t = rng.randf_range(1.5, 4.5)
		var cards: Control = c.get("cards")
		if cards.visible:
			cards.call("step", rng.randi_range(-1, 1))
		h._do_press()
	return true


## THE LATE SHIFT (world/late_shift.gd). At the table she looks at the cards a while and takes one; by the gray flowers she paints the next
## one she sees, for as long as it is any fun; a box that has been kicked once is kicked again.
var _bed_t := 0.0
var _bed_p := 0.0
var _desk_t := 0.0


func _at_late(dt: float) -> bool:
	var l: Variant = ranch.get("_late")
	if not l is Node:
		return false
	var desk: Node3D = (l as Node).get("parts")[0]
	if bool(desk.get("busy")):
		h._stand()
		_count(&"the cards", "at his table", dt)
		_desk_t -= dt
		# (The cards carry the E themselves, no prompt is up.)
		if is_instance_valid(desk.get("cards")) and (desk.get("cards") as Control).visible:
			if _desk_t <= 0.0:
				_desk_t = rng.randf_range(1.6, 4.0)
				(desk.get("cards") as Object).call("step", rng.randi_range(-1, 1))
				h._do_press()
		return true
	var beds: Node3D = (l as Node).get("parts")[1]
	if not bool(beds.get("up")) or bool(beds.get("done")) or _been.has("beds") or CharGame.flat(beds.get("at"), player.global_position) > 7.0:
		return false
	_bed_t += dt
	_bed_p -= dt
	_count(&"the flowers", "painting", dt)
	if _bed_t > 60.0:
		_bed_t = 0.0
		_been["beds"] = t + 240.0
	var best: Node3D = null
	var near := 99.0
	for i in (beds.get("_f") as Array).size():
		var f: Node3D = beds.get("_f")[i]
		var d := CharGame.flat(f.global_position, player.global_position)
		if float(beds.get("_wet")[i]) <= 0.0 and d < near:
			near = d
			best = f
	if best == null:
		h._stand()
	elif near > 1.2:
		h._go(best.global_position, 0.9, dt)
		h._look_at(best.global_position)
	else:
		h._stand()
	if _prompt().contains("paint") and _bed_p <= 0.0:
		_bed_p = rng.randf_range(0.35, 1.0)
		h._do_press()
	return true


## (Nor by a press she meant for a game: Day 9, 2026-12-27, out of Aloe Blossom's and up to Cloudsdale for the rest of the day.)
func _rides() -> bool:
	var p := _prompt().to_lower()
	# (Asked of the cloud itself: the card is a frame behind her, and on Day 10 she was up before it said so.)
	var up: Variant = ranch.call("cloudsdale")
	if up is Node3D and (up as Node3D).get("shift") != null and String((up as Node3D).get("shift").call("offer", player.global_position)) == "climb on":
		return true
	return ["go in", "ride", "ticket", "aboard", "climb down", "climb on", "climb in", "go up"].any(func(w: String) -> bool: return p.contains(w))


## What she is after now, and off it again.
func _mind(dt: float) -> void:
	var here := player.global_position
	if _with_crew(dt) or _at_the_fire(dt) or _at_late(dt):
		return
	if bool(ranch.get("_in_palace")):
		_in_the_hall(dt)
		return
	# Something says E: mostly she tries it, once in a while.
	var p := _prompt()
	var bed := p.to_lower().contains("sleep") or p.to_lower().contains("bed")
	# (Not into the works or under the hill to the beach: each is a visit of ten minutes with a story in it, which these hands cannot play.
	# She got as far as the tunnel and leaned on its wall till dawn.)
	# (Nor aboard the train: a night of 200 s in Appleloosa, with nothing there she could play.)
	if _rides():
		pass
	elif p != "" and not bed and h._tap < -0.6 and not _been.has("e " + p) and rng.randf() < dt * 2.0:
		_been["e " + p] = t + (3.0 if p.contains("kick it") else 150.0)
		_press(p)
	for k: String in _been.keys():
		if float(_been[k]) < t:
			_been.erase(k)
	if t > float(plan.until) or plan.k == &"goal" and rng.randf() < dt / 45.0:
		_next()
	if plan.k in [&"walk", &"shop", &"palace", &"pens", &"bed"] and not plan.has("to"):
		_next()
	match plan.k:
		&"crew":
			if _crew() == null or int(_crew().get("state")) == 0:
				_next()
				return
			_walk(_crew().get("job").call("door"), 1.4, dt)
			if CharGame.flat(_crew().get("job").call("door"), here) < 3.0:
				plan["there"] = float(plan.get("there", 0.0)) + dt
				if float(plan.there) > 9.0:
					_next()
		&"fire":
			if _fire() == null or int(_fire().get("state")) == 0:
				_next()
				return
			_walk(_fire().call("at", 0.0, 3.6), 1.0, dt)
			if CharGame.flat(_fire().call("at", 0.0, 3.6), here) < 2.0:
				plan["there"] = float(plan.get("there", 0.0)) + dt
				if float(plan.there) > 8.0:
					_next()
		&"look":
			h._stand()
			if not plan.has("yaw") or rng.randf() < dt * 0.9:
				plan.yaw = rig.global_rotation.y + rng.randf_range(-1.6, 1.6)
			h._look_yaw = plan.yaw
			_notice(dt)
		&"goal":
			var at: Node3D = ranch.call("guide_target")
			if at == null or not at.is_inside_tree():
				_count(&"goal leads nowhere", _card(), dt)
				plan = {"k": &"walk", "to": _some_place(), "until": t + 30.0}
				return
			if here.x > 117.0 and at.global_position.x > 122.0:
				_count(&"a visit, not made", _card(), 0.0)
				_been["goal " + _card()] = t + 9999.0
				_next()
				return
			# (--trail: along the sparkles, as a player who trusts them; without it, as the crow flies.)
			_walk(ranch.call("walkable_aim", here, at.global_position) if args.has("trail") else at.global_position, 1.8, dt)
			if CharGame.flat(at.global_position, here) < 3.0 or CharGame.flat(at.global_position, here) < 8.0 and p != "":
				h._stand()
				plan["there"] = float(plan.get("there", 0.0)) + dt
				if float(plan.there) > 5.0:
					if _nothing_here():
						_count(&"goal reached, nothing to do", "%s (%s)" % [_card(), ranch.call("guide_goal")], 5.0)
					_been["goal " + _card()] = t + 60.0
					_next()
		&"thing":
			var o: Variant = plan.get("node")
			if not is_instance_valid(o) or not (o as Node3D).is_inside_tree():
				_next()
				return
			_walk((o as Node3D).global_position, 1.5, dt)
			if CharGame.flat((o as Node3D).global_position, here) < 2.4:
				plan["there"] = float(plan.get("there", 0.0)) + dt
				if float(plan.there) > 4.0:
					_next()
		&"walk", &"shop", &"palace", &"pens", &"bed":
			# (Home with a full line: to the gate, where they go in by themselves, and nothing on the way.)
			if plan.has("home"):
				_walk(plan.to, 0.8, dt)
				if bool((player.call("get_magic_beam") as Object).call("has_follow_room")) and (ranch.get("follower_line") as Object).call("count") == 0:
					_next()
				elif CharGame.flat(plan.to, here) < 2.2:
					plan["there"] = float(plan.get("there", 0.0)) + dt
					if float(plan.there) > 12.0:
						var pens: Array = _pens().map(func(q: Object) -> String:
							var g: Vector3 = q.call("gate_point")
							return "%d/%d gate %.1f,%.1f %.1f m from you, sees you %s, them %s" % [q.call("count"), q.get("capacity"), g.x, g.z, CharGame.flat(g, here), q.call("player_at_gate"),
								(ranch.get("follower_line") as Object).call("bodies").map(func(b: Node3D) -> String: return "%.1f" % CharGame.flat(b.global_position, g))])
						print("PACE_LINE %d %.0f twelve seconds at the gate and still %d with her: %s" % [day + 1, t, (ranch.get("follower_line") as Object).call("count"), pens])
						# (Who does not come when she is called: what holds her.)
						for b: Node3D in (ranch.get("follower_line") as Object).call("bodies"):
							print("PACE_STUCK %s at %.1f,%.1f,%.1f state %s follows %s mode %d physics %s hold %s pose %s speed %.1f seen %s groups %s metas %s | line waiting %s home %s" % [b.call("get_data").id, b.global_position.x, b.global_position.y, b.global_position.z,
								b.get("_state"), b.call("is_following"), b.process_mode, b.is_physics_processing(), b.get("scene_hold"), b.get("scene_pose"), (b.get("velocity") as Vector3).length(), b.is_visible_in_tree(),
								b.get_groups(), b.get_meta_list(), (ranch.get("follower_line") as Object).get("waiting"), (ranch.get("follower_line") as Object).get("home_at")])
						_next()
				return
			_walk(plan.to, 1.2, dt)
			_notice(dt)
			# (She has just seen something, and is after that now: the way she had is gone.)
			if not plan.has("to"):
				return
			if CharGame.flat(plan.to, here) < 2.2:
				plan["there"] = float(plan.get("there", 0.0)) + dt
				if plan.k == &"bed":
					if bed and h._tap < -1.0:
						_press(p)
					_bed = bool(ranch.get("_sleeping")) or float(plan.there) > 8.0
				elif plan.k in [&"palace", &"shop"] and p != "" and h._tap < -1.5:
					_press(p)
				if float(plan.there) > (2.0 if plan.k == &"walk" else 9.0):
					_next()


func _nothing_here() -> bool:
	return _prompt() == "" and not bool(enc.call("any_live")) and not Cinematic.is_playing() and not bool(ranch.call("mid_story")) \
		and get_nodes_in_group(&"barks").is_empty()


var _e_for := ""
var _e_was := ""


var _e_menu := false
var _e_her: Node3D
var _e_room := true


## Whom it was pressed on, and what has become of her: said something, begun, or nothing at all.
func _e_what() -> String:
	if not is_instance_valid(_e_her):
		return "nopony"
	var g: Variant = (enc.get("_games") as Dictionary).get(_e_her.get_instance_id())
	return "room %s, first %s, game %s, %.0f m off, busy %s" % [_e_room, _e_her.has_meta(&"first_turn"),
		(g as CharGame).phase if is_instance_valid(g) else "none", CharGame.flat(_e_her.global_position, player.global_position), (enc.call("busy_ponies") as Array).size()]


func _press(p: String) -> void:
	h._do_press()
	_e_at = t
	_e_menu = false
	_e_for = p
	_e_her = enc.call("hailed")
	_e_room = bool(enc.get("_by_room"))
	_e_was = _state_of()


func _state_of() -> String:
	return "%s|%s|%s|%d|%s|%s|%d" % [_prompt(), ranch.call("blocking_menu"), Cinematic.is_playing(), get_nodes_in_group(&"barks").size(), hud.call("toast_text"),
		ranch.get("_in_palace"), int(ranch.call("_current_bits"))]


var _grid: AStarGrid2D
var _leg := Vector3.INF
var _leg_for := Vector3.INF
var _leg_t := 0.0


## She knows the valley as it looks (human_player.gd's map of what is drawn), and goes round houses: the next bend of the way.
func _bend(to: Vector3, dt: float) -> Vector3:
	var here := player.global_position
	_leg_t -= dt
	if _leg_t > 0.0 and CharGame.flat(_leg_for, to) < 2.0:
		return _leg
	_leg_t = 0.8
	_leg_for = to
	_leg = to
	if Human._clear(here, to, 0.5):
		return _leg
	if _grid == null:
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(-126, -130, 262, 248)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
		for z in range(-130, 118):
			for x in range(-126, 136):
				if Human._room(x, z) < 0.6:
					_grid.set_point_solid(Vector2i(x, z))
	var a := _open_cell(here)
	var b := _open_cell(to)
	var ids := _grid.get_id_path(a, b, true)
	for i in range(1, ids.size()):
		var p := Vector3(ids[i].x, 0, ids[i].y)
		if i > 1 and (i > 40 or not Human._clear(here, p, 0.45)):
			break
		_leg = p
	return _leg


func _open_cell(p: Vector3) -> Vector2i:
	var c := Vector2i(clampi(roundi(p.x), -126, 135), clampi(roundi(p.z), -130, 117))
	for r in 7:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dz)
				if maxi(absi(dx), absi(dz)) == r and _grid.is_in_boundsv(q) and not _grid.is_point_solid(q):
					return q
	return c


func _walk(to: Vector3, stop: float, dt: float) -> void:
	_gets_nowhere(to, dt)
	var next := _round(to, dt) if _lost > 0.0 else _bend(to, dt)
	h._go(next, stop if next == to else 0.5, dt)
	h._look_at(next)
	# She hops now and then, for the fun of it.
	if rng.randf() < dt / 14.0 and h._hop < -0.5:
		h._key(&"jump", true)
		h._hop = 0.14
	# (A hop at what stopped her, too: everybody does.)
	if h._push_t > 0.25 and h._hop < -0.8:
		h._key(&"jump", true)
		h._hop = 0.14


## NOT AT THE SAME CLIFF ALL NIGHT (2026-12-25): the map of what is drawn takes the rock over the river gorge for open ground, and she
## leaned on it for 200 s of an evening, water open on both sides of her. Four seconds of getting nowhere, and she goes round the way the
## valley's mesh does, for half a minute.
const Nav := preload("res://world/pony_nav.gd")
var _lost := 0.0
var _lost_at := Vector3.INF
var _lost_t := 0.0


func _gets_nowhere(to: Vector3, dt: float) -> void:
	_lost -= dt
	_lost_t += dt
	if _lost_t < 4.0:
		return
	_lost_t = 0.0
	var here := player.global_position
	if CharGame.flat(here, _lost_at) < 3.0 and CharGame.flat(here, to) > 4.0:
		_lost = 30.0
		_count(&"went round", "by the mesh", 0.0)
	_lost_at = here


func _round(to: Vector3, dt: float) -> Vector3:
	var here := player.global_position
	# (In the gorge the mesh has a gap at the neck: there it is the water, up or down.)
	if here.y < 2.6 and here.x > 90.0 and here.x < 113.0 and here.z > -17.0 and here.z < -6.0:
		return Vector3(here.x + 3.0 if to.x > 100.0 else here.x - 3.0, here.y, -13.2)
	for p: Vector3 in Nav.route(here, to):
		if CharGame.flat(p, here) > 0.9:
			return p
	return _bend(to, dt)


## Something in sight she has not been to lately.
func _notice(dt: float) -> void:
	if rng.randf() > dt / 3.5:
		return
	var best: Node3D = null
	var near := 34.0
	for n in _things():
		if _been.has(str(n.get_instance_id())):
			continue
		var d := CharGame.flat(n.global_position, player.global_position)
		if d < near and d > 3.0 and h.sees(n.global_position + Vector3(0, 0.7, 0)):
			near = d
			best = n
	if best != null:
		_been[str(best.get_instance_id())] = t + 240.0
		plan = {"k": &"thing", "node": best, "until": t + 22.0}


func _things() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for g: StringName in [&"pony_body", &"townsfolk", &"small_thing", &"scene_cast", &"can_win"]:
		for n in get_nodes_in_group(g):
			if n is Node3D and (n as Node3D).is_visible_in_tree() and n not in out and not n.is_in_group(&"penned"):
				out.append(n)
	return out


func _next() -> void:
	var dayt := fposmod(float(world.call("elapsed")), DAY_S)
	h._look_yaw = NAN
	if dayt > (1040.0 if day % 2 == 1 else 830.0) and not args.has("awake"):
		plan = {"k": &"bed", "to": _door_of(^"Buildings/Farmhouse"), "until": t + 70.0}
		return
	var r := rng.randf()
	if _hears():
		_been["crusaders"] = t + 60.0
		if rng.randf() < 0.5:
			_count(&"heard them", String(_crew().get("job").get("id")), 0.0)
			plan = {"k": &"crew", "until": t + 45.0}
			return
	if _hears_fire():
		_been["fire"] = t + 60.0
		if rng.randf() < 0.5:
			_count(&"heard them", "at their fire", 0.0)
			plan = {"k": &"fire", "until": t + 45.0}
			return
	# A FULL LINE IS WALKED HOME, as anypony is told to ("Pen them first"): she wandered a day with one, and no game may begin then
	# (day 2, 2026-12-27: read as an empty valley for a morning).
	var beam: Object = player.call("get_magic_beam")
	if beam != null and not bool(beam.call("has_follow_room")):
		if not _was_full:
			_was_full = true
			print("PACE_LINE %d %.0f full" % [day + 1, t])
		var open := _pens().filter(func(p: Object) -> bool: return not bool(p.call("is_full")))
		var way: Array = ranch.call("pen_way")
		if open.is_empty() and rng.randf() < 0.75:
			print("PACE_LINE %d %.0f pens full: %s, %d bits of %d, the card says '%s'" % [day + 1, t, way[0], ranch.call("_current_bits"), way[2], _card()])
			# (The build menu is past these hands: what the card says is done, and paid for.)
			match StringName(way[0]):
				&"free":
					(way[1] as Object).call("build", load("res://data/plots/pen_small.tres"))
				&"bigger":
					var up: PlotData = ranch.call("_upgrade_for", way[1])
					(ranch.get("_economy") as Object).call("spend", int(way[2]))
					(way[1] as Object).call("upgrade", up)
				&"clear":
					(ranch.get("_economy") as Object).call("spend", int(way[2]))
					(way[1] as Object).call("set_overgrown", false)
				_:
					var all: Array = _pens()[0].call("ponies")
					if not all.is_empty():
						ranch.call("deliver_pony", all[0].uid)
			open = _pens().filter(func(p: Object) -> bool: return not bool(p.call("is_full")))
		if not open.is_empty() and rng.randf() < 0.75:
			print("PACE_LINE %d %.0f walks them home, %d pens with room" % [day + 1, t, open.size()])
			open.sort_custom(func(x: Node3D, y: Node3D) -> bool: return CharGame.flat(x.global_position, player.global_position) < CharGame.flat(y.global_position, player.global_position))
			plan = {"k": &"pens", "to": open[0].call("gate_point"), "home": true, "until": t + 70.0}
			return
	elif _was_full:
		_was_full = false
		print("PACE_LINE %d %.0f room" % [day + 1, t])
	if dayt > 330.0 and not _shopped:
		_shopped = true
		plan = {"k": &"shop", "to": _door_of(^"Buildings/Market"), "until": t + 60.0}
	elif dayt > 560.0 and _palace == 0:
		_palace = 1
		plan = {"k": &"palace", "to": ranch.call("palace_position"), "until": t + 60.0}
	elif r < 0.42 and not _been.has("goal " + _card()):
		plan = {"k": &"goal", "until": t + rng.randf_range(25.0, 60.0)}
	elif r < 0.52:
		plan = {"k": &"look", "until": t + rng.randf_range(2.0, 5.0)}
	elif r < 0.6 and not _pens().is_empty():
		var pen: Node3D = _pens()[rng.randi() % _pens().size()]
		plan = {"k": &"pens", "to": pen.global_position + Vector3(0, 0, 5.5), "until": t + 30.0}
	else:
		plan = {"k": &"walk", "to": _some_place(), "until": t + 32.0}


func _door_of(path: NodePath) -> Vector3:
	var b := ranch.get_node(path) as Node3D
	return b.global_position + b.global_basis.z * (float(b.get("depth")) * 0.5 + 1.2)


## Somewhere on the way about the valley (wander_film.gd's legs), near enough to have been seen from here.
func _some_place() -> Vector3:
	var pool: Array[Vector3] = []
	for leg: String in Legs.LEGS:
		if leg == "orchard" and day < 2 or leg in ["lake", "river"] and day < 4 or leg in ["north", "east", "everfree"] and day < 7:
			continue
		var w: Array = Legs.LEGS[leg]
		for i in w.size() / 2:
			var p := Vector3(w[i * 2], 0, w[i * 2 + 1])
			var d := CharGame.flat(p, player.global_position)
			if d > 12.0 and d < 45.0 and not _walked.has(_cell(p)):
				pool.append(p)
	if pool.is_empty():
		return player.global_position + Vector3(rng.randf_range(-25, 25), 0, rng.randf_range(-25, 25))
	return pool[rng.randi() % pool.size()]


var _hall_t := 0.0
var _hall_to := Vector3.INF
var _hall_n := 0


func _in_the_hall(dt: float) -> void:
	var pal: Node3D = ranch.get("palace_interior")
	_hall_t += dt
	_quiet_from = t
	if _hall_to == Vector3.INF or _hall_t > 14.0:
		_hall_t = 0.0
		_hall_n += 1
		if _hall_n > 5:
			_hall_to = pal.to_global(Vector3(0, 0, 14.8))
		else:
			var ids: Array = pal.get("STATIONS")
			_hall_to = pal.call("station_point", ids[rng.randi() % ids.size()])
			if not _hall_to.is_finite():
				_hall_to = pal.to_global(Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-9, 9)))
	var here := player.global_position
	h._look_at(_hall_to)
	var way := (_hall_to - here) * Vector3(1, 0, 1)
	if h._side_t > 0.0:
		h._side_t -= dt
		way = way.rotated(Vector3.UP, 1.25 * h._side)
	h._steer(way.normalized() if way.length() > 0.7 else Vector3.ZERO)
	if way.length() < 1.8 and _prompt() != "" and h._tap < -1.2:
		_press(_prompt())
		_hall_t = maxf(_hall_t, 11.0)


# --- what was wrong with it ------------------------------------------------------------------------------------------------

func _count(k: StringName, what: String, secs: float, at := Vector3.INF) -> void:
	if at == Vector3.INF:
		at = player.global_position
	var key := "%s|%s" % [k, what]
	if not ev.has(key):
		ev[key] = {"k": k, "what": what, "n": 0, "s": 0.0, "at": "%.0f,%.0f" % [at.x, at.z], "when": snappedf(t, 0.1), "last": -99.0}
	var e: Dictionary = ev[key]
	if t - float(e.last) > 3.0:
		e.n += 1
	e.last = t
	e.s += secs


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / 12.0), roundi(p.z / 12.0))


var _walked := {}
var _was_at := Vector3.INF
var _still_t := 0.0
var _slow := 0.0
var _slow2 := 0.0
var _quiet_from := 0.0
var _dull: Array = []
var _dull_way: Array[Vector3] = []
var _seen_on := {}
var _air := 0.0
var _prompts := {}
var _p_last := ""
var _p_flips: Array[float] = []
var _height := {}
var _offer_t := 0.0
var _all_t := 0.0


func _judge(dt: float) -> void:
	var here := player.global_position
	_all_t += dt
	_walked[_cell(here)] = true
	var hall := bool(ranch.get("_in_palace"))
	# STUCK: pushing, and not a third of a meter gone in a second.
	var pushing := false
	for a: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right"]:
		pushing = pushing or bool(h._keys.get(a, false))
	if _was_at == Vector3.INF or here.distance_to(_was_at) > 0.35 or not pushing:
		if _was_at != Vector3.INF and here.distance_to(_was_at) > 9.0 and not hall:
			_count(&"thrown", "%.0f m in no time" % here.distance_to(_was_at), 0.0)
		_was_at = here
		_still_t = 0.0
	else:
		_still_t += dt
		if _still_t > 1.0:
			var by: Array[String] = []
			for i in player.get_slide_collision_count():
				var c := player.get_slide_collision(i)
				if absf(c.get_normal().y) < 0.7 and c.get_collider() is Node:
					by.append(h._name(c.get_collider() as Node))
			_count(&"stuck", (by[0] if not by.is_empty() else "nothing touching" if player.can_process() and player.is_physics_processing() else "held still") + " %s" % _cell(here) + (" (hall)" if hall else ""), dt)
	_slow -= dt
	if _slow > 0.0:
		return
	_slow = 0.2
	# BUMPED into what is not drawn (human_player.gd says so; asked again of what stands there now).
	for name_: String in h.log.on:
		var n := int(h.log.on[name_])
		if n > int(_seen_on.get(name_, 0)):
			_seen_on[name_] = n
			if name_.contains("NOT DRAWN"):
				var live := _drawn_live()
				_count(&"bumped, not drawn" if live == "" else &"bumped", name_ + ("" if live == "" else " (live: %s)" % live), 0.0)
			else:
				_count(&"bumped", name_, 0.0)
	var ground: float = (ranch.call("_ground_point", here) as Vector3).y
	if not hall:
		if here.y < ground - 0.45:
			_count(&"under the ground", "%.1f m" % snappedf(ground - here.y, 0.5), 0.2)
		if h._hop > -1.6:
			_air = 0.0
		if not player.is_on_floor():
			_air += 0.2
			if _air > 2.6 and player.get(&"carried") == Vector3.INF:
				_count(&"falling", "over 2.6 s", 0.2)
		else:
			_air = 0.0
			if here.y > ground + 1.6:
				_count(&"stands on", _under(here), 0.2)
		_through(here)
	_prompt_watch(here)
	_offered(here)
	_slow2 -= 0.2
	if _slow2 <= 0.0:
		_slow2 = 1.0
		_bodies(here, hall)
		if int(_all_t) % 9 == 0 and not hall:
			_props(here)
		_ui_over()


func _under(p: Vector3) -> String:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p - Vector3(0, 0.6, 0), CollisionLayers.WORLD | CollisionLayers.TERRAIN | CollisionLayers.PROPS)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	return "?" if hit.is_empty() else h._name(hit.collider)


## Does something drawn now stand where she was stopped? (The dump knows only the valley of the day it was made.)
func _drawn_live() -> String:
	var hit := Vector3.INF
	for i in player.get_slide_collision_count():
		var c := player.get_slide_collision(i)
		if absf(c.get_normal().y) < 0.6:
			hit = c.get_position()
	if hit == Vector3.INF:
		hit = player.global_position + Vector3(0, 0.6, 0)
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree() or player.is_ancestor_of(m):
			continue
		var b := m.global_transform * m.get_aabb()
		if b.size.x > 60.0 or not b.grow(0.25).has_point(hit) or b.size.y < 0.25:
			continue
		var tm := h._tri(m.mesh) if m.skin == null else null
		if tm == null:
			return String(m.name)
		for a in 8:
			var w := Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8)) * 0.6
			if h._hits(tm, m.global_transform, hit - w, hit + w):
				return String(m.name)
	return ""


## WALKED THROUGH WHAT LOOKS SOLID: her middle in the skin of something drawn that is not leaves.
const SOFT := ["bush", "leaf", "leaves", "canopy", "crown", "tree", "hedge", "fern", "reed", "plant", "rope", "bunting", "vine", "cloth", "curtain", "lamp", "wheat", "corn", "crop", "ivy", "cattail"]


func _through(here: Vector3) -> void:
	var sh := SphereShape3D.new()
	sh.radius = 0.13
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.collision_mask = Human.DRAWN
	q.transform = Transform3D(Basis(), here + Vector3(0, 0.75, 0))
	for hit in space.intersect_shape(q, 2):
		var n := String((hit.collider as Node).get_meta(&"drawn", "?"))
		var soft := false
		for s: String in SOFT:
			soft = soft or n.to_lower().contains(s)
		if not soft:
			_count(&"walked through", n + " @%s" % _cell(here), 0.2)


func _prompt_watch(here: Vector3) -> void:
	var p := _prompt()
	if p != "":
		if not _prompts.has(p):
			_prompts[p] = {"n": 0, "s": 0.0, "at": "%.0f,%.0f" % [here.x, here.z]}
		_prompts[p].s += 0.2
	if p != _p_last:
		if p != "":
			_prompts[p].n += 1
		_p_flips.append(t)
		while not _p_flips.is_empty() and t - _p_flips[0] > 2.0:
			_p_flips.pop_front()
		if _p_flips.size() >= 5:
			_count(&"prompt flickers", "%s / %s" % [_p_last, p], 0.2)
			_p_flips.clear()
		_p_last = p
	# TWO AT ONCE: the E card, and a tip that says E too.
	if p != "" and String(hud.call("tip_text")).contains(" E ") and bool(hud.call("tip_showing")):
		_count(&"two prompts", "%s + %s" % [p, hud.call("tip_text")], 0.2)
	# E, and nothing came of it.
	_e_menu = _e_menu or String(ranch.call("blocking_menu")) != ""
	if _e_at > 0.0 and t - _e_at > 1.6:
		if _state_of() == _e_was:
			_count(&"E did nothing", _e_for + (" (a menu came and went)" if _e_menu else ""), 0.0)
			if not _e_menu:  # (A talk or a shop that opened and was closed again is an answer.)
				print("DEADKEY %.0f %s: %s" % [t, _e_for, _e_what()])
		_e_at = -9.0


## IS THERE ANYTHING TO DO HERE? A press, a game, somepony or something small within sight and reach, a line said, a scene.
var _quiet_in := {}


func _offered(here: Vector3) -> void:
	var yes := _prompt() != "" or _at_it() or bool(enc.call("in_a_game")) or _her_game != null or bool(ranch.call("mid_story")) or bool(ranch.get("_in_palace")) \
			or here.y > 60.0  # (Inside the works, 160 m up: a story she cannot play, not an empty evening.)
	if not yes:
		for b in get_nodes_in_group(&"barks"):
			yes = yes or (b as Node3D).global_position.distance_to(here) < 16.0
	if not yes:
		for n in _things():
			if _who(n).to_lower().contains("tumble") or n.is_in_group(&"player") or n.has_method("is_following") and bool(n.call("is_following")):
				continue
			if CharGame.flat(n.global_position, here) < 8.0 and h.on_screen(n.global_position + Vector3(0, 0.7, 0)):
				yes = true
				break
	if yes:
		_close_dull()
		_quiet_from = t
		_dull_way.clear()
		_offer_t += 0.2
		return
	_why_not(here)
	var sq := Vector2i(roundi(here.x / 12.0), roundi(here.z / 12.0))
	_quiet_in[sq] = float(_quiet_in.get(sq, 0.0)) + 0.2
	if _dull_way.is_empty() or CharGame.flat(_dull_way[-1], here) > 6.0:
		_dull_way.append(here)


## WHY THERE IS NOTHING (DAYWHY, seconds of it): what she was after, how far the nearest thing was (and which), what the camp was doing, and
## the hour. Things penned, asleep indoors or put away are not things.
var _why := {}


func _why_not(here: Vector3) -> void:
	var near := 999.0
	var who := "-"
	for n in _things():
		if _who(n).to_lower().contains("tumble") or n.is_in_group(&"player") or n.has_method("is_following") and bool(n.call("is_following")):
			continue
		var d := CharGame.flat(n.global_position, here)
		if d < near:
			near = d
			who = _who(n)
	var far := "0-8 behind her" if near < 8.0 else "8-16" if near < 16.0 else "16-34" if near < 34.0 else "34-60" if near < 60.0 else "60+"
	var camp: Object = ranch.get("_camp")
	var phase := int(world.call("phase"))
	var c := "none"
	if camp != null:
		c = "lit" if int(camp.get("state")) != 0 else "due, no place near" if bool(camp.call("due", day, phase)) else "shut: storm" if int(world.call("weather")) == 3 \
				else "shut: cart" if bool(camp.call("_carts", day)) else "shut: a story" if bool(camp.call("_others", day, phase)) else "shut"
	var beam: Object = player.call("get_magic_beam")
	for w: Array in [["line", "full" if beam != null and not bool(beam.call("has_follow_room")) else "room"], ["after", String(plan.k)], ["card", _card()], ["place", "west" if here.x < -40.0 else "town" if here.x < 45.0 else "east"], ["nearest", far], ["nearest is", who], ["camp", c], ["hour", ["dawn", "day", "dusk", "night"][phase]], ["sky", ["clear", "rain", "fog", "storm"][int(world.call("weather"))]]]:
		var k := "%s: %s" % w
		_why[k] = snappedf(float(_why.get(k, 0.0)) + 0.2, 0.1)


## IN AN ATTEMPT WITH THE CRUSADERS, OR SAT AT THEIR FIRE: she is at something, whether or not a prompt is up just now.
func _at_it() -> bool:
	var camp: Variant = ranch.get("_camp")
	return _crew() != null and int(_crew().get("state")) in [2, 3] or camp is Node and bool((camp as Node).get("busy")) \
			or ranch.get("_late") is Node and bool((ranch.get("_late") as Node).get("busy"))


func _close_dull() -> void:
	if t - _quiet_from > 60.0:
		_dull.append({"s": int(t - _quiet_from), "way": " ".join(_dull_way.map(func(p: Vector3) -> String: return "%.0f,%.0f" % [p.x, p.z]))})


func _who(n: Node) -> String:
	if n == player:
		return "you"
	if n.has_method("get_data") and n.call("get_data") != null:
		return String(n.call("get_data").id)
	for k: StringName in [&"id", &"npc_id"]:
		var v: Variant = n.get(k)
		if (v is StringName or v is String) and String(v) != "":
			return String(v)
	return String(n.name)


## PONIES IN EACH OTHER, IN YOU, IN A DOORWAY; off the ground, or in it.
func _bodies(here: Vector3, hall: bool) -> void:
	var all: Array[Node3D] = []
	for n in get_nodes_in_group(&"pony_body") + get_nodes_in_group(&"townsfolk") + get_nodes_in_group(&"scene_cast"):
		if n is Node3D and n not in all and (n as Node3D).is_visible_in_tree() and (n as Node3D).global_position.distance_to(here) < 45.0 and n != player:
			all.append(n)
	for i in all.size():
		var a := all[i]
		for j in range(i + 1, all.size()):
			var b := all[j]
			if absf(a.global_position.y - b.global_position.y) < 0.8 and CharGame.flat(a.global_position, b.global_position) < 0.75 and not a.is_ancestor_of(b) and not b.is_ancestor_of(a):
				var two := [_who(a), _who(b)]
				two.sort()
				_count(StringName("in each other" + (" (pen)" if a.is_in_group(&"penned") and b.is_in_group(&"penned") else "")), "%s + %s" % two, 1.0, a.global_position)
		if CharGame.flat(a.global_position, here) < 0.5 and absf(a.global_position.y - here.y) < 0.8:
			_count(&"in you", _who(a), 1.0)
		if not hall:
			_stands(a)
	if hall:
		return
	for path: NodePath in [^"Buildings/Farmhouse", ^"Buildings/Market", ^"Buildings/Barn", ^"Buildings/Depot", ^"Buildings/Palace"]:
		var b := ranch.get_node_or_null(path) as Node3D
		if b == null or b.global_position.distance_to(here) > 45.0:
			continue
		var door := _door_of(path) if b.get("depth") != null else b.global_position + b.global_basis.z
		for a in all:
			if CharGame.flat(a.global_position, door) < 1.3:
				_count(&"stands in a door", "%s, %s" % [_who(a), String(path).get_file()], 1.0, a.global_position)


func _stands(a: Node3D) -> void:
	var id := a.get_instance_id()
	var p := a.global_position
	# (Aloe Blossom's guests sit in her bath up to the neck: "0.2 m in the ground" on every one of the lawns by the pens, 2026-12-31.)
	for gm: Node in get_nodes_in_group(&"has_guests"):
		if (gm.get("guests") as Array).any(func(g: Variant) -> bool: return is_same(g, a)):
			return
	if a.has_method("is_held") and bool(a.call("is_held")) or _her_game != null and is_instance_valid(_her_game) and _her_game.pony == a:
		return
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.9, 0), p - Vector3(0, 6.0, 0), CollisionLayers.WORLD | CollisionLayers.TERRAIN | CollisionLayers.PROPS)
	if a is CollisionObject3D:
		q.exclude = [(a as CollisionObject3D).get_rid()]
	var hit := space.intersect_ray(q)
	var ground: float = (ranch.call("_ground_point", p) as Vector3).y
	var off: float = p.y - (hit.position.y if not hit.is_empty() else ground)
	var last: Array = _height.get(id, [99.0, p])
	_height[id] = [off, p]
	# (Twice running, and not on her way up or down.)
	if absf(float(last[0]) - off) > 0.06 or p.distance_to(last[1]) > 0.6:
		return
	if off > 0.22:
		_count(&"floats", "%s %.1f m" % [_who(a), off], 1.0, p)
	elif p.y < ground - 0.18 and off < -0.12:
		_count(&"in the ground", "%s %.1f m" % [_who(a), ground - p.y], 1.0, p)


## Things set down by a story (GameProps marks them): is the foot of it on something?
var _boxes := {}


func _props(here: Vector3) -> void:
	for n: Node in ranch.find_children("*", "Node3D", true, false):
		if not n.has_meta(&"prop") or not (n as Node3D).is_visible_in_tree():
			continue
		var p := n as Node3D
		if p.global_position.distance_to(here) > 40.0:
			continue
		var bb := AABB()
		var first := true
		for m: Node in p.find_children("*", "MeshInstance3D", true, false) + ([p] if p is MeshInstance3D else []):
			if not (m as MeshInstance3D).is_visible_in_tree():
				continue
			var b := (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			bb = b if first else bb.merge(b)
			first = false
		if first or bb.size.length() > 14.0:
			continue
		var c := bb.get_center()
		var ground: float = (ranch.call("_ground_point", c) as Vector3).y
		var was: Vector3 = _boxes.get(n.get_instance_id(), Vector3.INF)
		_boxes[n.get_instance_id()] = c
		if was.distance_to(c) > 0.02:
			continue
		var what := "%s of %s" % [n.get_meta(&"prop"), _owner(n)]
		if bb.position.y > ground + 0.12:
			var q := PhysicsRayQueryParameters3D.create(Vector3(c.x, bb.position.y + 0.1, c.z), Vector3(c.x, bb.position.y - 0.25, c.z), 0xFFFFF)
			if space.intersect_ray(q).is_empty() and _on_nothing(p, bb):
				_count(&"thing floats", "%s %.1f m" % [what, bb.position.y - ground], 9.0, c)
		elif bb.end.y < ground + 0.02 or bb.size.y > 0.3 and (ground - bb.position.y) > bb.size.y * 0.55:
			_count(&"thing buried", "%s %.0f %%" % [what, 100.0 * (ground - bb.position.y) / maxf(bb.size.y, 0.01)], 9.0, c)


func _on_nothing(p: Node3D, bb: AABB) -> bool:
	for m: MeshInstance3D in ranch.find_children("*", "MeshInstance3D", true, false):
		if m == p or p.is_ancestor_of(m) or m.mesh == null or not m.is_visible_in_tree() or m.is_ancestor_of(p):
			continue
		var b := m.global_transform * m.get_aabb()
		if b.size.x < 60.0 and b.grow(0.12).intersects(bb):
			return false
	return true


func _owner(n: Node) -> String:
	var p := n.get_parent()
	while p != null and p != ranch:
		if p.get_script() != null:
			return String((p.get_script() as Script).resource_path.get_file())
		p = p.get_parent()
	return "ranch"


## Cards and words over the middle while something is going on there.
func _ui_over() -> void:
	if _her_game == null and not bool(ranch.call("mid_story")):
		return
	var vp := root.get_visible_rect().size
	var mid := Rect2(vp * Vector2(0.3, 0.3), vp * Vector2(0.4, 0.45))
	for n: Node in root.find_children("*", "PanelContainer", true, false) + root.find_children("*", "Panel", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.get_global_rect().size.x > vp.x * 0.9:
			continue
		var a := 1.0
		var q: Node = c
		while q is CanvasItem:
			a *= (q as CanvasItem).modulate.a
			q = q.get_parent()
		if a < 0.2:
			continue
		var over := c.get_global_rect().intersection(mid).get_area() / mid.get_area()
		if over > 0.06:
			_count(&"UI over the middle", "%s in %s" % [c.name, h._name(c.get_parent())], 1.0)


func _shoot() -> void:
	if not args.has("frames") or t < _shot_at:
		return
	_shot_at = t + float(args.get("every", "2"))
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540)
	img.save_jpg("%s/f_%04d.jpg" % [args.frames, _shot], 0.88)
	print("SHOT %d %.0f %s %s" % [_shot, t, player.global_position.snapped(Vector3.ONE * 0.1), plan.k])
	_shot += 1


func _report() -> void:
	_close_dull()
	var rows := ev.values()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.n > b.n)
	for e: Dictionary in rows:
		e.erase("last")
		e.s = snappedf(e.s, 0.1)
		e["day"] = day + 1
		print("DAYEV ", JSON.stringify(e))
	for p: String in _prompts:
		print("DAYPROMPT ", JSON.stringify({"p": p, "n": _prompts[p].n, "s": snappedf(_prompts[p].s, 0.1), "at": _prompts[p].at}))
	# (Where she went with nothing on offer, seconds in each 12 m square, the worst first.)
	var empty := _quiet_in.keys()
	empty.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _quiet_in[a] > _quiet_in[b])
	print("DAYQUIET ", " ".join(empty.slice(0, 14).map(func(c: Vector2i) -> String: return "%d,%d:%.0f" % [c.x * 12, c.y * 12, _quiet_in[c]])))
	print("DAYWHY ", JSON.stringify(_why))
	for d: Dictionary in _dull:
		print("DAYDULL ", JSON.stringify({"day": day + 1, "s": d.s, "way": d.way}))
	var sum := {"day": day + 1, "secs": int(t), "offered": int(100.0 * _offer_t / maxf(_all_t, 1.0)), "dull": _dull.size(), "cells": _walked.size(), "bed": _bed,
		"lens_in": snappedf(h.log.lens_in, 0.1), "lens_by": h.log.lens_by}
	for e: Dictionary in rows:
		sum[e.k] = int(sum.get(e.k, 0)) + int(e.n)
	sum["wall_s"] = Time.get_ticks_msec() / 1000
	print("DAYSUM ", JSON.stringify(sum))
