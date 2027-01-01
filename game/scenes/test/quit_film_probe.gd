extends SceneTree
## THE GAME CLOSED IN THE MIDDLE OF A SCENE, AND OPENED AGAIN (docs/REPEATS.md 11). Two processes on one save, as a player has it:
##   --quit=<case>: the scene begins, Esc comes up over it, the Quit row is taken with keys, the game writes its save and is gone.
##   --back=<case>: Continue's way in. She goes back there and touches nothing: the scene has to come by itself, to its end, once, and the purse stay.
##   XDG_DATA_HOME=<the same both times> tools/bin/godot-4.7.2 --headless --audio-driver Dummy --fixed-fps 30 --path game -s res://scenes/test/quit_film_probe.gd -- --people --quit=gorge
## Cases: gorge beach sea cord cider vegas last con meet debt broke (the light at the mail wall, and no lens over the valley before you come).     QUITFILM <case> ... / QUITFILM BAD <case> why / QUITFILM_DONE
const RI := preload("res://test_input/real_input.gd")
const TrueSave := preload("res://scenes/test/true_save.gd")
const PLACES := {"gorge": "ghastly_gorge", "meet": "ghastly_gorge", "beach": "tide_beach", "sea": "tide_beach", "cord": "tide_beach", "vegas": "las_pegasus", "last": "las_pegasus", "con": "las_pegasus", "cider": "cider_race"}
const DAYS := {"gorge": 3, "meet": 3, "beach": 4, "sea": 4, "cord": 4, "vegas": 6, "last": 9, "con": 6, "cider": 15, "debt": 3, "broke": 3}
## What the book says once it is over: a scene seen, or a flag that is only of the scene.
const KEYS := {"gorge": "gorge_win", "beach": "beach_laid", "sea": "beach_let_go", "cord": "beach_knot", "cider": "cider_word", "vegas": "vegas_flim", "last": "vegas_last", "debt": "debt_cleared", "broke": "broke_in"}
const FLAGS := {"meet": "gorge_met", "con": "vegas_out"}

var ranch: Node
var player: CharacterBody3D
var story: Object
var what := ""
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as GDScript).set("bot", true)
	if TrueSave.arg("quit") != "":
		what = TrueSave.arg("quit")
		await _quit_in_it()
	else:
		what = TrueSave.arg("back")
		await _come_back()


func _say(s: String) -> void:
	print("QUITFILM %s %s" % [what, s])


func _bad(s: String) -> void:
	bad += 1
	print("QUITFILM BAD %s %s" % [what, s])


func _wait(secs: float) -> void:
	for i in ceili(secs * 30.0):
		await process_frame


func _until(f: Callable, secs: float) -> bool:
	for i in ceili(secs * 30.0):
		if f.call():
			return true
		await process_frame
	return bool(f.call())


func _take() -> void:
	player = ranch.get("player")
	story = ranch.call("get_story")


func _bits() -> int:
	return ranch.get("_economy").get("bits")


func _seen() -> bool:
	return bool(story.call("has_flag", FLAGS[what])) if FLAGS.has(what) else not bool(story.call("is_unseen", KEYS[what]))


func _tap(k: Key) -> void:
	RI.key(k, true)
	await _wait(0.1)
	RI.key(k, false)
	await _wait(0.3)


func _tale() -> Object:
	var n: Object = ranch.call(PLACES[what])
	return n if what == "cider" else n.get("story")


func _quit_in_it() -> void:
	ranch = await (load("res://scenes/test/ps_boot.gd") as GDScript).call("boot", self)
	current_scene = ranch
	_take()
	Cinematic.shared(self).skip()
	for f in ["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained", "first_bloomed_delivery", "color_jar"]:
		story.call("set_flag", f)
	ranch.get("_world").call("set_elapsed", DAYS[what] * 1200.0 + 330.0)
	if PLACES.has(what):
		story.call("set_var", preload("res://systems/story_calendar.gd").key(StringName({"cider": "cider_race"}.get(what, PLACES[what]))), 0)
	await _wait(3.0)
	await _begin()
	if not await _until(func() -> bool: return Cinematic.is_playing(), 30.0):
		_bad("no scene to close")
		quit()
		return
	await _wait(1.2)
	var pm: Object = ranch.get("pause_menu")
	await _tap(KEY_ESCAPE)
	if not bool(pm.call("is_open")) or not Cinematic.is_playing():
		_bad("no pause over it: menu %s scene %s" % [pm.call("is_open"), Cinematic.is_playing()])
	_say("closed in the scene: seen %s bits %d owed %s flags %s" % [_seen(), _bits(), story.get("vars").get("owed", "-"), _flags()])
	if _seen():
		_bad("told before it was seen")
	# (Resume is on top; Quit is the last row, one up from it.)
	await _tap(KEY_UP)
	await _tap(KEY_ENTER)
	await _wait(5.0)
	_bad("the Quit row did not close the game (row %s)" % pm.get("_row"))
	quit()


