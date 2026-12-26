extends GutTest
## The ponies' games as somebody meets them who is late, turns the wrong way and has to look round first
## (scenes/test/human_games.gd, 2026-12-24). What it found, one test each.
const GameScript := preload("res://char_games/char_game.gd")
const DerpyScript := preload("res://char_games/derpyhooves.gd")
const Ground := preload("res://world/open_ground.gd")
const DT := 1.0 / 60.0


## Derpy without the sky: only what falls, where and when.
class Post extends DerpyScript:
	func _throw(land: Vector3, which: int, secs: float, _from := Vector3.INF) -> void:
		drops.append({"land": land, "which": which, "fall": secs, "t": 0.0})


func _game() -> GameScript:
	var g: GameScript = autofree(GameScript.new())
	var you := CharacterBody3D.new()
	add_child_autofree(you)
	g.player = you
	return g


## Touched for good, and off the grass `hop` seconds after: does it have you?
func _caught(hop: float) -> bool:
	var g := _game()
	for i in 30:
		if hop >= 0.0 and i * DT >= hop:
			(g.player as CharacterBody3D).velocity.y = 5.0
		if g.caught_by(true, DT):
			return true
	return false


func test_a_hop_a_hair_late_is_still_a_hop() -> void:
	assert_true(_caught(-1.0), "no hop at all")
	assert_false(_caught(0.0), "in time")
	assert_false(_caught(0.08), "a hair late")
	assert_true(_caught(0.3), "late")


func test_it_does_not_have_you_before_it_touches_you() -> void:
	var g := _game()
	for i in 60:
		assert_false(g.caught_by(false, DT))


func test_a_barrel_never_lands_with_a_letter() -> void:
	var g: Post = autofree(Post.new())
	g._throw(Vector3(1, 0, 0), 0, 2.0)
	g._drop_heavy(Vector3(1.4, 0, 0), 1.8)
	assert_almost_eq(float(g.drops[1].fall), 2.9, 0.001, "on top of it: after you have it")
	g._drop_heavy(Vector3(9, 0, 0), 1.8)
	assert_almost_eq(float(g.drops[2].fall), 1.8, 0.001, "well off it: as it was")


## Ten of the open places had bushes and a water tower in them.
func test_the_open_places_do_not_crowd_each_other() -> void:
	for a: Vector2 in Ground.FIELDS:
		for b: Vector2 in Ground.FIELDS:
			assert_true(a == b or a.distance_to(b) > 6.0, "%s and %s" % [a, b])


func test_what_happens_while_you_are_away_is_not_your_doing() -> void:
	var g := _game()
	var her := Node3D.new()
	add_child_autofree(her)
	g.pony = her
	g.phase = &"play"
	g._arena_c = Vector3.ZERO
	g._look_r = 6.0
	g.player.global_position = Vector3(5, 0, 0)
	assert_false(g.wandered_off(), "in it")
	g.player.global_position = Vector3(20, 0, 0)
	assert_true(g.wandered_off(), "far off")
	her.global_position = Vector3(18, 0, 0)
	assert_false(g.wandered_off(), "beside her, wherever that is")
	g.fail()
	assert_eq(g.misses, 1)
	her.global_position = Vector3.ZERO
	g.fail()
	assert_eq(g.misses, 1, "not told off for it")


## A step late for a letter is not a letter lost; three steps are.
func test_a_letter_hangs_over_the_grass_a_moment() -> void:
	for late: float in [0.15, 0.6]:
		var g: Node3D = autofree(DerpyScript.new())
		var you := CharacterBody3D.new()
		add_child_autofree(you)
		add_child_autofree(g)
		g.player = you
		g.pony = you
		g.phase = &"play"
		g.need = 99
		g._throw(Vector3(6, 0, 0), 0, 1.0)
		for i in 120:
			if i * DT > 1.0 + late:
				you.global_position = Vector3(6, 0, 0)
			g._fall(DT, you)
		assert_eq(g.mine.size(), 1 if late < 0.3 else 0, "%s s late" % late)
		assert_eq(g.misses, 0 if late < 0.3 else 1)


## Twilight's sky with an aim that is set by hand.
class Stars extends "res://char_games/twilight.gd":
	var eyes_on := false
	func _aimed(_p: Vector3, _deg: float) -> bool:
		return eyes_on


## A shooting star followed most of the way is not begun again from nothing.
func test_a_star_half_followed_is_half_followed() -> void:
	var g := Stars.new()
	add_child_autofree(g)
	var you := CharacterBody3D.new()
	add_child_autofree(you)
	g.player = you
	g.pony = you
	g.phase = &"play"
	g.comet = Sprite3D.new()
	g.add_child(g.comet)
	for i in 7:
		var s := Sprite3D.new()
		g.add_child(s)
		g.stars.append(s)
	g.next = g.COMET
	g.eyes_on = true
	var passes := 0
	while g.misses == 0 and passes < 2000:
		passes += 1
		g.eyes_on = g.followed < g.FOLLOW - 0.2
		g._shooting(DT)
	assert_eq(g.misses, 1, "not long enough on it")
	assert_almost_eq(g.followed, (g.FOLLOW - 0.2) * 0.5, 0.03)
	assert_gt(g._cross, g.CROSS, "and slower")
	assert_lt(g.followed, g.FOLLOW, "still something to do")
