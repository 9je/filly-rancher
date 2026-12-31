extends GutTest
## The gala (world/gala_story.gd): when it is on, what the dance asks, and that everything it names is there.

const Story_ := preload("res://world/gala_story.gd")
const Folk := preload("res://world/gala_folk.gd")
const Manners := preload("res://world/gala_manners.gd")
const Cake := preload("res://world/gala_cake.gd")
const Place := preload("res://world/canterlot.gd")
const Box := preload("res://world/gala_box.gd")
const Dark := preload("res://world/gala_dark.gd")
const Sitting := preload("res://world/gala_sitting.gd")
const Lamp := preload("res://world/gala_lamp.gd")
const Pens := preload("res://world/night_pens.gd")


func test_the_coach_comes_of_an_evening_and_not_every_one() -> void:
	assert_false(Story_.tonight(10, 2, -1), "not before Day 12")
	assert_false(Story_.tonight(-1, 2, -1), "nor out of its turn")
	assert_false(Story_.tonight(11, 1, -1), "not by day")
	assert_true(Story_.tonight(11, 2, -1))
	assert_true(Story_.tonight(14, 3, -1), "it waits for you")
	assert_false(Story_.tonight(13, 2, 11))
	assert_true(Story_.tonight(14, 2, 11))


func test_by_day_she_is_there_to_say_when() -> void:
	assert_true(Story_.early(11, 0, false))
	assert_false(Story_.early(10, 1, false))
	assert_false(Story_.early(11, 2, false), "then there is the coach")
	assert_false(Story_.early(12, 1, true), "once you have been she need not")


func test_each_evening_back_has_its_own_end() -> void:
	assert_eq(Story_.evening(0, false, false, false), "")
	assert_eq(Story_.evening(1, false, false, false), "dark")
	assert_eq(Story_.evening(2, false, true, false), "sit")
	assert_eq(Story_.evening(3, false, true, true), "")
	assert_eq(Story_.evening(2, false, true, false, false), "crash", "it comes down before you are painted")
	assert_eq(Story_.evening(2, true, true, false, false), "")
	assert_eq(Story_.evening(1, true, false, false), "", "not once the color is gone")
	assert_eq(Story_.evening(1, false, false, false, false, false), "smooze", "that one is asked back first")
	assert_eq(Story_.evening(1, true, false, false, false, false), "")


const Smooze := preload("res://world/gala_smooze.gd")
func test_what_shines_nearest_is_what_it_wants() -> void:
	var none: Array[int] = []
	var had: Array[int] = [0]
	var g: Array = Smooze.SHINY[0]
	var by := Vector2(g[1], g[2]) + Vector2(1.0, 0.0)
	assert_eq(Smooze.wants(by, by + Vector2(8, 0), none)[1], g[0], "you are too far off")
	assert_eq(Smooze.wants(by, by + Vector2(1.5, 0), none)[1], -1, "yours is polished")
	assert_eq(Smooze.wants(by, by + Vector2(8, 0), had)[1], -1, "nothing left on her")


## Each of them can be got to from the last, there is room to see it coming, and all of it is before the end of the way.
func test_the_door_can_be_ridden() -> void:
	var line := Smooze.way()
	var was := 5.0
	var side := 0.0
	for r: Array in Smooze.WAY:
		assert_between(float(r[0]), was + 9.0, line.length - 4.0)
		var secs := (float(r[0]) - was) / 9.4
		if r[2] == "pony":
			assert_gt(secs * 4.0 + 1.2, absf(float(r[1]) - side), "%s is out of reach" % str(r))
			side = r[1]
		was = r[0]
		var p := line.at(r[0]).origin
		assert_lt(absf(p.x) + absf(float(r[1])), 13.5, "in the room")
	var up := Smooze.LEAP * Smooze.LEAP / (2.0 * Smooze.G)
	assert_gt(up, 0.42, "a leap clears a table")
	assert_eq(Smooze.key_for({"what": "table", "lat": 0.0}, 0.0), &"jump")
	assert_eq(Smooze.key_for({"what": "pony", "lat": -1.7}, 1.0), &"move_left")
	assert_eq(Smooze.key_for({"what": "armor", "lat": 0.0}, 2.0), &"", "you are past it already")


func test_it_shrinks_by_what_it_gives_back() -> void:
	assert_gt(Smooze.SWAYS.size(), Smooze.ROCKS)
	for id: StringName in Smooze.BACK:
		assert_true(ResourceLoader.exists("res://assets/models/games/%s.glb" % id), String(id))


