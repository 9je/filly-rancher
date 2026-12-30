extends SceneTree
## QUIT AND COME BACK, IN THE MIDDLE OF EVERYTHING. Each case is a real save file, written the way the game writes it and
## come back to the way Continue does (the ranch booted again, not told it is a new game). One boot for all of them.
##   tools/quiet.sh env XDG_DATA_HOME=<sandbox> tools/bin/godot --headless --audio-driver Dummy --fixed-fps 30 --path game \
##     -s res://scenes/test/reload_probe.gd -- --people [--only=strays,want_it:met] [--not=...]
## A case is story:state. States: none (its turn, not begun), met, half, in (inside its place), film (its last film running),
## done. RLP is one case; RLP BAD what is wrong with it; a script error is printed by the engine under its RLP LOAD line.
const Cal := preload("res://systems/story_calendar.gd")
const TrueSave := preload("res://scenes/test/true_save.gd")
const KEPT: Array[String] = ["fluttershy", "applejack", "rarity", "octavia", "trixie", "derpyhooves", "pinkiepie", "rainbowdash", "twilight", "maudpie"]
const SENT: Array[String] = ["carrottop", "lyra"]
## What halfway is, for those that have one: flags, vars.
const HALF := {
	"strays": [["stray_met", "stray_told"], {"stray_got": 2}],
	"tide_beach": [["beach_open", "beach_met"], {"beach_step": 1}],
	"vanishing_cabinet": [["cab_intro"], {"cab_items": 2, "cab_day": 1}],
	"appleloosa": [["apple_ticket", "apple_met", "apple_hats", "apple_duel"], {}],
	"rainbow_run": [["dash_met", "dash_raced"], {}],
	"recital": [["rec_met"], {"rec_pages": 6, "rec_hens": 3}],
	"ghastly_gorge": [["gorge_met", "gorge_seen"], {}],
	"mail_round": [["mail_met", "mail_flown"], {"mail_posted": 2}],
	"cloudsdale": [["cloud_met", "cloud_dusk"], {}],
	"spike_hoard": [["burp_met", "burp_caught"], {}],
	"ursa_night": [["ursa_boast"], {"ursa_calls": 2}],
	"las_pegasus": [["vegas_met", "vegas_hi", "vegas_told"], {}],
	"canterlot": [["gala_met", "gala_told", "gala_hall"], {}],
	"pinkie_day": [["pk_met", "pk_in"], {"pk_stalls": 1}],
}
## The call that begins the last film, and what it pays.
const LAST := {"strays": ["_knock", [], 60], "vanishing_cabinet": ["_break", [], 80], "recital": ["_recital", [], 80], "mail_round": ["_last_letter", [], 90],
	"pinkie_day": ["_let_go", [false], 120], "cider_race": ["_choose", [false], 170], "ghastly_gorge": ["_win", [], 150], "appleloosa": ["_finish", [&"weeds", []], 60]}
const WALKED := {"reveal_route": "heist", "heist_day": 9}
const JOBS: Array[String] = ["heist_seen", "heist_jar", "heist_key", "heist_hole", "heist_lantern", "heist_cake", "heist_cello", "heist_cloud", "heist_night"]

## THE MAYOR'S SIDE: closed in the middle of each step of it (what is half done is not done, and not paid), the sheet pulled
## off with somepony already on her way up there, and what is still asked of you once Spike has gone up.
const MAYOR: Array[String] = ["easel", "job", "road", "tumble", "tumble_film", "runaway", "step", "walk", "knock", "gone", "door", "in", "after_you",
	"sheet_step", "sheet_tumble", "sheet_runaway"]

var ranch: Node
var gs: Node
var story: Object
var player: CharacterBody3D
var base := {}
var bad := 0
var what := ""


func _initialize() -> void:
	_run.call_deferred()


