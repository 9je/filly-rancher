extends GutTest
## One greeting a visit, one pony at a time, the odd line on the third (actors/pony/home_talk.gd).
const Talk := preload("res://actors/pony/home_talk.gd")


const Bark := preload("res://ui/bark.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")


func before_each() -> void:
	Talk.forget()
	Bark.nopony_talks()


func after_all() -> void:
	Talk.forget()


func _said(n: Node3D) -> String:
	var out := ""
	for c in n.get_children():
		if c is Label3D and not c.is_queued_for_deletion():
			out = c.text
	return out


func test_every_line_fits_a_bark() -> void:
	for id: StringName in Talk.LINES:
		for t: String in Talk.LINES[id]:
			assert_lte(t.length(), 32, t)


func test_once_a_visit() -> void:
	var her: Node3D = add_child_autofree(Node3D.new())
	assert_true(Talk.tick(her, &"maudpie", 8.0, true, 0), "not from across the yard")
	assert_eq(_said(her), "")
	assert_false(Talk.tick(her, &"maudpie", 4.0, true, 0))
	assert_eq(_said(her), "Hello. I was watching gravel.")
	assert_false(Talk.tick(her, &"maudpie", 8.0, false, 1), "stepping back is not leaving")
	assert_true(Talk.tick(her, &"maudpie", 12.0, false, 1), "that is")


func test_every_line_has_her_own_voice() -> void:
	for id: StringName in Talk.LINES:
		assert_gte((Talk.LINES[id] as Array).size(), 4, "%s has something to say" % id)
		for t: String in Talk.LINES[id]:
			assert_true(ResourceLoader.exists(Bark.take_for(id, t)), "%s: %s" % [id, t])


func test_a_full_yard_takes_turns_and_the_odd_line_comes_third() -> void:
	var a: Node3D = add_child_autofree(Node3D.new())
	var b: Node3D = add_child_autofree(Node3D.new())
	Talk.tick(a, &"trixie", 4.0, true, 0)
	assert_true(Talk.tick(b, &"rarity", 4.0, true, 0), "she waits, and still means to")
	assert_eq(_said(b), "")
	Talk._hush_until = 0
	Bark.nopony_talks()
	assert_true(Talk.tick(a, &"trixie", 4.0, true, 0), "it is the other's turn")
	assert_false(Talk.tick(b, &"rarity", 4.0, true, 0))
	assert_eq(_said(b), "Darling! Your mane. We'll talk.")
	assert_eq([Talk.next_line(&"trixie"), Talk.next_line(&"trixie")], ["Autographs are free! Today!", "Do NOT mention the Ursa."])


## The owner, 2026-12-26: "lots of repeats dialogue".
func test_none_twice_until_she_has_said_them_all_and_it_is_saved() -> void:
	var ranch: Node = autofree(load("res://test/test_home_talk.gd").Yard.new())
	Talk.ranch = ranch
	for id: StringName in Talk.LINES:
		var all: Array = Talk.LINES[id]
		var got: Array = []
		for i in all.size():
			got.append(Talk.next_line(id))
			ranch.story = Story.from_dict(JSON.parse_string(JSON.stringify(ranch.story.to_dict())))
		assert_eq(got, all, String(id))
		assert_eq(Talk.next_line(id), all[0], "and round again")


class Yard:
	extends Node
	var story := Story.new()
	func get_story() -> Story:
		return story


class Farmer:
	extends CharacterBody3D
	func is_sneaking() -> bool:
		return false


## Ten minutes by a pen of four: who said what, in turn, never two at once.
func test_ten_minutes_by_a_pen_of_four() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	shape.position = Vector3(0, -0.5, 0)
	ground.add_child(shape)
	ground.collision_layer = 0xFFFF
	add_child_autofree(ground)
	var you := Farmer.new()
	you.add_to_group(&"player")
	you.collision_layer = preload("res://world/collision_layers.gd").PLAYER
	var hers := CollisionShape3D.new()
	hers.shape = CapsuleShape3D.new()
	hers.position.y = 1.0
	you.add_child(hers)
	add_child_autofree(you)
	you.set_physics_process(false)
	var pen: Pen = (load("res://world/pen.gd") as GDScript).new()
	pen.capacity = 4
	pen.slot_id = &"slot_talk"
	add_child_autofree(pen)
	var four: Array[StringName] = [&"twilight", &"rarity", &"pinkiepie", &"maudpie"]
	for id in four:
		assert_true(pen.add_pony(PonyInstanceScript.create(id)))
	you.global_position = pen.global_position + Vector3(0, 0, Pen.HALF_EXTENT + 0.8)
	Engine.time_scale = 12.0
	var from := Talk.now_ms()
	var heard: Array = []
	var seen := {}
	var most := 0
	while Talk.now_ms() - from < 600000:
		await get_tree().physics_frame
		var at_once := 0
		for inst: PonyInstance in pen.ponies():
			var body := pen.body_for(inst.uid)
			if body == null:
				continue
			for l in body.get_children():
				if l is Label3D and l.has_meta(&"bark"):
					at_once += 1 if (l as Label3D).modulate.a > 0.99 and not l.is_queued_for_deletion() else 0
					if not seen.has(l.get_instance_id()):
						seen[l.get_instance_id()] = true
						heard.append([(Talk.now_ms() - from) / 1000.0, inst.data().id, l.text])
		most = maxi(most, at_once)
	Engine.time_scale = 1.0
	var by := {}
	for h: Array in heard:
		print("PEN_TALK %5.0f s  %-10s %s" % h)
		by[h[1]] = by.get(h[1], []) + [h[2]]
	assert_eq(most, 1, "never two at once")
	for id in four:
		var said: Array = by.get(id, [])
		assert_gte(said.size(), 3, "%s spoke now and then" % id)
		var n: int = (Talk.LINES[id] as Array).size()
		for i in said.size():
			assert_false(said.slice(maxi(0, i - n + 1), i).has(said[i]), "%s again too soon: %s" % [id, said[i]])
	for i in range(1, heard.size()):
		assert_ne(heard[i][1], heard[i - 1][1], "in turn")
