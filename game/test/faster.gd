extends RefCounted
## A test that lets ponies walk for a while need not wait for them: the clock goes `times` as fast, and each physics step is as long
## as ever, so the numbers are the same. In before_all(): _clock = Faster.start(). In after_all(): Faster.stop(_clock).


static func start(times := 8) -> Array:
	var was := [Engine.physics_ticks_per_second, Engine.time_scale, Engine.max_physics_steps_per_frame]
	Engine.physics_ticks_per_second = int(was[0]) * times
	Engine.time_scale = times
	Engine.max_physics_steps_per_frame = 4 * times
	return was


static func stop(was: Array) -> void:
	Engine.physics_ticks_per_second = was[0]
	Engine.time_scale = was[1]
	Engine.max_physics_steps_per_frame = was[2]
