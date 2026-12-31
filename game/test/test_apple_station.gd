extends GutTest
## Best Kept Station (world/apple_fun.gd) and the days after it (world/apple_station.gd): what can be known
## without a valley round it. Played with keys: scenes/test/apple_station_probe.gd.

const Fun := preload("res://world/apple_fun.gd")
const Days := preload("res://world/apple_station.gd")
const Story := preload("res://world/apple_story.gd")
const Town := preload("res://world/appleloosa.gd")
const FILES := ["res://world/apple_fun.gd", "res://world/apple_station.gd"]


class Tale extends Node3D:
	var flags := {}
	var vars := {}
	var mode := ""
	func flag(id: String) -> bool: return flags.has(id)
	func set_flag(id: String) -> void: flags[id] = true
	func _story() -> Object: return self
	func get_var(id: String, d: Variant) -> Variant: return vars.get(id, d)
	func set_var(id: String, v: Variant) -> void: vars[id] = v


class Place extends Node3D:
	var _day := 5
	func at(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, up, z)


func _pair() -> Array:
	var t: Tale = autofree(Tale.new())
	var f: Node3D = autofree(Fun.new())
	f.set("story", t)
	var d: Node3D = autofree(Days.new())
	d.set("story", t)
	d.set("town", autofree(Place.new()))
	return [t, f, d]


func test_everything_named_is_there_and_few_words() -> void:
	var ids := RegEx.create_from_string("&\"(ap_[a-z0-9_]+)\"")
	var snds := RegEx.create_from_string("\"snd\", \"([a-z0-9_]+)\"")
	var says := RegEx.create_from_string("\"([A-Z.][^\"\\n]*[.!?])\"")
	for f: String in FILES:
		var src := FileAccess.get_file_as_string(f)
		assert_false(src.contains(char(0x2014)), f)
		for m in ids.search_all(src):
			assert_true(ResourceLoader.exists("res://assets/models/games/%s.glb" % m.get_string(1)), m.get_string(1))
		for m in snds.search_all(src):
			var id := m.get_string(1)
			assert_true(ResourceLoader.exists("res://assets/audio/scenes/%s.wav" % Story.SOUNDS.get(id, "apple/" + id)), "%s: no sound %s" % [f, id])
		for m in says.search_all(src):
			assert_lt(m.get_string(1).length(), 33, m.get_string(1))


func test_every_cactus_can_be_reached_from_the_mark() -> void:
	for c: Array in Fun.CACTI:
		var d := (c[0] as Vector2) - Fun.MARK
		assert_between(d.length(), Fun.NEAR_THROW - Fun.LANDS * 0.5, Fun.FAR_THROW - 1.0)
		assert_lt(absf(d.angle()), 0.72)
	# And none is so near another that one hat could mean two.
	for i in Fun.CACTI.size():
		for j in i:
			assert_gt((Fun.CACTI[i][0] as Vector2).distance_to(Fun.CACTI[j][0]), Fun.LANDS * 2.0)


func test_there_is_always_a_moment_when_they_all_look() -> void:
	for n in 60:
		var rng := RandomNumberGenerator.new()
		var plan := Fun.mess(3.0, 5, rng)
		var end := 0.0
		for r: Array in plan.slice(1):
			assert_between(int(r[0]), 0, 4)
			end = maxf(end, float(r[2]))
		assert_eq(end, float(plan[0]), "somepony is at it to the end of it, and then nopony is")
	assert_gt(Fun.STILL, 0.8)


func test_who_lives_there() -> void:
	var p := _pair()
	assert_eq(p[1].call("population"), 6)
	p[0].set_flag("apple_hats")
	assert_eq(p[1].call("population"), 11)
	p[0].set_flag("apple_dust")
	assert_eq(p[1].call("population"), 15)
	assert_eq(Fun.digits(15), ["D5", "T1"])
	assert_eq(Fun.digits(9), ["D9"])


