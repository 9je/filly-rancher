extends GutTest
## SOMEPONY OUT OF THE PICTURE (encounters/stage_actor.gd): all of her or none, and always back again.
## Owner, 2026-12-24: "a Pinkie cutscene where her body was gone, and some other things that was gone".


class Body extends Npc:
	func _ready() -> void:
		pass
	func _physics_process(_d: float) -> void:
		pass


func _pony(at: Vector3) -> Npc:
	var n := Body.new()
	add_child_autofree(n)
	n.global_position = at
	for part: Array in [["body", 0.5], ["mane", 2.6]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.6, 0.6, 0.6)
		m.mesh = b
		m.name = part[0]
		n.add_child(m)
		m.position.y = part[1]
	return n


func test_a_pony_in_the_way_goes_whole() -> void:
	var n := _pony(Vector3(0, 0, 5))
	var hidden := StageActor.clear_view(self, [Vector3(0, 0.5, 10)], Vector3(0, 0.5, 0), [], 0.1)
	assert_false(n.visible, "she is away")
	for part in ["body", "mane"]:
		assert_true((n.get_node(part) as Node3D).visible, "%s is still on her" % part)
	StageActor.restore_set(hidden)
	assert_true(n.visible)
	assert_eq(n.process_mode, Node.PROCESS_MODE_INHERIT)


func test_who_the_camera_looks_at_stays() -> void:
	var n := _pony(Vector3(0, 0, 0.6))
	StageActor.restore_set(StageActor.clear_view(self, [Vector3(0, 0.5, 10)], Vector3(0, 0.5, 0), [], 0.1))
	var hidden := StageActor.clear_view(self, [Vector3(0, 0.5, 10)], Vector3(0, 0.5, 0), [], 0.1)
	assert_true(n.visible)
	assert_true((n.get_node(^"body") as Node3D).visible)
	StageActor.restore_set(hidden)


func test_a_story_that_puts_her_away_during_a_film_gives_her_back() -> void:
	var n := _pony(Vector3.ZERO)
	var film := StageActor.clear_set(self, Vector3.ZERO, 5.0)
	StageActor.put_away(n)
	StageActor.restore_set(film)
	assert_false(n.visible, "the story still has her")
	StageActor.bring_back(n)
	assert_true(n.visible, "and then she is back")
	assert_eq(n.process_mode, Node.PROCESS_MODE_INHERIT)


func test_the_other_way_round() -> void:
	var n := _pony(Vector3.ZERO)
	var film := StageActor.clear_set(self, Vector3.ZERO, 5.0)
	StageActor.put_away(n)
	StageActor.bring_back(n)
	assert_false(n.visible, "the film still has her")
	StageActor.restore_set(film)
	assert_true(n.visible)


func test_shown_by_somepony_else_she_is_not_lost() -> void:
	var n := _pony(Vector3.ZERO)
	StageActor.put_away(n)
	n.visible = true
	StageActor.put_away(n)
	assert_false(n.visible)
	StageActor.bring_back(n)
	assert_true(n.visible)


func test_a_scene_that_ended_early_is_put_back() -> void:
	var n := _pony(Vector3.ZERO)
	var film := StageActor.clear_set(self, Vector3.ZERO, 5.0)
	StageActor.mind_the_set(true, 60.0)
	assert_false(n.visible, "the film is on")
	StageActor.mind_the_set(false, 1.0)
	assert_false(n.visible, "between two shots")
	StageActor.mind_the_set(false, StageActor.FORGOTTEN)
	assert_true(n.visible)
	StageActor.restore_set(film)
	assert_true(n.visible, "asked twice")


func test_every_story_puts_her_away_the_same_way() -> void:
	for f in DirAccess.get_files_at("res://world"):
		if f.ends_with(".gd"):
			var s := FileAccess.get_file_as_string("res://world/" + f)
			assert_false(s.contains("_doubles.append([p, p.visible"), f)


## A pony in a pen, as far as only_one() asks.
class Penned extends Pony:
	var data_ := PonyData.new()
	func _init() -> void:
		for part: Node in [Node3D.new(), Area3D.new()]:
			part.name = "Visuals" if get_child_count() == 0 else "DetectionArea"
			add_child(part)
	func _ready() -> void:
		add_to_group(&"pony_body")
	func _physics_process(_d: float) -> void:
		pass
	func _process(_d: float) -> void:
		pass
	func get_data() -> PonyData:
		return data_
	func is_stock() -> bool:
		return false


