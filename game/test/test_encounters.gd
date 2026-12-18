extends GutTest
## The personality scenes (game/actors/player/encounters.gd, docs/ENCOUNTERS.md): which quirk
## gets which scene, and which need a tree. The scenes themselves are looked at in clips
## (game/scenes/test/encounter_clip.gd), not asserted here.

const EncountersScript := preload("res://actors/player/encounters.gd")
const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const LayersScript := preload("res://world/collision_layers.gd")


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
		&"social": EncountersScript.Kind.FRIENDS, &"night_owl": EncountersScript.Kind.STARS,
		&"sparkler": EncountersScript.Kind.SPARKLE}
	for q: StringName in want:
		assert_eq(EncountersScript.kind_for(_pony(q)), int(want[q]), String(q))


func test_every_quirk_has_a_game_none_falls_to_the_ring() -> void:
	for q: StringName in PonyTraitsScript.QUIRKS:
		assert_ne(EncountersScript.kind_for(_pony(q)), int(EncountersScript.Kind.NONE), String(q))


func test_no_quirk_pony_gets_a_stable_game() -> void:
	var allowed := [EncountersScript.Kind.FLOWER, EncountersScript.Kind.SPARKLE, EncountersScript.Kind.CREEP]
	var seen := {}
	for i in 12:
		var p := _pony(&"")
		p.name = "Wild%d" % i
		var k := EncountersScript.kind_for(p)
		assert_has(allowed, k)
		assert_eq(EncountersScript.kind_for(p), k, "same pony, same game")
		seen[k] = true
	assert_gt(seen.size(), 1, "the pick spreads over the games")


func test_every_scene_plays_without_a_tree() -> void:
	# No world (or no tree near): the glutton begs at your pouch, the sleepyhead naps on the
	# grass; nopony falls back to the trust ring.
	var enc: Encounters = autofree(EncountersScript.new())
	assert_eq(enc.kind_here(_pony(&"glutton")), int(EncountersScript.Kind.TREATS))
	assert_eq(enc.kind_here(_pony(&"sleepy")), int(EncountersScript.Kind.TIPTOE))
	for q: StringName in PonyTraitsScript.QUIRKS.keys() + [&""]:
		assert_true(enc.handles(_pony(q)), String(q))


# --- the state machines, driven by hand (no tree: the props stay out of a world) ---------

class FakeBody:
	extends Node3D
	var quirk: StringName = &""
	var scene_hold := false
	var scene_pose: StringName = &""
	var trust_engaged := false
	var actions: Array = []
	var dash_target := Vector3.INF

	func face(_d: Vector3) -> void:
		pass

	func play_action(c: StringName) -> bool:
		actions.append(c)
		return true

	func dash_to(p: Vector3, _s: float) -> void:
		dash_target = p
		global_position = p

	func is_dashing() -> bool:
		return false


class FakeLine:
	extends Node
	var list: Array[Node3D] = []

	func bodies() -> Array[Node3D]:
		return list


var _won: Array = []


func _rig(q: StringName, at: Vector3) -> Array:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var player := Node3D.new()
	add_child_autofree(player)
	var pony := FakeBody.new()
	pony.quirk = q
	pony.name = "Her"
	add_child_autofree(pony)
	pony.global_position = at
	enc.player = player
	# Flat ground, so the scenes' ground rays land (flowers, sparkle rings, her bed).
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = LayersScript.TERRAIN
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	floor_body.add_child(shape)
	add_child_autofree(floor_body)
	floor_body.global_position = Vector3(0, -0.5, 0)
	_won = []
	enc.win = func(p: Node3D) -> void: _won.append(p)
	return [enc, player, pony]


func _run(enc: Encounters, pony: Node3D, player: Node3D, secs: float) -> void:
	var dt := 1.0 / 30.0
	for i in int(secs * 30.0):
		if not _won.is_empty():
			return
		var d := Vector2(pony.global_position.x - player.global_position.x,
			pony.global_position.z - player.global_position.z).length()
		enc.tick(pony, d, dt)


func test_night_owl_dozes_by_day_and_wins_after_three_stars() -> void:
	var r := _rig(&"night_owl", Vector3(2, 0, 0))
	var enc: Encounters = r[0]
	var player: Node3D = r[1]
	var pony: Node3D = r[2]
	await wait_physics_frames(2)
	var was_night := PonyTraitsScript.night
	var was_dusk := PonyTraitsScript.dusk
	PonyTraitsScript.night = false
	PonyTraitsScript.dusk = false
	_run(enc, pony, player, 5.0)
	assert_eq(StringName(enc.state_of(pony)["phase"]), &"stars_doze", "by day she dozes")
	assert_true(_won.is_empty())
	PonyTraitsScript.night = true
	_run(enc, pony, player, 3.0)
	assert_true(StringName(enc.state_of(pony)["phase"]) in [&"stars_wait", &"stars_watch"])
	_run(enc, pony, player, 30.0)
	PonyTraitsScript.night = was_night
	PonyTraitsScript.dusk = was_dusk
	assert_eq(_won.size(), 1, "three shooting stars beside her and she is won")


