extends GutTest
## BARRELS THAT SMASH (world/barrels.gd): the same things in them whoever breaks them, small money, back on another day, nopony who was
## sent, and E only when there is nothing else.

const Barrels := preload("res://world/barrels.gd")
const Ground := preload("res://world/open_ground.gd")


class FakeStory extends RefCounted:
	var v := {}
	func get_var(k: String, d: Variant = 0) -> Variant:
		return v.get(k, d)
	func set_var(k: String, x: Variant) -> void:
		v[k] = x


class Pouch extends RefCounted:
	var has := {}
	func add(id: StringName, n: int) -> void:
		has[id] = int(has.get(id, 0)) + n


class FakeRanch extends Node3D:
	var free := true
	var menu := ""
	var sent: Array = []
	var kept: Array = []
	var paid := 0
	var pouch := Pouch.new()
	var story := FakeStory.new()
	func _nothing_on() -> bool: return free
	func blocking_menu() -> String: return menu
	func get_story() -> Object: return story
	func _gone_named_ids() -> Array: return sent
	func _not_in_the_wild() -> Array: return sent
	func _owned_named_ids() -> Array: return kept
	func _current_inventory() -> Object: return pouch
	func _pay_winnings(n: int) -> void: paid += n
	func _toast(_t: String) -> void: pass


class You extends CharacterBody3D:
	var visuals := Node3D.new()
	var carried := Vector3.INF
	var holds := false
	var _visual_yaw := 0.0
	func _init() -> void:
		add_child(visuals)
	func is_carrying() -> bool: return holds
	func carry_to(at: Vector3, _still := false) -> void:
		carried = at
		global_position = at
	func carried_facing(_yaw: float) -> void: pass
	func let_go() -> void: carried = Vector3.INF


var ranch: FakeRanch
var b: Node3D
var you: You


func before_each() -> void:
	ranch = add_child_autofree(FakeRanch.new())
	you = You.new()
	ranch.add_child(you)
	you.add_child(preload("res://assets/models/games/sm_bit.glb").instantiate())
	b = Barrels.new()
	ranch.add_child(b)
	b.call("setup", ranch, you, func(_x: float, _z: float) -> float: return 0.0)
	b.set_process(false)
	b.set_physics_process(false)
	(b.get("_todo") as Array).clear()


func test_the_same_in_it_whoever_breaks_it_and_after_a_load() -> void:
	for i in Barrels.SPOTS.size():
		assert_eq(Barrels.inside(i, 9), Barrels.inside(i, 9))
	# Nothing in how it is settled knows what you are.
	assert_eq(Barrels.new().get_method_list().filter(func(m: Dictionary) -> bool: return m.name == "inside")[0].args.size(), 3)


func test_small_money() -> void:
	var most := 0
	var all := 0
	for day in range(1, 201):
		var today := 0
		for i in Barrels.SPOTS.size():
			var w := Barrels.inside(i, day)
			var n := 0
			if w[0] == &"bits":
				n = w[1]
			elif w[0] == &"again":
				var inner := Barrels.inside(i, day, 1)
				n = inner[1] if inner[0] == &"bits" else 0
			today += n
		most = maxi(most, today)
		all += today
	var mean := all / 200.0
	gut.p("all %d of them: %.1f bits on a day, %d at the most; half that a day in the long run" % [Barrels.SPOTS.size(), mean, most])
	assert_lt(mean, 65.0)
	assert_lt(most, 100)


func test_now_and_then_somepony() -> void:
	var days := 0
	for d in 90:
		if Barrels.hides_in(d) >= 0:
			days += 1
	assert_between(days, 45, 70)


func test_a_broken_one_is_back_on_another_day() -> void:
	b.call("tick", 1, 4)
	ranch.story.set_var(Barrels.VAR, {"3": 4})
	assert_false(b.call("_is_whole", 3))
	b.call("tick", 1, 5)
	assert_false(b.call("_is_whole", 3))
	b.call("tick", 1, 6)
	assert_true(b.call("_is_whole", 3))


