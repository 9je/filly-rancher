extends GutTest
## Item 76 (playtest 2026-11-10): the tail's run carriage (actors/pony/tail_carry.gd). The
## look is judged from frames (Lane B round 3, lb5/tail3); these pin the shape of the rule.

const TailCarryScript := preload("res://actors/pony/tail_carry.gd")


func test_standing_still_turns_nothing() -> void:
	for depth in 4:
		var q: Quaternion = TailCarryScript.turn_for(depth, 0.0, 0.3, Vector3.RIGHT, Vector3.UP)
		assert_almost_eq(q.get_angle(), 0.0, 0.0001, "no carry, no turn at depth %d" % depth)


func test_at_a_run_the_tail_rises_behind_her() -> void:
	# Forward +Z, side = up x forward = +X: a tail pointing back (-Z) must come UP.
	var side := Vector3.UP.cross(Vector3.BACK).normalized()
	var lifted := 0.0
	for k in 8:
		var q: Quaternion = TailCarryScript.turn_for(2, 1.0, k / 8.0, side, Vector3.UP)
		lifted += (q * Vector3.FORWARD).y
	assert_gt(lifted / 8.0, 0.1, "over a stride the tail rides higher than it hangs")


func test_the_tail_moves_through_the_stride() -> void:
	var a: Quaternion = TailCarryScript.turn_for(1, 1.0, 0.0, Vector3.RIGHT, Vector3.UP)
	var b: Quaternion = TailCarryScript.turn_for(1, 1.0, 0.5, Vector3.RIGHT, Vector3.UP)
	assert_gt(a.angle_to(b), deg_to_rad(5.0), "half a stride apart, the tail is somewhere else")


func test_the_player_body_gets_a_carriage_ahead_of_its_springs() -> void:
	assert_true(ResourceLoader.exists("res://assets/converted/ponies/applejack.glb"))
	var pony: Node3D = PonyRig.spawn("applejack")
	add_child_autofree(pony)
	var tc := TailCarryScript.attach(pony)
	assert_not_null(tc, "Applejack has tail bones")
	var sk := tc.get_parent()
	var spring := sk.get_node_or_null(^"HairSpring")
	assert_not_null(spring)
	assert_lt(tc.get_index(), spring.get_index(), "the carriage runs before the springs")
	assert_eq(TailCarryScript.attach(pony), tc, "attaching twice is a no-op")


## "It like stutters between frames": the owner sets the phase sixty times a second, the tail is drawn on every frame. The wave is read
## off the clip as it is drawn, so with the phase left where it was it goes on.
func test_the_wave_goes_with_the_clip_and_not_with_the_tick() -> void:
	var pony: Node3D = PonyVisuals.plain("res://assets/converted/ponies/applejack.glb")
	add_child_autofree(pony)
	var tc := TailCarryScript.attach(pony)
	tc.set("goes_with_clip", true)
	tc.set("carry", 1.0)
	var anim := pony.find_child("AnimationPlayer", true, false) as AnimationPlayer
	anim.play(&"gallop")
	await wait_process_frames(20)
	var was: float = tc.get("_shown")
	await wait_process_frames(1)
	for i in 5:
		await wait_process_frames(1)
		assert_ne(float(tc.get("_shown")), was, "every frame has its own")
		was = tc.get("_shown")


## A turn about flung it to her chest: however far the springs would have it, no bone goes past the leash.
func test_the_leash() -> void:
	var leash := TailCarryScript.Leash
	assert_almost_eq(float(leash.held(0.1)), 0.1, 0.0001, "a sway is the springs' own")
	var was := 0.0
	for i in 32:
		var a: float = leash.held(i * 0.1)
		assert_gte(a, was)
		assert_lte(a, deg_to_rad(30.0))
		was = a


## Pinkie's twitch (world/twitchy_tail.gd) sets it by hand, and it is drawn as it is set.
func test_a_tail_moved_by_hand_is_as_it_is_set() -> void:
	var pony: Node3D = PonyVisuals.plain("res://assets/converted/ponies/pinkiepie.glb")
	add_child_autofree(pony)
	var tc := TailCarryScript.attach(pony)
	(pony.find_child("AnimationPlayer", true, false) as AnimationPlayer).play(&"idle")
	await wait_process_frames(2)
	tc.set("carry", 3.6)
	await wait_process_frames(1)
	assert_eq(float(tc.get("_carry")), 3.6)


## And yours is yours: found by the player's own body, whoever stands her where.
func test_the_players_tail_goes_with_her_clip() -> void:
	var you: Node = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(you)
	await wait_process_frames(3)
	var tc := you.find_child("TailCarry", true, false)
	assert_not_null(tc)
	assert_true(bool(tc.get("goes_with_clip")))
