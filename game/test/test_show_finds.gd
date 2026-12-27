extends GutTest
## EIGHT SCENES TO COME ACROSS (world/show_finds.gd).

const Finds := preload("res://world/show_finds.gd")
const Bat := preload("res://world/flutterbat.gd")
const GameProps := preload("res://world/game_props.gd")
const Odd := preload("res://world/odd_things.gd")
const Ground := preload("res://world/open_ground.gd")


func test_each_has_a_place_a_side_and_a_reach() -> void:
	for id: String in Finds.AT:
		assert_true(Finds.YAW.has(id), id)
		assert_true(Finds.REACH.has(id), id)


func test_none_is_in_the_way_of_another() -> void:
	for a: String in Finds.AT:
		for b: String in Finds.AT:
			if a < b:
				assert_gt(Finds.AT[a].distance_to(Finds.AT[b]), 9.0, "%s and %s" % [a, b])
		for b: String in Odd.AT:
			assert_gt(Finds.AT[a].distance_to(Odd.AT[b]), 6.0, "%s and the odd %s" % [a, b])


## Whoever looks for room is told of the solid ones; and there is room to walk round every one of them.
func test_the_solid_ones_are_on_the_map() -> void:
	var was := RnlLayout.active
	RnlLayout.active = true
	for id: String in ["night", "apples", "sponges", "stare", "dizzy", "glass", "phoenix"]:
		var p: Vector2 = Finds.AT[id]
		assert_eq(Ground.room(p.x, p.y), 0.0, id)
		var free := 0
		for k in 12:
			var q := p + Vector2.from_angle(TAU * k / 12.0) * 4.5
			free += int(Ground.room(q.x, q.y) > 0.5)
		assert_gte(free, 4, "%s: ways to it" % id)
	RnlLayout.active = was


## Owner 2026-12-24: "Maud pie mini game reads random prop". Three finds stood where a pony's game is laid out.
func test_none_stands_in_the_middle_of_a_games_field() -> void:
	var was := RnlLayout.active
	RnlLayout.active = true
	for f: Vector2 in Ground.FIELDS:
		if Ground.kept(f.x, f.y):
			continue
		for of: Dictionary in [Finds.AT, Odd.AT]:
			for id: String in of:
				assert_gt(f.distance_to(of[id]), 7.0, "%s on the field at %s" % [id, f])
	RnlLayout.active = was


func test_the_tortoise_is_a_little_further_every_day_and_wins() -> void:
	assert_lt(Finds.got_to(0), 1.0)
	for d in 12:
		assert_lte(Finds.got_to(d), Finds.got_to(d + 1))
	assert_lt(Finds.got_to(5), Finds.COURSE)
	assert_gt(Finds.got_to(6), Finds.COURSE)


func test_they_say_little() -> void:
	for two: Array in Finds.PROMISE:
		for t: String in two:
			assert_lte(t.length(), 32, t)


func test_the_statue_is_one_light_piece() -> void:
	var m := load("res://assets/models/finds/nightmare.res") as ArrayMesh
	assert_between(m.get_aabb().size.y, 2.5, 4.0)
	for i in m.get_surface_count():
		assert_true(Finds.TONES.has(m.surface_get_name(i)), m.surface_get_name(i))


## Her flight stays out of the way into the caves (crystal_caves.gd: it takes whoever is south of z -102 there, in the air as well).
func test_the_flight_stays_out_of_the_caves() -> void:
	assert_gt(Finds.AT["tank"].y + Finds.COURSE - 2.0 * Finds.ROUND, -101.0)


func test_her_eyes_are_red() -> void:
	# (As it is on a screen, and as it is without one: they are not the same material.)
	var was := ToonStyler.shading_enabled
	for shaded: bool in [true, false]:
		ToonStyler.shading_enabled = shaded
		var her := StageActor.spawn(self, &"fluttershy", Vector3.ZERO)
		Bat.dress(her)
		await wait_process_frames(3)
		var irises := her.body.find_children("Base_Iris*", "MeshInstance3D", true, false)
		assert_eq(irises.size(), 2)
		for mi: MeshInstance3D in irises:
			var m := mi.get_active_material(0)
			assert_eq(m is ShaderMaterial, shaded)
			var img := (m.get(Bat.iris_slot(m)) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			# (A small copy of the picture, which is what is seen from where the lens stands.)
			assert_true(img.has_mipmaps())
			var w := img.get_width() >> 3
			var h := img.get_height() >> 3
			var at := img.get_mipmap_offset(3)
			img = Image.create_from_data(w, h, false, img.get_format(), img.get_data().slice(at, at + w * h * 4))
			var red := 0
			var blue := 0
			for x in w:
				for y in h:
					var c := img.get_pixel(x, y)
					red += int(c.a > 0.5 and c.r > c.b + 0.2)
					blue += int(c.a > 0.5 and c.b > c.r + 0.2)
			assert_gt(red, 50)
			assert_eq(blue, 0)
		her.free()
	ToonStyler.shading_enabled = was


## She hung on nothing (owner 2026-12-26, Q17): her tail goes round the bough, her head and mane are under her, and each bat has wood at its feet.
func test_they_hang_from_the_bough() -> void:
	var bough := GameProps.make(&"find_bough")
	add_child_autofree(bough)
	var wood := PackedVector3Array()
	for mi: MeshInstance3D in bough.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				wood.append(mi.global_transform * v)
	for at: Vector3 in Finds.BATS + ([Finds.UNDER] as Array[Vector3]):
		var near := INF
		for v in wood:
			near = minf(near, v.distance_to(at))
		assert_lt(near, 0.16, "wood at %s" % at)
	var her := StageActor.spawn(self, &"fluttershy", Vector3.ZERO)
	Bat.dress(her)
	her.transform = Finds.hung_at(her, Finds.UNDER, Vector3(1.0, -0.06, 0.12), Finds.THICK)
	await wait_process_frames(4)
	var sk := her.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var how := sk.get_node(^"BatHang")
	if how._turns.is_empty():
		how.ready_for(sk)
	how._process_modification_with_delta(0.0)
	var at := func(bone: String) -> Vector3: return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone))).origin
	var sides := {}
	for i in range(3, 11):
		var d: Vector3 = at.call("DEF_Tail1-%d" % i) - Finds.UNDER
		d.x = 0.0
		assert_lt(d.length(), 0.45, "tail %d" % i)
		sides[[d.y > 0.0, d.z > 0.0]] = true
	assert_eq(sides.size(), 4, "all the way round")
	assert_lt((at.call("DEF_Head") as Vector3).y, Finds.UNDER.y - 1.2)
	assert_lt((at.call("DEF_Mane1-8") as Vector3).y, (at.call("DEF_Head") as Vector3).y - 0.6)
	assert_lt((at.call("DEF_Hair8") as Vector3).y, (at.call("DEF_Head") as Vector3).y - 0.6)
	assert_gt((at.call("DEF_Hair8") as Vector3).y, 0.3, "not on the grass")
	her.free()


func test_what_is_hung_on_is_never_cut_away() -> void:
	var p := GameProps.make(&"find_bough")
	add_child_autofree(p)
	GameProps.uncut(p)
	for g: GeometryInstance3D in p.find_children("*", "GeometryInstance3D", true, false):
		assert_eq(g.get_instance_shader_parameter(&"see_exempt"), 1.0)


func test_morning_does_not_take_them_from_before_you() -> void:
	assert_gt(Finds.LEAVES, Finds.UNDER.length() + (Finds.REACH["bats"] as float) + 5.0)
	assert_lt(Finds.LEAVES, Finds.FAR)