func _cases() -> Array:
	var out := []
	for s: Dictionary in Cal.ORDER:
		for st: String in ["none", "met", "half", "in", "film", "done"]:
			if st == "half" and not HALF.has(String(s.id)) or st == "film" and not LAST.has(String(s.id)) or st == "in" and not s.has("place"):
				continue
			out.append("%s:%s" % [s.id, st])
	return out + ["first_sight:none", "first_sight:board", "first_sight:steward", "late_cart:none", "last_night:tea", "last_night:due", "last_night:fall", "last_night:morning", "last_night:done",
		"catapult:done"] + MAYOR.map(func(m: String) -> String: return "mayor:" + m)


func _run() -> void:
	var boot: GDScript = load("res://world/boot_intent.gd")
	boot.set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as GDScript).call("boot", self)
	current_scene = ranch
	_take()
	Cinematic.shared(self).skip()
	_history()
	await _frames(20)
	ranch.call("_sync_game_state")
	base = gs.call("to_dict").duplicate(true)
	var only := TrueSave.arg("only").split(",", false)
	var but := TrueSave.arg("not").split(",", false)
	for c: String in _cases():
		var hit := func(l: PackedStringArray) -> bool: return Array(l).any(func(w: String) -> bool: return c == w or c.begins_with(w + ":"))
		if (only.is_empty() or hit.call(only)) and not hit.call(but):
			await _one(c)
	print("RLP_DONE bad=%d" % bad)
	quit()


func _take() -> void:
	gs = root.get_node("GameState")
	story = ranch.call("get_story")
	player = ranch.get("player")
	_watch()


## Who pays, and from where, from the first moment there is a purse.
var _purse: Object
var _caught := 0
func _watch() -> void:
	var eco: Object = ranch.get("_economy") if ranch != null else null
	if eco == null or eco == _purse:
		return
	_purse = eco
	var had := [int(eco.get("bits"))]
	eco.connect("bits_changed", func(n: int) -> void:
		var by := get_stack().slice(1, 10).map(func(f: Dictionary) -> String: return "%s:%s" % [String(f.source).get_file(), f.line])
		print("RLP BITS %s %+d by %s" % [what, n - had[0], by])
		# (Scootaloo comes to live with you after Appleloosa, and the board pays for her once.)
		_caught += n - had[0] if "hunt.gd" in str(by) else 0
		had[0] = n)


## Everypony met, the gates open, three pens, some kept and some sent.
func _history() -> void:
	for f in ["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained", "first_bloomed_delivery", "color_jar"]:
		story.call("set_flag", f)
	for fence: Node in ranch.call("get_region_fences"):
		gs.get("unlocks").append(String((fence.call("region") as RegionData).permit_id()))
		fence.call("set_open", true)
	for id in KEPT + SENT:
		story.call("set_flag", "cine_" + id)
	var n := 0
	for s: Node in ranch.call("_plot_slots"):
		if n < 3 and s.call("get_built") == null:
			s.call("set_overgrown", false)
			s.call("build", load("res://data/plots/pen_grand.tres"))
		n += 1
	ranch.get("_world").call("set_elapsed", 4.0 * 1200.0 + 300.0)
	for id in SENT:
		TrueSave._put(ranch, gs, StringName(id), true)
	for id in KEPT:
		TrueSave._put(ranch, gs, StringName(id), false)
	ranch.get("_economy").call("grant", 500)