func test_there_is_one_of_her() -> void:
	var hers := Penned.new()
	hers.data_.id = &"pinkiepie"
	add_child_autofree(hers)
	var other := Penned.new()
	other.data_.id = &"lyra"
	add_child_autofree(other)
	var a := StageActor.new()
	a.id = &"pinkiepie"
	add_child(a)
	a.only_one()
	assert_false(hers.visible, "she is at the oven, not in her pen")
	assert_true(other.visible)
	assert_true(StageActor.out_there(get_tree(), &"pinkiepie"))
	assert_false(StageActor.out_there(get_tree(), &"lyra"))
	a.queue_free()
	await wait_physics_frames(2)
	assert_true(hers.visible, "and home again")
	assert_false(StageActor.out_there(get_tree(), &"pinkiepie"))


func _actor(who: StringName, x: float) -> StageActor:
	var a := StageActor.new()
	a.id = who
	a.position.x = x
	a.body = Node3D.new()
	a.add_child(a.body)
	add_child(a)
	return a


## Two stories who each stand her up, and the one in your pen as well.
func test_two_stories_and_a_pen_show_one_of_her() -> void:
	var hers := Penned.new()
	hers.data_.id = &"trixie"
	add_child_autofree(hers)
	var cabinet := _actor(&"trixie", 30)
	var show := _actor(&"trixie", 2)
	var lyra := _actor(&"lyra", 3)
	var mirror := _actor(&"trixie", 4)
	mirror.twin = true
	for i in 2:
		StageActor.one_each(get_tree(), Vector3.ZERO, false)
	assert_false(hers.visible, "not in her pen too")
	assert_false(cabinet.body.visible, "nor by her cabinet")
	assert_true(show.body.visible, "the one you stand by")
	assert_true(lyra.body.visible)
	assert_true(mirror.body.visible, "a mirror is a mirror")
	show.queue_free()
	await wait_physics_frames(2)
	StageActor.one_each(get_tree(), Vector3.ZERO, false)
	assert_true(cabinet.body.visible, "back by her cabinet")
	StageActor.one_each(get_tree(), Vector3.ZERO, false)
	assert_false(hers.visible)
	cabinet.queue_free()
	await wait_physics_frames(2)
	StageActor.one_each(get_tree(), Vector3.ZERO, false)
	assert_true(hers.visible, "and home")
	lyra.free()
	mirror.free()


## You walk from one of her to the other: whoever you come up to is there.
func test_whoever_you_come_up_to_is_there() -> void:
	var one := _actor(&"trixie", 0)
	var two := _actor(&"trixie", 40)
	StageActor.one_each(get_tree(), Vector3(5, 0, 0), false)
	assert_true(one.body.visible and not two.body.visible)
	StageActor.one_each(get_tree(), Vector3(20.5, 0, 0), false)
	assert_true(one.body.visible and not two.body.visible, "no flicker half way")
	StageActor.one_each(get_tree(), Vector3(30, 0, 0), false)
	assert_true(two.body.visible and not one.body.visible)
	one.free()
	two.free()
	StageActor.one_each(get_tree(), Vector3.ZERO, false)


## Apple Bloom by her wagon and Apple Bloom on the green, 90 m apart and you between them (the watch, 2026-12-31): one of her, the one
## you are nearer to, and she never goes from in front of you for a story's sake.
func test_one_of_her_from_wherever_you_look() -> void:
	var wild := Penned.new()
	wild.data_.id = &"applebloom"
	add_child_autofree(wild)
	wild.position.x = 90.0
	var crew := _actor(&"applebloom", 0)
	crew.add_to_group(StageActor.THE_ONE)
	StageActor.one_each(get_tree(), Vector3(30, 0, 0), false)
	assert_true(crew.body.visible)
	assert_false(wild.visible, "nor on the green")
	StageActor.one_each(get_tree(), Vector3(65, 0, 0), false)
	assert_true(wild.visible, "you have come up to her")
	assert_false(crew.body.visible)
	StageActor.one_each(get_tree(), Vector3(-60, 0, 0), false)
	assert_true(crew.body.visible)
	assert_true(wild.visible, "too far off to be seen")
	assert_true(StageActor.about(get_tree(), &"applebloom", Vector3.ZERO), "and her seat in the stands is empty")
	assert_false(StageActor.about(get_tree(), &"lyra", Vector3.ZERO))
	crew.free()


