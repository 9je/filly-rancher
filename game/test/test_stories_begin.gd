extends GutTest
## A STORY YOU STAND IN FRONT OF BEGINS (2026-12-27): fourteen of them ask ranch.gd _free_for_the_end(), and it said no for as long
## as anypony waved, or had a game you had walked out of, within 24 m of you. What is asked now is whether YOU are at a game.


func test_only_a_game_you_are_in_holds_a_story_back() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var body := src.substr(src.find("func _free_for_the_end"))
	body = body.substr(0, body.find("\n\n\n"))
	var code := "\n".join(Array(body.split("\n")).filter(func(l: String) -> bool: return not l.strip_edges().begins_with("#")))
	assert_true(code.contains("scene_free()"))
	assert_false(code.contains("busy_near"), "a waving pony holds back every story")
	assert_false(code.contains("begun_near"), "a game you left holds back every story")


func test_no_game_starts_itself_on_a_storys_ground() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	assert_true(src.contains("hunt.encounters.room_fn = room_for_a_game"))


## Every one that begins as you walk up has its ground kept: by `here()` in WAITS_AT, or by its lead (the night of the bear had neither,
## and Redheart's game began on Trixie's stage in its place, 2026-12-30).
func test_every_story_that_begins_by_itself_keeps_its_ground() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var ground := src.substr(src.find("func _story_ground"))
	ground = ground.substr(0, ground.find("\n\n\n"))
	for n in ["_ursa", "_show", "_sour", "_dead", "_twitchy", "_sick_barn", "_open_house", "_last_one", "_first_sight"]:
		assert_true(ground.contains(n + ",") or ground.contains(n + "]"), n)
	var waits := src.substr(src.find("const WAITS_AT"))
	waits = waits.substr(0, waits.find("]\n"))
	for s: Dictionary in (load("res://systems/story_calendar.gd") as Script).get("ORDER"):
		if s.has("place") or s.id in [&"strays", &"want_it", &"ursa_night"]:
			continue
		assert_true(waits.contains('&"%s"' % s.id), "%s keeps no ground" % s.id)


## Stood on the spot of one of them there is no pause to wait out, whatever the card names: with "Hammering, in your barn" on it
## Octavia's stage, the see-saw and the Pinkies did nothing for up to 20 s (starts_probe.gd, 2026-12-30).
func test_on_its_spot_a_story_waits_for_no_pause() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var came := src.substr(src.find("func _came_for_it"))
	came = came.substr(0, came.find("\n\n\n"))
	assert_true(came.contains("on_a_storys_ground(STORY_HERE)"))
	assert_true(came.contains("_kept_at"), "nor one of a pony you keep")
	var free := src.substr(src.find("func scene_free"))
	assert_true(free.substr(0, free.find("\n\n\n")).contains("_came_for_it()"))


func test_the_mouth_of_the_wood_is_come_for() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var kept := src.substr(src.find("func _kept_ground"))
	assert_true(kept.substr(0, kept.find("\n\n\n")).contains("DeepEverfreeScript.MOUTH"))


## What happens wherever you are waits out the pause there too: Tumble's paper began 0.03 s after a scene had ended (2026-12-31).
class OnItsSpot extends "res://world/ranch.gd":
	func _ready() -> void:
		pass
	func _process(_d: float) -> void:
		pass
	func _physics_process(_d: float) -> void:
		pass
	func in_the_balloon() -> bool:
		return false
	func _came_for_it() -> bool:
		return true
	func _nothing_on() -> bool:
		return true


func test_on_a_storys_spot_only_the_story_skips_the_pause() -> void:
	var r: Node3D = autofree(OnItsSpot.new())
	r.set("_room", 12.0)
	assert_true(r.call("scene_free"), "the story you came for")
	assert_false(r.call("by_itself"), "but nothing that only happens to be about")
	# (Pinkie by the swarm, 2.5 s after the Mayor had measured the paw print: a breath first, the watch 2026-12-31.)
	r.set("_room", r.AFTER_A_SCENE - 2.5)
	assert_false(r.call("scene_free"), "not on the heels of another")
	r.set("_room", 0.0)
	assert_true(r.call("by_itself"))
	for f: String in ["tumble_paper", "led_out", "runaway"]:
		assert_true(FileAccess.get_file_as_string("res://world/%s.gd" % f).contains('"by_itself"'), f)


## Just loaded is just woken: a pony you stood by had her game on you in that very frame (played: scenes/test/room_probe.gd, 0.0 s then,
## 14.0 now).
func test_a_loaded_game_begins_with_the_quiet_of_a_morning() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var at := src.find("_pay_owed()\n\t\t")
	assert_between(src.find("_room = AFTER_WAKING", at), at, src.find("boot_done = true", at))


## Loaded into the night, the ponies know it is night: Twilight had no game till morning, and a new day after a night's save none at all
## of what belongs to the day (playtest 2026-12-26 Q11, played 2027-01-02).
func test_a_loaded_night_is_night_for_the_ponies() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var at := src.find("func _rebuild_world_state()")
	assert_between(src.find("PonyTraitsScript.night = _world.phase()", at), at, src.find("\nfunc ", at + 10))


## The empty yard, 3 s after Caramel's game (human_days.gd day 3, 2027-01-02): what begins on its own keeps the pause.
func test_the_empty_yard_keeps_the_pause() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var at := src.find("func _yard_empty_beat()")
	assert_between(src.find("not by_itself()", at), at, src.find(".play([", at))