func test_a_sent_pony_is_never_in_one() -> void:
	assert_true(b.call("_may_hide", &"berrypunch"))
	ranch.sent = ["berrypunch"]
	assert_false(b.call("_may_hide", &"berrypunch"))
	ranch.sent = []
	ranch.kept = [&"berrypunch"]
	assert_false(b.call("_may_hide", &"berrypunch"))


func test_everypony_who_hides_is_somepony_we_have_and_says_one_short_thing() -> void:
	for id: StringName in Barrels.LINES:
		assert_true(ResourceLoader.exists("res://data/ponies/%s.tres" % id), id)
		assert_lt(String(Barrels.LINES[id]).split(" ").size(), 6)


func _by(i: int) -> void:
	b.call("tick", 1, 1)
	b.call("_stand_up", i)
	var s: Array = Barrels.SPOTS[i]
	you.global_position = Vector3(s[0] + 1.4, 0, s[1])


func test_e_is_only_taken_when_nothing_else_is_on() -> void:
	_by(3)
	# (On the floor is what the engine says after a step; the rest is ours.)
	var on_floor := you.is_on_floor()
	ranch.free = false
	assert_eq(b.call("offer", you.global_position), "")
	ranch.free = true
	ranch.menu = "market"
	assert_eq(b.call("offer", you.global_position), "")
	ranch.menu = ""
	you.holds = true
	assert_eq(b.call("offer", you.global_position), "")
	assert_false(on_floor)


func test_words_are_few() -> void:
	b.set("state", 2)
	assert_lte(String(b.call("offer", Vector3.ZERO)).replace(":", "").split(" ").size(), 3)
	b.set("state", 0)


func test_it_flies_bursts_pays_and_is_gone_for_each_of_the_ways() -> void:
	var paid := []
	for how in [&"air", &"roll"]:
		ranch.story.v = {}
		ranch.paid = 0
		ranch.pouch.has = {}
		b.set("day", 1)
		b.call("_stand_up", 3)
		await wait_physics_frames(2)
		var u: Dictionary = (b.get("_up") as Array).back()
		b.call("_send", u, Vector3(8, 3, 0), Vector3(0, 0, -8), how)
		for k in 400:
			b.call("_process", 1.0 / 60.0)
		assert_true((b.get("_loose") as Array).is_empty())
		assert_true((b.get("_bits") as Array).is_empty(), "the pieces are swept")
		assert_true(b.call("broken").has("3"))
		paid.append([ranch.paid, ranch.pouch.has])
	assert_eq(paid[0], paid[1])


func test_they_stand_where_there_is_room() -> void:
	for s: Array in Barrels.SPOTS:
		assert_true(s[3] in [&"sm_barrel", &"sm_crate"])
	for i in Barrels.SPOTS.size():
		for j in i:
			var d := Vector2(Barrels.SPOTS[i][0] - Barrels.SPOTS[j][0], Barrels.SPOTS[i][1] - Barrels.SPOTS[j][1]).length()
			assert_gt(d, 1.1, "%d and %d stand in one another" % [i, j])


## No path, door or game is ever shut by one: they stand up against a wall, so what a game finds open round it is open still; what is
## thrown about has nothing solid in it.
func test_they_stand_against_a_wall_and_nothing_loose_is_solid() -> void:
	var was := RnlLayout.active
	RnlLayout.active = true
	if Ground.ready():
		for i in Barrels.SPOTS.size():
			var s: Array = Barrels.SPOTS[i]
			assert_lt(Ground.room(s[0], s[1]), 1.6, "%d stands out in the open: %.1f" % [i, Ground.room(s[0], s[1])])
	else:
		fail_test("no map of the open ground")
	RnlLayout.active = was
	b.set("day", 1)
	b.call("_smaller", 3, &"sm_barrel", 1.0, Vector3(4, 0.6, 4))
	b.call("_burst", (b.call("_stand_one", &"sm_barrel", Vector3.ZERO, 0.0, 3, 1.0) as Dictionary).n, &"sm_barrel", 3, 1.0, Vector3(0, 0.6, 0), Vector3.RIGHT, Vector3.ZERO)
	await wait_physics_frames(3)
	for c: CollisionObject3D in b.find_children("*", "CollisionObject3D", true, false):
		assert_eq(c.collision_layer, 0, "solid, and in the way")