## The save of that case: the days before it told, and it as far as it is.
func _write(id: String, st: String) -> void:
	gs.call("from_dict", base.duplicate(true))
	story = gs.get("story")
	var s := Cal.of(StringName(id))
	var day: int = int(s.day) + 1 if not s.is_empty() else 10
	var at := 300.0
	for o: Dictionary in Cal.ORDER:
		if o.id == StringName(id):
			break
		if s.is_empty() or int(o.day) < day or StringName(id) == &"cloudsdale" and o.id == &"rainbow_run":
			for f: String in o.begun + [o.done]:
				story.call("set_flag", f)
			story.call("set_var", Cal.key(o.id), int(o.day))
	for k: String in TrueSave.VARS:
		story.call("set_var", k, TrueSave.VARS[k])
	for k: String in ["ursa_day", "stray_day", "wind_day", "gala_day", "burp_day", "cloud_day"]:
		story.call("set_var", k, mini(day - 2, 9))
	if not s.is_empty():
		for k: String in ["cab_items", "rec_pages", "rec_hens", "mail_posted"]:
			if k.begins_with({"vanishing_cabinet": "cab", "recital": "rec", "mail_round": "mail"}.get(id, "?")) and st != "done":
				story.call("set_var", k, 0)
		story.call("set_var", Cal.key(StringName(id)), day)
		story.call("set_var", "cal_day", day)
		story.call("set_var", "cal_place_day", day)
		if st != "none":
			story.call("set_flag", s.begun[-1])
			if s.begun.size() > 1 and st != "met":
				story.call("set_flag", s.begun[0])
		if st in ["half", "in", "film"] and HALF.has(id):
			for f: String in HALF[id][0]:
				story.call("set_flag", f)
			for k: String in HALF[id][1]:
				story.call("set_var", k, HALF[id][1][k])
		if st == "done":
			story.call("set_flag", s.done)
		if id in ["ursa_night", "canterlot"]:
			at = 720.0
		if id == "cloudsdale" and st in ["half", "in"]:
			story.call("set_var", "cloud_day", day)
	elif id != "first_sight" or st != "none":
		story.call("set_flag", "first_sight")
		for k: String in WALKED:
			story.call("set_var", k, WALKED[k])
		if id == "last_night" or st == "board":
			for f in JOBS.slice(0, 9 if id == "last_night" else 1):
				story.call("set_flag", f)
	match id + ":" + st:
		"first_sight:none":
			at = 860.0
		"first_sight:steward":
			story.call("set_var", "reveal_route", "steward")
		"late_cart:none":
			at = 870.0
		"last_night:tea":
			story.call("set_var", "heist_night_day", 9)
			at = 60.0
		"last_night:due", "last_night:fall", "last_night:morning", "last_night:done":
			story.call("set_var", "heist_night_day", 8)
			story.call("set_var", "heist_out", ["minuette", "berrypunch"])
			story.call("set_flag", "heist_tea")
			story.call("set_var", "heist_tea_day", 9)
			at = 880.0
			if st != "due":
				story.call("set_flag", "heist_end")
				story.call("set_flag", "ending_free")
				story.call("set_var", "heist_end_day", 10)
			if st in ["fall", "morning"]:
				story.call("set_var", "heist_fall", 1 if st == "fall" else 2)
				at = 880.0 if st == "fall" else 1240.0
	gs.set("world_time", day * 1200.0 + at)
	_file()


func _file() -> void:
	(load("res://systems/save_io.gd") as GDScript).call("save", 0, gs.call("to_dict"))


## The way Continue goes in.
func _load() -> void:
	gs.set("autosave_enabled", false)
	gs.set("world_sync", Callable())
	paused = false
	change_scene_to_file("res://world/ranch.tscn")
	ranch = null
	await _frames(5)
	while ranch == null or ranch.get("boot_done") != true:
		await process_frame
		ranch = current_scene
		_watch()
	_take()


