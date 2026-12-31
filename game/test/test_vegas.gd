extends GutTest
## Las Pegasus (world/las_pegasus.gd, vegas_*.gd): what can be known without looking.

const Place := preload("res://world/las_pegasus.gd")
const Tale := preload("res://world/vegas_story.gd")
const Cups := preload("res://world/vegas_cups.gd")
const Show := preload("res://world/vegas_show.gd")
const Ride := preload("res://world/vegas_coaster.gd")
const Con := preload("res://world/vegas_con.gd")
const Contest := preload("res://world/vegas_contest.gd")
const Track := preload("res://world/vegas_track.gd")
const Finds := preload("res://world/vegas_finds.gd")
const Folk := preload("res://world/gala_folk.gd")
const Crowd := preload("res://world/gala_crowd.gd")
const GameProps := preload("res://world/game_props.gd")


func test_which_days_the_balloon_is_there() -> void:
	assert_false(Tale.today(-1, 0, false, -9, 2), "not before it is told")
	assert_true(Tale.today(6, 0, false, -9, 2))
	assert_false(Tale.today(6, 3, false, -9, 2), "not at night")
	assert_false(Tale.today(6, 1, false, 6, 2), "not twice in a day")
	assert_false(Tale.today(8, 0, true, 6, 2), "three days on")
	assert_true(Tale.today(9, 0, true, 6, 2))
	assert_false(Tale.today(20, 0, true, 6, 0), "nothing left to see")


func test_the_pea_can_be_followed() -> void:
	for r in Cups.ROUNDS.size():
		for seed_ in 40:
			var steps := Cups.plan(Cups.ROUNDS[r], seed_ % 3, seed_)
			assert_between(Cups.ends(steps, seed_ % 3), 0, 3)
			for k in range(1, steps.size()):
				if steps[k][0] == "swap":
					assert_ne(steps[k], steps[k - 1], "never the same two at once again")


func test_every_bar_can_be_reached() -> void:
	for i in Show.BARS.size() - 1:
		var open := 0.0
		var t := 0.0
		while t < Show.BEAT:
			if Show.reach(i, t) > 0.12:
				open += 0.01
			t += 0.01
		assert_gt(open, 0.25, "from bar %d: %.2f s of every swing" % [i, open])


func test_the_ride_goes_round_and_nothing_on_it_is_too_close() -> void:
	var main := Track.new(Place.rows(), true)
	assert_gt(main.length, 500.0)
	var last := -99.0
	for r: Array in Ride.LINE:
		var d := main.nearest(r[0]) + float(r[1])
		assert_gt(d, last, "%s comes after the one before" % [r])
		last = d
	var end := 0.0
	for leg: Dictionary in Ride.legs_first(main):
		var t: Track = leg.track
		end = leg.get("to", t.length)
		assert_gt(end, float(leg.get("from", 0.0)) + 5.0, leg.id)
		assert_true(leg.room in Place.ROOMS, leg.id)
		var s: float = leg.get("from", 0.0)
		while s < end - 0.5:
			assert_lt(t.at(s).origin.distance_to(t.at(s + 0.5).origin), 0.8, "%s holds together at %.1f" % [leg.id, s])
			assert_true(t.at(s).basis.is_finite(), leg.id)
			s += 0.5
	# Where the switch throws you, the two of them meet.
	var from := main.at(main.nearest(Vector3(-86.6, 30.5, 17))).origin
	assert_lt(from.distance_to(Ride.spur().at(0.0).origin), 1.0)


func test_what_you_are_told_to_press() -> void:
	assert_eq(Ride.key_for({"what": "sign", "side": 0, "up": -1}), &"move_back")
	assert_eq(Ride.key_for({"what": "balloon", "side": 1, "up": 0}), &"move_left", "away from it")
	assert_eq(Ride.key_for({"what": "star", "side": 1, "up": 0}), &"move_right")
	assert_eq(Ride.key_for({"what": "star", "side": 0, "up": 1}), &"move_forward")


## The last night: what he throws comes one at a time, with time to lean; and he meets every sign you duck, before he goes left.
func test_the_last_night_can_be_played() -> void:
	var last := 0.0
	for r: Array in Ride.LAST:
		assert_gt(float(r[0]) - last, 17.0, "%s has room" % [r])
		last = r[0]
	assert_lt(last + 8.0, Ride.LEFT_AT)
	assert_eq(Ride.LAST.filter(func(r: Array) -> bool: return r[1] == "sign").size(), 3, "three for his hair")
	assert_eq(Ride.key_for({"what": "shoe", "side": 1, "up": 0}), &"move_left", "away from it")
	assert_eq(Ride.key_for({"what": "bag", "side": 1, "up": 0}), &"move_right", "it is money")
	var main := Track.new(Place.rows(), true)
	assert_lt(main.at(Ride.LEFT_AT).origin.distance_to(Ride.spur().at(0.0).origin), 1.0)
	for r: Array in Tale.BACKWARDS:
		assert_lt(String(r[3]).length(), 45)


func test_the_hop_is_in_the_act_from_the_second_on() -> void:
	for round_ in 3:
		var f := Contest.with_the_hop(Contest.figure(Contest.LONG[round_], 5), round_)
		assert_eq(f.count("hop"), int(round_ > 0))
		assert_ne(f[0], "hop")
		for id in f:
			assert_true(Contest.KEYS.has(id) and Contest.PITCH.has(id))