func test_a_dance_can_be_danced() -> void:
	for evening in 6:
		var all := Story_.figure(evening, 0)
		assert_gt(all.size(), 45)
		var t := -10.0
		var was := ""
		for r: Array in all:
			assert_gte(float(r[0]) - t, 0.99, "one a beat at most")
			assert_true(Manners.KEYS.has(r[1]))
			if r[1] != "down" or was != "down":
				assert_ne(r[1], was if r[1] != "laugh" else "", "never the same twice running")
			t = r[0]
			was = r[1]
		var laughs := all.filter(func(r: Array) -> bool: return r[1] == "laugh").map(func(r: Array) -> int: return int(float(r[0]) / 3.0))
		assert_eq(laughs, Story_.LAUGHS, "he laughs where the band stops for it")
	assert_ne(Story_.figure(0, 0), Story_.figure(1, 0), "another figure another evening")
	assert_gt(float(Story_.figure(0, 28)[0][0]), 28.0 * 3.0, "it starts again from where it stopped")


func test_a_guest_does_it_before_you_do() -> void:
	for r: Array in Story_.ROUNDS:
		var t := -1.0
		for n: Array in r[1]:
			assert_gt(float(n[0]), t)
			assert_true(Manners.KEYS.has(n[1]))
			t = n[0]


func test_everything_named_is_there() -> void:
	for id: StringName in Folk.WEAR:
		assert_true(ResourceLoader.exists(Folk.DIR + id + ".glb"), id)
	for t: Array in Story_.THEMES + [Story_.EXTRAS]:
		for id: StringName in t:
			assert_true(Folk.WEAR.has(id), id)
	for w: String in Story_.WAYS:
		assert_true(Place.WAYS.has(w), w)
		assert_true(ResourceLoader.exists(Folk.DIR + "ga_" + w + ".glb"), w)
	for id in Story_.GIFTS:
		var d := Decor.find(id)
		assert_false(d.is_empty(), id)
		assert_true(ResourceLoader.exists(d.scene), id)
	var re := RegEx.create_from_string("snd(?:\\(|\", )\"([a-z_]+)\"")
	for f: String in ["gala_story", "gala_cake", "gala_manners", "gala_box", "gala_dark", "gala_crash", "gala_sitting"]:
		for m in re.search_all(FileAccess.get_file_as_string("res://world/%s.gd" % f)):
			if not m.get_string(1).ends_with("_"):
				assert_true(ResourceLoader.exists("res://assets/audio/scenes/gala/%s.wav" % m.get_string(1)), m.get_string(1))


func test_what_the_guests_say_is_short() -> void:
	for s: String in Story_.EXTRA_SAYS:
		assert_lte(s.length(), 42, s)
	var all: Array = []
	for r: Array in Story_.COURT_SAYS + Story_.COURT_GRAY:
		all.append(r[1])
	for r: Array in Story_.BALL_SAYS:
		all.append_array([r[1], r[2]])
	for s: String in all:
		assert_lte(s.length(), 32, s)
	assert_eq(Story_.NUMBERS.size(), 21)


func test_moondancer_is_somepony() -> void:
	var data := load("res://data/ponies/moondancer.tres") as PonyData
	assert_not_null(data)
	assert_eq(data.id, &"moondancer")
	var body := PonyVisuals.build(data)
	add_child_autofree(body)
	assert_eq(body.find_children("Wear_*", "Node3D", true, false).size(), 2, "a sweater, and her glasses")


func test_the_tower_gets_narrower() -> void:
	for i in Cake.TIERS - 1:
		assert_gt(Cake.size_of(i), Cake.size_of(i + 1))
	assert_gt(Cake.size_of(Cake.TIERS - 1), 0.2)


func test_the_jar_is_of_the_last_one_you_sent() -> void:
	assert_eq(Box.whose(["lyra", "caramel"]), &"caramel")
	assert_eq(Box.whose([]), &"")
	assert_ne(Box.color_of(&"caramel"), Box.color_of(&"lyra"))
	assert_false(Decor.find(&"gala_lamp").is_empty())
	assert_gt(Lamp.glow(3, false), Lamp.glow(1, false), "it is a lamp by day")
	assert_eq(Lamp.glow(3, true), 0.0, "and out when the color has gone home")


func test_what_they_say_of_it_after_is_short_and_not_the_same() -> void:
	for id: String in ["rarity", "moondancer"]:
		assert_ne(Story_.word_list(id, true), Story_.word_list(id, false))
		for jar: bool in [true, false]:
			for w: String in Story_.word_list(id, jar):
				assert_lte(w.length(), 36, w)
	assert_eq(Story_.word_list("caramel", true), [])


func test_the_lamplighter_goes_by_the_gaps() -> void:
	var spots := Dark.spots(Place.GZ)
	assert_eq(spots.size(), 8)
	for a in spots:
		for b in spots:
			var from := a
			for p in Dark.way(a, b, Place.ROWS):
				for r: Array in Place.ROWS:
					var z := float(r[0])
					if (from.y - z) * (p.y - z) < 0.0:
						assert_lt(absf(lerpf(from.x, p.x, (z - from.y) / (p.y - from.y)) - float(r[1])), 3.0, "through the gap")
				from = p
			assert_eq(from, b)


