extends GutTest
## The personality scenes (game/actors/player/encounters.gd, docs/ENCOUNTERS.md): which quirk
## gets which scene, and which need a tree. The scenes themselves are looked at in clips
## (game/scenes/test/encounter_clip.gd), not asserted here.

const EncountersScript := preload("res://actors/player/encounters.gd")


class FakePony:
	extends Node3D
	var quirk: StringName = &""


func _pony(q: StringName) -> Node3D:
	var p := FakePony.new()
	p.quirk = q
	autofree(p)
	return p


func test_each_quirk_has_its_scene() -> void:
	var want := {&"showoff": EncountersScript.Kind.RACE, &"escapee": EncountersScript.Kind.SEEK,
		&"glutton": EncountersScript.Kind.BUCK, &"skittish": EncountersScript.Kind.CREEP,
		&"sleepy": EncountersScript.Kind.TIPTOE, &"loner": EncountersScript.Kind.FLOWER,
		&"social": EncountersScript.Kind.NONE, &"night_owl": EncountersScript.Kind.NONE,
		&"sparkler": EncountersScript.Kind.NONE}
	for q: StringName in want:
		assert_eq(EncountersScript.kind_for(_pony(q)), int(want[q]), String(q))


func test_tree_scenes_need_the_valley() -> void:
	# No world (the old map): the glutton and the sleepyhead fall back to the trust ring; the
	# others play anywhere.
	var enc: Encounters = autofree(EncountersScript.new())
	assert_false(enc.handles(_pony(&"glutton")))
	assert_false(enc.handles(_pony(&"sleepy")))
	assert_true(enc.handles(_pony(&"skittish")))
	assert_true(enc.handles(_pony(&"loner")))
	assert_true(enc.handles(_pony(&"showoff")))
	assert_false(enc.handles(_pony(&"social")))


class DashPony:
	extends Node3D
	var quirk: StringName = &"escapee"
	var dashed_to := Vector3.INF

	func dash_to(at: Vector3, _speed: float) -> void:
		dashed_to = at


func _at(where: Vector3, pinned := false) -> DashPony:
	var p := DashPony.new()
	add_child_autofree(p)
	p.global_position = where
	if pinned:
		p.set_meta(&"pinned", true)
	return p


## G2 (owner playtest 2026-12-20): two ponies in one spot ran their games on top of each
## other. One game at a time within GAME_SPACING: the second waits, and steps out of the way.
func test_no_two_games_start_on_top_of_each_other() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var a := _at(Vector3.ZERO)
	var b := _at(Vector3(3.0, 0.0, 0.0))
	var far := _at(Vector3(EncountersScript.GAME_SPACING + 4.0, 0.0, 0.0))
	enc.tick(a, 5.0, 0.1)
	assert_true(enc.active(a), "the first pony's game starts")
	enc.tick(b, 5.0, 0.1)
	assert_false(enc.active(b), "the one beside her waits her turn")
	assert_ne(b.dashed_to, Vector3.INF, "and steps out of the way")
	var off := Vector2(b.dashed_to.x - a.global_position.x, b.dashed_to.z - a.global_position.z).length()
	assert_almost_eq(off, EncountersScript.GAME_SPACING, 0.01, "to a game's spacing off")
	enc.tick(far, 5.0, 0.1)
	assert_true(enc.active(far), "a pony a game's spacing away starts hers")
	enc.call("_release", a)
	enc.tick(b, 5.0, 0.1)
	assert_true(enc.active(b), "with the first game over, the waiting pony starts hers")


func test_a_pinned_pony_waits_but_never_moves() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var a := _at(Vector3.ZERO)
	var pinned := _at(Vector3(2.0, 0.0, 0.0), true)
	enc.tick(a, 5.0, 0.1)
	enc.tick(pinned, 5.0, 0.1)
	assert_false(enc.active(pinned))
	assert_eq(pinned.dashed_to, Vector3.INF, "her spot is her scene's")


