extends GutTest
## The trust catch's rule (game/systems/trust_rules.gd): what fills a pony's trust per
## temperament, what spooks her, the race, and the follow cap. Pure functions, no scene.

const R := preload("res://systems/trust_rules.gd")
const StorageScript := preload("res://systems/storage.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const PonyDataScript := preload("res://systems/pony_data.gd")


## Run `seconds` of ticks at 60 Hz with a fixed context; returns the last step's result.
func _run(temper: int, ctx: Dictionary, seconds: float, rarity := 0, trust := 0.0) -> Dictionary:
	var out := {"trust": trust, "alarm": 0.0, "spooked": false}
	var dt := 1.0 / 60.0
	var t := 0.0
	while t < seconds:
		out = R.step(temper, rarity, float(out["trust"]), float(out["alarm"]), ctx, dt)
		if bool(out["spooked"]):
			return out
		t += dt
	return out


func _seconds_to_fill(temper: int, ctx: Dictionary, rarity := 0) -> float:
	var out := {"trust": 0.0, "alarm": 0.0, "spooked": false}
	var dt := 1.0 / 60.0
	var t := 0.0
	while t < 300.0:
		out = R.step(temper, rarity, float(out["trust"]), float(out["alarm"]), ctx, dt)
		if bool(out["spooked"]):
			return INF
		if float(out["trust"]) >= 1.0:
			return t
		t += dt
	return INF


# --- temperament ------------------------------------------------------------------------

func test_temper_from_quirk_then_personality() -> void:
	assert_eq(R.temper_for(&"skittish", PonyDataScript.Personality.BOLD), R.Temper.SKITTISH)
	assert_eq(R.temper_for(&"showoff", PonyDataScript.Personality.SHY), R.Temper.SHOWOFF)
	assert_eq(R.temper_for(&"sleepy", PonyDataScript.Personality.BOLD), R.Temper.SLEEPY)
	assert_eq(R.temper_for(&"night_owl", PonyDataScript.Personality.BOLD), R.Temper.SLEEPY)
	assert_eq(R.temper_for(&"social", PonyDataScript.Personality.BOLD), R.Temper.SOCIAL)
	assert_eq(R.temper_for(&"glutton", PonyDataScript.Personality.SHY), R.Temper.SHY)
	assert_eq(R.temper_for(&"", PonyDataScript.Personality.CURIOUS), R.Temper.DEFAULT)


# --- spooking ---------------------------------------------------------------------------

func test_sprint_near_her_spooks() -> void:
	var out := _run(R.Temper.DEFAULT, {"dist": 6.0, "speed": 7.8}, 2.0, 0, 0.7)
	assert_true(out["spooked"], "sprinting 6 m off spooks her")
	assert_eq(float(out["trust"]), 0.0, "and her trust is gone")


func test_sprint_spook_takes_a_beat_not_a_frame() -> void:
	var out := _run(R.Temper.DEFAULT, {"dist": 6.0, "speed": 7.8}, R.ALARM_SPOOK * 0.5)
	assert_false(out["spooked"], "a moment of sprinting is a warning (alarm), not a bolt")
	assert_gt(float(out["alarm"]), 0.0)


func test_sprint_far_off_does_not_spook() -> void:
	var out := _run(R.Temper.DEFAULT, {"dist": 10.0, "speed": 7.8}, 3.0)
	assert_false(out["spooked"], "past SPOOK_RADIUS a sprint is fine")


func test_running_straight_at_her_spooks_but_past_her_does_not() -> void:
	assert_true(_run(R.Temper.DEFAULT, {"dist": 7.0, "speed": 5.2, "toward": 0.95}, 2.0)["spooked"])
	assert_false(_run(R.Temper.DEFAULT, {"dist": 7.0, "speed": 5.2, "toward": 0.1}, 2.0)["spooked"],
		"running across her at the plain run is not running at her")


func test_bhop_near_her_spooks() -> void:
	# Two hops in a row (a bunny-hop chain), airborne between them.
	var ctx := {"dist": 6.0, "speed": 5.0, "airborne": true, "hopped": true}
	var out := R.step(R.Temper.DEFAULT, 0, 0.5, 0.0, ctx, 1.0 / 60.0)
	ctx["hopped"] = false
	var dt := 1.0 / 60.0
	for i in 30:
		out = R.step(R.Temper.DEFAULT, 0, float(out["trust"]), float(out["alarm"]), ctx, dt)
		if out["spooked"]:
			break
	assert_true(out["spooked"], "hopping about near her spooks her")


func test_a_showoff_race_is_never_loud() -> void:
	var out := _run(R.Temper.SHOWOFF, {"dist": 3.0, "speed": 9.0, "airborne": true, "racing": true}, 3.0)
	assert_false(out["spooked"], "she WANTS you to run in her race")


func test_sneaking_up_is_quiet() -> void:
	var out := _run(R.Temper.SHY, {"dist": 6.0, "speed": 1.32, "toward": 1.0, "sneaking": true}, 5.0)
	assert_false(out["spooked"])


# --- fill per temperament ---------------------------------------------------------------

func test_default_fills_calm_and_near_in_seconds() -> void:
	var t := _seconds_to_fill(R.Temper.DEFAULT, {"dist": 3.0, "speed": 0.0})
	assert_between(t, 6.0, 14.0, "a calm visit wins a plain pony over in seconds (%.1f s)" % t)


func test_default_does_not_fill_from_far() -> void:
	assert_eq(_seconds_to_fill(R.Temper.DEFAULT, {"dist": 8.0, "speed": 0.0}), INF)


func test_shy_wants_still_or_sneaking_and_close_and_facing() -> void:
	var good := {"dist": 3.0, "speed": 1.0, "sneaking": true, "facing": 0.9}
	var t := _seconds_to_fill(R.Temper.SHY, good)
	assert_between(t, 8.0, 20.0, "sneaking close, facing her (%.1f s)" % t)
	assert_eq(_seconds_to_fill(R.Temper.SHY, {"dist": 3.0, "speed": 0.0, "facing": -0.9}), INF,
		"back turned: nothing")
	assert_eq(_seconds_to_fill(R.Temper.SHY, {"dist": 3.0, "speed": 2.5, "facing": 1.0}), INF,
		"walking about upright: nothing")
	assert_eq(_seconds_to_fill(R.Temper.SHY, {"dist": 6.0, "speed": 0.0, "facing": 1.0}), INF,
		"too far off: nothing")
	assert_lt(_seconds_to_fill(R.Temper.SHY, {"dist": 3.0, "speed": 0.0, "facing": 1.0}), INF,
		"standing still counts as low")


func test_skittish_wants_her_food_and_you_stood_back() -> void:
	var t := _seconds_to_fill(R.Temper.SKITTISH, {"dist": 5.0, "speed": 0.0, "eating_fav": true})
	assert_between(t, 6.0, 14.0, "eating her favourite with you back (%.1f s)" % t)
	assert_eq(_seconds_to_fill(R.Temper.SKITTISH, {"dist": 5.0, "speed": 0.0}), INF,
		"no food, no trust")
	assert_eq(_seconds_to_fill(R.Temper.SKITTISH, {"dist": 1.5, "speed": 0.0, "eating_fav": true}), INF,
		"crowding her while she eats: no trust")


func test_sleepy_only_after_dark() -> void:
	var ctx := {"dist": 3.0, "speed": 0.0, "sneaking": true}
	assert_eq(_seconds_to_fill(R.Temper.SLEEPY, ctx), INF, "by day she will not be won")
	ctx["dark"] = true
	assert_lt(_seconds_to_fill(R.Temper.SLEEPY, ctx), 20.0, "at dusk or night, quietly, she will")
	ctx["speed"] = 2.5
	ctx["sneaking"] = false
	assert_eq(_seconds_to_fill(R.Temper.SLEEPY, ctx), INF, "a noisy approach does not")


func test_social_fills_faster_with_a_friend_following() -> void:
	var alone := _seconds_to_fill(R.Temper.SOCIAL, {"dist": 3.0, "speed": 0.0, "followers": 0})
	var friend := _seconds_to_fill(R.Temper.SOCIAL, {"dist": 3.0, "speed": 0.0, "followers": 1})
	assert_lt(friend * 2.0, alone, "a friend in the line more than halves it (%.1f vs %.1f)" % [friend, alone])


func test_showoff_fills_only_by_racing() -> void:
	assert_eq(_seconds_to_fill(R.Temper.SHOWOFF, {"dist": 3.0, "speed": 0.0}), INF)
	var trust := R.after_race(0.0, true, 0)
	trust = R.after_race(trust, true, 0)
	assert_eq(trust, 1.0, "two races won wins a common show-off")
	assert_lt(R.after_race(0.5, false, 0), 0.5, "a lost race costs a little")
	assert_true(R.race_won(3.0, 2.5), "close behind her counts")
	assert_false(R.race_won(5.0, 2.5), "far behind does not")


func test_rares_take_longer() -> void:
	var ctx := {"dist": 3.0, "speed": 0.0}
	var common := _seconds_to_fill(R.Temper.DEFAULT, ctx, 0)
	var rare := _seconds_to_fill(R.Temper.DEFAULT, ctx, PonyDataScript.Rarity.RARE)
	var legend := _seconds_to_fill(R.Temper.DEFAULT, ctx, PonyDataScript.Rarity.LEGENDARY)
	assert_lt(common, rare)
	assert_lt(rare, legend)
	assert_lt(legend, 60.0, "even a legendary is under a minute of doing it right")


func test_trust_drains_slowly_when_not_pleasing_her() -> void:
	var out := _run(R.Temper.DEFAULT, {"dist": 7.0, "speed": 0.0}, 5.0, 0, 0.6)
	assert_lt(float(out["trust"]), 0.6)
	assert_gt(float(out["trust"]), 0.3, "a step back is not a reset")


# --- the follow cap ---------------------------------------------------------------------

func test_follow_cap_two_and_four_with_the_saddlebag() -> void:
	assert_eq(R.follow_cap([]), 2)
	assert_eq(R.follow_cap(["bigger_saddlebag"]), 4)


func test_beam_follow_mode_caps_the_bag() -> void:
	var MagicBeamScript: GDScript = load("res://actors/player/magic_beam.gd")
	var beam: Node3D = MagicBeamScript.new()
	add_child_autofree(beam)
	beam.set_follow_mode(true)
	beam.apply_unlocks([])
	var bag: Storage = beam.get_storage()
	assert_eq(bag.capacity, 2)
	assert_true(beam.has_follow_room())
	bag.store(PonyInstanceScript.create(&"a"))
	bag.store(PonyInstanceScript.create(&"b"))
	assert_false(beam.has_follow_room(), "two follow: the line is full")
	assert_false(bag.store(PonyInstanceScript.create(&"c")), "a third is refused")
	beam.apply_unlocks(["bigger_saddlebag"])
	assert_eq(bag.capacity, 4, "the saddlebag raises the cap")
	assert_true(beam.has_follow_room())


func test_restore_overfill_keeps_every_pony_then_shrinks_back() -> void:
	var MagicBeamScript: GDScript = load("res://actors/player/magic_beam.gd")
	var beam: Node3D = MagicBeamScript.new()
	add_child_autofree(beam)
	beam.set_follow_mode(true)
	var bag: Storage = beam.get_storage()
	for i in 5:
		assert_true(bag.force_store(PonyInstanceScript.create(StringName("p%d" % i))))
	assert_eq(bag.count(), 5, "a save from the old bag loses nopony")
	var first: PonyInstance = bag.contents()[0]
	assert_eq(bag.take(first.uid), first, "take() finds her by uid wherever she is")
	for i in 3:
		bag.release()
	assert_eq(bag.count(), 1)
	assert_eq(bag.capacity, 2, "and the cap comes back down as they are penned")


func test_wild_ponies_are_not_beamable_with_the_flag_off() -> void:
	var MagicBeamScript: GDScript = load("res://actors/player/magic_beam.gd")
	var PonyScene: PackedScene = load("res://actors/pony/pony.tscn")
	var beam: Node3D = MagicBeamScript.new()
	add_child_autofree(beam)
	var pony: Node3D = PonyScene.instantiate()
	add_child_autofree(pony)
	var was: bool = MagicBeamScript.pony_beam_catch
	MagicBeamScript.pony_beam_catch = false
	assert_false(beam._is_grabbable(pony), "trust, not the beam, catches a wild pony")
	pony.add_to_group(&"penned")
	assert_true(beam._is_grabbable(pony), "a resident can still be lifted out of her pen")
	pony.remove_from_group(&"penned")
	MagicBeamScript.pony_beam_catch = true
	assert_true(beam._is_grabbable(pony), "the flag keeps the old catch for the old tests")
	pony.start_following(beam)
	assert_false(beam._is_grabbable(pony), "a follower is never beamable")
	MagicBeamScript.pony_beam_catch = was


## D7 (owner playtest 2026-12-20): in the friends loop (follow mode) the beam never switches on
## and never offers a target, so no reticle ring or outline promises a catch.
func test_the_beam_is_retired_in_follow_mode() -> void:
	var MagicBeamScript: GDScript = load("res://actors/player/magic_beam.gd")
	var beam: Node3D = MagicBeamScript.new()
	add_child_autofree(beam)
	beam.set_follow_mode(true)
	beam.grab()
	await wait_physics_frames(2)
	assert_false(beam.is_active(), "a beam press does nothing")
	assert_false(beam.has_target(), "and nothing is ever in its range")