func test_the_figures_of_the_contest() -> void:
	for n: int in Contest.LONG:
		for seed_ in 20:
			var f := Contest.figure(n, seed_)
			assert_eq(f.size(), n)
			for k in range(1, n):
				assert_ne(f[k], f[k - 1])


func test_all_the_places_have_their_models() -> void:
	for d: StringName in Place.DOORS:
		assert_true(d in Place.ROOMS)
		for r: Array in Place.DOORS[d]:
			assert_true(r[0] in Place.ROOMS)
	assert_eq(Con.ROUNDS.size(), 3)
	for id: String in ["vg_car", "vg_loose", "vg_icon_show", "vg_box", "vg_mic", "vg_half", "vg_breaker", "vg_shelf", "vg_picture", "vg_switch", "vg_pdog"]:
		assert_true(ResourceLoader.exists("res://assets/models/vegas/%s.glb" % id), id)
	for id: String in ["lounge.ogg", "galop.ogg", "wild.ogg", "burner.wav", "ding.wav", "hum.wav", "chain.wav", "buzz.wav", "zap.wav", "rush.wav", "flash.wav", "psst.wav", "dark.wav"]:
		assert_true(ResourceLoader.exists("res://assets/audio/scenes/vegas/" + id), id)


func test_what_the_claw_says_on_its_glass_is_so() -> void:
	var wins := 0
	for roll in 1000:
		wins += int(Finds.claw_wins(roll))
	assert_eq(wins, 200, "one in five")
	var said := "%d bits, 1 in %d wins %d" % [Finds.CLAW_COST, Finds.CLAW_ODDS, Finds.CLAW_PAYS]
	assert_true(Finds.ALL.any(func(r: Array) -> bool: return String(r[4]).ends_with(said)), said)


func test_the_tourists_have_everything_they_wear() -> void:
	assert_eq(Folk.TOURISTS.size(), Crowd.MANY)
	for i in Folk.TOURISTS.size():
		var on: Dictionary = Folk.TOURISTS[i][1]
		for id: StringName in on:
			assert_true(Folk.WEAR.has(id), id)
			assert_true(ResourceLoader.exists("res://assets/models/games/%s.glb" % id), id)
		# Two of them get a pompadour (vegas_contest.gd): nothing under it.
		if i in [2, 7]:
			assert_false(on.has(&"vg_cap") or on.has(&"vg_visor") or on.has(&"vg_bellhat"), "guest %d is bareheaded" % i)


## Moved by the con and by the brag, his hair comes back to how it sits: written over, it lay on his face in the office.
func test_his_hair_goes_back_on_his_head() -> void:
	var h := Node3D.new()
	add_child_autofree(h)
	var him := Folk.make("gladmane", h)
	var c := him.find_child("Wear_vg_pomp", true, false).get_child(0) as Node3D
	var was := c.basis
	Folk.hair_at(him, Vector3(-0.5, 0.4, 0.2), 1.6)
	assert_false(c.basis.is_equal_approx(was), "it moves")
	Folk.hair_at(him)
	assert_true(c.basis.is_equal_approx(was), "and comes back")


## A shirt was black wherever its pony was far enough off to lose its lines: what she wears there had not got its color.
func test_a_shirt_keeps_its_color_far_off() -> void:
	var near := Folk.cloth()
	var far := near.get_meta(ToonStyler.BARE_META) as ShaderMaterial
	var was: Texture2D = far.get_shader_parameter(&"albedo_texture")
	Folk._uv(Color(0.123, 0.456, 0.789))
	Folk._paint()
	assert_ne(far.get_shader_parameter(&"albedo_texture"), was, "a new color is painted on")
	assert_eq(far.get_shader_parameter(&"albedo_texture"), near.get_shader_parameter(&"albedo_texture"), "and it is the same picture")


func test_a_tinted_thing_keeps_its_color_far_off() -> void:
	var shading := ToonStyler.shading_enabled
	ToonStyler.shading_enabled = true
	var n := GameProps.make(&"vg_shirt")
	add_child_autofree(n)
	GameProps.dress(n)
	GameProps.tint(n, Color("f08a3c"))
	ToonStyler.shading_enabled = shading
	var seen := 0
	for m: ShaderMaterial in n.get_meta(&"tints", []):
		if m.has_meta(ToonStyler.BARE_META):
			seen += 1
			assert_eq((m.get_meta(ToonStyler.BARE_META) as ShaderMaterial).get_shader_parameter(&"albedo"), m.get_shader_parameter(&"albedo"))
	assert_gt(seen, 0, "it has a far-off twin")


## Before any of it was built, E ended in an error here and nothing after it in ranch.gd's line was asked: the balloon, the
## pump, the heist (2026-12-27).
func test_e_goes_on_to_the_next_story_before_the_place_is_built() -> void:
	var story: Node3D = (load("res://world/vegas_story.gd") as GDScript).new()
	var place := Node3D.new()
	var you := CharacterBody3D.new()
	add_child_autofree(place)
	add_child_autofree(you)
	add_child_autofree(story)
	story.call("setup", place, place, you)
	assert_eq(story.call("use"), false)
