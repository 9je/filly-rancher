extends GutTest
## Gait (systems/gait.gd): how fast each clip goes over the ground, which one a speed calls for, and how fast to play it.
## That the clips really go at those speeds is test_gait_clips.gd's.
const GaitScript := preload("res://systems/gait.gd")


func test_the_speeds_are_the_table_s() -> void:
	for clip: StringName in GaitScript.CLIPS:
		var c: Dictionary = GaitScript.CLIPS[clip]
		assert_almost_eq(GaitScript.clip_speed(clip), float(c.step) / (float(c.seconds) * float(c.stance)), 0.0001, clip)
		assert_true(clip in GaitScript.MOVING, clip)
	assert_eq(GaitScript.WALK_CYCLE_SECONDS, GaitScript.CLIPS[&"walk"].seconds)
	assert_eq(GaitScript.GALLOP_CYCLE_SECONDS, GaitScript.CLIPS[&"gallop"].seconds)
	assert_eq(GaitScript.clip_speed(&"idle"), 0.0)


func test_the_ladder() -> void:
	for spec: Array in [[0.0, &"idle"], [0.32, &"idle"], [0.33, &"amble"], [0.84, &"amble"], [0.85, &"walk"], [1.49, &"walk"],
			[1.5, &"trot"], [3.29, &"trot"], [3.3, &"fast_trot"], [5.99, &"fast_trot"], [6.0, &"sprint"], [20.0, &"sprint"], [-4.0, &"fast_trot"]]:
		assert_eq(GaitScript.clip_for_speed(spec[0]), spec[1], "%.2f m/s" % spec[0])
	for spec: Array in [[1.2, &"walk"], [1.69, &"walk"], [1.7, &"gallop"], [5.4, &"gallop"], [5.5, &"sprint"]]:
		assert_eq(GaitScript.clip_for_speed(spec[0], true), spec[1], "hurried, %.2f m/s" % spec[0])


func test_nothing_skates_and_no_gait_is_a_blur_or_slow_motion() -> void:
	for hurried: bool in [false, true]:
		var speed := GaitScript.IDLE_SPEED
		while speed <= GaitScript.TOP_SKATE_FREE_SPEED:
			var clip := GaitScript.clip_for_speed(speed, hurried)
			var scale := GaitScript.playback_scale_for_clip(clip, speed)
			assert_almost_eq(GaitScript.skate_ratio(speed, hurried), 1.0, 0.0001, "%.2f m/s, %s" % [speed, clip])
			if speed < 8.0:
				assert_between(scale, 0.45, 1.7, "%s at %.2f m/s" % [clip, speed])
			speed += 0.05
	assert_gt(GaitScript.TOP_SKATE_FREE_SPEED, 7.8 * 1.3, "her sprint, with room for a hop chain")


func test_the_rate_has_a_floor_and_a_ceiling() -> void:
	assert_eq(GaitScript.playback_scale_for_clip(&"walk", 0.0), GaitScript.MIN_PLAYBACK)
	assert_almost_eq(GaitScript.playback_scale_for_clip(&"sprint", 1000.0), GaitScript.MAX_STRIDES * 0.40, 0.0001)
	assert_gt(GaitScript.skate_ratio(20.0), 1.2, "past the ceiling she slides, and it says so")
	assert_eq(GaitScript.skate_ratio(0.0), 1.0)
	assert_eq(GaitScript.playback_scale_for_clip(&"idle", 3.0), 1.0)