func _flags() -> Array:
	var all: Array = (story.get("flags") as Dictionary).keys() if story.get("flags") is Dictionary else Array(story.get("flags"))
	return all.filter(func(f: Variant) -> bool: return ["gorge_", "beach_", "cider_", "vegas_"].any(func(p: String) -> bool: return str(f).begins_with(p)))


## At the mail wall, the night it begins; from 45 m off first, where nothing may be shown.
func _to_the_wall() -> void:
	var fs: Object = ranch.call("first_sight")
	# (Her own barn is 24 m from that wall, and on the plaza somepony's game began: 20 m on past the barn.)
	var box := (ranch.get_node(^"Buildings/Mailbox") as Node3D).global_position
	var off := ((player.global_position - box) * Vector3(1, 0, 1)).normalized()
	ranch.call("_place_player", ranch.call("_ground_point", box + off * 45.0) + Vector3(0, 0.2, 0), 0.0)
	_say("she is at %s, the box at %s, a game %s" % [player.global_position, box, ranch.call("at_a_game")])
	if not await _until(func() -> bool: return int(fs.get("step")) == 1, 90.0):
		_bad("no light at the wall: kind '%s', a game %s, free %s" % [fs.call("kind"), ranch.call("at_a_game"), ranch.call("scene_free")])
	if await _until(func() -> bool: return Cinematic.is_playing(), 6.0):
		_bad("a scene from %s, %.0f m off" % [player.global_position, player.global_position.distance_to((fs.call("lead") as Node3D).global_position)])
	var d: Transform3D = (fs.get("mode") as Object).call("door")
	ranch.call("_place_player", ranch.call("_ground_point", d * Vector3(-1.0, 0, 12.0)), atan2(d.basis.z.x, d.basis.z.z))


func _begin() -> void:
	match what:
		"broke":
			TrueSave.make(ranch, {"day": 8, "at": 1050.0, "sent": ["bonbon", "lyra"], "kept": ["fluttershy", "applejack", "pinkiepie", "rarity"]})
			await _to_the_wall()
			return
		"debt":
			ranch.call("_on_debt_cleared")
			return
		"cider":
			var c: Object = _tale()
			ranch.call("_place_player", c.call("at", c.get("PRESS") + Vector2(3.0, 4.0)) + Vector3(0, 0.3, 0), 0.0)
			c.set("_root", Node3D.new())
			(c as Node).add_child(c.get("_root"))
			c.call("_lay_press")
			if not await _until(func() -> bool: return load("res://encounters/stage_actor.gd").call("at_hand", c.call("partner")), 30.0):
				_bad("she is not at hand")
			c.call("_lay_her")
			c.call("_choose", false)
			return
	var place: Object = ranch.call(PLACES[what])
	var t := _tale()
	match what:
		"meet":
			t.call("set_flag", "gorge_seen")
			place.call("show_for_probe", 0.0, 44.0)
			await _until(func() -> bool: return t.get("her") != null, 30.0)
			# Beside her, and E.
			var h := (t.get("her") as Node3D).global_position
			ranch.call("_place_player", h + Vector3(1.6, 0.3, 0.8), PI * 0.5)
			await _wait(1.0)
			_say("she offers: '%s'" % t.call("offer", player.global_position))
			await _tap(KEY_E)
		"gorge":
			for f in ["gorge_seen", "gorge_met"]:
				t.call("set_flag", f)
			place.call("show_for_probe", 0.0, 44.0)
			await _until(func() -> bool: return t.get("her") != null and t.get("_set") != null, 30.0)
			t.call("_win")
		"beach", "sea", "cord":
			for f in ["beach_open", "beach_met"]:
				t.call("set_flag", f)
			t.call("set_v", "beach_step", int(t.get("Step").CHOICE))
			place.call("show_for_probe")
			await _until(func() -> bool: return t.get("her") != null and bool(t.get("_laid")), 30.0)
			await _wait(1.0)
			match what:
				"beach":
					t.call("_show_her")
				"cord":
					t.call("_show_cord")
				"sea":
					ranch.call("_place_player", place.call("at", 2.0, 50.0, 0.2), PI)
					await _wait(0.5)
					t.call("_let_go")
		_:
			await _to_vegas({"vegas": ["vegas_met", "vegas_hi"], "con": ["vegas_met", "vegas_hi", "vegas_flim", "vegas_flam", "vegas_flitter", "vegas_rode"],
				"last": ["vegas_met", "vegas_hi", "vegas_flim", "vegas_flam", "vegas_flitter", "vegas_rode", "vegas_told", "vegas_out", "vegas_box", "vegas_done", "vegas_cut"]}[what])
			match what:
				"vegas":
					t.call("enter", &"arcade", 45.0, 1.0, 46.0, 0.0)
					t.call("set_flag", "vegas_flim")
					t.call("_his_half")
				"con":
					t.call("enter", &"hall", -8.0, 6.8, -8.0, 4.0)
					t.call("_con_done")
				"last":
					var c: Object = t.get("coaster")
					c.set("stars", 5)
					c.set("bags", 1)
					t.call("_last_bow")


