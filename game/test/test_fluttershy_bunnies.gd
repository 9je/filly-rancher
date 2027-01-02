extends GutTest
## Owner, 2026-12-24: "Getting the flutterhsy bunnies were hard", and then "I don't want to make anything I
## said was hard too easy just needs to be clearer and less jank". Slow to see what a bunny is doing, you
## still win in fair time; charge at them and you do not (char_games/fluttershy.gd).
const GameScript := preload("res://char_games/fluttershy.gd")
const DT := 1.0 / 30.0


## Her, without her body: she slides to where the game sends her.
class Her extends Node3D:
	var to := Vector3.INF
	var speed := 3.0
	var velocity := Vector3.ZERO
	func dash_to(at: Vector3, v: float) -> void:
		to = at
		speed = v
	func is_dashing() -> bool:
		return to != Vector3.INF
	func face(_d: Vector3) -> void:
		pass
	func slide(dt: float) -> void:
		if to == Vector3.INF:
			return
		global_position = global_position.move_toward(Vector3(to.x, 0, to.z), speed * dt)
		if global_position.distance_to(Vector3(to.x, 0, to.z)) < 0.1:
			to = Vector3.INF


## Plays it with `late` seconds between what is so and what the player does about it, at `run` m/s.
## `heed` false: never stops for anything. Returns {"won", "secs" (of play), "misses", "bolts"}.
func _play(late: float, run := 5.2, heed := true, tier := 0, limit := 120.0) -> Dictionary:
	var g: Node3D = GameScript.new()
	var her := Her.new()
	var you := CharacterBody3D.new()
	for n: Node3D in [her, you, g]:
		add_child_autofree(n)
		n.set_process(false)
		n.set_physics_process(false)
	her.global_position = Vector3(0, 0, -4)
	you.global_position = Vector3(0, 0, 8)
	g.pony = her
	g.player = you
	g.tier = tier
	g.begin()
	var seen: Array = []
	var secs := 0.0
	var had := 0
	var home := 0.0
	# For each fright: how long its yellow or red mark had been up over it by then.
	var lit := {}
	var warned := 9.0
	var frights := 0
	while secs < limit and not g.won:
		secs += DT
		var b: Dictionary = g.bot(true)
		if not heed and g.phase == &"play" and not b.has("to") and b.has("look"):
			b = {"to": (b.look as Vector3)}
		if heed and b.get("act", false) and g.can_act():
			g.act()
		seen.append(b.get("to", Vector3.INF))
		var to: Vector3 = seen.pop_front() if seen.size() > int(late / DT) else Vector3.INF
		if g.waiting():
			to = her.global_position
		var d := (to - you.global_position) * Vector3(1, 0, 1) if to != Vector3.INF else Vector3.ZERO
		you.velocity = d.normalized() * run if d.length() > 0.25 else Vector3.ZERO
		you.global_position += you.velocity * DT
		her.slide(DT)
		g._process_game(DT, Vector2(her.global_position.x - you.global_position.x, her.global_position.z - you.global_position.z).length())
		if g.misses > frights:
			frights = g.misses
			for i: int in lit:
				if g.bunnies[i].st == &"bolt" and g.bunnies[i].t < DT * 1.5:
					warned = minf(warned, lit[i])
		for i in range(1, g.bunnies.size()):
			lit[i] = float(lit.get(i, 0.0)) + DT if (g.bunnies[i].sign as Node3D).visible else 0.0
		assert_true(g.got >= had, "one you have is never lost")
		had = g.got
		if home == 0.0 and g._mode == &"beast":
			home = secs
	# (home: when the last bunny was in. What comes after that is the same length for everyone.)
	var out := {"won": g.won, "secs": secs, "misses": g.misses, "home": home if home > 0.0 else secs, "warned": warned}
	gut.p("late %.1f run %.1f heed %s tier %d: %s" % [late, run, heed, tier, str(out)])
	# (Away with it: the next one's ground is looked over for what stands on it, and this one's rocks sent it 8 m off.)
	for n: Node3D in [g, her, you]:
		n.free()
	return out


func test_a_careful_player_wins_without_a_miss() -> void:
	for tier in 3:
		var r := _play(0.25, 5.2, true, tier)
		assert_true(r.won)
		assert_eq(r.misses, 0)


func test_half_a_second_late_still_wins_in_time() -> void:
	for tier in 3:
		var r := _play(0.5, 5.2, true, tier)
		assert_true(r.won)
		assert_lt(r.home, 70.0)
		assert_lt(r.misses, 8)


func test_a_whole_second_late_wins_too() -> void:
	var r := _play(1.0)
	assert_true(r.won)
	assert_lt(r.home, 90.0)


func test_a_slow_walk_frightens_nobody() -> void:
	var r := _play(0.0, 2.6, false)
	assert_true(r.won)
	assert_eq(r.misses, 0)


func test_running_at_them_is_a_bad_plan() -> void:
	# (Over all her turns of events: since Angel is one of the three there are two wild ones a round, and how often one
	# of those bolts in one round is luck. 2026-12-25: 76 frights in six rounds against none, 185 s against 156.)
	var frights := 0
	var rash := 0.0
	var careful := 0.0
	for turn in 6:
		GameScript.ask_seed = turn
		var r := _play(0.0, 5.2, false, 0, 90.0)
		assert_gt(r.misses, 2, "they see you coming")
		# (A frightened one sat down with a green ring under it, and was off again 0.1 to 0.35 s later: four frights in five
		# seconds, for somebody who stops half a second after the yellow. human_games.gd, 2027-01-02.)
		assert_gte(r.warned, 0.5, "and you have seen it coming each time")
		frights += r.misses
		rash += r.home
		careful += _play(0.25).home
	GameScript.ask_seed = -1
	# (29 in six rounds, each with its warning. They were over 130, most of them the same bunny off again and again from
	# under a green light.)
	assert_gt(frights, 20)
	assert_gt(rash, careful * 1.12, "and it is slower than doing it her way")


## Something to do while it looks at you: a soft word (E), stood still, and only the once.
func test_a_soft_word_only_from_somepony_who_stands_still() -> void:
	var g: Node3D = GameScript.new()
	var her := Her.new()
	var you := CharacterBody3D.new()
	for n: Node3D in [her, you, g]:
		add_child_autofree(n)
		n.set_process(false)
		n.set_physics_process(false)
	her.global_position = Vector3(0, 0, -4)
	you.global_position = Vector3(0, 0, 8)
	g.pony = her
	g.player = you
	g.begin()
	while g.phase == &"show":
		g._process_game(DT, 5.0)
		her.slide(DT)
	var b: Dictionary = g.bunnies[1]
	you.global_position = (b.node as Node3D).global_position + Vector3(5, 0, 0)
	assert_false(g.can_act(), "it is not looking")
	g._look_up(b)
	b.t = 0.3
	assert_true(g.can_act())
	you.velocity = Vector3(5, 0, 0)
	assert_false(g.can_act(), "not on the run")
	you.velocity = Vector3.ZERO
	var was: float = b.len
	g.act()
	assert_lt(float(b.len), was, "sooner calm")
	assert_false(g.can_act(), "once")
