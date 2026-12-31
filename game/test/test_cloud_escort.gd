extends GutTest
## Whoever shows you Cloudsdale is never between the lens and you (world/cloud_shift.gd beside_you): a whole play's worth of
## running, turning about and standing, with the lens at each of its distances.

const Shift := preload("res://world/cloud_shift.gd")


func test_never_in_the_way() -> void:
	for back: float in [3.0, 4.6, 6.5]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var yaw := 0.0
		var to := 0.0
		var you := Vector3.ZERO
		var v := Vector3.ZERO
		var her := Vector3(4, 2, 4)
		var worst := 99.0
		var seen := 0
		for i in 6000:
			if i % 90 == 0:
				to = yaw + rng.randf_range(-PI, PI)
				v = Vector3(sin(to), 0, cos(to)) * rng.randf_range(0.0, 8.0)
			yaw = lerp_angle(yaw, to, 0.08)
			you += v / 60.0
			var ahead := Vector3(sin(yaw), -0.25, cos(yaw))
			var lens := you - Vector3(sin(yaw), 0, cos(yaw)) * back + Vector3(0, 2.0, 0)
			her = Shift.beside_you(her, you, lens, ahead, 1.0 / 60.0)
			if i < 60:
				continue
			var way := you + Vector3(0, 0.9, 0) - lens
			var k := clampf((her + Vector3(0, 0.8, 0) - lens).dot(way) / way.length_squared(), 0.0, 1.0)
			worst = minf(worst, (her + Vector3(0, 0.8, 0)).distance_to(lens + way * k))
			var d := (her - lens) * Vector3(1, 0, 1)
			if d.normalized().dot(Vector3(sin(yaw), 0, cos(yaw))) > 0.75:
				seen += 1
		assert_gt(worst, 1.3, "lens %.1f m back: she was %.2f m from the line to you" % [back, worst])
		assert_gt(seen, 4200, "lens %.1f m back: and you see her most of the time (%d of 5940)" % [back, seen])


func test_she_picks_up_speed() -> void:
	var w: Node3D = autofree(Shift.new())
	var g := StageActor.new()
	g.set_process(false)
	add_child_autofree(g)
	w.set("guide", g)
	var was := 0.0
	for i in 200:
		var from := g.global_position
		w.call("_flies", from.lerp(Vector3(40, 0, 0), 0.05), 1.0 / 60.0)
		var v := from.distance_to(g.global_position) * 60.0
		assert_lt(v - was, 0.6)
		was = v
	assert_gt(g.global_position.x, 30.0, "and gets there")