## Over the water and off the balloon, the ride itself left out.
func _to_vegas(flags: Array) -> void:
	var t := _tale()
	var place: Object = ranch.call("las_pegasus")
	t.call("_wait_there")
	place.call("build_all")
	for f: String in flags:
		t.call("set_flag", f)
	await _until(func() -> bool: return t.get("guide") != null, 30.0)
	t.set("mode", "ride")
	t.call("_over_there")
	t.call("_arrive")


## Gladmane talks for as long as she holds E, and she nods when he asks: that part of it is hers.
func _brags() -> void:
	var b: Object = _tale().get("brag")
	if not bool(b.get("on")):
		RI.release(&"interact")
		return
	if b.get("phase") == "nod" and float(b.get("_t")) > 0.5:
		RI.release(&"interact")
		await _tap(KEY_S)
	elif b.get("phase") == "brag":
		RI.press(&"interact")
	else:
		RI.release(&"interact")


func _come_back() -> void:
	# (Else the ranch looks itself over, as it does with nobody there, and closes.)
	(load("res://world/boot_intent.gd") as GDScript).set("driven", true)
	change_scene_to_file("res://world/ranch.tscn")
	while ranch == null or ranch.get("boot_done") != true:
		await process_frame
		ranch = current_scene
	_take()
	var had := _bits()
	_say("back: seen %s bits %d owed %s flags %s" % [_seen(), had, story.get("vars").get("owed", "-"), _flags()])
	if _seen():
		_bad("the book says it was seen")
	await _wait(2.0)
	var place: Object = ranch.call(PLACES[what]) if PLACES.has(what) else null
	match what:
		"gorge":
			place.call("show_for_probe", 0.0, 44.0)
		"meet":
			await _begin()
		"broke":
			await _to_the_wall()
		"beach", "sea", "cord":
			place.call("show_for_probe")
		"cider":
			ranch.call("_place_player", place.call("at", place.get("PRESS") + Vector2(3.0, 4.0)) + Vector3(0, 0.3, 0), 0.0)
		"vegas", "con", "last":
			await _to_vegas([])
	var n := [0, false]
	var secs := 0.0
	# (To its end, not skipped; whatever else comes in between is let play.)
	while secs < 150.0 and not _seen():
		await process_frame
		secs += 1.0 / 30.0
		var on := Cinematic.is_playing()
		n[0] += int(on and not n[1])
		n[1] = on
		if what == "con" and not on:
			await _brags()
	_say("%d scenes, seen %s after %.0f s, bits %+d" % [n[0], _seen(), secs, _bits() - had])
	if not _seen() or n[0] == 0:
		_bad("it did not come again")
	# And not a second time, with you free.
	await _wait(1.0)
	await _until(func() -> bool: return not Cinematic.is_playing(), 60.0)
	var again := await _until(func() -> bool: return Cinematic.is_playing(), 8.0)
	if again and what in ["gorge", "beach", "sea", "cord", "cider", "debt", "broke"]:
		_bad("a scene comes after it")
	if _bits() != had:
		_bad("the purse moved by %+d" % (_bits() - had))
	if what in ["gorge", "beach", "sea", "cord", "cider", "debt", "broke"] and (paused or not player.is_physics_processing()):
		_bad("not free after it")
	_say("purse %d, free %s" % [_bits(), player.is_physics_processing()])
	print("QUITFILM_DONE bad=%d" % bad)
	quit()