# --- what a reviewer found, 2026-12-31 ---------------------------------------------------------------------------------

## A dawn while you stand by her barrel: she was forgotten there, whole, till the ranch closed.
func test_whoever_hid_yesterday_is_let_go_at_dawn() -> void:
	b.call("tick", 1, 1)
	var her := Node3D.new()
	b.add_child(her)
	b.set("_hider", {"i": 3, "id": &"berrypunch", "her": her})
	b.call("tick", 0, 2)
	assert_true(her.is_queued_for_deletion(), "she is still in there")


## A dawn while one is held up, or in the air: its place is not empty, and there are not two of it to be paid for.
func test_a_dawn_while_one_is_up_does_not_make_two_of_it() -> void:
	b.set("day", 1)
	b.call("_stand_up", 3)
	b.call("_stand_up", 4)
	var held: Dictionary = (b.get("_up") as Array)[0]
	(b.get("_up") as Array).erase(held)
	b.set("_it", held)
	b.set("state", 2)
	b.call("_send", (b.get("_up") as Array)[0], Vector3(5, 3, 0), Vector3(0, 0, -8), &"air")
	b.call("tick", 0, 2)
	assert_false((b.get("_todo") as Array).has(3), "the one she holds")
	assert_false((b.get("_todo") as Array).has(4), "the one in the air")
	b.set("_it", {})
	b.set("state", 0)


## The small one out of another lies about under the same number: the place is empty all the same.
func test_a_small_one_lying_about_does_not_keep_the_place() -> void:
	b.set("day", 1)
	b.call("_smaller", 3, &"sm_barrel", 1.0, Vector3(4, 0.6, 4))
	b.call("tick", 0, 3)
	assert_true((b.get("_todo") as Array).has(3))


func _solid(at: Vector3, size: Vector3) -> void:
	var s := StaticBody3D.new()
	s.collision_layer = CollisionLayers.WORLD
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = size
	s.add_child(c)
	ranch.add_child(s)
	s.global_position = at


func _in_something(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.36
	c.height = 1.1
	q.shape = c
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.85, 0))
	q.collision_mask = CollisionLayers.WORLD
	return not b.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## She is moved for a buck or a wing beat: never into a wall. By one wall; and with walls so near that there is no good place at all.
func test_she_is_never_put_into_a_wall() -> void:
	b.set("day", 1)
	b.call("_stand_up", 3)
	var u: Dictionary = (b.get("_up") as Array)[0]
	var at: Vector3 = u.at
	var sk := Skeleton3D.new()
	you.add_child(sk)
	for walls: Array in [[[Vector3(2.15, 1, 0), Vector3(1, 2, 12)]],
			[[Vector3(2.0, 1, 0), Vector3(1, 2, 12)], [Vector3(0, 1, 1.35), Vector3(12, 2, 1)], [Vector3(0, 1, -1.35), Vector3(12, 2, 1)]]]:
		for w: Array in walls:
			_solid(at + w[0], w[1])
		await wait_physics_frames(3)
		var from := at + Vector3(1.0, 0, 0)
		assert_false(_in_something(from), "she can stand there to begin with")
		for race: StringName in [&"earth", &"pegasus"]:
			you.global_position = from
			b.set("race_of", race)
			b.call("_begin", u)
			for k in 11:
				var p := from.lerp(b.get("_stand"), k / 10.0)
				if _in_something(p):
					fail_test("%s: into the wall at %s" % [race, p - at])
					break
			pass_test("looked")
			b.call("_let_go")


func test_the_first_lift_reads_nothing() -> void:
	for k in 100:
		if b.call("_make_ready"):
			break
	for id: String in ["sm_barrel", "sm_crate"]:
		assert_true(ResourceLoader.has_cached("res://data/magic_hulls/%s.res" % id), id)