class WavingGame:
	extends Node3D
	var phase: StringName = &"show"
	var _arena_c := Vector3.INF
	var pony: Node3D
	var begun := false
	var play_t := 0.0
	var _look_r := 6.0

	var done := false
	var ring := false
	var won := false

	func _ring_ahead(on: bool) -> void:
		ring = on

	func arena_size() -> float:
		return 2.0

	func waiting() -> bool:
		return not begun


## Filmed 2026-12-22: Derpy stood silent beside you because Milky Way, 15 m off, had a game made
## whose show had not begun. The pony you stand by goes before one who is only waving.
func test_the_pony_beside_you_goes_before_one_who_only_waves() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var waving := _at(Vector3(14.0, 0.0, 0.0))
	var here := _at(Vector3(3.0, 0.0, 0.0))
	var g := WavingGame.new()
	g.pony = waving
	add_child(g)
	(enc.get("_games") as Dictionary)[waving.get_instance_id()] = g
	g.begun = true
	assert_true(enc.wait_turn(here), "a game under way is not cut off")
	assert_true(enc.under_way(waving))
	g.begun = false
	assert_false(enc.under_way(waving), "waving is not playing: a full line still stops her")
	assert_false(enc.wait_turn(here), "one who only waves is no reason to wait")
	assert_false(enc.active(waving))


## Second review, 2026-12-31: Minuette's gold ring shone for all of Carrot Top's game, in the color of that game's own marks.
func test_the_ring_goes_out_while_another_pony_plays() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var at_play := _at(Vector3(5.0, 0.0, 0.0))
	var waving := _at(Vector3(-8.0, 0.0, 0.0))
	for p: Node3D in [at_play, waving]:
		var g := WavingGame.new()
		g.pony = p
		g.begun = p == at_play
		g.ring = p == waving
		add_child_autofree(g)
		(enc.get("_games") as Dictionary)[p.get_instance_id()] = g
	enc._char_tick(waving, 8.0, 0.1)
	assert_false((enc.get("_games")[waving.get_instance_id()] as WavingGame).ring, "hers is out")


func test_a_waiting_show_does_not_begin_during_another_game() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var at_play := _at(Vector3(12.0, 0.0, 0.0))
	var waving := _at(Vector3(-8.0, 0.0, 0.0))
	for p: Node3D in [at_play, waving]:
		var g := WavingGame.new()
		g.pony = p
		g.begun = p == at_play
		add_child_autofree(g)
		(enc.get("_games") as Dictionary)[p.get_instance_id()] = g
	assert_false(enc._may_begin(waving, 8.0, 5.0), "one is being played: hers waits")
	assert_true(enc._may_begin(at_play, 12.0, 0.1), "a pony who only waves holds up nobody")
	you.position = Vector3(-14.0, 0.0, 0.0)
	assert_false(enc._may_begin(waving, 6.0, 0.5), "galloping past is not stopping")
	assert_true(enc.active(at_play))
	assert_true(enc._may_begin(waving, 6.0, 2.0), "you stopped here")
	assert_false(enc.active(at_play), "the one you left behind is over")


## Owner 2026-12-24: "things stopped really happening". A game that began as you walked by held up every scene in town.
func test_a_game_you_walked_away_from_holds_nothing_up() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var p := _at(Vector3(20.0, 0.0, 0.0))
	var g := WavingGame.new()
	g.pony = p
	g.begun = true
	add_child_autofree(g)
	(enc.get("_games") as Dictionary)[p.get_instance_id()] = g
	assert_true(enc.any_live(), "she is showing you")
	g.set_meta(&"left_t", 9.0)
	assert_false(enc.any_live(), "you never went near her: you only came by")
	g.set_meta(EncountersScript.TOOK_PART, true)
	g.set_meta(&"left_t", 2.0)
	assert_false(enc.any_live(true), "you went where the card sent you")
	g.set_meta(&"left_t", 30.0)
	assert_true(enc.any_live(), "a chase goes far: half a minute is still hers")
	g.set_meta(&"gone_t", 13.0)
	assert_false(enc.any_live(), "right away from her")
	g.set_meta(&"gone_t", 0.0)
	g.set_meta(&"left_t", 46.0)
	assert_false(enc.any_live(), "you went on with your day")