func test_social_tags_along_and_meets_another_pony() -> void:
	var r := _rig(&"social", Vector3(3, 0, 0))
	var enc: Encounters = r[0]
	var player: Node3D = r[1]
	var pony: Node3D = r[2]
	await wait_physics_frames(2)
	var other := Node3D.new()
	add_child_autofree(other)
	other.global_position = Vector3(30, 0, 0)
	enc.others = func() -> Array: return [pony, other]
	_run(enc, pony, player, 7.0)
	assert_eq(StringName(enc.state_of(pony)["phase"]), &"friends_tag", "alone a while: she tags along")
	# Walk her over to the other pony.
	player.global_position = Vector3(29, 0, 0)
	_run(enc, pony, player, 6.0)
	assert_eq(_won.size(), 1, "she met a pony and is won")


func test_social_with_your_pony_near_meets_at_once() -> void:
	var r := _rig(&"social", Vector3(3, 0, 0))
	var enc: Encounters = r[0]
	var player: Node3D = r[1]
	var pony: Node3D = r[2]
	await wait_physics_frames(2)
	var yours := Node3D.new()
	add_child_autofree(yours)
	yours.global_position = Vector3(-2, 0, 0)
	var line := FakeLine.new()
	line.list = [yours]
	add_child_autofree(line)
	enc.line = line
	_run(enc, pony, player, 5.0)
	assert_eq(_won.size(), 1)


func test_sparkler_three_catches_win() -> void:
	var r := _rig(&"sparkler", Vector3(4, 0, 0))
	var enc: Encounters = r[0]
	var player: Node3D = r[1]
	var pony: Node3D = r[2]
	await wait_physics_frames(2)
	var dt := 1.0 / 30.0
	for i in 30 * 40:
		if not _won.is_empty():
			break
		var st := enc.state_of(pony)
		var mote: Dictionary = st.get("mote", {})
		if not mote.is_empty():
			# Under it, as a player would be.
			var to: Vector3 = mote["to"]
			player.global_position = Vector3(to.x, 0, to.z)
		var d := Vector2(pony.global_position.x - player.global_position.x,
			pony.global_position.z - player.global_position.z).length()
		enc.tick(pony, d, dt)
	assert_eq(_won.size(), 1, "three sparkles caught")


func test_sparkler_misses_never_soft_lock() -> void:
	var r := _rig(&"sparkler", Vector3(4, 0, 0))
	var enc: Encounters = r[0]
	var player: Node3D = r[1]
	var pony: Node3D = r[2]
	await wait_physics_frames(2)
	_run(enc, pony, player, 3.0)
	# Standing well clear of every landing spot: she runs out of flicks and goes back to her day.
	player.global_position = Vector3(-60, 0, 0)
	var dt := 1.0 / 30.0
	for i in 30 * 80:
		var st := enc.state_of(pony)
		var mote: Dictionary = st.get("mote", {})
		if not mote.is_empty():
			var to: Vector3 = mote["to"]
			player.global_position = Vector3(to.x + 6.0, 0, to.z)
		enc.tick(pony, 6.0, dt)
		if not enc.active(pony):
			break
	assert_false(enc.active(pony), "out of flicks, she lets you go")
	assert_true(_won.is_empty())


func test_glutton_without_tree_wins_on_three_treats() -> void:
	var r := _rig(&"glutton", Vector3(2, 0, 0))
	var enc: Encounters = r[0]
	var player: Node3D = r[1]
	var pony: Node3D = r[2]
	await wait_physics_frames(2)
	enc.pantry = func() -> int: return 5
	_run(enc, pony, player, 1.0)
	assert_eq(StringName(enc.state_of(pony)["phase"]), &"treats_beg")
	for i in 3:
		assert_eq(enc.treat_target(), pony, "close enough to toss to")
		enc.fed(pony)
		_run(enc, pony, player, 1.5)
	_run(enc, pony, player, 2.0)
	assert_eq(_won.size(), 1)


func test_glutton_with_empty_pouch_takes_a_flower() -> void:
	var r := _rig(&"glutton", Vector3(2, 0, 0))
	var enc: Encounters = r[0]
	var player: Node3D = r[1]
	var pony: Node3D = r[2]
	await wait_physics_frames(2)
	_run(enc, pony, player, 1.0)
	var st := enc.state_of(pony)
	assert_true(bool(st.get("forage", false)), "no treats: flowers instead")
	var fl: Node3D = null
	for f: Variant in st["props"]:
		if f is Node3D and String((f as Node3D).name).contains("LonerFlower"):
			fl = f
	assert_not_null(fl)
	player.global_position = fl.global_position
	enc.work(true)
	assert_true(bool(st["held"]))
	player.global_position = pony.global_position + Vector3(1, 0, 0)
	enc.work(true)
	_run(enc, pony, player, 3.0)
	assert_eq(_won.size(), 1)


func test_sleepy_naps_on_open_grass() -> void:
	var r := _rig(&"sleepy", Vector3(12, 0, 0))
	var enc: Encounters = r[0]
	var player: Node3D = r[1]
	var pony: Node3D = r[2]
	await wait_physics_frames(2)
	_run(enc, pony, player, 2.0)
	assert_eq(StringName(enc.state_of(pony)["phase"]), &"tiptoe_sleep", "asleep without a tree")