## Once the blow has landed E is anypony's again.
func test_e_is_held_only_till_the_blow_lands() -> void:
	b.set("state", 1)
	b.set("_struck", false)
	assert_true(b.get("busy"))
	b.set("_struck", true)
	assert_false(b.get("busy"))
	b.set("state", 2)
	b.set("_struck", false)
	assert_true(b.get("busy"))
	b.set("state", 0)


## Quit with the bits still in the air: they are yours already.
func test_it_is_paid_when_it_bursts() -> void:
	b.set("day", 1)
	for i in Barrels.SPOTS.size():
		var w := Barrels.inside(i, 1)
		if w[0] in Barrels.SILLY:
			continue
		ranch.paid = 0
		ranch.pouch.has = {}
		b.call("_open", i, &"sm_barrel", 1.0, Vector3(0, 0.6, 0), Vector3.ZERO, Vector3.ZERO)
		if w[0] == &"bits":
			assert_eq(ranch.paid, w[1])
		else:
			assert_eq(ranch.pouch.has, {w[0]: w[1]})
	var all := ranch.paid
	for k in 200:
		b.call("_process", 1.0 / 60.0)
	assert_eq(ranch.paid, all, "and not once more when they reach you")


## Seen in a film, 2026-12-31: out of a barrel you broke at your hooves she sat with her muzzle in yours, and she left past you, through you.
func test_who_comes_out_keeps_off_you_and_off_the_walls() -> void:
	you.global_position = Vector3(1.1, 0, 40)
	var at := Vector3(0, 0, 40)
	# A house behind it, as behind most of them.
	_solid(Vector3(-1.6, 1, 40), Vector3(1, 2, 14))
	await wait_physics_frames(3)
	var sits: Vector3 = b.call("_sits_at", at)
	assert_gte(sits.distance_to(you.global_position), 1.8, "muzzle to muzzle")
	assert_false(_in_something(sits), "in the wall")
	var away: Vector3 = b.call("_leaves_to", sits)
	assert_gt(sits.distance_to(away), 5.0, "she gets somewhere")
	for k in 41:
		var p := sits.lerp(away, k / 40.0)
		if p.distance_to(you.global_position) < 1.25 or _in_something(p):
			fail_test("through you, or a wall, at %s" % p)
			break


## And where the picture has her beside you: she sat behind you for all she had to say (coordinator's look, 2026-12-31).
func test_who_comes_out_is_seen_past_you() -> void:
	you.global_position = Vector3(0, 0, 41.1)
	var lens := Camera3D.new()
	add_child_autofree(lens)
	lens.look_at_from_position(Vector3(0, 2.2, 46), Vector3(0, 1, 41))
	b.set("eye", lens)
	await wait_physics_frames(2)
	assert_false(b.call("_clear_of_you", Vector3(0, 0, 39.2)), "straight behind you is not seen")
	var sits: Vector3 = b.call("_sits_at", Vector3(0, 0, 40))
	assert_true(b.call("_clear_of_you", sits), "behind you, at %s" % sits)
	assert_between(sits.distance_to(you.global_position), 1.8, 3.2)
	b.set("eye", null)


## Nor does the next barrel's card lie over her face while she speaks, nor E break it.
func test_no_other_barrel_while_she_has_her_say() -> void:
	_by(3)
	_solid(you.global_position + Vector3(0, -0.5, 0), Vector3(1, 1, 1))
	var ball := CollisionShape3D.new()
	ball.shape = SphereShape3D.new()
	ball.position.y = 0.55
	you.add_child(ball)
	you.collision_mask = 0xffffffff
	await wait_physics_frames(2)
	for k in 20:
		you.velocity = Vector3(0, -3, 0)
		you.move_and_slide()
		if you.is_on_floor():
			break
	assert_eq(b.call("offer", you.global_position), "smash", "nothing on: it is offered")
	var her := StageActor.new()
	b.set("_telling", her)
	assert_eq(b.call("offer", you.global_position), "")
	assert_false(b.call("use"), "nor broken without a card")
	her.free()
	assert_eq(b.call("offer", you.global_position), "smash", "she is gone: offered again")
