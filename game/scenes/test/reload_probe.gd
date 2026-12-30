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
		"catapult:done"]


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