func _one(c: String) -> void:
	what = c
	var id := c.get_slice(":", 0)
	var st := c.get_slice(":", 1)
	print("RLP LOAD ", c)
	if id == "mayor":
		await _mayor(st)
		return
	_write(id, st)
	var had: int = gs.get("bits")
	_caught = 0
	await _load()
	var owes := 0
	if st in ["in", "film"] or id == "catapult":
		had = _bits()
		owes = await _live(id, st)
		if owes < 0:
			return
		ranch.call("_sync_game_state")
		_file()
		var file: Dictionary = gs.call("to_dict").duplicate(true)
		print("RLP QUIT %s inside %s film %s bits %d" % [c, ranch.call("place_inside"), Cinematic.is_playing(), _bits()])
		# (A real quit ends the film with the rest. Here it has to be over before the ranch goes, and the save is that of before.)
		await _settle(2)
		(load("res://systems/save_io.gd") as GDScript).call("save", 0, file)
		_caught = 0
		await _load()
	var got := _bits() - had - _caught
	if got != owes:
		_bad("paid %d, not %d" % [got, owes])
	var fell := id == "last_night" and st in ["fall", "morning"]
	var films := await _settle(90 if fell else 6)
	if fell and (films == 0 or int(story.call("get_var", "heist_fall", 0)) != 0):
		_bad("the end was not gone on with: films %d, heist_fall %s" % [films, story.call("get_var", "heist_fall", 0)])
	await _yours()
	# (What came by itself, the welcome of a new morning, is not the story's.)
	var s := Cal.of(StringName(id))
	var o: Dictionary = ranch.call("current_objective")
	var line := "card '%s' goal %s films %d" % [o.get("words", ""), ranch.call("guide_goal"), films]
	if str(o.get("words", "")) == "" and str(o.get("text", "")) == "":
		line += " NOCARD"
	if not s.is_empty():
		var over: bool = Cal.is_done(story, s)
		if over != (st in ["done", "film"]) and not (id == "appleloosa" and st == "film"):
			_bad("over is %s" % over)
		var at: Vector3 = ranch.call("_valley_place", s.id, 2 if id == "canterlot" else 0)
		var n: Variant = ranch.call(id) if ranch.has_method(id) else null
		var tale: Object = n if n is Object and n.get("state") != null else (n as Object).get("story") if n is Object else null
		line += " state %s" % [tale.get("state") if tale != null else "?"]
		if not over:
			if at == Vector3.INF and id != "ursa_night":
				_bad("nowhere to go on with it")
			elif at != Vector3.INF:
				# And there you are: it goes on.
				ranch.call("_place_player", ranch.call("_ground_point", at + Vector3(2.0, 0, 2.0)) + Vector3(0, 0.2, 0), 0.0)
				var before := _bits()
				var seen := await _settle(10)
				line += " | there: films %d state %s bits %+d card '%s' in %s" % [seen, tale.get("state") if tale != null else "?", _bits() - before, (ranch.call("current_objective") as Dictionary).get("words", ""), ranch.call("place_inside") != null]
				if ranch.call("place_inside") == null and not bool(ranch.call("at_a_game")):
					await _yours()
	if id == "catapult":
		await _shoot(5)
		if _bits() != had + owes:
			_bad("the catapult paid again after the load: %+d" % (_bits() - had - owes))
	print("RLP %s %s" % [c, line])


## In the middle of it, as it is played. What the save must be worth afterwards, or -1: could not be set up.
func _live(id: String, st: String) -> int:
	await _settle(2)
	if id == "catapult":
		return await _shoot(9)
	var n: Node3D = ranch.call(id)
	if st == "in" and id == "deep_everfree":
		n.call("_build")
		n.set("inside", true)
		(n.get("rnl") as Node3D).visible = false
		ranch.call("in_the_wood", true)
		ranch.call("_place_player", n.call("at", 0.0, 2.0, 0.2), PI)
		await _frames(60)
		return 0
	elif st == "in":
		n.call("show_for_probe") if n.has_method("show_for_probe") else n.call("step_in", true)
		await _frames(60)
		if not bool(n.get("inside")):
			print("RLP NOT REACHED %s" % what)
			return -1
		return 0
	var at: Vector3 = ranch.call("_valley_place", StringName(id), 0)
	if at != Vector3.INF:
		ranch.call("_place_player", ranch.call("_ground_point", at + Vector3(1.5, 0, 1.5)) + Vector3(0, 0.2, 0), 0.0)
	var tale: Object = n
	if id in ["ghastly_gorge", "appleloosa"]:
		n.call("show_for_probe")
		tale = n.get("story")
		if id == "appleloosa":
			tale = tale.get("fun")
	await _settle(4)
	(tale as Object).callv(LAST[id][0], LAST[id][1].duplicate(true))
	for i in 60:
		await process_frame
	if not Cinematic.is_playing():
		# (Not all of its set was standing. What it writes down as it begins is written all the same, and that is what is saved.)
		print("RLP NO FILM %s" % what)
	return LAST[id][2]


