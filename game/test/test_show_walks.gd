extends GutTest
## WHOEVER WALKS, HOPS OR FLIES OFF BY ITSELF in the show's bits goes through nothing (owner 2026-12-26, Q7: "parasprite
## instrument Easter egg they walk through a rock"): here against everything DRAWN in the valley (world/open_ground.gd), all along the
## way. Against everything solid, in the real valley: scenes/test/walks_probe.gd.

const Ground := preload("res://world/open_ground.gd")
const Odd := preload("res://world/odd_things.gd")
const More := preload("res://world/odd_more.gd")
const Finds := preload("res://world/show_finds.gd")
const Swarm := preload("res://world/swarm.gd")
const Sprites := preload("res://world/parasprites.gd")

var _was := false


func before_each() -> void:
	_was = RnlLayout.active
	RnlLayout.active = true
	assert_true(Ground.ready(), "the map is there")


func after_each() -> void:
	RnlLayout.active = _was


## The least room there is between two places, its own `mine` metres apart from it.
func _along(what: String, a: Vector2, b: Vector2, wide: float) -> void:
	var n := ceili(a.distance_to(b) / 0.25)
	var least := INF
	var at := a
	for i in range(n + 1):
		var p := a.lerp(b, float(i) / maxi(n, 1))
		var r := Ground.room(p.x, p.y)
		if r < least:
			least = r
			at = p
	assert_gte(least, wide, "%s at %s" % [what, at])


static func _turned(at: Vector2, yaw: float, off: Vector2) -> Vector2:
	var p := Basis(Vector3.UP, yaw) * Vector3(off.x, 0, off.y)
	return at + Vector2(p.x, p.z)


func test_the_parasprites_go_down_the_street_and_not_through_it() -> void:
	for i in range(1, More.BAND_WAY.size()):
		_along("the band's followers", More.BAND_WAY[i - 1], More.BAND_WAY[i], More.BAND_WIDE)
	assert_lt(More.BAND_WAY[0].distance_to(Odd.AT.band), 2.4, "out of the grass by the band")
	# (The check says so when there is a house in it: the way it was.)
	assert_eq(Ground.clear(Vector3(-31.15, 0, -32.25), Vector3(-31.15, 0, -8.25), 0.3), false, "the old way was through the houses")


func test_they_go_as_far_along_it_as_they_have_gone() -> void:
	var way := PackedVector2Array([Vector2.ZERO, Vector2(4, 0), Vector2(4, 3)])
	assert_eq(More._on_way(way, 2.0)[0], Vector2(2, 0))
	assert_eq(More._on_way(way, 5.0)[0], Vector2(4, 1))
	assert_almost_eq(float(More._on_way(way, 9.0)[2]), 2.0, 0.001, "past the end of it by so much")


func test_the_instruments_are_flown_round_the_houses() -> void:
	for i in Swarm.LAID.size():
		var from: Vector2 = Swarm.LAID[i].at
		var k := 0
		for to: Vector2 in Swarm.LAID[i].flits:
			var a := Vector3(from.x, 0, from.y)
			var b := Vector3(to.x, 0, to.y)
			var by := Swarm.flown_by(i, k, a, b)
			var was := from
			for q in range(1, 41):
				var p := Sprites.on_way(a, by, b, q / 40.0)
				_along("%s, flight %d" % [Swarm.LAID[i].id, k], was, Vector2(p.x, p.z), 0.7)
				was = Vector2(p.x, p.z)
			assert_almost_eq(was.distance_to(to), 0.0, 0.01)
			from = to
			k += 1


func test_the_hen_the_letter_and_the_tortoise_have_their_way_clear() -> void:
	var hen: Vector2 = Odd.AT.hen
	_along("the hen", hen - Vector2(More.HEN_WAY, 0), hen + Vector2(More.HEN_WAY, 0), 0.6)
	var at: Vector2 = Odd.AT.letter
	for a: float in [-0.3, 0.5, 0.8, 0.2]:
		var to := at + Vector2(sin(a), cos(a)) * 4.5
		_along("the letter", at, to, 0.3)
		at = to
	var tank: Vector2 = Finds.AT.tank
	_along("the tortoise", tank + Vector2(0.35, 0), tank + Vector2(0.35, Finds.COURSE + 0.6), 0.6)
	for k in 24:
		var a := TAU * k / 24.0
		var p := tank + Vector2(0.35, Finds.COURSE + 0.6) + Vector2(sin(a), cos(a) - 1.0) * Finds.ROUND
		assert_gte(Ground.room(p.x, p.y), 0.9, "the two of you, round over the field")


func test_who_was_stone_runs_where_there_is_nothing() -> void:
	var n: Vector2 = Finds.AT.stare
	for off: Vector2 in [Vector2(1.9, 1.6), Vector2(-1.8, 1.9)]:
		var p := _turned(n, Finds.YAW.stare, off)
		var from := Vector3(p.x, 0, p.y)
		var way := Ground.way_out(from, (from - Vector3(n.x, 0, n.y)).normalized(), Finds.RUN, 0.75)
		_along("the freed one", p, p + Vector2(way.x, way.z) * Finds.RUN, 0.35)


func test_there_is_room_all_round_the_couch() -> void:
	var at: Vector2 = Odd.AT.couch
	for x: float in [-More.COUCH_SIDE, More.COUCH_SIDE]:
		for z: float in [-More.COUCH_LONG, 0.0, More.COUCH_LONG]:
			var p := _turned(at, 0.9, Vector2(x, z))
			# (The couch itself is on the map: what else is.)
			var r := INF
			for t in Ground.SINCE:
				if Vector2(t.x, t.y).distance_to(at) > 0.1:
					r = minf(r, Vector2(t.x, t.y).distance_to(p) - t.z)
			assert_gt(r, 1.0)