class FakeHunt:
	extends Node
	var ponies: Callable


class NamedPony:
	extends Node3D
	var data: PonyData

	func get_data() -> PonyData:
		return data


## Her game's script is read on a worker while you are still far off (lag 1A, 2026-12-22: it was
## compiled in the frame you walked up to her, 40 to 115 ms).
func test_the_games_of_standing_ponies_are_read_ahead() -> void:
	EncountersScript._scripts.clear()
	var herd: Array[Node3D] = []
	for id in ["milkyway", "berrypunch"]:
		var p := NamedPony.new()
		p.data = load("res://data/ponies/%s.tres" % id)
		herd.append(add_child_autofree(p))
	var hunt := FakeHunt.new()
	hunt.ponies = func() -> Array: return herd
	add_child_autofree(hunt)
	var enc: Encounters = EncountersScript.new()
	hunt.add_child(enc)
	for i in 600:
		enc._read_ahead(1.0)
		if EncountersScript._scripts.size() == 2:
			break
		await get_tree().process_frame
	for id: StringName in [&"milkyway", &"berrypunch"]:
		assert_true(EncountersScript._scripts.get(id) is GDScript, "%s's game is in memory" % id)


class FencedGame:
	extends WavingGame
	var fenced := true

	func walled_off(_a: Vector3, _b: Vector3) -> bool:
		return fenced


## Filmed 2026-12-22: Carrot Top's game ran inside the locked Orchard, the player outside its rails.
func test_a_show_does_not_begin_through_a_shut_fence() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var her := _at(Vector3(3.0, 0.0, 0.0))
	var g := FencedGame.new()
	g.pony = her
	add_child_autofree(g)
	(enc.get("_games") as Dictionary)[her.get_instance_id()] = g
	assert_false(enc._may_begin(her, 3.0, 5.0), "rails between you")
	g.fenced = false
	assert_true(enc._may_begin(her, 3.0, 0.1), "round the fence, she plays")


## Filmed 2026-12-22: with one game on, a second pony waving and a third nearer than her, the second
## one's game was torn down and made again every frame.
func test_a_waving_pony_is_not_put_away_for_one_who_must_wait_anyway() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var on := _at(Vector3(-8.0, 0.0, 0.0))
	var waving := _at(Vector3(12.0, 0.0, 0.0))
	var third := _at(Vector3(4.0, 0.0, 0.0))
	for p in [on, waving]:
		var g := WavingGame.new()
		g.pony = p
		g.begun = p == on
		add_child_autofree(g)
		(enc.get("_games") as Dictionary)[p.get_instance_id()] = g
	assert_true(enc.wait_turn(third))
	assert_true(enc.active(waving), "left alone")


## Filmed 2026-12-22: a ray went through the Orchard's gateway and Caramel set out his things behind it.
func test_nothing_is_set_out_behind_a_shut_gate() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var her := _at(Vector3(3.0, 0.0, 0.0))
	enc.shut_between = func(_a: Vector3, _b: Vector3) -> bool: return true
	assert_false(enc._may_begin(her, 3.0, 5.0), "asked before she has a game at all")
	enc.shut_between = func(_a: Vector3, _b: Vector3) -> bool: return false
	assert_true(enc._may_begin(her, 3.0, 0.1))