func test_one_thing_a_day() -> void:
	var p := _pair()
	var t: Tale = p[0]
	var d: Node3D = p[2]
	assert_eq(d.call("stage"), "")
	t.set_flag("apple_done")
	d.call("note_day", "apple_done_day")
	assert_eq(d.call("stage"), "wait", "not on the day she got out")
	d.get("town").set("_day", 6)
	assert_eq(d.call("stage"), "lever")
	t.set_flag("apple_lever")
	d.call("note_day", "apple_lever_day")
	assert_eq(d.call("stage"), "wait")
	d.get("town").set("_day", 7)
	assert_eq(d.call("stage"), "names")
	t.set_flag("apple_names")
	assert_eq(d.call("stage"), "after")
	# Whoever finished it before there was a judge has no day written down: she comes the next time.
	var q := _pair()
	q[0].set_flag("apple_done")
	assert_eq(q[2].call("stage"), "lever")


func test_the_old_line_leaves_the_new_one_and_never_jumps() -> void:
	var was: Array = Days.along(-30.0)
	for i in range(-29, 200):
		var p: Array = Days.along(float(i))
		assert_almost_eq((p[0] as Vector2).distance_to(was[0]), 1.0, 0.03, "at %d" % i)
		assert_lt(absf(float(p[1]) - float(was[1])), 0.03)
		was = p
	assert_almost_eq(float(was[1]), PI * 0.5, 0.001)
	var t: Node3D = autofree(Town.new())
	(t.get("_noise") as FastNoiseLite).seed = 21
	(t.get("_noise") as FastNoiseLite).frequency = 0.045
	for s in range(0, 100, 4):
		var at: Vector2 = Days.along(float(s))[0]
		assert_almost_eq(float(t.call("h", at.x, at.y)), 0.0, 0.06, "the bed at %d" % s)


func test_there_is_time_for_the_lever_and_no_more() -> void:
	# Hauled without a mistake, three kicks waited out.
	var best := 1.0 / Days.PULL + 3.0 * Days.TELL
	assert_between(best, 4.0, 12.0)
	assert_gt(Days.MINUTES, best * 4.0, "time to walk there, to be thrown off, and to think again")
	assert_gt(Days.COMES, 10.0, "she sees it coming")


## Whoever never thinks of the wind gets there too, in a handful of throws, and nothing is given away at the first miss.
func test_the_wind_drops_for_who_keeps_missing() -> void:
	assert_eq(Fun.luck(0), Vector2.ONE)
	assert_eq(Fun.luck(1), Vector2.ONE)
	for c: Array in Fun.CACTI:
		var far: float = ((c[0] as Vector2) - Fun.MARK).length()
		var p := inverse_lerp(Fun.NEAR_THROW, Fun.FAR_THROW, far)
		var n := 0
		while Fun.blown(2.3 * Fun.luck(n).x, p) + 0.25 >= Fun.LANDS * 0.85 * Fun.luck(n).y and n < 20:
			n += 1
		assert_lt(n, 7, "%s: %d misses" % [c[0], n])


class Dusty extends Node3D:
	var last := Vector3.ZERO
	func puff(_at: Vector3, _size: float, _tint: Color, _up: float, _secs: float, way: Vector3) -> void:
		last = way


## Whoever reads the wind off the dust and aims into it hits, however often they missed before.
func test_the_dust_shows_the_wind_there_is() -> void:
	var tale: Dusty = autofree(Dusty.new())
	var f: Node3D = autofree(Fun.new())
	f.set("story", tale)
	var place := Place.new()
	f.set("town", autofree(place))
	var most := 0.0
	for gust: float in [1.3, 2.3, -2.3]:
		for misses in 8:
			f.set("wind", gust)
			f.set("_missed", misses)
			f.call("_dust")
			var seen := signf(tale.last.z) * (absf(tale.last.z) - 5.0) / 3.0
			for c: Array in Fun.CACTI:
				var goal: Vector2 = c[0]
				# (As much to the other side as it will be blown.)
				var aim_at := goal
				for k in 4:
					var p := inverse_lerp(Fun.NEAR_THROW, Fun.FAR_THROW, (aim_at - Fun.MARK).length())
					aim_at = goal - Vector2(0, Fun.blown(seen, p))
				var d := aim_at - Fun.MARK
				var to: Vector2 = f.call("_comes_down", d.angle(), inverse_lerp(Fun.NEAR_THROW, Fun.FAR_THROW, d.length()))
				most = maxf(most, to.distance_to(goal))
	# (The little one wears it from this near, and it is the smallest.)
	assert_lt(most, Fun.LANDS * 0.85, "the widest miss of a good aim")
