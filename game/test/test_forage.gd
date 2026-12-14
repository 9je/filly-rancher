extends GutTest
## OVERHAUL M5: wild food bushes ripen each dawn; walking through one picks it.

const ForageScript := preload("res://world/forage.gd")


func _forage(picker: Node3D) -> Forage:
	var f: Forage = ForageScript.new()
	f.centres = [Vector3.ZERO] as Array[Vector3]
	f.height_at = func(_x: float, _z: float) -> float: return 0.0
	f.picker = picker
	add_child_autofree(f)
	return f


func test_walking_through_a_ripe_bush_picks_it_once_a_day() -> void:
	var player := Node3D.new()
	add_child_autofree(player)
	player.global_position = Vector3(500, 0, 500)
	var f := _forage(player)
	assert_eq(f.spots.size(), ForageScript.PER_CENTRE)
	var got: Array = []
	f.picked.connect(func(i: int, food: StringName, n: int) -> void: got.append([i, food, n]))
	player.global_position = f.spots[0]
	for i in 20:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	assert_eq(got.size(), 1, "picked once")
	assert_eq(got[0][2], ForageScript.COUNT)
	assert_eq(f.picked_today(), [0] as Array[int])
	await get_tree().create_timer(0.3).timeout
	assert_eq(got.size(), 1, "not again the same day")
	f.ripen_all()
	assert_eq(f.picked_today().size(), 0, "a new dawn: ripe again")