## So many bullseyes in the catapult: what they paid.
func _shoot(n: int) -> int:
	var cat: Object = ranch.call("town_catapult")
	var before := _bits()
	for i in n:
		cat.set("target", player.global_position)
		cat.call("_landed")
	await _frames(2)
	return _bits() - before


## Bits in hand.
func _bits() -> int:
	return ranch.get("_economy").get("bits")


## `secs` without a film: how many there were (each skipped after a moment).
func _settle(secs: float) -> int:
	var n := 0
	var quiet := 0
	var t := 0
	while quiet < secs * 30.0 and t < 9000:
		await process_frame
		t += 1
		quiet += 1
		if Cinematic.is_playing():
			quiet = 0
			if t % 45 == 0:
				n += 1
				Cinematic.shared(self).skip()
	return n


## You are on your feet, seen, free, behind your own eyes, and can walk.
func _yours() -> void:
	for i in 90:
		if player.is_on_floor():
			break
		await process_frame
	var here := player.global_position
	if not player.is_on_floor():
		_bad("not on the ground at %s" % here)
	if ranch.call("place_inside") == null and here.y < float((ranch.call("_ground_point", here) as Vector3).y) - 1.0:
		_bad("under the ground at %s" % here)
	var vis := player.get_node(^"Visuals") as Node3D
	if not player.visible or not vis.visible:
		_bad("hidden")
	if paused:
		_bad("paused")
	var cam := root.get_viewport().get_camera_3d()
	if cam == null or not player.is_ancestor_of(cam) and cam != (ranch.get("_rig") as Node).get("camera"):
		_bad("the camera is %s" % (cam.get_path() if cam != null else "none"))
	var most := 0.0
	for a: StringName in [&"move_forward", &"move_back", &"move_left"]:
		var from := player.global_position
		Input.action_press(a)
		await _frames(24)
		Input.action_release(a)
		await _frames(4)
		most = maxf(most, from.distance_to(player.global_position))
	if most < 1.0:
		_bad("can not move: %.2f m, physics %s, mode %s" % [most, player.is_physics_processing(), player.process_mode])


func _bad(s: String) -> void:
	bad += 1
	print("RLP BAD %s: %s" % [what, s])


func _frames(n: int) -> void:
	for i in n:
		await process_frame


# --- the Mayor's side ---------------------------------------------------------------------------------------------

