extends GutTest
## THE GLOW ROUND A HORN (systems/horn_glow.gd): every unicorn has her own color, it burns when it is asked to and it
## goes out when it should, whoever is freed meanwhile.

const HornGlow := preload("res://systems/horn_glow.gd")
const GameProps := preload("res://world/game_props.gd")
const BODIES := "res://data/ponies/%s.tres"


func _actor(id: StringName) -> StageActor:
	var n := Node3D.new()
	add_child_autofree(n)
	return StageActor.spawn(n, id, Vector3.ZERO)


## Asked of the models themselves: whoever has a horn on.
func test_every_unicorn_of_the_cast_has_a_color() -> void:
	var some := 0
	for f in ResourceLoader.list_directory("res://data/ponies"):
		var id := StringName(f.get_basename())
		var a := _actor(id)
		if a == null or a.body == null:
			continue
		if HornGlow.horn_of(a) != null:
			some += 1
			assert_true(HornGlow.COLORS.has(id), "%s has a horn and no color" % id)
			assert_not_null(HornGlow.of(a), "%s has a horn and no glow" % id)
		else:
			assert_null(HornGlow.cast(a), "%s has no horn" % id)
		a.free()
	assert_gt(some, 11, "unicorns looked at")


func test_a_color_of_her_own_can_be_told_from_her_coat() -> void:
	for i in 40:
		var l := PonyLook.new()
		l.coat = Color.from_hsv(i / 40.0, 0.4, 0.9)
		l.eyes = Color.from_hsv(i / 40.0, 0.4, 0.9) if i % 2 else Color.from_hsv(fmod(i / 40.0 + 0.4, 1.0), 0.6, 0.7)
		l.mark = {"a": Color.from_hsv(fmod(i / 40.0 + 0.5, 1.0), 0.7, 0.8), "b": Color.WHITE}
		var c := HornGlow.color_for(l)
		assert_gt(Vector3(c.r - l.coat.r, c.g - l.coat.g, c.b - l.coat.b).length(), 0.35)
		assert_gt(c.v, 0.9)


func test_it_burns_and_goes_out() -> void:
	var a := _actor(&"trixie")
	var g := HornGlow.cast(a, 0.3)
	var aura := g.get_node(^"Aura") as MeshInstance3D
	g._process(0.1)
	g._process(0.1)
	assert_true(aura.visible)
	g._process(0.2)
	assert_false(g.on)
	for i in 10:
		g._process(0.1)
	assert_false(aura.visible)
	assert_false(g.is_processing(), "and costs nothing")


func test_what_it_holds_is_let_go() -> void:
	var a := _actor(&"rarity")
	var doll := GameProps.make(&"magic_ball")
	a.get_parent().add_child(doll)
	var g := HornGlow.cast(a, 5.0, [doll])
	g._process(0.1)
	assert_true(g.holds(doll))
	assert_not_null(doll.find_child("MagicBand", true, false))
	HornGlow.stop(a)
	await wait_process_frames(2)
	assert_null(doll.find_child("MagicBand", true, false))
	assert_false(g.holds(doll))


func test_lit_again_it_does_not_pick_up_what_it_let_go() -> void:
	var a := _actor(&"rarity")
	var doll := GameProps.make(&"magic_ball")
	a.get_parent().add_child(doll)
	var g := HornGlow.cast(a, 5.0, [doll])
	g._process(0.1)
	HornGlow.fade(a)
	HornGlow.cast(a, 5.0)
	assert_false(g.holds(doll))
	for i in 5:
		g._process(0.1)
	await wait_process_frames(2)
	assert_null(doll.find_child("MagicBand", true, false))
	assert_true(g.on)


func test_the_thing_is_freed_in_mid_air() -> void:
	var a := _actor(&"rarity")
	var doll := GameProps.make(&"magic_ball")
	a.get_parent().add_child(doll)
	var g := HornGlow.cast(a, 0.2, [doll])
	g._process(0.1)
	doll.free()
	for i in 12:
		g._process(0.1)
	assert_false(g.is_processing())


func test_she_is_freed_and_the_thing_is_plain_again() -> void:
	var a := _actor(&"trixie")
	var doll := GameProps.make(&"magic_ball")
	add_child_autofree(doll)
	HornGlow.cast(a, 5.0, [doll])
	a.free()
	await wait_process_frames(2)
	assert_null(doll.find_child("MagicBand", true, false))


func test_it_lasts_as_long_as_who_asked() -> void:
	var a := _actor(&"lyra")
	var by := Node.new()
	add_child(by)
	var g := HornGlow.keep(a, by)
	for i in 50:
		g._process(0.5)
	assert_true(g.on)
	by.free()
	g._process(0.1)
	assert_false(g.on)


func test_one_glow_a_horn() -> void:
	var a := _actor(&"twilight")
	assert_eq(HornGlow.cast(a), HornGlow.flare(a))
	assert_eq(a.find_children("HornGlow", "Node3D", true, false).size(), 1)


## Up, and out of her forelock: not at her hooves nor lying on her back.
func test_the_tip_is_over_her_eyes() -> void:
	for id: StringName in [&"twilight", &"trixie", &"moondancer", &"sweetiebelle"]:
		var a := _actor(id)
		await wait_process_frames(2)
		assert_gt(HornGlow.tip_of(a).y, a.face_point().y + 0.1, id)
