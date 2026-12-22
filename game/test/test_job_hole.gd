extends GutTest
## THE HOLE (world/job_hole.gd): the stones, and what the press covers.

const Job := preload("res://world/job_hole.gd")


func test_every_wall_has_one_stone_that_rings_the_most() -> void:
	assert_eq(Job.RINGS.size(), Job.WALLS)
	assert_eq(Job.KICKS.size(), Job.WALLS)
	for i in Job.WALLS:
		var row: Array = Job.RINGS[i]
		assert_eq(row.count(row.max()), 1, "wall %d" % i)
		assert_eq(row[Job.best(i)], 3)


func test_the_press_covers_a_kick_only_while_it_lands() -> void:
	var j: Node3D = autofree(Job.new())
	for c: Array in [[Job.BEAT * 3 + 0.1, true], [Job.BEAT * 3 + Job.COVER + 0.1, false], [Job.BEAT * 3.6, false], [Job.BEAT * 4 - 0.05, true]]:
		j.set("_t", c[0])
		assert_eq(j.call("covered"), c[1], str(c[0]))


func test_alone_it_takes_one_kick_more() -> void:
	var j: Node3D = autofree(Job.new())
	var with_her: int = j.call("kicks_for", 2)
	j.set("alone", true)
	assert_eq(j.call("kicks_for", 2), with_her + 1)


func test_the_light_goes_all_over_and_can_be_kept_out_of() -> void:
	var j: Node3D = autofree(Job.new())
	var wide := Rect2(j.call("_beam_at", 0.0).x, j.call("_beam_at", 0.0).z, 0, 0)
	for i in 60:
		var p: Vector3 = j.call("_beam_at", Job.LIGHT_FOR * i / 59.0)
		wide = wide.expand(Vector2(p.x, p.z))
		assert_between(p.x, -2.4, 2.4)
		assert_between(p.z, 0.8, Job.LONG - 0.4)
	assert_gt(wide.size.x, 2.5)
	assert_gt(wide.size.y, 2.5)