## Owner 2026-12-24: Octavia's game, then Cloudchaser's, then Lyra's, "immediately forced into the next"; and
## "if someone wants to hop from pony to pony fast they shouldnt be prevented to it".
func test_after_a_game_the_next_is_yours_to_start_and_at_once() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	enc.set_physics_process(false)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var done := _at(Vector3(4.0, 0.0, 0.0))
	var next := _at(Vector3(-6.0, 0.0, 0.0))
	var g := WavingGame.new()
	g.pony = done
	g.begun = true
	add_child_autofree(g)
	(enc.get("_games") as Dictionary)[done.get_instance_id()] = g
	enc._char_end(done)
	assert_false(enc._may_begin(next, 6.0, 0.1), "not because you happen to stand there")
	you.position = Vector3(0, 0, 3)
	assert_false(enc._may_begin(next, 6.7, 0.1), "nor for walking past")
	you.position = Vector3(-2.5, 0, 0)
	assert_false(enc._may_begin(next, 3.5, 0.1), "nor for walking up to her (owner 2026-12-26): you ask")
	enc.hail(next)
	assert_true(enc._may_begin(next, 3.5, 0.1), "E beside her, and she plays, with no wait")
	next.remove_meta(EncountersScript.FIRST_TURN)
	enc.rest_now()
	you.position = Vector3(30, 0, 0)
	assert_true(enc._may_begin(next, 6.5, 0.1), "and somewhere else it is as ever")


func test_of_two_in_range_only_the_nearer_begins() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	enc.set_physics_process(false)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var near := _at(Vector3(3.0, 0.0, 0.0))
	var far := _at(Vector3(-5.0, 0.0, 0.0))
	for p: Node3D in [near, far]:
		var g := WavingGame.new()
		g.pony = p
		add_child_autofree(g)
		(enc.get("_games") as Dictionary)[p.get_instance_id()] = g
	assert_true(enc._nearest_waiting(near, 3.0))
	assert_false(enc._nearest_waiting(far, 5.0))


## Owner 2026-12-26: "Seeing a catchable pony but not triggering something or knowing what to do is annoying happened twice
## now". Another's game that began as you walked by kept her still, and nothing said so.
func test_stand_by_a_pony_and_e_begins_hers_whatever_else_is_on() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var other := _at(Vector3(12.0, 0.0, 0.0))
	var g := WavingGame.new()
	g.pony = other
	g.begun = true
	add_child_autofree(g)
	(enc.get("_games") as Dictionary)[other.get_instance_id()] = g
	var her := NamedPony.new()
	her.data = load("res://data/ponies/berrypunch.tres")
	add_child_autofree(her)
	her.position = Vector3(2.5, 0.0, 0.0)
	assert_false(enc._may_begin(her, 2.5, 0.1), "by herself she would wait, without a word")
	for i in 60:
		enc.stands_by(her, 2.5, true, false)
		enc.stands_by(other, 12.0, true, false)
		await get_tree().physics_frame
	assert_eq(enc.offer("E"), "E Berry Punch")
	assert_eq(enc.offer("E", true), "", "a door right here goes first")
	her.add_to_group(&"penned")
	assert_eq(enc.offer("E"), "", "won this very moment: she is yours, and there is nothing to press")
	her.remove_from_group(&"penned")
	enc.offer("E")
	enc.hail(enc.hailed())
	assert_false(enc.active(other), "the other's is over")
	assert_true(her.has_meta(&"first_turn"), "and hers begins")
	assert_eq(enc.offer("E"), "", "she has heard you: nothing to press while she goes to where it begins (19 s of it, 2027-01-01)")


## Day 1, 2026-12-27: "E Aloe" with a full line, and the press began nothing.
func test_a_full_line_is_said_before_you_press() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var her := NamedPony.new()
	her.data = load("res://data/ponies/berrypunch.tres")
	add_child_autofree(her)
	her.position = Vector3(2.0, 0.0, 0.0)
	for i in 60:
		enc.stands_by(her, 2.0, false, false)
		await get_tree().physics_frame
	assert_eq(enc.offer("E"), "E Berry Punch (line full)")
	enc.stands_by(her, 2.0, true, false)
	await get_tree().physics_frame
	enc.stands_by(her, 2.0, true, false)
	assert_eq(enc.offer("E"), "E Berry Punch")


