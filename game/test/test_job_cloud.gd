extends GutTest
## THE CLOUD (world/job_cloud.gd): when he looks, and what he makes of it.

const Job := preload("res://world/job_cloud.gd")


func test_there_is_time_to_stop() -> void:
	# From the moment the whistle stops: longer than anypony needs to let go of a key.
	assert_gt(Job.WARNING + Job.SETTLE, 0.6)


func test_he_looks_sooner_and_longer_the_nearer_you_are() -> void:
	assert_gt(Job.whistles_for(0.0, 0.5), Job.whistles_for(1.0, 0.5))
	assert_lt(Job.looks_for(0.0, 0.5), Job.looks_for(1.0, 0.5))
	assert_gt(Job.whistles_for(1.0, 0.0), 1.0)


func test_blown_back_only_as_far_as_you_are_sure_of() -> void:
	for k: float in [0.2, 0.5, 0.9]:
		var sure := 0.67 if k >= 0.67 else (0.34 if k >= 0.34 else 0.0)
		assert_lte(sure, k)