func _mayor(st: String) -> void:
	var alone := st in ["step", "walk", "knock", "gone", "door", "in", "after_you", "sheet_step"]
	var d := base.duplicate(true)
	if alone:
		d["ponies"] = []
	gs.call("from_dict", d)
	story = gs.get("story")
	# (The bill of a morning is not what this is about: the Collectors' visit held the step for a minute.)
	gs.get("ledger").call("shut", 40)
	var gone := st in ["gone", "door", "in", "after_you"]
	var vars := {"reveal_route": "steward", "imp_from": 9, "gray_sent": 5, "pump_sent": 99, "tumble_off": 13}
	for f: String in ["first_sight", "imp_seen", "gold_seen", "pump_primed", "pump_tumble", "tumble_joined"] + TrueSave.MET.filter(func(m: String) -> bool: return not m.begins_with("burp")):
		story.call("set_flag", f)
	if alone:
		story.call("set_flag", "tumble_gone")
		vars.gray_sent = 12
		story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), KEPT.slice(0, 2) + SENT)
	if st in ["tumble", "tumble_film", "sheet_tumble"]:
		vars.merge({"gray_sent": 7, "tumble_off": -1}, true)
	if gone:
		vars.last_spike = 12 if st == "gone" else 11
		# (His hiccups had their turn and were not over, and the caves had not.)
		vars.cal_spike_hoard = 9
	for k: String in vars:
		story.call("set_var", k, vars[k])
	var night := st in ["runaway", "sheet_runaway"]
	gs.set("world_time", 12.0 * 1200.0 + (880.0 if night else 720.0 if st == "gone" else 100.0))
	_file()
	await _load()
	var had := _bits()
	var sent := int(story.call("get_var", "gray_sent", 0))
	var ends: Dictionary = {"tumble": 1, "step": 1, "door": 4}
	_tale = ranch.call({"easel": "improvements", "job": "improvements", "road": "our_town", "tumble": "tumble_tag", "tumble_film": "tumble_tag",
		"sheet_tumble": "tumble_tag", "runaway": "runaway", "sheet_runaway": "runaway"}.get(st, "last_one"))
	var up := func() -> bool:
		match st:
			"easel", "job": return _tale.get("_easel") != null
			"road": return _tale.get("_machine") != null
			"runaway", "sheet_runaway": return int(_tale.get("state")) == 1
			"gone": return true
			"door", "in", "after_you": return int(_tale.get("state")) == 4
		return int(_tale.get("state")) == 1
	if st == "road":
		for f in ["imp_ball", "imp_press"]:
			story.call("set_flag", f)
	if not await _until(up):
		_bad("it is not there: state %s, card '%s', free %s, menus shut %s, film %s, inside %s" % [_tale.get("state"), _words(), ranch.call("scene_free"), ranch.call("_no_other_menu_open"),
			Cinematic.is_playing(), ranch.call("place_inside")])
		print("RLP   asleep %s, at a game %s, mid story %s, talking %s, room %s" % [ranch.get("_sleeping"), ranch.call("at_a_game"), ranch.call("mid_story"),
			(ranch.get("people") as Node).call("is_talking"), ranch.get("_room")])
		return
	print("RLP %s card '%s' goal %s to %s" % [what, _words(), ranch.call("guide_goal"), ranch.call("guide_target")])
	await _act(st, _tale)
	ranch.call("_sync_game_state")
	if not st.begins_with("sheet_") and st != "gone":
		_file()
		var file: Dictionary = gs.call("to_dict").duplicate(true)
		for i in 5:
			if not Cinematic.is_playing():
				break
			await _settle(2)
		(load("res://systems/save_io.gd") as GDScript).call("save", 0, file)
		await _load()
		_tale = ranch.call({"LastOne": "last_one", "TumbleTag": "tumble_tag", "Runaway": "runaway", "OurTown": "our_town"}.get(String(_tale.name) if is_instance_valid(_tale) else _name, "improvements"))
		if not await _until(up):
			_bad("closed in the middle of it, it does not come again: state %s, card '%s'" % [_tale.get("state"), _words()])
	if _bits() != had or int(story.call("get_var", "gray_sent", 0)) != sent:
		_bad("%+d bits, %+d gone for a thing that is not done" % [_bits() - had, int(story.call("get_var", "gray_sent", 0)) - sent])
	if st.begins_with("sheet_"):
		await _settle(4)
		await _until(func() -> bool: return int(_tale.get("state")) == 0)
		if int(_tale.get("state")) != 0 or str(_tale.call("offer", player.global_position)) != "":
			_bad("still on the way up there")
		var spike := ranch.get("spike") as Node3D
		if not spike.visible or bool(spike.get("staged")) or spike.find_child("WornTag*", true, false) != null:
			_bad("Spike is not home: %s staged %s" % [spike.global_position, spike.get("staged")])
	if gone:
		await _without_spike()
	await _settle(8)
	await _yours()
	print("RLP %s card '%s' goal %s bits %+d state %s" % [what, _words(), ranch.call("guide_goal"), _bits() - had, _tale.get("state")])


var _name := ""
var _tale: Node3D


func _words() -> String:
	return str((ranch.call("current_objective") as Dictionary).get("words", ""))


func _until(f: Callable, secs := 45.0) -> bool:
	for i in int(secs * 30.0):
		if bool(f.call()):
			return true
		ranch.set("_room", 0.0)
		if i % 150 == 60 and bool(ranch.call("at_a_game")):
			# (Somepony waves, and every story waits for her: off, then, to where there is nopony.)
			var off := [Vector3(-60, 0, 60), Vector3(-20, 0, 70), Vector3(-140, 0, 40), Vector3(20, 0, -60)][(i / 150) % 4] as Vector3
			ranch.call("_place_player", ranch.call("_ground_point", off) + Vector3(0, 0.1, 0), 0.0)
		if Cinematic.is_playing() and i % 30 == 29:
			Cinematic.shared(self).skip()
		await process_frame
	return bool(f.call())