## At her own story she is the one, wherever the camera goes: Dash on her rope, and the Dash of the cloud lift beside her.
class Tale extends Node3D:
	var state := 1
	var her: StageActor


func test_the_one_whose_story_you_are_at_keeps_her_body() -> void:
	var tale: Tale = add_child_autofree(Tale.new())
	var lift := _actor(&"rainbowdash", 0)
	tale.her = _actor(&"rainbowdash", 12)
	tale.her.reparent(tale)
	tale.state = 3
	for x: float in [12.0, 1.0, -5.0]:
		StageActor.one_each(get_tree(), Vector3(x, 0, 0), false)
		assert_true(tale.her.body.visible, "from %d" % int(x))
		assert_false(lift.body.visible)
	tale.state = 1
	StageActor.one_each(get_tree(), Vector3(1, 0, 0), false)
	assert_true(lift.body.visible, "not begun: whoever you are nearer to")
	lift.free()


## The one behind you is the one you see; in a film the story's own is.
func test_the_one_you_lead_home_is_the_one() -> void:
	var hers := Penned.new()
	hers.data_.id = &"trixie"
	add_child_autofree(hers)
	hers.state = Pony.State.FOLLOW
	hers.position.x = 9.0
	var a := _actor(&"trixie", 1)
	StageActor.one_each(get_tree(), Vector3.ZERO, false)
	assert_true(hers.visible)
	assert_false(a.body.visible)
	StageActor.one_each(get_tree(), Vector3.ZERO, true)
	assert_true(a.body.visible, "never a film without her")
	a.free()
	StageActor.one_each(get_tree(), Vector3.ZERO, false)


## Snips and Snails are two painted on one body: one of the two was put away as the other's double, for the whole scene.
func test_two_painted_on_one_body_are_two() -> void:
	var foals: Array[StageActor] = []
	for i in 2:
		var a := StageActor.spawn(self, &"pokeypierce", Vector3(i * 1.4, 0, 0))
		autofree(a)
		PonyPaint.apply(a.body, PonyLook.from_dict({"v": 2, "donor": "pokeypierce", "race": "unicorn", "coat": ["93cdd0", "f6b83c"][i], "mane": "f08a3c"}))
		foals.append(a)
	var real := _actor(&"pokeypierce", 4)
	StageActor.one_each(get_tree(), Vector3.ZERO, true)
	for a in foals:
		assert_true(a.body.visible)
	assert_true(real.body.visible, "nor is the one it is named for either of them")
	real.queue_free()


## A set struck may leave its `her` freed while another of its ponies still stands: that was a script error (review, 2026-12-31).
func test_a_story_whose_pony_is_gone_asks_nothing_of_her() -> void:
	var tale := Tale.new()
	add_child_autofree(tale)
	tale.her = _actor(&"rainbowdash", 12)
	tale.her.reparent(tale)
	var other := _actor(&"applebloom", 9)
	other.reparent(tale)
	tale.her.free()
	assert_false(StageActor._in_her_story(other))


## Her double walks to and fro about the line where a story's own no longer goes first (review, 2026-12-31): the one in front of you came and
## went each time. Whichever is up stays up, until the other is well over it.
func test_she_does_not_come_and_go_at_the_line() -> void:
	var near := _actor(&"applebloom", 0)
	var far := _actor(&"applebloom", 58)
	far.add_to_group(StageActor.THE_ONE)
	var eye := Vector3(-2, 0, 0)
	for first: float in [58.0, 90.0]:
		far.position.x = first
		for i in 2:
			StageActor.one_each(get_tree(), eye, false)
		var up := near.body.visible
		assert_eq(up, first > StageActor.BOTH_IN)
		for x: float in [61.0, 59.0, 63.0, 57.0, 60.5, 59.5]:
			far.position.x = x
			StageActor.one_each(get_tree(), eye, false)
			assert_eq(near.body.visible, up, "from %d, at %.1f" % [int(first), x])
			assert_ne(far.body.visible, near.body.visible, "one of her")
	far.position.x = 45.0
	StageActor.one_each(get_tree(), eye, false)
	assert_true(far.body.visible, "well over it, the story's own is the one")
	assert_false(near.body.visible)
	near.free()
	far.free()
	StageActor.one_each(get_tree(), eye, false)
