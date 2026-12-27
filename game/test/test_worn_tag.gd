extends GutTest
## The one way Sunny Acres' tag is worn (world/worn_tag.gd): a cord round every neck there is, a card that hangs from it.
const Worn := preload("res://world/worn_tag.gd")
const Fit := preload("res://world/worn_tag_fit.gd")


func _her(id := "lyra") -> StageActor:
	var on := Node3D.new()
	add_child_autofree(on)
	return StageActor.spawn(on, StringName(id), Vector3(3, 0, 2), 40.0)


func test_every_model_has_a_place_for_it() -> void:
	var of: Dictionary = (load(Fit.PATH) as Resource).of
	for f in DirAccess.get_files_at("res://data/ponies"):
		if f.ends_with(".tres"):
			var d := load("res://data/ponies/" + f) as PonyData
			assert_true(of.has(d.model_path.get_file().get_basename()), f)


func test_the_cord_goes_round_her_neck_and_the_card_hangs_from_it() -> void:
	for id in ["lyra", "applebloom", "rainbowdash", "trixie", "shiningarmor"]:
		var a := _her(id)
		var t := Worn.put_on(a)
		await wait_process_frames(3)
		var on: PackedVector3Array = t.call("_worn_points")
		var mid := Vector3.ZERO
		for p in on:
			mid += p / on.size()
		var neck := maxi(a.body.find_children("*", "Skeleton3D", true, false)[0].find_bone("Neck"), a.body.find_children("*", "Skeleton3D", true, false)[0].find_bone("DEF_Neck1"))
		var sk := a.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		assert_lt(mid.distance_to(sk.global_transform * sk.get_bone_global_pose(neck).origin), 0.16 * a.body.scale.x, id)
		var low := on[0]
		for p in on:
			if p.y < low.y:
				low = p
		assert_lt(low.distance_to(on[0]), 0.12, id + ": it hangs from the lowest place")
		var card: Node3D = t.get("card")
		assert_lt(card.global_position.distance_to(on[0]), 0.03, id)
		assert_lt((t.call("point") as Vector3).y, on[0].y - 0.05, id)


func test_nobody_who_paints_her_paints_it() -> void:
	var a := _her()
	var t := Worn.put_on(a)
	var was := (t.get("cord") as MeshInstance3D).material_override
	var look := PonyLook.new()
	look.donor = "lyra"
	PonyPaint.apply(a.body, look)
	assert_eq((t.get("cord") as MeshInstance3D).material_override, was)
	for m: MeshInstance3D in (t.get("card") as Node3D).find_children("*", "MeshInstance3D", true, false):
		assert_true(m.has_meta(Worn.OWN_PAINT))


func test_it_comes_and_it_goes() -> void:
	var a := _her()
	var t := Worn.put_on(a)
	assert_eq(Worn.of(a), t)
	var there := [false]
	t.call("fly_on", a.global_position + Vector3(0, 4, -2), 0.2, func() -> void: there[0] = true)
	assert_true(bool(t.call("flying")))
	assert_false((t.get("cord") as Node3D).visible)
	await wait_seconds(0.5)
	assert_true(there[0])
	assert_true((t.get("cord") as Node3D).visible)
	var left: Node3D = t.call("drop", a.get_parent(), a.global_position + Vector3(0, 0, -1), 0.1)
	assert_null(Worn.of(a))
	await wait_seconds(0.6)
	assert_almost_eq(left.global_position.y, a.global_position.y + 0.03, 0.03)
	assert_eq(a.find_children("TagCord", "", true, false).size(), 0)


## Twice put on is once worn; a new body wears it too; and one with no body does no harm.
func test_a_new_body_wears_it_too() -> void:
	var a := _her()
	Worn.put_on(a)
	Worn.put_on(a)
	await wait_process_frames(2)
	assert_eq(a.find_children("TagCord", "", true, false).size(), 1)
	a.wear()
	await wait_seconds(0.5)
	assert_eq(a.find_children("TagCord", "", true, false).size(), 1)
	var nopony := Node3D.new()
	add_child_autofree(nopony)
	var hers := [false]
	Worn.put_on(nopony).call("fly_on", Vector3.UP, 0.1, func() -> void: hers[0] = true)
	assert_true(hers[0])
