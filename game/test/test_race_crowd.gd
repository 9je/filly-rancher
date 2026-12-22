extends GutTest
## The regulars' seats (world/race_crowd.gd): a pony who is gone leaves hers empty, for good.
const CrowdScript := preload("res://world/race_crowd.gd")


func _crowd() -> Node3D:
	var c: Node3D = CrowdScript.new()
	add_child_autofree(c)
	for k in 2:
		var stand := Node3D.new()
		c.add_child(stand)
		c.call("add_stand", stand)
	return c


func test_the_caught_leave_their_seats_empty() -> void:
	var c := _crowd()
	c.call("seat", ["derpyhooves", &"octavia"])
	await wait_physics_frames(40)
	var ids: Array = c.call("seated_ids")
	assert_false(ids.has(&"derpyhooves"), "she is in a pen, not in the stands")
	assert_false(ids.has(&"octavia"))
	assert_true(ids.has(&"lyra"), "who is still about is watching")
	assert_eq(ids.size(), CrowdScript.SEATS.size() - 2 + CrowdScript.TOWN.size(), "and nopony took their places")


func test_one_caught_between_races_gets_up() -> void:
	var c := _crowd()
	c.call("seat", [])
	await wait_physics_frames(40)
	assert_true((c.call("seated_ids") as Array).has(&"lyra"))
	c.call("seat", [&"lyra"])
	await wait_physics_frames(5)
	assert_false((c.call("seated_ids") as Array).has(&"lyra"))


func test_no_two_ponies_share_a_seat() -> void:
	var at: Array = []
	for s: Array in CrowdScript.SEATS + CrowdScript.TOWN:
		for o: Array in at:
			if o[1] == s[1] and o[2] == s[2]:
				assert_gt(absf(float(o[3]) - float(s[3])), 0.75, "%s and %s" % [o[0], s[0]])
		at.append(s)