func test_the_lampshade_wants_off_and_can_be_kept_on() -> void:
	var s := Vector2(0.05, 0.0)
	for i in 180:
		s = Sitting.step(s.x, s.y, 0.0, 1.0 / 60.0)
	assert_gt(s.x, Sitting.OFF, "by itself it goes")
	# A fifth of a second late, and only on or off.
	s = Vector2.ZERO
	var was: Array[float] = []
	var worst := 0.0
	var next := 0
	for i in int(Sitting.LONG * 60.0):
		was.append(s.x + 0.35 * s.y)
		var seen := was[maxi(0, i - 12)]
		if next < Sitting.GUSTS.size() and i / 60.0 >= float(Sitting.GUSTS[next][0]):
			s.y += float(Sitting.GUSTS[next][2]) * 0.62
			next += 1
		s = Sitting.step(s.x, s.y, -signf(seen) if absf(seen) > 0.07 else 0.0, 1.0 / 60.0)
		worst = maxf(worst, absf(s.x))
	assert_lt(worst, Sitting.OFF, "a person can")
	assert_gt(worst, 0.2, "and has to")


func test_luna_puts_out_one_of_theirs_at_a_time() -> void:
	assert_eq(Pens.moon_out(1.0, 3), -1)
	var seen := {}
	for t in 80:
		seen[Pens.moon_out(t, 3)] = true
	assert_eq(seen.size(), 4, "each in turn, and mostly none")
	assert_eq(Pens.moon_out(20.0, 0), -1)


func test_all_she_wears_is_one_piece() -> void:
	for who: String in ["guest0", "guest4", "guard", "dame"]:
		var on := Node3D.new()
		add_child_autofree(on)
		var body := Folk.make(who, on)
		var sk := Folk.skeleton(body)
		var cloth := sk.get_node_or_null(^"Cloth") as MeshInstance3D
		assert_not_null(cloth, who)
		if cloth == null:
			continue
		assert_eq(cloth.mesh.get_surface_count(), 1)
		assert_eq(sk.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Wear_") and not n.is_queued_for_deletion()).size(), 0)
		assert_gt(cloth.get_aabb().size.length(), 0.3)


func test_her_shadow_is_one_piece_and_her_coat_goes_gray_with_her() -> void:
	var was := ToonStyler.shading_enabled
	ToonStyler.shading_enabled = true
	for who: String in ["guest0", "guest1", "guard"]:
		var on := Node3D.new()
		add_child_autofree(on)
		var body := Folk.make(who, on)
		var sk := Folk.skeleton(body)
		var dark := body.find_children("*", "MeshInstance3D", true, false).filter(func(n: MeshInstance3D) -> bool:
			return n.visible and n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		assert_eq(dark.size(), 1, who)
		var coat := sk.get_node_or_null(^"Coat") as MeshInstance3D
		if coat == null:
			# (Made of one piece already: actors/pony/pony_parts.gd.)
			for mi: MeshInstance3D in sk.find_children("*bodies_*", "MeshInstance3D", true, false):
				coat = mi
			assert_eq(sk.find_children("*hooves_*", "MeshInstance3D", true, false).size(), 0, who)
		assert_not_null(coat, who)
		if coat == null:
			continue
		var skins := coat.skin.get_bind_count()
		for b: int in coat.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]:
			if b >= skins:
				fail_test("%s: a point pulled by no bone" % who)
				break
		if who == "guest0":
			var before: Color = (coat.get_active_material(0) as ShaderMaterial).get_shader_parameter(&"albedo")
			Folk.gone(body, Folk.GUESTS[0][0])
			var after: Color = (coat.get_active_material(0) as ShaderMaterial).get_shader_parameter(&"albedo")
			assert_lt(after.s, maxf(before.s, 0.12), "gray")
			assert_ne(before, after)
	ToonStyler.shading_enabled = was


## Each guest stands in the dark of her own column, there is always floor beside it, and always time.
func test_the_columns_are_fair() -> void:
	var C := preload("res://world/gala_crash.gd")
	var was := 0.0
	for i in C.FALLS.size():
		var f: Array = C.FALLS[i]
		var r := C.strip(f[0], f[1])
		assert_gte(C.lands(i) - was, 1.4)
		was = C.lands(i)
		assert_true(r.position.x >= -11.5 and r.end.x <= 11.5, "it stays in the room")
		if int(f[2]) >= 0:
			assert_true(r.has_point(Vector2(float(f[0]) * 5.6, C.COL_Z[f[1]])))
	for i in C.COL_Z.size() - 1:
		assert_gt(C.COL_Z[i + 1] - C.COL_Z[i], C.WIDE * 2.0 + 2.0, "room to stand between two rows")