func test_nobody_is_offered_from_afar_or_in_passing() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var her := NamedPony.new()
	her.data = load("res://data/ponies/berrypunch.tres")
	add_child_autofree(her)
	enc.stands_by(her, 2.0, true, false)
	assert_eq(enc.offer("E"), "", "you have only just come")
	for i in 60:
		enc.stands_by(her, 6.0, true, false)
		await get_tree().physics_frame
	assert_eq(enc.offer("E"), "", "too far")


## Owner 2026-12-26: "Cutscenes triggered before twilights game finished". Won is not over: her bears were still in the sky.
class WonGame:
	extends WavingGame


func test_a_won_game_is_still_on_till_its_ending_is_over() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var her := _at(Vector3(5.0, 0.0, 0.0))
	var g := WonGame.new()
	g.pony = her
	g.won = true
	add_child_autofree(g)
	(enc.get("_games") as Dictionary)[her.get_instance_id()] = g
	assert_true(enc.any_live(), "her ending is still going: every scene waits")
	(enc.get("_games") as Dictionary).erase(her.get_instance_id())
	assert_false(enc.any_live(), "and then they may")


## human_days.gd day 12, 2026-12-27: E in the first seconds of Aloe's show boarded the ride up to Cloudsdale beside it.
func test_her_ground_is_hers_from_the_first_of_her_show() -> void:
	var enc: Node = add_child_autofree(EncountersScript.new())
	var you: Node3D = add_child_autofree(Node3D.new())
	enc.set("player", you)
	var g: WavingGame = add_child_autofree(WavingGame.new())
	g._arena_c = Vector3(4, 0, 0)
	(enc.get("_games") as Dictionary)[1] = g
	assert_false(enc.call("in_a_game"), "she is only waving: the ride is there to be taken")
	g.begun = true
	assert_true(enc.call("in_a_game"), "her show has begun")
	you.global_position = Vector3(40, 0, 0)
	assert_false(enc.call("in_a_game"), "you walked off")
	you.global_position = Vector3.ZERO
	g.done = true
	assert_false(enc.call("in_a_game"))


class YoursNow:
	extends Node3D
	var with_you := false

	func is_following() -> bool:
		return with_you


## human_days.gd, 2026-12-27: Scootaloo came home from Appleloosa in your line with her game still waiting, and as the nearest who
## waits she kept every other pony from beginning.
func test_who_is_yours_has_no_game_waiting() -> void:
	var enc: Node = add_child_autofree(EncountersScript.new())
	var you: Node3D = add_child_autofree(Node3D.new())
	enc.set("player", you)
	var her: YoursNow = add_child_autofree(YoursNow.new())
	her.global_position = Vector3(1, 0, 0)
	var lyra: YoursNow = add_child_autofree(YoursNow.new())
	lyra.global_position = Vector3(9, 0, 0)
	var games: Dictionary = enc.get("_games")
	for p: Node3D in [her, lyra]:
		var g := WavingGame.new()
		add_child(g)
		g.pony = p
		games[p.get_instance_id()] = g
	enc.call("sweep_gone")
	assert_eq(games.size(), 2, "both only wave")
	assert_false(enc.call("_nearest_waiting", lyra, 9.0))
	her.with_you = true
	enc.call("sweep_gone")
	assert_false(games.has(her.get_instance_id()))
	assert_true(enc.call("_nearest_waiting", lyra, 9.0), "now it is Lyra's turn")
	lyra.with_you = true
	(games[lyra.get_instance_id()] as WavingGame).begun = true
	enc.call("sweep_gone")
	assert_true(games.has(lyra.get_instance_id()), "one that has begun ends by itself")
	(games[lyra.get_instance_id()] as WavingGame).queue_free()