## E, on the keys, when it says so; then on to the middle of it.
func _press(tale: Node, at: Vector3, want: String) -> bool:
	ranch.call("_place_player", ranch.call("_ground_point", at) + Vector3(0, 0.1, 0) if at.y < 900.0 else at - Vector3(0, 1000, 0), 0.0)
	await _frames(12)
	var says := str(tale.call("offer", player.global_position))
	if says != want:
		_bad("E says '%s', not '%s'" % [says, want])
		return false
	Input.action_press(&"interact")
	await _frames(3)
	Input.action_release(&"interact")
	await _frames(3)
	return true


func _act(st: String, tale: Node3D) -> void:
	_name = String(tale.name)
	match st:
		"job":
			await _press(tale, (tale.get("_spot") as Node3D).global_position, "look closer")
			await _frames(20)
			Cinematic.shared(self).skip()
			await _frames(20)
			for i in 2:
				Input.action_press(&"interact")
				await _frames(3)
				Input.action_release(&"interact")
				await _frames(30)
		"road":
			await _press(tale, (tale.get("_spot") as Node3D).global_position, "climb up")
			await _frames(90)
		"tumble_film":
			tale.call("_in_she_goes")
			await _frames(60)
		"walk", "knock":
			await _press(tale, (tale.get("spike") as Node3D).global_position + Vector3(1.2, 0, 0.5), "come on, then")
			if st == "knock":
				tale.call("_knock")
			await _frames(60)
		"in":
			var d: Transform3D = tale.call("_door")
			await _press(tale, d * Vector3(-0.4, 0, 3.0), "go in")
			await _frames(90)
		"after_you":
			await _press(tale, (tale.get("mayor") as Node3D).global_position + (tale.call("_door") as Transform3D).basis.z * 1.3, "after you")
			await _frames(120)
		"sheet_step", "sheet_tumble", "sheet_runaway":
			var board: Node3D = ranch.call("heist_board")
			if not await _until(func() -> bool: return bool(board.call("covered"))):
				_bad("no sheet")
			if st == "sheet_step" and int(board.call("_cover_call")) >= 0:
				_bad("he hammers in the barn while he is on the step")
			await _press(board, (board.call("_b", board.get("STAND")) as Vector3) + Vector3(0, 1000.05, 0), "pull the sheet off")
			if story.call("get_var", "reveal_route", "") != "heist":
				_bad("the sheet is still on")


## He went up himself. Nothing asks for him, and nothing brings him back.
func _without_spike() -> void:
	var spike := ranch.get("spike") as Node3D
	ranch.call("_place_player", spike.global_position + Vector3(0.8, 0.1, 0.5), 0.0)
	await _frames(20)
	if (ranch.call("interaction_candidates") as Array).any(func(k: Dictionary) -> bool: return int(k.kind) == Interaction.Kind.SPIKE):
		_bad("his empty spot answers")
	for part: float in [300.0, 720.0]:
		ranch.get("_world").call("set_elapsed", 12.0 * 1200.0 + part)
		await _settle(3)
		var next: Array = ranch.call("valley_next")
		if spike.visible:
			_bad("he is back")
		if not next.is_empty() and "Spike" in str(next[1]):
			_bad("the card: %s" % next[1])
		print("RLP %s at %d: card '%s' to %s" % [what, int(part), _words(), ranch.call("guide_target")])
	if bool(ranch.call("crystal_caves").get("story").call("due")):
		_bad("he leads you to the caves")
	var town: Node3D = ranch.call("our_town")
	if int((ranch.call("last_one") as Node).get("state")) == 4 and town.get("_mayor") != null:
		_bad("two Mayors")