func test_a_stranger_is_called_by_her_own_name() -> void:
	var inst := PonyInstance.create(&"stock_shy", 7001)
	inst.stock = {"seed": 7001}
	var b := Stranger.new()
	b.inst = inst
	autofree(b)
	assert_eq(load("res://actors/player/encounters.gd").call("_called", b), PonyGenerator.make_name(7001))


class Stranger extends Node3D:
	var inst: PonyInstance
	func get_instance() -> PonyInstance: return inst
	func get_data() -> PonyData: return inst.data()


## NO GAME WHERE THERE IS NO ROOM FOR IT, and none offered (lead's call, 2026-12-31): among the houses behind the hospital, and
## across a fence that is shut.
class Player5:
	extends Node3D
	var data := PonyData.new()
	func get_data() -> PonyData: return data


func test_a_game_only_where_it_fits() -> void:
	var enc: Encounters = autofree(EncountersScript.new())
	assert_eq(EncountersScript.FITS_WALK, (load("res://char_games/char_game.gd") as GDScript).get_script_constant_map()["LOOK_REACH"])
	var p := Player5.new()
	p.data.id = &"pokeypierce"
	add_child_autofree(p)
	p.global_position = Vector3(48, 0, -44)
	assert_true(enc.fits(p), "on the old map it fits anywhere")
	RnlLayout.active = true
	enc._fit.clear()
	assert_false(enc.fits(p), "among the houses")
	p.global_position = Vector3(106.8, 0, 30.2)
	assert_true(enc.fits(p), "in the open")
	enc._fit.clear()
	enc.shut_between = func(_a: Vector3, _b: Vector3) -> bool: return true
	assert_false(enc.fits(p), "all of it past a shut fence")
	RnlLayout.active = false


## ...BUT SHE DOES NOT STAND THERE MUTE WITH YOU BESIDE HER (playtest 2026-12-26 Q12, Q16; played 2027-01-02): Derpy crashed by the
## sign, where there is no room within 16 m, and her game never began, nor was there a button. She leads you to where it fits.
class Walker5:
	extends Player5
	var sent := Vector3.INF
	func dash_to(to: Vector3, _speed: float) -> void: sent = to
	func is_dashing() -> bool: return sent != Vector3.INF
	func at_your_heels() -> bool: return false
	func is_leaving() -> bool: return false


class Fields5:
	extends Node
	var at := Vector3(106.8, 0, 30.2)
	func ground_for(_p: Node3D, _from: Vector3, _within: float) -> Vector3: return at


func test_one_with_no_room_leads_you_to_where_there_is() -> void:
	var enc: Encounters = autofree(EncountersScript.new())
	var you: Node3D = add_child_autofree(Node3D.new())
	enc.player = you
	var fields: Fields5 = autofree(Fields5.new())
	var p := Walker5.new()
	p.data.id = &"derpyhooves"
	add_child_autofree(p)
	p.global_position = Vector3(48, 0, -44)
	you.global_position = p.global_position + Vector3(2, 0, 0)
	RnlLayout.active = true
	enc.leads_on(p, fields)
	assert_eq(p.sent, fields.at, "on her own feet, to where her game fits")
	p.sent = Vector3.INF
	enc.leads_on(p, fields)
	assert_eq(p.sent, Vector3.INF, "asked every tick, she sets off once")
	enc._led.clear()
	p.global_position = Vector3(106.8, 0, 30.2)
	enc.leads_on(p, fields)
	assert_eq(p.sent, Vector3.INF, "where it fits she stays")
	p.global_position = Vector3(48, 0, -44)
	p.set_meta(&"coming_over", true)
	enc.leads_on(p, fields)
	assert_eq(p.sent, Vector3.INF, "nor one who is on her way already")
	RnlLayout.active = false
